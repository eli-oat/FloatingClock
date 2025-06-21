//
//  FloatingClockApp.swift
//  FloatingClock
//
//  Created by Eli Mellen on 6/20/25.
//

import SwiftUI
import IOKit.ps

@main
struct FloatingClockApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var clockViewModel = ClockViewModel()
    @State private var showingSettings = false
    
    var body: some Scene {
        // Main clock window - this is the primary window that keeps the app alive
        WindowGroup("Clock") {
            ContentView(clockViewModel: clockViewModel, showingSettings: $showingSettings)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultSize(width: 300, height: 150)
        
        // Settings window - this is a secondary window that can be closed without quitting the app
        WindowGroup("Settings", id: "settings") {
            SettingsView(clockViewModel: clockViewModel)
        }
        .windowStyle(.titleBar)
        .windowResizability(.contentSize)
        .defaultSize(width: 350, height: 400)
        .defaultPosition(.topTrailing)
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    private var powerSourceNotification: NSObjectProtocol?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide dock icon
        NSApp.setActivationPolicy(.accessory)
        
        // Set up window properties
        if let window = NSApp.windows.first {
            window.isMovableByWindowBackground = true
            window.level = .floating
            window.collectionBehavior = [.canJoinAllSpaces, .stationary]
            
            // Enable transparency
            window.isOpaque = false
            window.backgroundColor = NSColor.clear
            window.hasShadow = false // Optional: remove shadow for cleaner transparent look
        }
        
        // Monitor power source changes for optimization
        setupPowerManagement()
    }
    
    private func setupPowerManagement() {
        // Listen for power source changes
        powerSourceNotification = NotificationCenter.default.addObserver(
            forName: NSNotification.Name.NSProcessInfoPowerStateDidChange,
            object: nil,
            queue: .main
        ) { _ in
            self.handlePowerStateChange()
        }
    }
    
    private func handlePowerStateChange() {
        let processInfo = ProcessInfo.processInfo
        let isLowPowerMode = processInfo.isLowPowerModeEnabled
        
        // Adjust app behavior based on power state
        if isLowPowerMode {
            // Reduce update frequency in low power mode
            NotificationCenter.default.post(name: NSNotification.Name("LowPowerModeEnabled"), object: nil)
        } else {
            // Normal operation
            NotificationCenter.default.post(name: NSNotification.Name("LowPowerModeDisabled"), object: nil)
        }
    }
    
    deinit {
        if let notification = powerSourceNotification {
            NotificationCenter.default.removeObserver(notification)
        }
    }
}
