//
//  HealthKitManager.swift
//  Stealy Fit 2.4
//
//  Created by Auston Stealy on 9/14/25.
//

import Foundation
import HealthKit

@MainActor
final class HealthKitManager: ObservableObject {
    static let shared = HealthKitManager()
    private let store = HKHealthStore()

    @Published private(set) var latest: HealthSnapshot = HealthSnapshot()
    private var heartRateType: HKQuantityType {
        HKQuantityType.quantityType(forIdentifier: .heartRate)!
    }
    private var distanceType: HKQuantityType {
        HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning)!
    }

    // MARK: - Public API

    func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        let toRead: Set<HKObjectType> = [heartRateType, distanceType]
        try await store.requestAuthorization(toShare: [], read: toRead)
    }

    func refreshLatestMetrics() async {
        async let hr = fetchLatestHeartRate()
        async let dist = fetchTodayDistance()
        let (bpm, meters) = await (hr, dist)
        latest.lastHeartRate = bpm
        latest.distanceMeters = meters
    }

    // Stubs so older callers compile even if you’re not running workouts
    func startWorkout() {}
    func stopWorkout()  {}

    // MARK: - Private queries

    private func fetchLatestHeartRate() async -> Int? {
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        let start = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
        // ✅ Correct method name:
        let pred = HKQuery.predicateForSamples(withStart: start, end: Date())

        return await withCheckedContinuation { cont in
            let q = HKSampleQuery(
                sampleType: heartRateType,
                predicate: pred,
                limit: 1,
                sortDescriptors: [sort]
            ) { _, samples, _ in
                guard let s = samples?.first as? HKQuantitySample else {
                    cont.resume(returning: nil); return
                }
                let bpm = s.quantity.doubleValue(for: HKUnit(from: "count/min"))
                cont.resume(returning: Int(bpm.rounded()))
            }
            store.execute(q)
        }
    }

    private func fetchTodayDistance() async -> Double? {
        let startOfDay = Calendar.current.startOfDay(for: Date())
        // ✅ Correct method name:
        let pred = HKQuery.predicateForSamples(withStart: startOfDay, end: Date())

        return await withCheckedContinuation { cont in
            let q = HKStatisticsQuery(
                quantityType: distanceType,
                quantitySamplePredicate: pred,
                options: .cumulativeSum
            ) { _, stats, _ in
                guard let sum = stats?.sumQuantity() else {
                    cont.resume(returning: nil); return
                }
                cont.resume(returning: sum.doubleValue(for: .meter()))
            }
            store.execute(q)
        }
    }
}
