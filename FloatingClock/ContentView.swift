//
//  ContentView.swift
//  FloatingClock
//
//  Created by Eli Mellen on 6/20/25.
//

import SwiftUI

struct ContentView: View {
    @ObservedObject var clockViewModel: ClockViewModel
    @Environment(\.openWindow) private var openWindow
    
    var body: some View {
        ZStack {
            // Background - directly use the color without conditional logic
            clockViewModel.backgroundColor
                .ignoresSafeArea()
            
            VStack {
                // Clock display - optimize text rendering
                Text(clockViewModel.timeString)
                    .font(clockViewModel.font.monospacedDigit())
                    .foregroundColor(clockViewModel.textColor)
                    .fixedSize() // Prevent layout recalculations
                    .accessibilityLabel("Current time")
                    .accessibilityValue(clockViewModel.timeString)
                    .accessibilityHint("Double tap to open settings")
                    .accessibilityAddTraits(.updatesFrequently)
                    .onTapGesture(count: 2) {
                        openWindow(id: "settings")
                    }
            }
        }
        .frame(minWidth: 200, minHeight: 100)
        .accessibilityElement(children: .contain)
    }
}

#Preview {
    ContentView(clockViewModel: ClockViewModel())
}
