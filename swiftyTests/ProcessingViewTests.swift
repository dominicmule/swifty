//
//  ProcessingViewTests.swift
//  swiftyTests
//
//  Created by Dominic Mule on 13/08/2025.
//

import XCTest
import SwiftUI
import ComposableArchitecture
@testable import swifty

final class ProcessingViewTests: XCTestCase {
    
    func testProcessingViewHiddenWhenNotProcessing() {
        // Given
        let store = TestStore<ProcessingState, Any>(initialState: ProcessingState()) {
            EmptyReducer()
        }
        
        // Then
        XCTAssertFalse(store.state.isProcessing)
        XCTAssertTrue(store.state.processedFiles.isEmpty)
        XCTAssertTrue(store.state.errors.isEmpty)
    }
    
    func testProcessingViewVisibleWhenProcessing() {
        // Given
        let store = TestStore<ProcessingState, Any>(
            initialState: ProcessingState(
                isProcessing: true,
                currentFile: "test.png",
                progress: 0.5
            )
        ) {
            EmptyReducer()
        }
        
        // Then
        XCTAssertTrue(store.state.isProcessing)
        XCTAssertEqual(store.state.currentFile, "test.png")
        XCTAssertEqual(store.state.progress, 0.5)
    }
    
    func testProcessingViewShowsCompletedFiles() {
        // Given
        let processedFile = ProcessedFile(
            originalURL: URL(fileURLWithPath: "/test/input.png"),
            outputURL: URL(fileURLWithPath: "/test/output/input.imageset"),
            processingTime: 1.5
        )
        
        let store = TestStore<ProcessingState, Any>(
            initialState: ProcessingState(
                isProcessing: false,
                progress: 1.0,
                processedFiles: [processedFile]
            )
        ) {
            EmptyReducer()
        }
        
        // Then
        XCTAssertFalse(store.state.isProcessing)
        XCTAssertEqual(store.state.processedFiles.count, 1)
        XCTAssertEqual(store.state.processedFiles.first?.originalURL.lastPathComponent, "input.png")
    }
    
    func testProcessingViewShowsErrors() {
        // Given
        let error = ProcessingError(
            file: URL(fileURLWithPath: "/test/failed.png"),
            message: "Background removal failed",
            underlyingError: "Core Image error",
            stage: .backgroundRemoval
        )
        
        let store = TestStore<ProcessingState, Any>(
            initialState: ProcessingState(
                isProcessing: false,
                errors: [error]
            )
        ) {
            EmptyReducer()
        }
        
        // Then
        XCTAssertFalse(store.state.isProcessing)
        XCTAssertEqual(store.state.errors.count, 1)
        XCTAssertEqual(store.state.errors.first?.message, "Background removal failed")
    }
    
    func testRetryFailedFileAction() async throws {
        // Given
        let error = ProcessingError(
            file: URL(fileURLWithPath: "/test/failed.png"),
            message: "Processing failed",
            underlyingError: nil,
            stage: .loading
        )
        
        let store = TestStore(
            initialState: ProcessingState(errors: [error])
        ) {
            ProcessingReducer()
        } withDependencies: {
            $0.imageProcessing = .testValue
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
        }
        
        // When & Then
        await store.send(.retryFailedFile(error)) {
            $0.errors.removeAll()
        }
    }
    
    func testRetryAllFailedFilesAction() async throws {
        // Given
        let error1 = ProcessingError(
            file: URL(fileURLWithPath: "/test/failed1.png"),
            message: "Processing failed",
            underlyingError: nil,
            stage: .loading
        )
        let error2 = ProcessingError(
            file: URL(fileURLWithPath: "/test/failed2.png"),
            message: "Processing failed",
            underlyingError: nil,
            stage: .loading
        )
        
        let store = TestStore(
            initialState: ProcessingState(errors: [error1, error2])
        ) {
            ProcessingReducer()
        } withDependencies: {
            $0.imageProcessing = .testValue
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
        }
        
        // When & Then
        await store.send(.retryAllFailedFiles) {
            $0.errors = []
            $0.isProcessing = true
            $0.totalFiles = 0
        }
    }
    
    func testResetProcessingAction() async throws {
        // Given
        let processedFile = ProcessedFile(
            originalURL: URL(fileURLWithPath: "/test/input.png"),
            outputURL: URL(fileURLWithPath: "/test/output/input.imageset"),
            processingTime: 1.0
        )
        
        let store = TestStore(
            initialState: ProcessingState(
                processedFiles: [processedFile],
                errors: []
            )
        ) {
            ProcessingReducer()
        } withDependencies: {
            $0.imageProcessing = .testValue
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
        }
        
        // When & Then
        await store.send(.resetProcessing) {
            $0.isProcessing = false
            $0.currentFile = nil
            $0.progress = 0.0
            $0.processedFiles = []
            $0.errors = []
            $0.totalFiles = 0
        }
    }
    
    func testProgressDisplay() {
        // Given
        let store = TestStore<ProcessingState, Any>(
            initialState: ProcessingState(
                isProcessing: true,
                progress: 0.75
            )
        ) {
            EmptyReducer()
        }
        
        // Then
        XCTAssertEqual(store.state.progress, 0.75)
        XCTAssertTrue(store.state.isProcessing)
    }
    
    func testCurrentFileDisplay() {
        // Given
        let store = TestStore<ProcessingState, Any>(
            initialState: ProcessingState(
                isProcessing: true,
                currentFile: "processing-icon.png"
            )
        ) {
            EmptyReducer()
        }
        
        // Then
        XCTAssertEqual(store.state.currentFile, "processing-icon.png")
    }
    
    func testUpdateProgressAction() async throws {
        // Given
        let store = TestStore(
            initialState: ProcessingState(
                isProcessing: true,
                progress: 0.0
            )
        ) {
            ProcessingReducer()
        } withDependencies: {
            $0.imageProcessing = .testValue
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
        }
        
        // When & Then
        await store.send(.updateProgress(0.5)) {
            $0.progress = 0.5
        }
    }
    
    func testProcessingCompletedAction() async throws {
        // Given
        let store = TestStore(
            initialState: ProcessingState(
                isProcessing: true,
                currentFile: "test.png",
                progress: 0.9
            )
        ) {
            ProcessingReducer()
        } withDependencies: {
            $0.imageProcessing = .testValue
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
        }
        
        // When & Then
        await store.send(.processingCompleted) {
            $0.isProcessing = false
            $0.currentFile = nil
            $0.progress = 1.0
        }
    }
}
