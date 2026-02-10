//
//  HapticManager.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/10.
//

import UIKit

class HapticManager {
    static let shared = HapticManager()
    
    private init() {}
    
    // MARK: - Notification Feedback (Success, Warning, Error)
    func notification(type: UINotificationFeedbackGenerator.FeedbackType) {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(type)
    }
    
    func success() { notification(type: .success) }
    func warning() { notification(type: .warning) }
    func error() { notification(type: .error) }
    
    // MARK: - Impact Feedback (Physical Collisions)
    func impact(style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }
    
    func heavy() { impact(style: .heavy) }     // "Thud" - Stamp press
    func medium() { impact(style: .medium) }   // "Click" - Standard button
    func light() { impact(style: .light) }     // "Tick" - Switch toggle
    func rigid() { impact(style: .rigid) }     // "Clack" - Hard surface
    func soft() { impact(style: .soft) }       // "Bump" - Soft surface
    
    // MARK: - Selection Feedback (Scroll Wheels, Pickers)
    func selection() {
        let generator = UISelectionFeedbackGenerator()
        generator.prepare()
        generator.selectionChanged()
    }
    
    // MARK: - Custom "Texture" Effect
    // Simulates a rough surface texture when dragging
    func texture(intensity: Float = 0.5) {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred(intensity: CGFloat(intensity))
    }
}
