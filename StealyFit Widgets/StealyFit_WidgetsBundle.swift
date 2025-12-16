//
//  ProviderSummaryProvider.swift
//  StealyFit Widgets
//
//  Created by Auston Stealy on 9/16/25.
//

import WidgetKit
import SwiftUI

@main
struct StealyFit_WidgetsBundle: WidgetBundle {
    var body: some Widget {
        StealyFitSummaryWidget()
        // Live Activity intentionally removed for now
    }
}

struct StealyFitSummaryWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "StealyFitSummaryWidget", provider: SummaryProvider()) { entry in
            SummaryWidgetView(entry: entry)
        }
        .configurationDisplayName("StealyFit Summary")
        .description("Quick glance metrics.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct SummaryProvider: TimelineProvider {
    struct Entry: TimelineEntry { let date: Date; let hr: Int; let kmToday: Double }

    func placeholder(in context: Context) -> Entry { Entry(date: .init(), hr: 72, kmToday: 3.2) }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> ()) {
        completion(Entry(date: .init(), hr: 72, kmToday: 3.2))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> ()) {
        let entry = Entry(date: .init(), hr: 72, kmToday: 3.2)
        completion(Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(60*30))))
    }
}

struct SummaryWidgetView: View {
    let entry: SummaryProvider.Entry
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Stealy Fit").font(.headline)
            HStack {
                VStack(alignment: .leading) {
                    Text("HR").font(.caption).foregroundStyle(.secondary)
                    Text("\(entry.hr) bpm").monospacedDigit()
                }
                Spacer()
                VStack(alignment: .leading) {
                    Text("Distance").font(.caption).foregroundStyle(.secondary)
                    Text(String(format: "%.2f km", entry.kmToday)).monospacedDigit()
                }
            }
        }
        .padding()
    }
}
