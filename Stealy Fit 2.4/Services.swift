//
//  Services.swift
//  Stealy Fit 2.4
//
//  Created by Auston Stealy on 9/14/25.
//

import Foundation
import CoreLocation

final class SFLocationService: NSObject, CLLocationManagerDelegate {
    static let shared = SFLocationService()
    private let manager = CLLocationManager()
    private var handler: ((CLLocation) -> Void)?

    private override init() {
        super.init()
        manager.delegate = self
        manager.activityType = .fitness
        manager.pausesLocationUpdatesAutomatically = true
    }

    func requestAuthorization(_ completion: @escaping (Bool) -> Void) {
        manager.requestWhenInUseAuthorization()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            let status: CLAuthorizationStatus
            if #available(iOS 14.0, *) { status = self.manager.authorizationStatus }
            else { status = CLLocationManager.authorizationStatus() }
            completion(status == .authorizedWhenInUse || status == .authorizedAlways)
        }
    }

    func start(distanceFilter: CLLocationDistance = 5,
               accuracy: CLLocationAccuracy = kCLLocationAccuracyBest,
               background: Bool = false,
               handler: @escaping (CLLocation) -> Void) {
        self.handler = handler
        manager.distanceFilter = distanceFilter
        manager.desiredAccuracy = accuracy
        manager.allowsBackgroundLocationUpdates = background
        manager.showsBackgroundLocationIndicator = background
        manager.startUpdatingLocation()
    }

    func stop() {
        manager.stopUpdatingLocation()
        handler = nil
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last else { return }
        handler?(last)
    }
}
