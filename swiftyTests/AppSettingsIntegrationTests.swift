//
//  AppSettingsIntegrationTests.swift
//  swiftyTests
//
//  Created by Dominic Mule on 13/08/2025.
//

import XCTest
import ComposableArchitecture
@testable import swifty

final class AppSettingsIntegrationTests: XCTestCase {
    
    func testAppLoadsSettingsOnAppear() async throws {
        // Given - Create a mock UserDefaults client with pre-saved values
        let mockUserDefaults = UserDefaultsClient(
            setOutputColor: { _ in },
            getOutputColor: { .black },
            setOutputSize: { _ in },
            getOutputSize: { .custom(width: 64, height: 64) },
            setOutputFolder: { _ in },
            getOutputFolder: { URL(fileURLWithPath: "/Users/test/Output") }
        )
        
        let store = TestStore<AppState, AppAction>(
            initialState: AppState()
        ) {
            AppReducer()
        } withDependencies: {
            $0.userDefaults = mockUserDefaults
            $0.imageProcessing = .testValue
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
        }
        
        // When & Then - Test that onAppear loads settings
        await store.send(.onAppear)
        
        await store.receive(.settings(.loadSettings)) {
            $0.settings.outputColor = .black
            $0.settings.outputSize = .custom(width: 64, height: 64)
            $0.settings.outputFolder = URL(fileURLWithPath: "/Users/test/Output")
        }
    }
    
    func testSettingsPersistAcrossAppLifecycle() async throws {
        // Given
        var persistedColor: OutputColor = .white
        var persistedSize: OutputSize = .original
        var persistedFolder: URL?
        
        let mockUserDefaults = UserDefaultsClient(
            setOutputColor: { color in persistedColor = color },
            getOutputColor: { persistedColor },
            setOutputSize: { size in persistedSize = size },
            getOutputSize: { persistedSize },
            setOutputFolder: { url in persistedFolder = url },
            getOutputFolder: { persistedFolder }
        )
        
        let store = TestStore<AppState, AppAction>(
            initialState: AppState()
        ) {
            AppReducer()
        } withDependencies: {
            $0.userDefaults = mockUserDefaults
            $0.imageProcessing = .testValue
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
        }
        
        // When - Simulate user changing settings
        await store.send(.settings(.setOutputColor(.black))) {
            $0.settings.outputColor = .black
        }
        
        await store.send(.settings(.setOutputSize(.custom(width: 128, height: 128)))) {
            $0.settings.outputSize = .custom(width: 128, height: 128)
        }
        
        let testURL = URL(fileURLWithPath: "/Users/test/MyIcons")
        await store.send(.settings(.outputFolderSelected(testURL))) {
            $0.settings.outputFolder = testURL
        }
        
        // Then - Verify settings were persisted
        XCTAssertEqual(persistedColor, .black)
        XCTAssertEqual(persistedSize, .custom(width: 128, height: 128))
        XCTAssertEqual(persistedFolder, testURL)
        
        // When - Simulate app restart by creating new store with same UserDefaults
        let newStore = TestStore<AppState, AppAction>(
            initialState: AppState()
        ) {
            AppReducer()
        } withDependencies: {
            $0.userDefaults = mockUserDefaults
            $0.imageProcessing = .testValue
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
        }
        
        // Then - Test that settings are loaded on app restart
        await newStore.send(.onAppear)
        
        await newStore.receive(.settings(.loadSettings)) {
            $0.settings.outputColor = .black
            $0.settings.outputSize = .custom(width: 128, height: 128)
            $0.settings.outputFolder = testURL
        }
    }
    
    func testDefaultSettingsWhenNothingPersisted() async throws {
        // Given
        let mockUserDefaults = UserDefaultsClient(
            setOutputColor: { _ in },
            getOutputColor: { .white }, // Default value
            setOutputSize: { _ in },
            getOutputSize: { .original }, // Default value
            setOutputFolder: { _ in },
            getOutputFolder: { nil } // No folder selected
        )
        
        let store = TestStore<AppState, AppAction>(
            initialState: AppState()
        ) {
            AppReducer()
        } withDependencies: {
            $0.userDefaults = mockUserDefaults
            $0.imageProcessing = .testValue
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
        }
        
        // When & Then - Test that default settings are loaded when nothing is persisted
        await store.send(.onAppear)
        
        await store.receive(.settings(.loadSettings)) {
            // Settings should remain at their default values
            $0.settings.outputColor = .white
            $0.settings.outputSize = .original
            $0.settings.outputFolder = nil
        }
    }
    
    func testSelectOutputFolderAction() async throws {
        // This test doesn't actually open a panel, but verifies the action flow
        let store = TestStore<SettingsState, SettingsAction>(
            initialState: SettingsState()
        ) {
            SettingsReducer()
        } withDependencies: {
            $0.userDefaults = .testValue
        }
        
        // Skip testing the panel opening (which would be UI test)
        // Instead, test the result of folder selection
        let testURL = URL(fileURLWithPath: "/Users/test/SelectedFolder")
        await store.send(.outputFolderSelected(testURL)) {
            $0.outputFolder = testURL
        }
    }
    
    func testOutputSizeValidation() async throws {
        // Given
        let store = TestStore<SettingsState, SettingsAction>(
            initialState: SettingsState()
        ) {
            SettingsReducer()
        } withDependencies: {
            $0.userDefaults = .testValue
        }
        
        // When - Set an output size with values outside the allowed range
        await store.send(.setOutputSize(.custom(width: 3000, height: 3000))) {
            // Then - Values should be clamped to the allowed range
            $0.outputSize = .custom(width: 2048, height: 2048)
        }
        
        // When - Set an output size with negative values
        await store.send(.setOutputSize(.custom(width: -10, height: -20))) {
            // Then - Values should be clamped to the minimum allowed
            $0.outputSize = .custom(width: 1, height: 1)
        }
    }
}