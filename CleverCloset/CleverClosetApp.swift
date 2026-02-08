//
//  CleverClosetApp.swift
//  CleverCloset
//
//  Created by ya liu on 2026/2/8.
//

import SwiftUI
import CoreData

@main
struct CleverClosetApp: App {
    let persistenceController = PersistenceController.shared
    @State private var isShowingLaunch = true

    var body: some Scene {
        WindowGroup {
            if isShowingLaunch {
                LaunchView()
                    .frame(minWidth: 1000, minHeight: 700)
                    .transition(.opacity)
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                            withAnimation(.easeInOut(duration: 0.5)) {
                                isShowingLaunch = false
                            }
                        }
                    }
            } else {
                ContentView()
                    .environment(\.managedObjectContext, persistenceController.container.viewContext)
                    .frame(minWidth: 1000, minHeight: 700)
                    .transition(.asymmetric(insertion: .opacity, removal: .identity))
            }
        }
    }
}
