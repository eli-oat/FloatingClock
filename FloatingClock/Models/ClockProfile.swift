//
//  ClockProfile.swift
//  FloatingClock
//
//  Created by Eli Mellen on 11/06/2025.
//

import SwiftUI

struct ClockProfile: Codable, Identifiable, Equatable {
    var id: UUID
    var name: String
    var fontSize: Double
    var textColor: CodableColor
    var backgroundColor: CodableColor
    var showSeconds: Bool
    var use24HourFormat: Bool
    var showAMPM: Bool
    var fontName: String
    var customFontName: String
    var customFontSize: Double
    
    init(
        id: UUID = UUID(),
        name: String,
        fontSize: Double = 48,
        textColor: Color = .white,
        backgroundColor: Color = .clear,
        showSeconds: Bool = true,
        use24HourFormat: Bool = false,
        showAMPM: Bool = true,
        fontName: String = "system",
        customFontName: String = "",
        customFontSize: Double = 48
    ) {
        self.id = id
        self.name = name
        self.fontSize = fontSize
        self.textColor = CodableColor(color: textColor)
        self.backgroundColor = CodableColor(color: backgroundColor)
        self.showSeconds = showSeconds
        self.use24HourFormat = use24HourFormat
        self.showAMPM = showAMPM
        self.fontName = fontName
        self.customFontName = customFontName
        self.customFontSize = customFontSize
    }
    
    // Create from current settings
    init(from viewModel: ClockViewModel, name: String) {
        self.id = UUID()
        self.name = name
        self.fontSize = viewModel.fontSize
        self.textColor = CodableColor(color: viewModel.textColor)
        self.backgroundColor = CodableColor(color: viewModel.backgroundColor)
        self.showSeconds = viewModel.showSeconds
        self.use24HourFormat = viewModel.use24HourFormat
        self.showAMPM = viewModel.showAMPM
        self.fontName = viewModel.fontName
        self.customFontName = viewModel.customFontName
        self.customFontSize = viewModel.customFontSize
    }
    
    // Apply to view model
    func apply(to viewModel: ClockViewModel) {
        viewModel.fontSize = fontSize
        viewModel.storedTextColor = textColor.color
        viewModel.storedBackgroundColor = backgroundColor.color
        viewModel.showSeconds = showSeconds
        viewModel.use24HourFormat = use24HourFormat
        viewModel.showAMPM = showAMPM
        viewModel.fontName = fontName
        viewModel.customFontName = customFontName
        viewModel.customFontSize = customFontSize
    }
}

// Wrapper to make Color codable
struct CodableColor: Codable, Equatable {
    var red: Double
    var green: Double
    var blue: Double
    var opacity: Double
    
    init(color: Color) {
        let components = color.cgColor?.components ?? [1, 1, 1, 1]
        self.red = components.count > 0 ? Double(components[0]) : 1
        self.green = components.count > 1 ? Double(components[1]) : 1
        self.blue = components.count > 2 ? Double(components[2]) : 1
        self.opacity = components.count > 3 ? Double(components[3]) : 1
    }
    
    var color: Color {
        Color(red: red, green: green, blue: blue, opacity: opacity)
    }
}
