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
    @Environment(\.openWindow) private var openWindow
    
    var body: some Scene {
        // Main clock window - this is the primary window that keeps the app alive
        WindowGroup("Clock") {
            ContentView(clockViewModel: clockViewModel)
                .onAppear {
                    appDelegate.clockViewModel = clockViewModel
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultSize(width: 300, height: 150)
        .commands {
            // Remove default "New Window" command to prevent duplicate clock windows
            CommandGroup(replacing: .newItem) { }
        }
        
        // Settings window - single instance only
        Window("Settings", id: "settings") {
            SettingsView(clockViewModel: clockViewModel)
                .onAppear {
                    DispatchQueue.main.async {
                        appDelegate.positionSettingsWindow()
                    }
                }
                .onDisappear {
                    appDelegate.saveSettingsWindowPosition()
                }
        }
        .windowStyle(.titleBar)
        .windowResizability(.contentSize)
        .defaultSize(width: 350, height: 450)
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    private var powerSourceRunLoopSource: CFRunLoopSource?
    weak var clockViewModel: ClockViewModel?
    private var hasPositionedSettingsWindow = false
    
    // Keys for UserDefaults
    private enum SettingsWindowKeys {
        static let x = "settingsWindowX"
        static let y = "settingsWindowY"
        static let hasCustomPosition = "settingsWindowHasCustomPosition"
    }
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide dock icon
        NSApp.setActivationPolicy(.accessory)
        
        // Set up window properties after a brief delay to ensure windows are created
        DispatchQueue.main.async {
            self.configureMainWindow()
        }
        
        // Monitor power source changes for optimization
        setupPowerManagement()
    }
    
    private func configureMainWindow() {
        // Find the clock window (not settings window)
        if let window = NSApp.windows.first(where: { $0.title == "Clock" || $0.title.isEmpty }) {
            window.isMovableByWindowBackground = true
            window.level = .floating
            window.collectionBehavior = [.canJoinAllSpaces, .stationary]
            
            // Enable transparency
            window.isOpaque = false
            window.backgroundColor = NSColor.clear
            window.hasShadow = false
        }
    }
    
    func positionSettingsWindow() {
        guard !hasPositionedSettingsWindow else { return }
        
        guard let settingsWindow = NSApp.windows.first(where: { $0.title == "Settings" }) else {
            return
        }
        
        let defaults = UserDefaults.standard
        
        // Check if user has previously positioned the window
        if defaults.bool(forKey: SettingsWindowKeys.hasCustomPosition) {
            let savedX = defaults.double(forKey: SettingsWindowKeys.x)
            let savedY = defaults.double(forKey: SettingsWindowKeys.y)
            let savedOrigin = NSPoint(x: savedX, y: savedY)
            
            // Verify the saved position is still on screen
            if let screen = NSScreen.screens.first(where: { $0.frame.contains(savedOrigin) }) {
                settingsWindow.setFrameOrigin(savedOrigin)
                hasPositionedSettingsWindow = true
                return
            }
        }
        
        // No saved position or saved position is off-screen, use smart positioning
        guard let clockWindow = NSApp.windows.first(where: { $0.title == "Clock" || $0.title.isEmpty }) else {
            hasPositionedSettingsWindow = true
            return
        }
        
        let clockFrame = clockWindow.frame
        let settingsFrame = settingsWindow.frame
        
        // Calculate position to the right of the clock with some spacing
        let spacing: CGFloat = 20
        var newOrigin = NSPoint(
            x: clockFrame.maxX + spacing,
            y: clockFrame.midY - (settingsFrame.height / 2)
        )
        
        // Get the screen containing the clock window
        guard let screen = clockWindow.screen ?? NSScreen.main else {
            hasPositionedSettingsWindow = true
            return
        }
        
        let screenFrame = screen.visibleFrame
        
        // Check if settings window would go off-screen to the right
        if newOrigin.x + settingsFrame.width > screenFrame.maxX {
            // Position to the left of the clock instead
            newOrigin.x = clockFrame.minX - settingsFrame.width - spacing
        }
        
        // Check if settings window would go off-screen at the left
        if newOrigin.x < screenFrame.minX {
            // Position below the clock
            newOrigin.x = clockFrame.midX - (settingsFrame.width / 2)
            newOrigin.y = clockFrame.minY - settingsFrame.height - spacing
        }
        
        // Ensure vertical position is within screen bounds
        if newOrigin.y + settingsFrame.height > screenFrame.maxY {
            newOrigin.y = screenFrame.maxY - settingsFrame.height
        }
        if newOrigin.y < screenFrame.minY {
            newOrigin.y = screenFrame.minY
        }
        
        // Ensure horizontal position is within screen bounds
        if newOrigin.x + settingsFrame.width > screenFrame.maxX {
            newOrigin.x = screenFrame.maxX - settingsFrame.width
        }
        if newOrigin.x < screenFrame.minX {
            newOrigin.x = screenFrame.minX
        }
        
        settingsWindow.setFrameOrigin(newOrigin)
        hasPositionedSettingsWindow = true
    }
    
    func saveSettingsWindowPosition() {
        guard let settingsWindow = NSApp.windows.first(where: { $0.title == "Settings" }) else {
            return
        }
        
        let origin = settingsWindow.frame.origin
        let defaults = UserDefaults.standard
        
        defaults.set(origin.x, forKey: SettingsWindowKeys.x)
        defaults.set(origin.y, forKey: SettingsWindowKeys.y)
        defaults.set(true, forKey: SettingsWindowKeys.hasCustomPosition)
        
        // Reset flag so next time window opens it uses saved position
        hasPositionedSettingsWindow = false
    }
    
    private func setupPowerManagement() {
        // macOS-specific power monitoring using IOKit
        let context = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())
        
        powerSourceRunLoopSource = IOPSNotificationCreateRunLoopSource({ context in
            guard let context = context else { return }
            let appDelegate = Unmanaged<AppDelegate>.fromOpaque(context).takeUnretainedValue()
            appDelegate.handlePowerStateChange()
        }, context).takeRetainedValue()
        
        if let runLoopSource = powerSourceRunLoopSource {
            CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .defaultMode)
        }
        
        // Initial check
        handlePowerStateChange()
    }
    
    private func handlePowerStateChange() {
        // Check battery status on macOS
        let snapshot = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        let sources = IOPSCopyPowerSourcesList(snapshot).takeRetainedValue() as? [CFTypeRef] ?? []
        
        var isOnBattery = false
        var batteryLevel: Int = 100
        
        for source in sources {
            if let description = IOPSGetPowerSourceDescription(snapshot, source).takeUnretainedValue() as? [String: Any] {
                if let powerSourceState = description[kIOPSPowerSourceStateKey] as? String,
                   powerSourceState == kIOPSBatteryPowerValue {
                    isOnBattery = true
                }
                
                if let currentCapacity = description[kIOPSCurrentCapacityKey] as? Int {
                    batteryLevel = currentCapacity
                }
            }
        }
        
        // Consider low power mode when on battery and below 20%
        let isLowPowerMode = isOnBattery && batteryLevel < 20
        
        if isLowPowerMode {
            NotificationCenter.default.post(name: NSNotification.Name("LowPowerModeEnabled"), object: nil)
        } else {
            NotificationCenter.default.post(name: NSNotification.Name("LowPowerModeDisabled"), object: nil)
        }
    }
    
    deinit {
        if let runLoopSource = powerSourceRunLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), runLoopSource, .defaultMode)
        }
    }
}
