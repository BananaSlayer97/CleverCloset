//
//  CleverClosetWidget.swift
//  CleverClosetWidget
//
//  Created by ya liu on 2026/2/10.
//

import WidgetKit
import SwiftUI

@main
struct CleverClosetWidget: Widget {
    let kind: String = "CleverClosetWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            CleverClosetWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("今日穿搭")
        .description("展示今日推荐的搭配或最近的穿搭记录。")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}
