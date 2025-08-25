//
//  swiftyTests.swift
//  swiftyTests
//
//  Created by Dominic Mule on 13/08/2025.
//

import XCTest
import ComposableArchitecture
@testable import swifty

final class swiftyTests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    func testAppStateInitialization() throws {
        // Test that the app state initializes with correct default values
        let appState = AppState()
        
        XCTAssertEqual(appState.settings.outputColor, .white)
        XCTAssertEqual(appState.settings.outputSize, .original)
        XCTAssertNil(appState.settings.outputFolder)
        
        XCTAssertFalse(appState.processing.isProcessing)
        XCTAssertEqual(appState.processing.progress, 0.0)
        XCTAssertTrue(appState.processing.processedFiles.isEmpty)
        XCTAssertTrue(appState.processing.errors.isEmpty)
        
        XCTAssertFalse(appState.dropZone.isHighlighted)
        XCTAssertTrue(appState.dropZone.draggedFiles.isEmpty)
        XCTAssertNil(appState.dropZone.validationMessage)
    }
    
    func testTCAStoreCreation() throws {
        // Test that TCA store can be created successfully
        let store = Store(initialState: AppState()) {
            AppReducer()
        }
        
        let viewStore = ViewStore(store, observe: { $0 })
        
        XCTAssertEqual(viewStore.settings.outputColor, .white)
        XCTAssertFalse(viewStore.processing.isProcessing)
        XCTAssertFalse(viewStore.dropZone.isHighlighted)
    }

    func testBasicActionHandling() async throws {
        // Test basic action handling in the reducer
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.imageProcessing = .testValue
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
            $0.userDefaults = .testValue
        }
        
        // Test settings action
        await store.send(.settings(.setOutputColor(.black))) {
            $0.settings.outputColor = .black
        }
        
        // Test drop zone action
        let testURL = URL(fileURLWithPath: "/test/file.png")
        await store.send(.dropZone(.dragEntered([testURL]))) {
            $0.dropZone.isHighlighted = true
            $0.dropZone.draggedFiles = [testURL]
        }
    }

    func testPerformanceExample() throws {
        // This is an example of a performance test case.
        measure {
            // Test basic state creation performance
            let _ = AppState()
        }
    }
}
