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
            // Background
            Rectangle()
                .fill(clockViewModel.backgroundColor)
                .ignoresSafeArea()
            
            VStack {
                // Clock display
                Text(clockViewModel.timeString)
                    .font(.system(size: clockViewModel.fontSize, weight: .light, design: .monospaced))
                    .foregroundColor(clockViewModel.textColor)
                    .onTapGesture(count: 2) {
                        showingSettings = true
                    }
            }
        }
        .frame(minWidth: 200, minHeight: 100)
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
    
    init() {
        startTimer()
    }
    
    func startTimer() {
        updateTime()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            self.updateTime()
        }
    }
    
    private func updateTime() {
        let formatter = DateFormatter()
        formatter.dateFormat = use24HourFormat ? "HH:mm" : "h:mm"
        if showSeconds {
            formatter.dateFormat += ":ss"
        }
        if !use24HourFormat {
            formatter.dateFormat += " a"
        }
        timeString = formatter.string(from: Date())
    }
    
    deinit {
        timer?.invalidate()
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
