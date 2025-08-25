//
//  SettingsViewTests.swift
//  swiftyTests
//
//  Created by Dominic Mule on 13/08/2025.
//

import XCTest
import ComposableArchitecture
@testable import swifty

final class SettingsViewTests: XCTestCase {
    
    func testOutputColorChange() async throws {
        let store = TestStore<SettingsState, SettingsAction>(initialState: SettingsState()) {
            SettingsReducer()
        }
        
        // Test changing output color to black
        await store.send(.setOutputColor(.black)) {
            $0.outputColor = .black
        }
        
        // Test changing back to white
        await store.send(.setOutputColor(.white)) {
            $0.outputColor = .white
        }
    }
    
    func testOutputSizeChange() async throws {
        let store = TestStore<SettingsState, SettingsAction>(initialState: SettingsState()) {
            SettingsReducer()
        }
        
        // Test changing to custom size
        await store.send(.setOutputSize(.custom(width: 32, height: 32))) {
            $0.outputSize = .custom(width: 32, height: 32)
        }
        
        // Test changing back to original
        await store.send(.setOutputSize(.original)) {
            $0.outputSize = .original
        }
    }
    
    func testOutputFolderSelection() async throws {
        let store = TestStore<SettingsState, SettingsAction>(initialState: SettingsState()) {
            SettingsReducer()
        }
        
        let testURL = URL(fileURLWithPath: "/Users/test/Documents")
        
        // Test setting output folder
        await store.send(.outputFolderSelected(testURL)) {
            $0.outputFolder = testURL
        }
        
        // Test clearing output folder
        await store.send(.outputFolderSelected(nil)) {
            $0.outputFolder = nil
        }
    }
    
    func testDefaultValues() {
        let state = SettingsState()
        
        XCTAssertEqual(state.outputColor, .white)
        XCTAssertEqual(state.outputSize, .original)
        XCTAssertNil(state.outputFolder)
    }
    
    func testCustomSizeValidation() async throws {
        let store = TestStore<SettingsState, SettingsAction>(initialState: SettingsState()) {
            SettingsReducer()
        }
        
        // Test setting valid custom size
        await store.send(.setOutputSize(.custom(width: 24, height: 24))) {
            $0.outputSize = .custom(width: 24, height: 24)
        }
        
        // Test setting large custom size
        await store.send(.setOutputSize(.custom(width: 512, height: 512))) {
            $0.outputSize = .custom(width: 512, height: 512)
        }
        
        // Test setting small custom size
        await store.send(.setOutputSize(.custom(width: 16, height: 16))) {
            $0.outputSize = .custom(width: 16, height: 16)
        }
        
        // Test validation - values too large should be clamped
        await store.send(.setOutputSize(.custom(width: 3000, height: 3000))) {
            $0.outputSize = .custom(width: 2048, height: 2048)
        }
        
        // Test validation - values too small should be clamped
        await store.send(.setOutputSize(.custom(width: 0, height: -5))) {
            $0.outputSize = .custom(width: 1, height: 1)
        }
    }
    
    func testSettingsPersistence() async throws {
        // Create a mock UserDefaults client
        var savedColor: OutputColor?
        var savedSize: OutputSize?
        var savedFolder: URL?
        
        let mockUserDefaults = UserDefaultsClient(
            setOutputColor: { color in savedColor = color },
            getOutputColor: { savedColor ?? .white },
            setOutputSize: { size in savedSize = size },
            getOutputSize: { savedSize ?? .original },
            setOutputFolder: { url in savedFolder = url },
            getOutputFolder: { savedFolder }
        )
        
        let store = TestStore<SettingsState, SettingsAction>(initialState: SettingsState()) {
            SettingsReducer()
        } withDependencies: {
            $0.userDefaults = mockUserDefaults
        }
        
        // Test that settings are persisted when changed
        await store.send(.setOutputColor(.black)) {
            $0.outputColor = .black
        }
        XCTAssertEqual(savedColor, .black)
        
        await store.send(.setOutputSize(.custom(width: 32, height: 32))) {
            $0.outputSize = .custom(width: 32, height: 32)
        }
        XCTAssertEqual(savedSize, .custom(width: 32, height: 32))
        
        let testURL = URL(fileURLWithPath: "/Users/test/Documents")
        await store.send(.outputFolderSelected(testURL)) {
            $0.outputFolder = testURL
        }
        XCTAssertEqual(savedFolder, testURL)
    }
    
    func testLoadSettings() async throws {
        // Create a mock UserDefaults client with pre-saved values
        let mockUserDefaults = UserDefaultsClient(
            setOutputColor: { _ in },
            getOutputColor: { .black },
            setOutputSize: { _ in },
            getOutputSize: { .custom(width: 48, height: 48) },
            setOutputFolder: { _ in },
            getOutputFolder: { URL(fileURLWithPath: "/Users/test/Icons") }
        )
        
        let store = TestStore<SettingsState, SettingsAction>(initialState: SettingsState()) {
            SettingsReducer()
        } withDependencies: {
            $0.userDefaults = mockUserDefaults
        }
        
        // Test loading settings from UserDefaults
        await store.send(.loadSettings) {
            $0.outputColor = .black
            $0.outputSize = .custom(width: 48, height: 48)
            $0.outputFolder = URL(fileURLWithPath: "/Users/test/Icons")
        }
    }
}
