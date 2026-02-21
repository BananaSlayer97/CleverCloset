//
//  MotionManager.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/10.
//

import Foundation
#if !os(macOS)
import CoreMotion
#endif
import SwiftUI
import Combine

/// 管理设备运动数据，用于视差效果
class MotionManager: ObservableObject {
    static let shared = MotionManager()
    
    #if !os(macOS)
    private let motionManager = CMMotionManager()
    #endif
    
    // 发布 Pitch (X轴倾斜) 和 Roll (Y轴倾斜)
    // 范围通常在 -1.0 到 1.0 之间
    @Published var pitch: Double = 0.0
    @Published var roll: Double = 0.0
    
    private init() {
        startUpdates()
    }
    
    func startUpdates() {
        #if os(macOS)
        print("⚠️ MotionManager: Device motion not available on macOS")
        return
        #else
        // 检查设备是否支持
        guard motionManager.isDeviceMotionAvailable else {
            print("⚠️ MotionManager: Device motion not available (Simulator)")
            return
        }
        
        // 设置更新频率 (60Hz)
        motionManager.deviceMotionUpdateInterval = 1.0 / 60.0
        
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, error in
            guard let self = self, let motion = motion else { return }
            
            // 使用 attitute 的 roll 和 pitch
            // 为了平滑效果，可以直接使用，或者添加简单的低通滤波
            withAnimation(.interactiveSpring(response: 0.2, dampingFraction: 0.8)) {
                self.roll = motion.attitude.roll
                self.pitch = motion.attitude.pitch
            }
        }
        #endif
    }
    
    func stopUpdates() {
        #if !os(macOS)
        motionManager.stopDeviceMotionUpdates()
        #endif
    }
    
    deinit {
        stopUpdates()
    }
}
