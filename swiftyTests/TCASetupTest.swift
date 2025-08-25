//
//  TCASetupTest.swift
//  swiftyTests
//
//  Created by Dominic Mule on 13/08/2025.
//

import XCTest
import ComposableArchitecture
@testable import swifty

final class TCASetupTest: XCTestCase {
    
    func testTCASetup() {
        // Create a store with the app reducer
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        }
        
        // Test initial state
        XCTAssertEqual(store.state.settings.outputColor, .white)
        XCTAssertEqual(store.state.settings.outputSize, .original)
        XCTAssertNil(store.state.settings.outputFolder)
        
        XCTAssertFalse(store.state.processing.isProcessing)
        XCTAssertEqual(store.state.processing.progress, 0.0)
        XCTAssertTrue(store.state.processing.processedFiles.isEmpty)
        XCTAssertTrue(store.state.processing.errors.isEmpty)
        XCTAssertEqual(store.state.processing.totalFiles, 0)
        
        XCTAssertFalse(store.state.dropZone.isHighlighted)
        XCTAssertTrue(store.state.dropZone.draggedFiles.isEmpty)
        XCTAssertNil(store.state.dropZone.validationMessage)
        XCTAssertNil(store.state.dropZone.lastDropResult)
    }
    
    func testReducerComposition() async throws {
        // This test verifies that the app reducer correctly composes the child reducers
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.userDefaults = .testValue
            $0.imageProcessing = .testValue
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
        }
        
        // Test that settings actions are correctly routed to the settings reducer
        await store.send(.settings(.setOutputColor(.black))) {
            $0.settings.outputColor = .black
        }
        
        // Test that processing actions are correctly routed to the processing reducer
        await store.send(.processing(.resetProcessing)) {
            // Processing state should already be at initial values, so no change
            $0.processing.isProcessing = false
            $0.processing.currentFile = nil
            $0.processing.progress = 0.0
            $0.processing.processedFiles = []
            $0.processing.errors = []
            $0.processing.totalFiles = 0
        }
        
        // Test that drop zone actions are correctly routed to the drop zone reducer
        let testURLs = [URL(fileURLWithPath: "/test/file.png")]
        await store.send(.dropZone(.dragEntered(testURLs))) {
            $0.dropZone.isHighlighted = true
            $0.dropZone.draggedFiles = testURLs
            $0.dropZone.validationMessage = nil
        }
    }
}