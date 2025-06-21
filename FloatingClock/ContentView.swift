//
//  ContentView.swift
//  FloatingClock
//
//  Created by Eli Mellen on 6/20/25.
//

import SwiftUI
import AppKit

// Extension to extract color components for UserDefaults storage
extension Color {
    var components: (red: Double, green: Double, blue: Double, alpha: Double)? {
        let nsColor = NSColor(self)
        guard let rgbColor = nsColor.usingColorSpace(.sRGB) else {
            return nil
        }
        
        return (
            Double(rgbColor.redComponent),
            Double(rgbColor.greenComponent),
            Double(rgbColor.blueComponent),
            Double(rgbColor.alphaComponent)
        )
    }
}

struct ContentView: View {
    @ObservedObject var clockViewModel: ClockViewModel
    @Binding var showingSettings: Bool
    
    var body: some View {
        ZStack {
            // Background - only show if not transparent
            if clockViewModel.backgroundColor != Color.clear {
                Rectangle()
                    .fill(clockViewModel.backgroundColor)
                    .ignoresSafeArea()
            }
            
            VStack {
                // Clock display - optimize text rendering
                Text(clockViewModel.timeString)
                    .font(clockViewModel.font)
                    .foregroundColor(clockViewModel.textColor)
                    .fixedSize() // Prevent layout recalculations
                    .onTapGesture(count: 2) {
                        openSettingsWindow()
                    }
            }
        }
        .frame(minWidth: 200, minHeight: 100)
        .background(Color.clear) // Always use clear background for transparency
    }
    
    private func openSettingsWindow() {
        // Find existing settings window or create new one
        if let settingsWindow = NSApp.windows.first(where: { $0.title == "Settings" }) {
            settingsWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        } else {
            // Create new settings window using SwiftUI
            let settingsWindow = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 350, height: 400),
                styleMask: [.titled, .closable, .miniaturizable],
                backing: .buffered,
                defer: false
            )
            settingsWindow.title = "Settings"
            settingsWindow.contentView = NSHostingView(rootView: SettingsView(clockViewModel: clockViewModel))
            settingsWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            
            // Set the window to not quit the app when closed
            settingsWindow.isReleasedWhenClosed = false
        }
    }
}

class ClockViewModel: ObservableObject {
    @Published var timeString = ""
    @Published var fontSize: CGFloat = 48 {
        didSet { 
            if !isLoadingSettings {
                saveSettings() 
            }
        }
    }
    @Published var textColor = Color.white {
        didSet { 
            if !isLoadingSettings {
                saveSettings() 
            }
        }
    }
    @Published var backgroundColor = Color.black {
        didSet { 
            if !isLoadingSettings {
                saveSettings() 
            }
        }
    }
    @Published var showSeconds = true {
        didSet { 
            if !isLoadingSettings {
                saveSettings()
                adjustTimerForPowerMode() // Restart timer with new interval
            }
        }
    }
    @Published var use24HourFormat = false {
        didSet { 
            if !isLoadingSettings {
                saveSettings() 
            }
        }
    }
    @Published var showAMPM = true {
        didSet { 
            if !isLoadingSettings {
                saveSettings() 
            }
        }
    }
    @Published var fontName = "system" {
        didSet { 
            if !isLoadingSettings {
                saveSettings() 
            }
        }
    }
    
    // Computed property to get the font based on selection
    var font: Font {
        switch fontName {
        case "monospaced":
            return .system(size: fontSize, weight: .light, design: .monospaced)
        case "rounded":
            return .system(size: fontSize, weight: .light, design: .rounded)
        case "serif":
            return .system(size: fontSize, weight: .light, design: .serif)
        default:
            return .system(size: fontSize, weight: .light, design: .default)
        }
    }
    
    private var timer: Timer?
    private var lastUpdateTime = Date()
    private var isLowPowerMode = false
    private var powerNotifications: [NSObjectProtocol] = []
    private let formatter = DateFormatter()
    private var isLoadingSettings = false
    
    // UserDefaults keys
    private enum UserDefaultsKeys {
        static let fontSize = "fontSize"
        static let textColorRed = "textColorRed"
        static let textColorGreen = "textColorGreen"
        static let textColorBlue = "textColorBlue"
        static let textColorOpacity = "textColorOpacity"
        static let backgroundColorRed = "backgroundColorRed"
        static let backgroundColorGreen = "backgroundColorGreen"
        static let backgroundColorBlue = "backgroundColorBlue"
        static let backgroundColorOpacity = "backgroundColorOpacity"
        static let showSeconds = "showSeconds"
        static let use24HourFormat = "use24HourFormat"
        static let showAMPM = "showAMPM"
        static let fontName = "fontName"
    }
    
