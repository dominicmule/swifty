//
//  DropZoneViewTests.swift
//  swiftyTests
//
//  Created by Dominic Mule on 13/08/2025.
//

import XCTest
import ComposableArchitecture
@testable import swifty

@MainActor
final class DropZoneViewTests: XCTestCase {
    
    func testDragEntered() async throws {
        // Given
        let store = TestStore(initialState: DropZoneState()) {
            DropZoneReducer()
        } withDependencies: {
            $0.fileManager = .testValue
        }
        
        let testURLs = [URL(fileURLWithPath: "/test/file.png")]
        
        // When & Then
        await store.send(.dragEntered(testURLs)) {
            $0.isHighlighted = true
            $0.draggedFiles = testURLs
            $0.validationMessage = nil
        }
    }
    
    func testDragExited() async throws {
        // Given
        let store = TestStore(
            initialState: DropZoneState(
                isHighlighted: true,
                draggedFiles: [URL(fileURLWithPath: "/test/file.png")]
            )
        ) {
            DropZoneReducer()
        } withDependencies: {
            $0.fileManager = .testValue
        }
        
        // When & Then
        await store.send(.dragExited) {
            $0.isHighlighted = false
            $0.draggedFiles = []
        }
    }
    
    func testFilesDroppedWithValidPNGs() async throws {
        // Given
        let store = TestStore(initialState: DropZoneState()) {
            DropZoneReducer()
        } withDependencies: {
            $0.fileManager.validatePNGFiles = { urls in
                return urls.filter { $0.pathExtension.lowercased() == "png" }
            }
        }
        
        let pngURL = URL(fileURLWithPath: "/test/icon.png")
        let testURLs = [pngURL]
        
        // When & Then
        await store.send(.filesDropped(testURLs)) {
            $0.isHighlighted = false
            $0.draggedFiles = []
        }
        
        await store.receive(.filesValidated(.init(
            acceptedFiles: [pngURL],
            rejectedFiles: [],
            timestamp: store.state.lastDropResult!.timestamp
        ))) {
            $0.validationMessage = "✅ 1 PNG file(s) ready for processing"
            $0.lastDropResult = .init(
                acceptedFiles: [pngURL],
                rejectedFiles: [],
                timestamp: $0.lastDropResult!.timestamp
            )
        }
    }
    
    func testFilesDroppedWithMixedTypes() async throws {
        // Given
        let store = TestStore(initialState: DropZoneState()) {
            DropZoneReducer()
        } withDependencies: {
            $0.fileManager.validatePNGFiles = { urls in
                return urls.filter { $0.pathExtension.lowercased() == "png" }
            }
        }
        
        let pngURL = URL(fileURLWithPath: "/test/icon.png")
        let jpgURL = URL(fileURLWithPath: "/test/photo.jpg")
        let testURLs = [pngURL, jpgURL]
        
        // When & Then
        await store.send(.filesDropped(testURLs)) {
            $0.isHighlighted = false
            $0.draggedFiles = []
        }
        
        await store.receive(.filesValidated(.init(
            acceptedFiles: [pngURL],
            rejectedFiles: [
                .init(url: jpgURL, reason: "Only PNG files are supported (found .jpg)")
            ],
            timestamp: store.state.lastDropResult!.timestamp
        ))) {
            $0.validationMessage = "⚠️ 1 PNG file(s) accepted, 1 file(s) rejected"
            $0.lastDropResult = .init(
                acceptedFiles: [pngURL],
                rejectedFiles: [
                    .init(url: jpgURL, reason: "Only PNG files are supported (found .jpg)")
                ],
                timestamp: $0.lastDropResult!.timestamp
            )
        }
    }
    
