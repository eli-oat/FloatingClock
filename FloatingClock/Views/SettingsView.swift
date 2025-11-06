//
//  SettingsView.swift
//  FloatingClock
//
//  Created by Eli Mellen on 11/06/2025.
//

import SwiftUI
import AppKit

struct SettingsView: View {
    @ObservedObject var clockViewModel: ClockViewModel
    @StateObject var profileManager = ProfileManager()
    @Environment(\.dismiss) private var dismiss
    @State private var showingFontPanel = false
    @State private var showingNewProfileDialog = false
    @State private var newProfileName = ""
    @StateObject private var fontCoordinator: FontPanelCoordinatorWrapper
    
    init(clockViewModel: ClockViewModel) {
        self.clockViewModel = clockViewModel
        self._fontCoordinator = StateObject(wrappedValue: FontPanelCoordinatorWrapper(viewModel: clockViewModel))
    }
    
    var body: some View {
        VStack {
            Form {
                Section("Profiles") {
                    Picker("Current Profile", selection: Binding(
                        get: { profileManager.currentProfileId ?? UUID() },
                        set: { newId in
                            if let profile = profileManager.profiles.first(where: { $0.id == newId }) {
                                profileManager.applyProfile(profile, to: clockViewModel)
                            }
                        }
                    )) {
                        ForEach(profileManager.profiles) { profile in
                            Text(profile.name).tag(profile.id)
                        }
                    }
                    
                    HStack {
                        Button("Save Current as...") {
                            showingNewProfileDialog = true
                        }
                        
                        if let currentId = profileManager.currentProfileId,
                           currentId != UUID(uuidString: "00000000-0000-0000-0000-000000000001") {
                            Button("Update Current") {
                                if let current = profileManager.getCurrentProfile() {
                                    let updated = ClockProfile(from: clockViewModel, name: current.name)
                                    var mutableUpdated = updated
                                    mutableUpdated.id = current.id
                                    profileManager.updateProfile(mutableUpdated)
                                }
                            }
                            
                            Button("Delete Current", role: .destructive) {
                                profileManager.deleteProfile(id: currentId)
                                if let defaultProfile = profileManager.profiles.first {
                                    profileManager.applyProfile(defaultProfile, to: clockViewModel)
                                }
                            }
                        }
                    }
                }
                
                Section("Display") {
                    HStack {
                        Text("Font Size")
                            .accessibilityLabel("Font size control")
                        Slider(value: fontSizeBinding, in: 20...120, step: 1)
                            .accessibilityLabel("Font size")
                            .accessibilityValue("\(Int(currentFontSize)) points")
                        Text("\(Int(currentFontSize))")
                            .frame(width: 40)
                            .accessibilityHidden(true)
                    }
                    .disabled(clockViewModel.fontName == "custom")
                    
                    Picker("Font", selection: $clockViewModel.fontName) {
                        Text("System").tag("system")
                        Text("Monospaced").tag("monospaced")
                        Text("Rounded").tag("rounded")
                        Text("Serif").tag("serif")
                        Text("Custom...").tag("custom")
                    }
                    .accessibilityLabel("Font style")
                    .onChange(of: clockViewModel.fontName) { oldValue, newValue in
                        if newValue == "custom" {
                            DispatchQueue.main.async {
                                fontCoordinator.showFontPanel()
                            }
                        }
                    }
                    
                    if clockViewModel.fontName == "custom" && !clockViewModel.customFontName.isEmpty {
                        HStack {
                            Text("Selected Font:")
                                .foregroundColor(.secondary)
                            Text(fontDisplayName)
                                .fontWeight(.medium)
                        }
                        .font(.caption)
                        
                        Button("Change Font...") {
                            fontCoordinator.showFontPanel()
                        }
                        .accessibilityLabel("Change custom font")
                    }
                    
                    ColorPicker("Text Color", selection: clockViewModel.textColorBinding)
                        .accessibilityLabel("Text color picker")
                    ColorPicker("Background Color", selection: clockViewModel.backgroundColorBinding)
                        .accessibilityLabel("Background color picker")
                        .accessibilityHint("Set to transparent for a floating clock appearance")
                }
                
                Section("Time Format") {
                    Toggle("Show Seconds", isOn: $clockViewModel.showSeconds)
                        .accessibilityLabel("Show seconds")
                        .accessibilityHint("Display seconds in the time")
                    Toggle("24-Hour Format", isOn: $clockViewModel.use24HourFormat)
                        .accessibilityLabel("24-hour format")
                        .accessibilityHint("Use 24-hour time instead of 12-hour")
                    if !clockViewModel.use24HourFormat {
                        Toggle("Show AM/PM", isOn: $clockViewModel.showAMPM)
                            .accessibilityLabel("Show AM PM indicator")
                    }
                }
            }
            .padding()

            Button("Close") {
                dismiss()
            }
            .keyboardShortcut(.defaultAction)
            .accessibilityLabel("Close settings")
            .padding(.bottom)
        }
        .frame(width: 350, height: 550)
        .sheet(isPresented: $showingNewProfileDialog) {
            VStack(spacing: 20) {
                Text("Save Profile")
                    .font(.headline)
                
                TextField("Profile Name", text: $newProfileName)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal)
                
                HStack {
                    Button("Cancel") {
                        showingNewProfileDialog = false
                        newProfileName = ""
                    }
                    .keyboardShortcut(.cancelAction)
                    
                    Button("Save") {
                        let profile = ClockProfile(from: clockViewModel, name: newProfileName)
                        profileManager.addProfile(profile)
                        profileManager.applyProfile(profile, to: clockViewModel)
                        showingNewProfileDialog = false
                        newProfileName = ""
                    }
                    .keyboardShortcut(.defaultAction)
                    .disabled(newProfileName.isEmpty)
                }
            }
            .padding()
            .frame(width: 300, height: 150)
        }
    }
    
    // Computed properties for font size binding
    private var currentFontSize: Double {
        clockViewModel.fontName == "custom" ? clockViewModel.customFontSize : clockViewModel.fontSize
    }
    
    private var fontSizeBinding: Binding<Double> {
        Binding(
            get: { 
                clockViewModel.fontName == "custom" ? clockViewModel.customFontSize : clockViewModel.fontSize 
            },
            set: { newValue in
                if clockViewModel.fontName == "custom" {
                    clockViewModel.customFontSize = newValue
                } else {
                    clockViewModel.fontSize = newValue
                }
            }
        )
    }
    
    private var fontDisplayName: String {
        if let font = NSFont(name: clockViewModel.customFontName, size: CGFloat(clockViewModel.customFontSize)) {
            return "\(font.displayName ?? font.fontName) (\(Int(clockViewModel.customFontSize))pt)"
        }
        return clockViewModel.customFontName
    }
}

// Wrapper class to make FontPanelCoordinator work with SwiftUI lifecycle
class FontPanelCoordinatorWrapper: ObservableObject {
    private var coordinator: FontPanelCoordinator
    
    init(viewModel: ClockViewModel) {
        self.coordinator = FontPanelCoordinator(viewModel: viewModel)
    }
    
    func showFontPanel() {
        coordinator.showFontPanel()
    }
}
