//
//  ProfileManager.swift
//  FloatingClock
//
//  Created by Eli Mellen on 11/06/2025.
//

import SwiftUI
import Combine

class ProfileManager: ObservableObject {
    @Published var profiles: [ClockProfile] = []
    @Published var currentProfileId: UUID?
    
    private let profilesKey = "savedProfiles"
    private let currentProfileKey = "currentProfileId"
    
    // Default profile
    private let defaultProfile = ClockProfile(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
        name: "Default",
        fontSize: 48,
        textColor: .white,
        backgroundColor: .clear,
        showSeconds: true,
        use24HourFormat: false,
        showAMPM: true,
        fontName: "system"
    )
    
    init() {
        loadProfiles()
    }
    
    func loadProfiles() {
        if let data = UserDefaults.standard.data(forKey: profilesKey),
           let decoded = try? JSONDecoder().decode([ClockProfile].self, from: data) {
            profiles = decoded
        } else {
            profiles = [defaultProfile]
        }
        
        // Load current profile ID
        if let idString = UserDefaults.standard.string(forKey: currentProfileKey),
           let id = UUID(uuidString: idString) {
            currentProfileId = id
        } else {
            currentProfileId = defaultProfile.id
        }
        
        // Ensure default profile exists
        if !profiles.contains(where: { $0.id == defaultProfile.id }) {
            profiles.insert(defaultProfile, at: 0)
        }
    }
    
    func saveProfiles() {
        if let encoded = try? JSONEncoder().encode(profiles) {
            UserDefaults.standard.set(encoded, forKey: profilesKey)
        }
    }
    
    func saveCurrentProfile(id: UUID) {
        currentProfileId = id
        UserDefaults.standard.set(id.uuidString, forKey: currentProfileKey)
    }
    
    func addProfile(_ profile: ClockProfile) {
        profiles.append(profile)
        saveProfiles()
    }
    
    func updateProfile(_ profile: ClockProfile) {
        if let index = profiles.firstIndex(where: { $0.id == profile.id }) {
            profiles[index] = profile
            saveProfiles()
        }
    }
    
    func deleteProfile(id: UUID) {
        // Don't allow deleting the default profile
        guard id != defaultProfile.id else { return }
        
        profiles.removeAll { $0.id == id }
        
        // If deleting current profile, switch to default
        if currentProfileId == id {
            currentProfileId = defaultProfile.id
        }
        
        saveProfiles()
    }
    
    func getCurrentProfile() -> ClockProfile? {
        profiles.first { $0.id == currentProfileId }
    }
    
    func applyProfile(_ profile: ClockProfile, to viewModel: ClockViewModel) {
        profile.apply(to: viewModel)
        saveCurrentProfile(id: profile.id)
    }
}