    func testFilesDroppedWithOnlyInvalidTypes() async throws {
        // Given
        let store = TestStore(initialState: DropZoneState()) {
            DropZoneReducer()
        } withDependencies: {
            $0.fileManager.validatePNGFiles = { urls in
                return urls.filter { $0.pathExtension.lowercased() == "png" }
            }
        }
        
        let jpgURL = URL(fileURLWithPath: "/test/photo.jpg")
        let gifURL = URL(fileURLWithPath: "/test/animation.gif")
        let testURLs = [jpgURL, gifURL]
        
        // When & Then
        await store.send(.filesDropped(testURLs)) {
            $0.isHighlighted = false
            $0.draggedFiles = []
        }
        
        await store.receive(.filesValidated(.init(
            acceptedFiles: [],
            rejectedFiles: [
                .init(url: jpgURL, reason: "Only PNG files are supported (found .jpg)"),
                .init(url: gifURL, reason: "Only PNG files are supported (found .gif)")
            ],
            timestamp: store.state.lastDropResult!.timestamp
        ))) {
            $0.validationMessage = "❌ All 2 file(s) rejected - only PNG files are supported"
            $0.lastDropResult = .init(
                acceptedFiles: [],
                rejectedFiles: [
                    .init(url: jpgURL, reason: "Only PNG files are supported (found .jpg)"),
                    .init(url: gifURL, reason: "Only PNG files are supported (found .gif)")
                ],
                timestamp: $0.lastDropResult!.timestamp
            )
        }
    }
    
    func testFilesDroppedWithNoExtension() async throws {
        // Given
        let store = TestStore(initialState: DropZoneState()) {
            DropZoneReducer()
        } withDependencies: {
            $0.fileManager.validatePNGFiles = { urls in
                return urls.filter { $0.pathExtension.lowercased() == "png" }
            }
        }
        
        let noExtURL = URL(fileURLWithPath: "/test/file")
        let testURLs = [noExtURL]
        
        // When & Then
        await store.send(.filesDropped(testURLs)) {
            $0.isHighlighted = false
            $0.draggedFiles = []
        }
        
        await store.receive(.filesValidated(.init(
            acceptedFiles: [],
            rejectedFiles: [
                .init(url: noExtURL, reason: "File has no extension")
            ],
            timestamp: store.state.lastDropResult!.timestamp
        ))) {
            $0.validationMessage = "❌ All 1 file(s) rejected - only PNG files are supported"
            $0.lastDropResult = .init(
                acceptedFiles: [],
                rejectedFiles: [
                    .init(url: noExtURL, reason: "File has no extension")
                ],
                timestamp: $0.lastDropResult!.timestamp
            )
        }
    }
    
    func testClearValidationMessage() async throws {
        // Given
        let store = TestStore(
            initialState: DropZoneState(
                validationMessage: "Test message",
                lastDropResult: DropResult(
                    acceptedFiles: [],
                    rejectedFiles: [],
                    timestamp: Date()
                )
            )
        ) {
            DropZoneReducer()
        } withDependencies: {
            $0.fileManager = .testValue
        }
        
        // When & Then
        await store.send(.clearValidationMessage) {
            $0.validationMessage = nil
            $0.lastDropResult = nil
        }
    }
}

// MARK: - Integration Tests with App Reducer
@MainActor
final class DropZoneIntegrationTests: XCTestCase {
    
    func testValidatedFilesStartProcessing() async throws {
        // Given
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.fileManager = .testValue
            $0.imageProcessing = .testValue
            $0.assetCreator = .testValue
        }
        
        let pngURL = URL(fileURLWithPath: "/test/icon.png")
        let dropResult = DropResult(
            acceptedFiles: [pngURL],
            rejectedFiles: [],
            timestamp: Date()
        )
        
        // When & Then
        await store.send(.dropZone(.filesValidated(dropResult)))
        
        await store.receive(.processing(.startProcessing([pngURL]))) {
            $0.processing.isProcessing = true
            $0.processing.progress = 0.0
            $0.processing.processedFiles = []
            $0.processing.errors = []
            $0.processing.totalFiles = 1
        }
    }
    
    func testNoProcessingForRejectedFiles() async throws {
        // Given
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.fileManager = .testValue
            $0.imageProcessing = .testValue
            $0.assetCreator = .testValue
        }
        
        let jpgURL = URL(fileURLWithPath: "/test/photo.jpg")
        let dropResult = DropResult(
            acceptedFiles: [],
            rejectedFiles: [RejectedFile(url: jpgURL, reason: "Only PNG files are supported")],
            timestamp: Date()
        )
        
        // When & Then
        await store.send(.dropZone(.filesValidated(dropResult)))
        
        // No processing should start for rejected files
        // The test passes if no additional actions are received
    }
}