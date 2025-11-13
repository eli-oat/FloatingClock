//
//  ColorExtensions.swift
//  FloatingClock
//
//  Created by Eli Mellen on 11/06/2025.
//

import SwiftUI

// Extension to make Color codable for UserDefaults storage
extension Color: @retroactive Codable {
    enum CodingKeys: String, CodingKey {
        case red, green, blue, opacity
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let red = try container.decode(Double.self, forKey: .red)
        let green = try container.decode(Double.self, forKey: .green)
        let blue = try container.decode(Double.self, forKey: .blue)
        let opacity = try container.decode(Double.self, forKey: .opacity)
        
        self.init(red: red, green: green, blue: blue, opacity: opacity)
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        guard let components = self.cgColor?.components else {
            throw EncodingError.invalidValue(self, EncodingError.Context(
                codingPath: encoder.codingPath,
                debugDescription: "Unable to extract color components"
            ))
        }
        
        let red = components.count > 0 ? Double(components[0]) : 0
        let green = components.count > 1 ? Double(components[1]) : 0
        let blue = components.count > 2 ? Double(components[2]) : 0
        let opacity = components.count > 3 ? Double(components[3]) : 1
        
        try container.encode(red, forKey: .red)
        try container.encode(green, forKey: .green)
        try container.encode(blue, forKey: .blue)
        try container.encode(opacity, forKey: .opacity)
    }
}

// Custom property wrapper for storing Color in AppStorage with caching
@propertyWrapper
struct AppStorageColor: DynamicProperty {
    @AppStorage private var data: Data
    @State private var cachedColor: Color?
    @State private var lastDataHash: Int = 0
    
    private let defaultValue: Color
    private let key: String
    
    var wrappedValue: Color {
        get {
            // Check if data has changed by comparing hash
            let currentHash = data.hashValue
            
            // If data changed, invalidate cache
            if currentHash != lastDataHash {
                cachedColor = nil
                lastDataHash = currentHash
            }
            
            // Use cached color if available
            if let cached = cachedColor {
                return cached
            }
            
            // Decode and cache
            if let color = try? JSONDecoder().decode(Color.self, from: data) {
                cachedColor = color
                return color
            }
            
            cachedColor = defaultValue
            return defaultValue
        }
        nonmutating set {
            // Update cache immediately for instant UI response
            cachedColor = newValue
            
            // Encode and save to UserDefaults
            if let encoded = try? JSONEncoder().encode(newValue) {
                data = encoded
                lastDataHash = encoded.hashValue
            }
        }
    }
    
    var projectedValue: Binding<Color> {
        Binding(
            get: { wrappedValue },
            set: { wrappedValue = $0 }
        )
    }
    
    init(wrappedValue defaultValue: Color, _ key: String) {
        self.defaultValue = defaultValue
        self.key = key
        self._data = AppStorage(wrappedValue: Data(), key)
    }
}
