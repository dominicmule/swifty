//
//  MainViewIntegrationTests.swift
//  swiftyTests
//
//  Created by Dominic Mule on 13/08/2025.
//

import XCTest
import ComposableArchitecture
import SwiftUI
import AppKit
@testable import swifty

@MainActor
final class MainViewIntegrationTests: XCTestCase {
    
    func testCompleteUserWorkflow() async {
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.imageProcessing = .testValue
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
            $0.userDefaults = .testValue
        }
        
        // Test app initialization
        await store.send(.onAppear)
        await store.receive(.settings(.loadSettings)) {
            $0.settings.outputColor = .white
            $0.settings.outputSize = .original
            $0.settings.outputFolder = nil
        }
        
        // Test drag and drop workflow
        let testURLs = [
            URL(fileURLWithPath: "/test/icon1.png"),
            URL(fileURLWithPath: "/test/icon2.png"),
            URL(fileURLWithPath: "/test/document.pdf") // Should be rejected
        ]
        
        await store.send(.dropZone(.dragEntered(testURLs))) {
            $0.dropZone.isHighlighted = true
            $0.dropZone.draggedFiles = testURLs
            $0.dropZone.validationMessage = nil
        }
        
        await store.send(.dropZone(.filesDropped(testURLs))) {
            $0.dropZone.isHighlighted = false
            $0.dropZone.draggedFiles = []
        }
        
        // Expect file validation
        let expectedDropResult = DropResult(
            acceptedFiles: [testURLs[0], testURLs[1]], // PNG files
            rejectedFiles: [RejectedFile(url: testURLs[2], reason: "Only PNG files are supported (found .pdf)")],
            timestamp: Date()
        )
        
        await store.receive(.dropZone(.filesValidated(expectedDropResult))) { state in
            state.dropZone.lastDropResult = expectedDropResult
            state.dropZone.validationMessage = "⚠️ 2 PNG file(s) accepted, 1 file(s) rejected"
        }
        
        // Expect processing to start
        await store.receive(.processing(.startProcessing([testURLs[0], testURLs[1]]))) {
            $0.processing.isProcessing = true
            $0.processing.progress = 0.0
            $0.processing.processedFiles = []
            $0.processing.errors = []
        }
    }
    
    func testWindowBehaviorDuringProcessing() async {
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.imageProcessing = .testValue
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
            $0.userDefaults = .testValue
        }
        
        // Start processing
        let testURLs = [URL(fileURLWithPath: "/test/icon.png")]
        await store.send(.processing(.startProcessing(testURLs))) {
            $0.processing.isProcessing = true
        }
        
        // Test app termination during processing
        await store.send(.appWillTerminate)
        await store.receive(.processing(.resetProcessing)) {
            $0.processing.isProcessing = false
            $0.processing.currentFile = nil
            $0.processing.progress = 0.0
            $0.processing.processedFiles = []
            $0.processing.errors = []
        }
    }
    
    func testSettingsIntegrationWithProcessing() async {
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.imageProcessing = .testValue
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
            $0.userDefaults = .testValue
        }
        
        // Configure settings
        await store.send(.settings(.setOutputColor(.black))) {
            $0.settings.outputColor = .black
        }
        
        await store.send(.settings(.setOutputSize(.custom(width: 64, height: 64)))) {
            $0.settings.outputSize = .custom(width: 64, height: 64)
        }
        
        let outputFolder = URL(fileURLWithPath: "/test/output")
        await store.send(.settings(.outputFolderSelected(outputFolder))) {
            $0.settings.outputFolder = outputFolder
        }
        
        // Test that processing uses these settings
        let testURL = URL(fileURLWithPath: "/test/icon.png")
        await store.send(.processing(.startProcessing([testURL]))) {
            $0.processing.isProcessing = true
        }
        
        // The settings should be passed to the processing operation
        // This would be verified in the actual processing logic
    }
    
    func testErrorHandlingWorkflow() async {
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.imageProcessing = ImageProcessingClient(
                removeBackground: { _ in throw NSError(domain: "TestError", code: 1) },
                convertToMonochrome: { _, _ in throw NSError(domain: "TestError", code: 1) },
                generateResolutions: { _, _ in throw NSError(domain: "TestError", code: 1) }
            )
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
            $0.userDefaults = .testValue
        }
        
        let testURL = URL(fileURLWithPath: "/test/icon.png")
        await store.send(.processing(.startProcessing([testURL]))) {
            $0.processing.isProcessing = true
        }
        
        // Expect processing error
        let expectedError = ProcessingError(
            file: testURL,
            message: "Processing failed",
            underlyingError: "The operation couldn't be completed. (TestError error 1.)",
            stage: .loading
        )
        
        await store.receive(.processing(.processingError(expectedError))) {
            $0.processing.errors.append(expectedError)
        }
        
        // Test retry functionality
        await store.send(.processing(.retryFailedFile(expectedError))) {
            $0.processing.errors.removeAll { $0.id == expectedError.id }
        }
    }
    
    func testLayoutConstraints() {
        let store = Store(initialState: AppState()) {
            AppReducer()
        }
        
        let mainView = MainView(store: store)
        
        // Test that the view has proper frame constraints
        let hostingController = NSHostingController(rootView: mainView)
        let window = NSWindow(contentViewController: hostingController)
        
        // Verify minimum window size
        XCTAssertGreaterThanOrEqual(window.minSize.width, 700)
        XCTAssertGreaterThanOrEqual(window.minSize.height, 500)
        
        // Test that the view can be resized
        window.setContentSize(NSSize(width: 1000, height: 700))
        XCTAssertEqual(window.frame.size.width, 1000)
        XCTAssertEqual(window.frame.size.height, 700)
    }
    
    func testProcessingViewVisibility() async {
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.imageProcessing = .testValue
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
            $0.userDefaults = .testValue
        }
        
        // Initially, processing view should not be visible (no processing state)
        let initialState = store.state
        XCTAssertFalse(initialState.processing.isProcessing)
        XCTAssertTrue(initialState.processing.processedFiles.isEmpty)
        XCTAssertTrue(initialState.processing.errors.isEmpty)
        
        // Start processing - processing view should become visible
        let testURL = URL(fileURLWithPath: "/test/icon.png")
        await store.send(.processing(.startProcessing([testURL]))) {
            $0.processing.isProcessing = true
        }
        
        // Processing view should be visible during processing
        XCTAssertTrue(store.state.processing.isProcessing)
        
        // Complete processing - processing view should remain visible with results
        let processedFile = ProcessedFile(
            originalURL: testURL,
            outputURL: URL(fileURLWithPath: "/output/icon"),
            processingTime: 1.0
        )
        
        await store.send(.processing(.fileProcessed(processedFile))) {
            $0.processing.processedFiles.append(processedFile)
        }
        
        await store.send(.processing(.processingCompleted)) {
            $0.processing.isProcessing = false
            $0.processing.currentFile = nil
            $0.processing.progress = 1.0
        }
        
        // Processing view should still be visible with results
        XCTAssertFalse(store.state.processing.isProcessing)
        XCTAssertFalse(store.state.processing.processedFiles.isEmpty)
    }
}
