//
//  ToastView.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI

/// Toast 通知类型
enum ToastType {
    case info, success, warning, error
    
    var color: Color {
        switch self {
        case .info: return AppColors.info
        case .success: return AppColors.success
        case .warning: return AppColors.warning
        case .error: return AppColors.danger
        }
    }
    
    var icon: String {
        switch self {
        case .info: return "info.circle.fill"
        case .success: return "checkmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .error: return "xmark.circle.fill"
        }
    }
}

/// 优雅的 Toast 提示组件
struct ToastView: View {
    let message: String
    let type: ToastType
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: type.icon)
                .foregroundColor(type.color)
                .font(.title3)
            
            Text(message)
                .font(AppFonts.body(14))
                .foregroundColor(.primary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        .background(type.color.opacity(0.05))
        .cornerRadius(30)
        .overlay(
            Capsule()
                .stroke(type.color.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}
