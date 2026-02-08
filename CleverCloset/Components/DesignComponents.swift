//
//  DesignComponents.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI

// MARK: - Section 标题
struct SectionHeader: View {
    let title: String
    let icon: String?
    
    init(_ title: String, icon: String? = nil) {
        self.title = title
        self.icon = icon
    }
    
    var body: some View {
        HStack(spacing: 8) {
            if let icon = icon {
                Image(systemName: icon)
                    .foregroundColor(AppColors.primary)
            }
            Text(title)
                .font(AppFonts.headline())
            Spacer()
        }
        .padding(.vertical, 8)
    }
}

// MARK: - 信息行
struct InfoRow: View {
    let label: String
    let value: String
    let icon: String?
    let valueColor: Color
    
    init(_ label: String, value: String, icon: String? = nil, valueColor: Color = .primary) {
        self.label = label
        self.value = value
        self.icon = icon
        self.valueColor = valueColor
    }
    
    var body: some View {
        HStack {
            if let icon = icon {
                Image(systemName: icon)
                    .foregroundColor(.secondary)
                    .frame(width: 20)
            }
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .foregroundColor(valueColor)
                .fontWeight(.medium)
        }
        .font(AppFonts.body())
    }
}
