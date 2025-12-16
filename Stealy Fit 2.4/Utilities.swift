//
//  Utilities.swift
//  Stealy Fit 2.4
//
//  Created by Auston Stealy on 9/14/25.
//

// Utilities.swift
import Foundation
import CoreLocation

// MARK: Formatting
func sfFormatTime(_ t: TimeInterval) -> String {
    let s = Int(t); return String(format: "%02d:%02d:%02d", s/3600, (s%3600)/60, s%60)
}
func sfFormatPace(_ secPerKm: Double?) -> String {
    guard let s = secPerKm, s.isFinite, s > 0 else { return "-- /km" }
    let i = Int(s); return String(format: "%d:%02d /km", i/60, i%60)
}
func sfShortDateTime(_ date: Date) -> String {
    let f = DateFormatter(); f.dateStyle = .short; f.timeStyle = .short
    return f.string(from: date)
}

// MARK: Timed track
public struct SFTrackPoint: Codable { public let t: Double; public let lat: Double; public let lon: Double }
func sfEncodeTrack(_ pts: [SFTrackPoint]) -> Data? { try? JSONEncoder().encode(pts) }
func sfDecodeTrack(_ data: Data?) -> [SFTrackPoint] {
    guard let d = data else { return [] }
    return (try? JSONDecoder().decode([SFTrackPoint].self, from: d)) ?? []
}
func sfComputeSplits(points: [SFTrackPoint]) -> [Double] {
    guard points.count >= 2 else { return [] }
    var splits: [Double] = [], nextKm = 1000.0, acc = 0.0, lastSplit = 0.0
    for i in 1..<points.count {
        let p0 = points[i-1], p1 = points[i]
        let d = CLLocation(latitude: p0.lat, longitude: p0.lon)
            .distance(from: CLLocation(latitude: p1.lat, longitude: p1.lon))
        let dt = max(0, p1.t - p0.t)
        if d <= 0 { continue }
        let before = acc, after = acc + d
        while after >= nextKm {
            let need = nextKm - before
            let frac = max(0, min(1, need/d))
            let tAtKm = p0.t + frac*dt
            splits.append(tAtKm - lastSplit)
            lastSplit = tAtKm
            nextKm += 1000
        }
        acc = after
    }
    return splits
}
func sfGPX(points: [SFTrackPoint]) -> String {
    let now = Date(), total = points.last?.t ?? 0, start = now.addingTimeInterval(-total)
    let iso = ISO8601DateFormatter(); iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    var s = """
    <?xml version="1.0" encoding="UTF-8"?>
    <gpx version="1.1" creator="StealyFit" xmlns="http://www.topografix.com/GPX/1/1">
      <trk><name>StealyFit Workout</name><trkseg>
    """
    for p in points { s += #"\n  <trkpt lat="\#(p.lat)" lon="\#(p.lon)"><time>\#(iso.string(from: start.addingTimeInterval(p.t)))</time></trkpt>"# }
    s += "\n  </trkseg></trk></gpx>"; return s
}

// MARK: Segments polyline tools
func sfEncodeCoords(_ coords: [CLLocationCoordinate2D]) -> Data {
    let arr = coords.map { [$0.latitude, $0.longitude] }
    return (try? JSONSerialization.data(withJSONObject: arr)) ?? Data()
}
func sfDecodeCoords(_ data: Data) -> [CLLocationCoordinate2D] {
    guard let json = try? JSONSerialization.jsonObject(with: data) as? [[Double]] else { return [] }
    return json.compactMap { $0.count == 2 ? CLLocationCoordinate2D(latitude: $0[0], longitude: $0[1]) : nil }
}
func sfCumulativeDistances(_ coords: [CLLocationCoordinate2D]) -> [Double] {
    guard coords.count >= 2 else { return [0] }
    var cum: [Double] = [0], total = 0.0
    for i in 1..<coords.count {
        let d = CLLocation(latitude: coords[i-1].latitude, longitude: coords[i-1].longitude)
            .distance(from: CLLocation(latitude: coords[i].latitude, longitude: coords[i].longitude))
        total += d; cum.append(total)
    }
    return cum
}
struct SFProjection { let progress: Double; let distanceToLine: Double }
func sfProject(_ point: CLLocationCoordinate2D, onto poly: [CLLocationCoordinate2D]) -> SFProjection? {
    guard poly.count >= 2 else { return nil }
    let cum = sfCumulativeDistances(poly)
    var bestDist = Double.greatestFiniteMagnitude, bestProgress = 0.0
    let pp = CLLocation(latitude: point.latitude, longitude: point.longitude)
    for i in 1..<poly.count {
        let a = poly[i-1], b = poly[i]
        let pa = CLLocation(latitude: a.latitude, longitude: a.longitude)
        let pb = CLLocation(latitude: b.latitude, longitude: b.longitude)
        let da = pp.distance(from: pa), db = pp.distance(from: pb)
        if da < bestDist { bestDist = da; bestProgress = cum[i-1] }
        if db < bestDist { bestDist = db; bestProgress = cum[i] }
    }
    return SFProjection(progress: bestProgress, distanceToLine: bestDist)
}

// MARK: Date helpers
func sfStartOfDay(_ d: Date = .now) -> Date { Calendar.current.startOfDay(for: d) }
func sfStartOfWeek(_ d: Date = .now) -> Date {
    let cal = Calendar.current
    let comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: d)
    return cal.date(from: comps) ?? sfStartOfDay(d)
}
func sfDayOffset(_ d: Date, days: Int) -> Date { Calendar.current.date(byAdding: .day, value: days, to: d) ?? d }

// Small convenience
extension Optional where Wrapped == Double { var doubleValue: Double { self ?? 0 } }
// MARK: - Readiness score (Acute/Chronic load ratio)
func sfReadinessScore(workouts: [WorkoutRecord], today: Date = .now) -> (score: Int, label: String) {
    // Acute: last 7 days distance (km)
    // Chronic: prior 28 days average weekly distance (km)
    let cal = Calendar.current
    let d0 = cal.startOfDay(for: today)
    let d7 = cal.date(byAdding: .day, value: -7, to: d0)!
    let d35 = cal.date(byAdding: .day, value: -35, to: d0)!

    let acute = workouts.filter { $0.date >= d7 }
        .map { $0.distanceMeters/1000 }.reduce(0, +)

    let prior = workouts.filter { $0.date >= d35 && $0.date < d7 }
        .map { $0.distanceMeters/1000 }.reduce(0, +)

    let chronicWeekly = prior / 4.0
    let ratio = chronicWeekly > 0 ? (acute / chronicWeekly) : 1.0

    // Map ratio → 0..100 (1.0 is green ~80–90)
    let raw: Double
    switch ratio {
    case ..<0.6: raw = 40 * ratio + 20    // very undertrained
    case 0.6..<1.2: raw = 80 + (ratio-1.0)*(-50) // optimal band ~80–90
    case 1.2..<1.8: raw = 80 - (ratio-1.2)*80
    default: raw = 30                      // overloaded
    }
    let score = Int(max(0, min(100, raw.rounded())))

    let label: String
    if score >= 80 { label = "Primed" }
    else if score >= 60 { label = "Good" }
    else if score >= 40 { label = "Caution" }
    else { label = "Rest" }

    return (score, label)
}
