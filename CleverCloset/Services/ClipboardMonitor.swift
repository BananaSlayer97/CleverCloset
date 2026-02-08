//
//  ClipboardMonitor.swift
//  CleverCloset
//
//  Created by CleverCloset on 2026/2/8.
//

import SwiftUI
import Combine
import AppKit

class ClipboardMonitor: ObservableObject {
    static let shared = ClipboardMonitor()
    
    @Published var detectedImage: NSImage?
    @Published var showImportPrompt = false
    
    private var lastChangeCount: Int
    
    private init() {
        self.lastChangeCount = NSPasteboard.general.changeCount
    }
    
    /// 当 App 变为活跃状态时调用
    func checkClipboard() {
        let currentCount = NSPasteboard.general.changeCount
        
        // 只有当剪贴板内容发生变化时才检查
        guard currentCount != lastChangeCount else { return }
        lastChangeCount = currentCount
        
        // 检查是否有图片
        if NSPasteboard.general.canReadItem(withDataConformingToTypes: NSImage.imageTypes) {
            if let image = NSImage(pasteboard: NSPasteboard.general) {
                print("📋 [Clipboard] 检测到新图片")
                self.detectedImage = image
                self.showImportPrompt = true
            }
        }
    }
    
    /// 忽略当前检测到的图片
    func ignoreCurrent() {
        detectedImage = nil
        showImportPrompt = false
    }
    
    /// 导入当前图片到批量处理队列
    func importCurrent() {
        guard let image = detectedImage else { return }
        
        // 保存临时文件以便 BatchAddingService 读取 (BatchService 目前设计为接受 URL)
        // 或者扩展 BatchService 接受 NSImage
        // 这里为了简单，扩展 BatchService 接受 NSImage 会更直接，但 BatchItem 是基于 URL 初始化的吗？
        // 让我们看看 BatchAddingService 的实现。
        // BatchImportItem(originalImage: image) -> 它是直接持有 NSImage 的。
        // 所以我们可以在 BatchAddingService 加一个 addImage(NSImage) 方法。
        
        BatchAddingService.shared.addImage(image)
        
        // 清理状态
        detectedImage = nil
        showImportPrompt = false
    }
}
