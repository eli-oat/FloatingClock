//
//  ContentView.swift
//  FloatingClock
//
//  Created by Eli Mellen on 6/20/25.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var clockViewModel = ClockViewModel()
    @State private var showingSettings = false
    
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
                    .font(.system(size: clockViewModel.fontSize, weight: .light, design: .monospaced))
                    .foregroundColor(clockViewModel.textColor)
                    .fixedSize() // Prevent layout recalculations
                    .onTapGesture(count: 2) {
                        showingSettings = true
                    }
            }
        }
        .frame(minWidth: 200, minHeight: 100)
        .background(Color.clear) // Always use clear background for transparency
        .sheet(isPresented: $showingSettings) {
            SettingsView(clockViewModel: clockViewModel)
        }
    }
}

class ClockViewModel: ObservableObject {
    @Published var timeString = ""
    @Published var fontSize: CGFloat = 48
    @Published var textColor = Color.white
    @Published var backgroundColor = Color.black
    @Published var showSeconds = true
    @Published var use24HourFormat = false
    
    private var timer: Timer?
    private var lastUpdateTime: Date = Date()
    private var formatter: DateFormatter
    private var isLowPowerMode = false
    private var powerNotifications: [NSObjectProtocol] = []
    
    init() {
        // Initialize formatter once to avoid repeated creation
        formatter = DateFormatter()
        formatter.locale = Locale.current
        setupPowerNotifications()
        startTimer()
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
        
        // Update format only when settings change, not every second
        let format = use24HourFormat ? "HH:mm" : "h:mm"
        let finalFormat = showSeconds ? format + ":ss" : format
        let displayFormat = !use24HourFormat ? finalFormat + " a" : finalFormat
        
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
                    
                    ColorPicker("Text Color", selection: $clockViewModel.textColor)
                    ColorPicker("Background Color", selection: $clockViewModel.backgroundColor)
                }
                
                Section("Time Format") {
                    Toggle("Show Seconds", isOn: $clockViewModel.showSeconds)
                    Toggle("24-Hour Format", isOn: $clockViewModel.use24HourFormat)
                }
                
                Section("Presets") {
                    HStack {
                        Button("Classic") {
                            clockViewModel.fontSize = 48
                            clockViewModel.textColor = .white
                            clockViewModel.backgroundColor = .black
                            clockViewModel.showSeconds = true
                            clockViewModel.use24HourFormat = false
                        }
                        
                        Button("Minimal") {
                            clockViewModel.fontSize = 36
                            clockViewModel.textColor = .gray
                            clockViewModel.backgroundColor = .clear
                            clockViewModel.showSeconds = false
                            clockViewModel.use24HourFormat = true
                        }
                    }
                }
            }
            .padding()

            Button("Done") {
                dismiss()
            }
            .keyboardShortcut(.defaultAction)
            .padding(.bottom)
        }
        .frame(width: 350, height: 400)
    }
}

#Preview {
    ContentView()
}
