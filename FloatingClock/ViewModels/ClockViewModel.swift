//
//  ClockViewModel.swift
//  FloatingClock
//
//  Created by Eli Mellen on 11/06/2025.
//

import SwiftUI
import Combine

class ClockViewModel: ObservableObject {
    @Published var timeString = ""
    @Published private(set) var font: Font
    @Published private(set) var textColor: Color
    @Published private(set) var backgroundColor: Color
    
    @AppStorage("fontSize") var fontSize: Double = 48 {
        didSet { updateFont() }
    }
    @AppStorageColor("textColor") var storedTextColor = Color.white {
        didSet { textColor = storedTextColor }
    }
    @AppStorageColor("backgroundColor") var storedBackgroundColor = Color.clear {
        didSet { backgroundColor = storedBackgroundColor }
    }
    @AppStorage("showSeconds") var showSeconds = true {
        didSet { adjustTimerForPowerMode() }
    }
    @AppStorage("use24HourFormat") var use24HourFormat = false
    @AppStorage("showAMPM") var showAMPM = true
    @AppStorage("fontName") var fontName = "system" {
        didSet { updateFont() }
    }
    @AppStorage("customFontName") var customFontName: String = "" {
        didSet { if fontName == "custom" { updateFont() } }
    }
    @AppStorage("customFontSize") var customFontSize: Double = 48 {
        didSet { if fontName == "custom" { updateFont() } }
    }
    
    // Bindings for SwiftUI controls
    var textColorBinding: Binding<Color> {
        Binding(
            get: { self.textColor },
            set: { self.storedTextColor = $0 }
        )
    }
    
    var backgroundColorBinding: Binding<Color> {
        Binding(
            get: { self.backgroundColor },
            set: { self.storedBackgroundColor = $0 }
        )
    }
    
    private func updateFont() {
        switch fontName {
        case "monospaced":
            font = .system(size: CGFloat(fontSize), weight: .light, design: .monospaced)
        case "rounded":
            font = .system(size: CGFloat(fontSize), weight: .light, design: .rounded)
        case "serif":
            font = .system(size: CGFloat(fontSize), weight: .light, design: .serif)
        case "custom":
            if !customFontName.isEmpty {
                font = .custom(customFontName, size: CGFloat(customFontSize))
            } else {
                font = .system(size: CGFloat(fontSize), weight: .light, design: .default)
            }
        default:
            font = .system(size: CGFloat(fontSize), weight: .light, design: .default)
        }
    }
    
    // Helper to get NSFont for the font panel
    var nsFont: NSFont {
        switch fontName {
        case "monospaced":
            return NSFont.monospacedSystemFont(ofSize: CGFloat(fontSize), weight: .light)
        case "rounded":
            return NSFont.systemFont(ofSize: CGFloat(fontSize), weight: .light)
        case "serif":
            return NSFont.systemFont(ofSize: CGFloat(fontSize), weight: .light)
        case "custom":
            if !customFontName.isEmpty,
               let customFont = NSFont(name: customFontName, size: CGFloat(customFontSize)) {
                return customFont
            }
            return NSFont.systemFont(ofSize: CGFloat(fontSize), weight: .light)
        default:
            return NSFont.systemFont(ofSize: CGFloat(fontSize), weight: .light)
        }
    }
    
    func updateCustomFont(_ nsFont: NSFont) {
        // Update these together to minimize updates
        customFontName = nsFont.fontName
        customFontSize = Double(nsFont.pointSize)
    }
    
    private var timerCancellable: AnyCancellable?
    private var isLowPowerMode = false
    private var powerNotifications: [NSObjectProtocol] = []
    
    // Cache date formatters for different configurations
    private var formatters: [String: DateFormatter] = [:]
    
    init() {
        // Initialize published properties with default values first
        self.font = .system(size: 48, weight: .light, design: .default)
        self.textColor = Color.white
        self.backgroundColor = Color.clear
        
        // Then update them based on stored values
        self.updateFont()
        self.textColor = storedTextColor
        self.backgroundColor = storedBackgroundColor
        
        setupPowerNotifications()
        startTimer()
    }
    
    private func setupPowerNotifications() {
        // Listen for battery status changes on macOS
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
        
        // Listen for locale changes to invalidate formatter cache
        let localeChangeNotification = NotificationCenter.default.addObserver(
            forName: NSLocale.currentLocaleDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.formatters.removeAll()
            self?.updateTime() // Update immediately with new locale
        }
        
        powerNotifications = [lowPowerNotification, normalPowerNotification, localeChangeNotification]
    }
    
    private func adjustTimerForPowerMode() {
        timerCancellable?.cancel()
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
        
        // Use Combine Timer publisher for better SwiftUI integration
        timerCancellable = Timer.publish(every: interval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.updateTime()
            }
    }
    
    private func updateTime() {
        let now = Date()
        
        // Build format string based on settings
        let format = use24HourFormat ? "HH:mm" : "h:mm"
        let finalFormat = showSeconds ? format + ":ss" : format
        
        // Add AM/PM only for 12-hour format and when enabled
        let displayFormat = if use24HourFormat {
            finalFormat
        } else {
            showAMPM ? finalFormat + " a" : finalFormat
        }
        
        // Get or create cached formatter
        let formatter = getFormatter(for: displayFormat)
        timeString = formatter.string(from: now)
    }
    
    private func getFormatter(for format: String) -> DateFormatter {
        if let existing = formatters[format] {
            return existing
        }
        
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateFormat = format
        formatters[format] = formatter
        return formatter
    }
    
    deinit {
        timerCancellable?.cancel()
        powerNotifications.forEach { NotificationCenter.default.removeObserver($0) }
    }
}