    init() {
        formatter.locale = Locale.current
        loadSettings()
        setupPowerNotifications()
        startTimer()
    }
    
    private func loadSettings() {
        isLoadingSettings = true
        let defaults = UserDefaults.standard
        
        // Load font size with better fallback
        let savedFontSize = defaults.double(forKey: UserDefaultsKeys.fontSize)
        fontSize = savedFontSize > 0 ? CGFloat(savedFontSize) : 48
        
        // Load text color with better validation
        let textRed = defaults.double(forKey: UserDefaultsKeys.textColorRed)
        let textGreen = defaults.double(forKey: UserDefaultsKeys.textColorGreen)
        let textBlue = defaults.double(forKey: UserDefaultsKeys.textColorBlue)
        let textOpacity = defaults.double(forKey: UserDefaultsKeys.textColorOpacity)
        
        if textRed >= 0 && textGreen >= 0 && textBlue >= 0 && textOpacity >= 0 {
            textColor = Color(red: textRed, green: textGreen, blue: textBlue, opacity: textOpacity)
        } else {
            textColor = Color.white // Default fallback
        }
        
        // Load background color with better validation
        let bgRed = defaults.double(forKey: UserDefaultsKeys.backgroundColorRed)
        let bgGreen = defaults.double(forKey: UserDefaultsKeys.backgroundColorGreen)
        let bgBlue = defaults.double(forKey: UserDefaultsKeys.backgroundColorBlue)
        let bgOpacity = defaults.double(forKey: UserDefaultsKeys.backgroundColorOpacity)
        
        if bgRed >= 0 && bgGreen >= 0 && bgBlue >= 0 && bgOpacity >= 0 {
            backgroundColor = Color(red: bgRed, green: bgGreen, blue: bgBlue, opacity: bgOpacity)
        } else {
            backgroundColor = Color.clear // Default to transparent
        }
        
        // Load boolean settings with explicit defaults
        let savedShowSeconds = defaults.object(forKey: UserDefaultsKeys.showSeconds)
        showSeconds = savedShowSeconds != nil ? defaults.bool(forKey: UserDefaultsKeys.showSeconds) : true
        
        let savedUse24Hour = defaults.object(forKey: UserDefaultsKeys.use24HourFormat)
        use24HourFormat = savedUse24Hour != nil ? defaults.bool(forKey: UserDefaultsKeys.use24HourFormat) : false
        
        let savedShowAMPM = defaults.object(forKey: UserDefaultsKeys.showAMPM)
        showAMPM = savedShowAMPM != nil ? defaults.bool(forKey: UserDefaultsKeys.showAMPM) : true
        
        let savedFontName = defaults.string(forKey: UserDefaultsKeys.fontName)
        fontName = savedFontName ?? "system"
        
        isLoadingSettings = false
    }
    
    func saveSettings() {
        let defaults = UserDefaults.standard
        
        // Save font size
        let fontSizeToSave = Double(fontSize)
        defaults.set(fontSizeToSave, forKey: UserDefaultsKeys.fontSize)
        
        // Save text color components
        if let textComponents = textColor.components {
            defaults.set(textComponents.red, forKey: UserDefaultsKeys.textColorRed)
            defaults.set(textComponents.green, forKey: UserDefaultsKeys.textColorGreen)
            defaults.set(textComponents.blue, forKey: UserDefaultsKeys.textColorBlue)
            defaults.set(textComponents.alpha, forKey: UserDefaultsKeys.textColorOpacity)
        } else {
            // Fallback for clear colors
            defaults.set(1.0, forKey: UserDefaultsKeys.textColorRed)
            defaults.set(1.0, forKey: UserDefaultsKeys.textColorGreen)
            defaults.set(1.0, forKey: UserDefaultsKeys.textColorBlue)
            defaults.set(1.0, forKey: UserDefaultsKeys.textColorOpacity)
        }
        
        // Save background color components
        if let bgComponents = backgroundColor.components {
            defaults.set(bgComponents.red, forKey: UserDefaultsKeys.backgroundColorRed)
            defaults.set(bgComponents.green, forKey: UserDefaultsKeys.backgroundColorGreen)
            defaults.set(bgComponents.blue, forKey: UserDefaultsKeys.backgroundColorBlue)
            defaults.set(bgComponents.alpha, forKey: UserDefaultsKeys.backgroundColorOpacity)
        } else {
            // Fallback for clear colors
            defaults.set(0.0, forKey: UserDefaultsKeys.backgroundColorRed)
            defaults.set(0.0, forKey: UserDefaultsKeys.backgroundColorGreen)
            defaults.set(0.0, forKey: UserDefaultsKeys.backgroundColorBlue)
            defaults.set(0.0, forKey: UserDefaultsKeys.backgroundColorOpacity)
        }
        
        // Save boolean settings
        defaults.set(showSeconds, forKey: UserDefaultsKeys.showSeconds)
        defaults.set(use24HourFormat, forKey: UserDefaultsKeys.use24HourFormat)
        defaults.set(showAMPM, forKey: UserDefaultsKeys.showAMPM)
        defaults.set(fontName, forKey: UserDefaultsKeys.fontName)
        
        // Force UserDefaults to save immediately
        defaults.synchronize()
    }
    
