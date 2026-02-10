//
//  ExportService.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif
import UniformTypeIdentifiers

class ExportService {
    static let shared = ExportService()
    
    private init() {}
    
    /// 将视图导出为高清 PNG 并跳转保存
    @MainActor
    func exportToPNG<V: View>(view: V, fileName: String) {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3.0 // 高清导出
        
        #if os(macOS)
        if let image = renderer.nsImage {
            saveImage(image, fileName: fileName)
        }
        #else
        if let image = renderer.uiImage {
            showShareSheet(with: [image])
        }
        #endif
    }
    
    #if os(iOS)
    private func showShareSheet(with items: [Any]) {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootViewController = windowScene.windows.first?.rootViewController else {
            return
        }
        
        let activityVC = UIActivityViewController(activityItems: items, applicationActivities: nil)
        
        // iPad Popover 适配
        if let popover = activityVC.popoverPresentationController {
            popover.sourceView = rootViewController.view
            popover.sourceRect = CGRect(x: rootViewController.view.bounds.midX, y: rootViewController.view.bounds.midY, width: 0, height: 0)
            popover.permittedArrowDirections = []
        }
        
        rootViewController.present(activityVC, animated: true)
    }
    #endif
    
    /// 保存图片到用户选择的位置
    #if os(macOS)
    private func saveImage(_ image: NSImage, fileName: String) {
        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [.png]
        savePanel.canCreateDirectories = true
        savePanel.isExtensionHidden = false
        savePanel.title = "导出风格护照"
        savePanel.message = "选择保存位置"
        savePanel.nameFieldStringValue = fileName
        
        savePanel.begin { response in
            if response == .OK, let url = savePanel.url {
                if let tiffData = image.tiffRepresentation,
                   let bitmapImage = NSBitmapImageRep(data: tiffData),
                   let pngData = bitmapImage.representation(using: .png, properties: [:]) {
                    do {
                        try pngData.write(to: url)
                        ThemeManager.shared.showToast("导出成功！", type: .success)
                    } catch {
                        ThemeManager.shared.showToast("保存失败: \(error.localizedDescription)", type: .error)
                    }
                }
            }
        }
    }
    #endif
    
    /// 导出衣橱详细 PDF 报表 (示例结构)
    @MainActor
    func exportToPDF<V: View>(view: V, fileName: String) {
        // PDF 导出逻辑相对复杂，通常涉及 PDFKit
        // 这里提供一个基于 ImageRenderer 的快速 PDF 实现
        let renderer = ImageRenderer(content: view)
        
        #if os(macOS)
        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [.pdf]
        savePanel.nameFieldStringValue = fileName
        
        savePanel.begin { response in
            if response == .OK, let url = savePanel.url {
                renderer.render { size, context in
                    var mediaBox = CGRect(origin: .zero, size: size)
                    guard let pdfContext = CGContext(url as CFURL, mediaBox: &mediaBox, nil) else { return }
                    
                    pdfContext.beginPDFPage(nil)
                    context(pdfContext)
                    pdfContext.endPDFPage()
                    pdfContext.closePDF()
                    
                    ThemeManager.shared.showToast("PDF 报表已生成", type: .success)
                }
            }
        }
        #else
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        
        renderer.render { size, context in
            var mediaBox = CGRect(origin: .zero, size: size)
            guard let consumer = CGDataConsumer(url: url as CFURL),
                  let pdfContext = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else { return }
            
            pdfContext.beginPDFPage(nil)
            context(pdfContext)
            pdfContext.endPDFPage()
            pdfContext.closePDF()
            
            DispatchQueue.main.async {
                self.showShareSheet(with: [url])
            }
        }
        #endif
    }
}
