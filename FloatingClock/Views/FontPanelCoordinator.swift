//
//  FontPanelCoordinator.swift
//  FloatingClock
//
//  Created by Eli Mellen on 11/06/2025.
//

import SwiftUI
import AppKit

class FontPanelCoordinator: NSObject {
    var viewModel: ClockViewModel
    var onFontChange: ((NSFont) -> Void)?
    
    init(viewModel: ClockViewModel, onFontChange: ((NSFont) -> Void)? = nil) {
        self.viewModel = viewModel
        self.onFontChange = onFontChange
        super.init()
    }
    
    func showFontPanel() {
        let fontManager = NSFontManager.shared
        let fontPanel = NSFontPanel.shared
        
        // Set the current font in the panel
        let currentFont = viewModel.nsFont
        fontManager.setSelectedFont(currentFont, isMultiple: false)
        
        // Set this coordinator as the target for font changes
        fontManager.target = self
        fontManager.action = #selector(changeFont(_:))
        
        // Show the font panel
        fontPanel.orderFront(nil)
    }
    
    @objc func changeFont(_ sender: Any?) {
        guard let fontManager = sender as? NSFontManager else { return }
        
        let oldFont = viewModel.nsFont
        let newFont = fontManager.convert(oldFont)
        
        // Update the view model with the new font
        viewModel.updateCustomFont(newFont)
        
        // Notify callback if set
        onFontChange?(newFont)
    }
}

struct FontPickerButton: NSViewRepresentable {
    @ObservedObject var viewModel: ClockViewModel
    var isCustomSelected: Bool
    
    func makeCoordinator() -> FontPanelCoordinator {
        FontPanelCoordinator(viewModel: viewModel)
    }
    
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        return view
    }
    
    func updateNSView(_ nsView: NSView, context: Context) {
        // Show font panel when custom is selected
        if isCustomSelected {
            DispatchQueue.main.async {
                context.coordinator.showFontPanel()
            }
        }
    }
}