    private func setupPowerNotifications() {
        // Listen for power state changes
        let lowPowerNotification = NotificationCenter.default.addObserver(
            forName: NSNotification.Name("LowPowerModeEnabled"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.isLowPowerMode = true
            self?.adjustTimerForPowerMode()
        }
        
        let normalPowerNotification = NotificationCenter.default.addObserver(
            forName: NSNotification.Name("LowPowerModeDisabled"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.isLowPowerMode = false
            self?.adjustTimerForPowerMode()
        }
        
        powerNotifications = [lowPowerNotification, normalPowerNotification]
    }
    
    private func adjustTimerForPowerMode() {
        timer?.invalidate()
        startTimer()
    }
    
    func startTimer() {
        updateTime()
        
        // Adjust timer interval based on power mode and seconds display
        let interval: TimeInterval
        if isLowPowerMode {
            // In low power mode, update less frequently
            interval = showSeconds ? 2.0 : 5.0
        } else {
            interval = showSeconds ? 1.0 : 1.0
        }
        
        // Use more efficient timer with tolerance
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.updateTime()
        }
        
        // Allow system to batch timer events for better power efficiency
        timer?.tolerance = interval * 0.1
    }
    
    private func updateTime() {
        let now = Date()
        
        // Only update if time has actually changed
        let calendar = Calendar.current
        let currentMinute = calendar.component(.minute, from: now)
        let currentSecond = calendar.component(.second, from: now)
        let lastMinute = calendar.component(.minute, from: lastUpdateTime)
        let lastSecond = calendar.component(.second, from: lastUpdateTime)
        
        // Skip update if time hasn't changed (prevents unnecessary UI updates)
        if currentMinute == lastMinute && currentSecond == lastSecond {
            return
        }
        
        lastUpdateTime = now
        
        // Update format based on settings
        let format = use24HourFormat ? "HH:mm" : "h:mm"
        let finalFormat = showSeconds ? format + ":ss" : format
        
        // Add AM/PM only for 12-hour format and when enabled
        let displayFormat = if use24HourFormat {
            finalFormat
        } else {
            showAMPM ? finalFormat + " a" : finalFormat
        }
        
        formatter.dateFormat = displayFormat
        timeString = formatter.string(from: now)
    }
    
    deinit {
        timer?.invalidate()
        powerNotifications.forEach { NotificationCenter.default.removeObserver($0) }
    }
}

struct SettingsView: View {
    @ObservedObject var clockViewModel: ClockViewModel
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack {
            Form {
                Section("Display") {
                    HStack {
                        Text("Font Size")
                        Slider(value: $clockViewModel.fontSize, in: 20...120, step: 1)
                        Text("\(Int(clockViewModel.fontSize))")
                            .frame(width: 40)
                    }
                    
                    Picker("Font", selection: $clockViewModel.fontName) {
                        Text("System").tag("system")
                        Text("Monospaced").tag("monospaced")
                        Text("Rounded").tag("rounded")
                        Text("Serif").tag("serif")
                    }
                    
                    ColorPicker("Text Color", selection: $clockViewModel.textColor)
                    ColorPicker("Background Color", selection: $clockViewModel.backgroundColor)
                }
                
                Section("Time Format") {
                    Toggle("Show Seconds", isOn: $clockViewModel.showSeconds)
                    Toggle("24-Hour Format", isOn: $clockViewModel.use24HourFormat)
                    if !clockViewModel.use24HourFormat {
                        Toggle("Show AM/PM", isOn: $clockViewModel.showAMPM)
                    }
                }
            }
            .padding()

            Button("Close") {
                // Save settings before closing
                clockViewModel.saveSettings()
                dismiss()
            }
            .keyboardShortcut(.defaultAction)
            .padding(.bottom)
        }
        .frame(width: 350, height: 400)
        .onDisappear {
            // Ensure settings are saved when window is closed
            clockViewModel.saveSettings()
        }
    }
}

#Preview {
    ContentView(clockViewModel: ClockViewModel(), showingSettings: .constant(false))
}
