//
//  BeaconService.swift
//  Stealy Fit 2.4
//
//  Created by Auston Stealy on 9/14/25.
//

import Foundation
import CoreLocation
import MessageUI
import SwiftUI

protocol BeaconTransport { func send(initial: Bool, lat: Double, lon: Double) }

final class WebhookBeacon: BeaconTransport {
    private let url: URL
    init?(endpoint: String) { guard let u = URL(string: endpoint) else { return nil }; self.url = u }
    func send(initial: Bool, lat: Double, lon: Double) {
        var req = URLRequest(url: url); req.httpMethod = "POST"
        let body: [String: Any] = ["type": initial ? "start" : "ping", "lat": lat, "lon": lon, "ts": Date().timeIntervalSince1970]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        URLSession.shared.dataTask(with: req).resume()
    }
}

struct BeaconSMSButton: UIViewControllerRepresentable {
    let recipients: [String]
    let text: String
    func makeUIViewController(context: Context) -> MFMessageComposeViewController {
        let vc = MFMessageComposeViewController()
        vc.recipients = recipients
        vc.body = text
        vc.messageComposeDelegate = context.coordinator
        return vc
    }
    func updateUIViewController(_ uiViewController: MFMessageComposeViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator() }
    final class Coordinator: NSObject, MFMessageComposeViewControllerDelegate {
        func messageComposeViewController(_ controller: MFMessageComposeViewController, didFinishWith result: MessageComposeResult) {
            controller.dismiss(animated: true)
        }
    }
}
