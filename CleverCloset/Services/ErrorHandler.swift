//
//  ErrorHandler.swift
//  CleverCloset
//
//  Created by CleverCloset on 2026/2/8.
//

import SwiftUI

// MARK: - 应用错误类型

enum AppError: LocalizedError {
    case coreDataSaveFailed(Error)
    case coreDataFetchFailed(Error)
    case imageLoadFailed(String)
    case imageSaveFailed(Error)
    case imageDeleteFailed(Error)
    case networkUnavailable
    case aiServiceFailed(String)
    case invalidInput(String)
    case unknown(Error)
    
    var errorDescription: String? {
        switch self {
        case .coreDataSaveFailed(let error):
            return "数据保存失败: \(error.localizedDescription)"
        case .coreDataFetchFailed(let error):
            return "数据读取失败: \(error.localizedDescription)"
        case .imageLoadFailed(let path):
            return "图片加载失败: \(path)"
        case .imageSaveFailed(let error):
            return "图片保存失败: \(error.localizedDescription)"
        case .imageDeleteFailed(let error):
            return "图片删除失败: \(error.localizedDescription)"
        case .networkUnavailable:
            return "网络连接不可用"
        case .aiServiceFailed(let message):
            return "AI 服务错误: \(message)"
        case .invalidInput(let message):
            return "输入无效: \(message)"
        case .unknown(let error):
            return "未知错误: \(error.localizedDescription)"
        }
    }
    
    var recoverySuggestion: String? {
        switch self {
        case .coreDataSaveFailed, .coreDataFetchFailed:
            return "请尝试重新操作，如问题持续请重启应用"
        case .imageLoadFailed:
            return "图片文件可能已损坏或被移动"
        case .imageSaveFailed, .imageDeleteFailed:
            return "请检查磁盘空间是否充足"
        case .networkUnavailable:
            return "请检查网络连接后重试"
        case .aiServiceFailed:
            return "请稍后重试或检查 AI 服务配置"
        case .invalidInput:
            return "请检查输入内容后重试"
        case .unknown:
            return "请尝试重新操作"
        }
    }
    
    /// 错误严重程度
    var severity: ErrorSeverity {
        switch self {
        case .coreDataSaveFailed, .coreDataFetchFailed:
            return .critical
        case .aiServiceFailed, .networkUnavailable:
            return .warning
        case .imageLoadFailed, .imageSaveFailed, .imageDeleteFailed:
            return .moderate
        case .invalidInput, .unknown:
            return .info
        }
    }
}

enum ErrorSeverity {
    case info       // 仅记录日志
    case moderate   // 显示 Toast
    case warning    // 显示警告 Toast
    case critical   // 显示 Alert
}

// MARK: - 错误处理器

@Observable
class ErrorHandler {
    static let shared = ErrorHandler()
    
    /// 最近的错误（用于 Alert 绑定）
    var currentError: AppError?
    var showErrorAlert: Bool = false
    
    private init() {}
    
    /// 统一处理错误
    /// - Parameters:
    ///   - error: 原始错误
    ///   - context: 错误发生的上下文描述
    ///   - showToast: 是否显示 Toast（默认根据严重程度自动判断）
    func handle(_ error: Error, context: String, showToast: Bool? = nil) {
        let appError = wrap(error)
        
        // 1. 日志记录
        logError(appError, context: context)
        
        // 2. 根据严重程度决定用户反馈
        let shouldShowToast = showToast ?? (appError.severity != .info)
        
        if shouldShowToast {
            switch appError.severity {
            case .critical:
                // 严重错误：显示 Alert
                currentError = appError
                showErrorAlert = true
            case .warning:
                // 警告：显示橙色 Toast
                ThemeManager.shared.showToast(
                    appError.errorDescription ?? "操作失败",
                    type: .warning
                )
            case .moderate, .info:
                // 一般错误：显示红色 Toast
                ThemeManager.shared.showToast(
                    appError.errorDescription ?? "操作失败",
                    type: .error
                )
            }
        }
    }
    
    /// 处理 Core Data 保存错误
    func handleSaveError(_ error: Error, context: String = "保存数据") {
        handle(AppError.coreDataSaveFailed(error), context: context)
    }
    
    /// 处理图片相关错误
    func handleImageError(_ error: Error, context: String = "图片操作") {
        if let appError = error as? AppError {
            handle(appError, context: context)
        } else {
            handle(AppError.imageSaveFailed(error), context: context)
        }
    }
    
    /// 将普通错误包装为 AppError
    private func wrap(_ error: Error) -> AppError {
        if let appError = error as? AppError {
            return appError
        }
        return .unknown(error)
    }
    
    /// 记录错误日志
    private func logError(_ error: AppError, context: String) {
        #if DEBUG
        print("❌ [\(context)] \(error.errorDescription ?? "Unknown error")")
        if let suggestion = error.recoverySuggestion {
            print("   💡 建议: \(suggestion)")
        }
        #endif
        
        // TODO: 在生产环境中，可以在这里集成 Crashlytics 或其他日志服务
    }
}

// MARK: - View 扩展

extension View {
    /// 添加全局错误 Alert
    func errorAlert() -> some View {
        let handler = ErrorHandler.shared
        return self.alert(
            "发生错误",
            isPresented: Bindable(handler).showErrorAlert,
            presenting: handler.currentError
        ) { _ in
            Button("确定", role: .cancel) {
                handler.currentError = nil
            }
        } message: { error in
            VStack {
                Text(error.errorDescription ?? "未知错误")
                if let suggestion = error.recoverySuggestion {
                    Text(suggestion)
                        .font(AppFonts.caption())
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

// MARK: - Result 扩展

extension Result {
    /// 处理 Result 失败情况
    func handleFailure(context: String) {
        if case .failure(let error) = self {
            ErrorHandler.shared.handle(error, context: context)
        }
    }
}
