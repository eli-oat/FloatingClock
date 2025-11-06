//
//  ClockViewModelTests.swift
//  FloatingClockTests
//
//  Created by Eli Mellen on 11/06/2025.
//

import XCTest
@testable import FloatingClock

final class ClockViewModelTests: XCTestCase {
    var viewModel: ClockViewModel!
    
    override func setUp() {
        super.setUp()
        // Clear UserDefaults before each test
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: "fontSize")
        defaults.removeObject(forKey: "textColor")
        defaults.removeObject(forKey: "backgroundColor")
        defaults.removeObject(forKey: "showSeconds")
        defaults.removeObject(forKey: "use24HourFormat")
        defaults.removeObject(forKey: "showAMPM")
        defaults.removeObject(forKey: "fontName")
        
        viewModel = ClockViewModel()
    }
    
    override func tearDown() {
        viewModel = nil
        super.tearDown()
    }
    
    // MARK: - Initialization Tests
    
    func testDefaultValues() {
        XCTAssertEqual(viewModel.fontSize, 48, "Default font size should be 48")
        XCTAssertTrue(viewModel.showSeconds, "Should show seconds by default")
        XCTAssertFalse(viewModel.use24HourFormat, "Should use 12-hour format by default")
        XCTAssertTrue(viewModel.showAMPM, "Should show AM/PM by default")
        XCTAssertEqual(viewModel.fontName, "system", "Default font should be system")
    }
    
    func testTimeStringIsPopulated() {
        // Wait a moment for timer to fire
        let expectation = XCTestExpectation(description: "Time string should be populated")
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            XCTAssertFalse(self.viewModel.timeString.isEmpty, "Time string should be populated after initialization")
            expectation.fulfill()
        }
        
        wait(for: [expectation], timeout: 1.0)
    }
    
    // MARK: - Font Tests
    
    func testFontSelection() {
        // Test different font selections
        viewModel.fontName = "monospaced"
        XCTAssertNotNil(viewModel.font, "Monospaced font should be created")
        
        viewModel.fontName = "rounded"
        XCTAssertNotNil(viewModel.font, "Rounded font should be created")
        
        viewModel.fontName = "serif"
        XCTAssertNotNil(viewModel.font, "Serif font should be created")
        
        viewModel.fontName = "system"
        XCTAssertNotNil(viewModel.font, "System font should be created")
    }
    
    func testFontSizeChanges() {
        viewModel.fontSize = 72
        XCTAssertEqual(viewModel.fontSize, 72, "Font size should update")
        
        viewModel.fontSize = 24
        XCTAssertEqual(viewModel.fontSize, 24, "Font size should update to smaller value")
    }
    
    func testCustomFontSelection() {
        // Test that custom font mode can be set
        viewModel.fontName = "custom"
        XCTAssertEqual(viewModel.fontName, "custom", "Font name should be set to custom")
        
        // Test setting a custom font
        if let helvetica = NSFont(name: "Helvetica", size: 60) {
            viewModel.updateCustomFont(helvetica)
            XCTAssertEqual(viewModel.customFontName, "Helvetica", "Custom font name should be stored")
            XCTAssertEqual(viewModel.customFontSize, 60, "Custom font size should be stored")
        }
    }
    
    func testCustomFontFallback() {
        // Test that when custom is selected but no font is set, it falls back gracefully
        viewModel.fontName = "custom"
        viewModel.customFontName = ""
        
        XCTAssertNotNil(viewModel.font, "Font should fall back to system when custom font is not set")
    }
    
    func testNSFontConversion() {
        // Test that we can get an NSFont representation
        viewModel.fontName = "system"
        let nsFont = viewModel.nsFont
        XCTAssertNotNil(nsFont, "Should be able to get NSFont representation")
        
        viewModel.fontName = "monospaced"
        let monoFont = viewModel.nsFont
        XCTAssertNotNil(monoFont, "Should be able to get monospaced NSFont")
    }
    
    // MARK: - Time Format Tests
    
    func testTimeFormatWithSeconds() {
        viewModel.showSeconds = true
        viewModel.use24HourFormat = false
        
        // Trigger an update
        viewModel.startTimer()
        
        // Wait for time string to update
        let expectation = XCTestExpectation(description: "Time format should include seconds")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            // 12-hour format with seconds should contain colons
            let colonCount = self.viewModel.timeString.filter { $0 == ":" }.count
            XCTAssertGreaterThanOrEqual(colonCount, 2, "Time string should have at least 2 colons for h:mm:ss format")
            expectation.fulfill()
        }
        
        wait(for: [expectation], timeout: 1.0)
    }
    
    func testTimeFormatWithout24Hour() {
        viewModel.use24HourFormat = false
        viewModel.showAMPM = true
        
        viewModel.startTimer()
        
        let expectation = XCTestExpectation(description: "Time should include AM/PM")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            let timeString = self.viewModel.timeString
            XCTAssertTrue(timeString.contains("AM") || timeString.contains("PM"), 
                         "12-hour format should include AM or PM")
            expectation.fulfill()
        }
        
        wait(for: [expectation], timeout: 1.0)
    }
    
    func testTimeFormat24Hour() {
        viewModel.use24HourFormat = true
        viewModel.startTimer()
        
        let expectation = XCTestExpectation(description: "Time should be in 24-hour format")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            let timeString = self.viewModel.timeString
            XCTAssertFalse(timeString.contains("AM") || timeString.contains("PM"), 
                          "24-hour format should not include AM or PM")
            expectation.fulfill()
        }
        
        wait(for: [expectation], timeout: 1.0)
    }
    
    // MARK: - Settings Persistence Tests
    
    func testSettingsPersistence() {
        // Set custom values
        viewModel.fontSize = 60
        viewModel.fontName = "monospaced"
        viewModel.showSeconds = false
        viewModel.use24HourFormat = true
        viewModel.showAMPM = false
        
        // Wait for AppStorage to save
        let saveExpectation = XCTestExpectation(description: "Settings should be saved")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            saveExpectation.fulfill()
        }
        wait(for: [saveExpectation], timeout: 1.0)
        
        // Create new view model to test persistence
        let newViewModel = ClockViewModel()
        
        // Wait for initialization
        let loadExpectation = XCTestExpectation(description: "Settings should be loaded")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            XCTAssertEqual(newViewModel.fontSize, 60, "Font size should persist")
            XCTAssertEqual(newViewModel.fontName, "monospaced", "Font name should persist")
            XCTAssertFalse(newViewModel.showSeconds, "Show seconds setting should persist")
            XCTAssertTrue(newViewModel.use24HourFormat, "24-hour format setting should persist")
            XCTAssertFalse(newViewModel.showAMPM, "Show AM/PM setting should persist")
            loadExpectation.fulfill()
        }
        wait(for: [loadExpectation], timeout: 1.0)
    }
    
    // MARK: - Timer Tests
    
    func testTimerUpdatesTimeString() {
        let initialTime = viewModel.timeString
        
        let expectation = XCTestExpectation(description: "Time string should update")
        
        // Wait for more than 1 second to ensure update
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            let updatedTime = self.viewModel.timeString
            // Time should have changed (at least the seconds)
            if self.viewModel.showSeconds {
                XCTAssertNotEqual(initialTime, updatedTime, "Time string should update when seconds are shown")
            }
            expectation.fulfill()
        }
        
        wait(for: [expectation], timeout: 2.0)
    }
    
    // MARK: - Edge Cases
    
    func testFontSizeBoundaries() {
        // Test minimum allowed size
        viewModel.fontSize = 20
        XCTAssertEqual(viewModel.fontSize, 20)
        
        // Test maximum allowed size
        viewModel.fontSize = 120
        XCTAssertEqual(viewModel.fontSize, 120)
    }
    
    func testInvalidFontName() {
        viewModel.fontName = "nonexistent"
        // Should fall back to system font (default case)
        XCTAssertNotNil(viewModel.font, "Should handle invalid font name gracefully")
    }
}
