//
//  ImageViewer.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/9.
//

import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// 全屏图片查看器
struct ImageViewer: View {
    let image: PlatformImage
    @Binding var isPresented: Bool
    
    @State private var scale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.9)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(AppAnimations.smooth) {
                        isPresented = false
                    }
                }
            
            Image(platformImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .scaleEffect(scale)
                .offset(offset)
                .gesture(
                    MagnificationGesture()
                        .onChanged { value in
                            scale = max(1.0, min(5.0, value))
                        }
                )
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            offset = value.translation
                        }
                        .onEnded { _ in
                            withAnimation(AppAnimations.spring) {
                                offset = .zero
                            }
                        }
                )
            
            VStack {
                HStack {
                    Spacer()
                    Button(action: { isPresented = false }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title)
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .buttonStyle(.plain)
                    .padding()
                }
                Spacer()
            }
        }
    }
}
