//
//  PerfUtils.swift
//  Stealy Fit 2.4
//
//  Created by Auston Stealy on 9/14/25.
//

import Foundation
import CoreLocation
import MapKit
import UIKit

// MARK: - Douglas–Peucker polyline simplification (meter-accurate using MKMapPoint)
func sfSimplify(_ coords: [CLLocationCoordinate2D], toleranceMeters: Double = 3.5) -> [CLLocationCoordinate2D] {
    guard coords.count > 2 else { return coords }
    let points = coords.map { MKMapPoint($0) }
    let tol2 = (toleranceMeters * toleranceMeters)
    var keep = Array(repeating: false, count: points.count)
    keep[0] = true; keep[points.count - 1] = true

    func perpDistSq(_ p: MKMapPoint, _ a: MKMapPoint, _ b: MKMapPoint) -> Double {
        let ax = a.x, ay = a.y, bx = b.x, by = b.y, px = p.x, py = p.y
        let dx = bx - ax, dy = by - ay
        if dx == 0 && dy == 0 { let rx = px - ax, ry = py - ay; return rx*rx + ry*ry }
        let t = max(0, min(1, ((px-ax)*dx + (py-ay)*dy) / (dx*dx + dy*dy)))
        let cx = ax + t*dx, cy = ay + t*dy
        let rx = px - cx, ry = py - cy
        return rx*rx + ry*ry
    }

    func dp(_ start: Int, _ end: Int) {
        var idx = -1
        var maxD = 0.0
        let a = points[start], b = points[end]
        for i in (start+1)..<end {
            let d = perpDistSq(points[i], a, b)
            if d > maxD { maxD = d; idx = i }
        }
        if maxD > tol2 && idx >= 0 {
            keep[idx] = true
            dp(start, idx); dp(idx, end)
        }
    }
    dp(0, points.count - 1)
    return zip(coords.indices, coords).compactMap { keep[$0] ? $1 : nil }
}

// MARK: - Haptics
enum SFHaptics {
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func warning() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
    static func error()   { UINotificationFeedbackGenerator().notificationOccurred(.error) }
    static func light()   { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func medium()  { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func heavy()   { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() }
}
