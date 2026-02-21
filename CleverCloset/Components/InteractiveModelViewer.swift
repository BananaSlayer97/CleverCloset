//
//  InteractiveModelViewer.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/10.
//

import SwiftUI
import SceneKit
import QuickLook

struct InteractiveModelViewer: View {
    let modelURL: URL
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            // 使用 SceneKit 显示 .usdz
            SceneViewContainer(url: modelURL)
                .edgesIgnoringSafeArea(.all)
            
            // 关闭按钮
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .padding(10)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
            }
            .padding()
        }
    }
}

// MARK: - SceneKit Container

#if os(iOS)
struct SceneViewContainer: UIViewRepresentable {
    let url: URL
    
    func makeUIView(context: Context) -> SCNView {
        let scnView = SCNView()
        scnView.backgroundColor = .black
        scnView.autoenablesDefaultLighting = true
        scnView.allowsCameraControl = true // 允许用户旋转/缩放
        
        do {
            let scene = try SCNScene(url: url, options: nil)
            scnView.scene = scene
        } catch {
            print("❌ Failed to load scene: \(error)")
        }
        
        return scnView
    }
    
    func updateUIView(_ uiView: SCNView, context: Context) {}
}
#endif

#if os(macOS)
struct SceneViewContainer: NSViewRepresentable {
    let url: URL
    
    func makeNSView(context: Context) -> SCNView {
        let scnView = SCNView()
        scnView.backgroundColor = .black
        scnView.autoenablesDefaultLighting = true
        scnView.allowsCameraControl = true
        
        do {
            let scene = try SCNScene(url: url, options: nil)
            scnView.scene = scene
        } catch {
            print("❌ Failed to load scene: \(error)")
        }
        
        return scnView
    }
    
    func updateNSView(_ nsView: SCNView, context: Context) {}
}
#endif
