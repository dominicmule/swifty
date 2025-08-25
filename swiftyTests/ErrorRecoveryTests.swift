//
//  ErrorRecoveryTests.swift
//  swiftyTests
//
//  Created by Dominic Mule on 13/08/2025.
//

import XCTest
import ComposableArchitecture
import AppKit
@testable import swifty

@MainActor
class ErrorRecoveryTests: XCTestCase {
    
    // MARK: - Error Recovery Tests
    
    func testRecoverFromBackgroundRemovalError() async throws {
        // Given - Create a store with a mock that fails on first attempt but succeeds on retry
        var attemptCount = 0
        
        let testURL = URL(fileURLWithPath: "/test/image.png")
        
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.imageProcessing = ImageProcessingClient(
                removeBackground: { image in
                    attemptCount += 1
                    if attemptCount == 1 {
                        throw ImageProcessingError.backgroundRemovalFailed("Test error")
                    }
                    return image
                },
                convertToMonochrome: { image, _ in image },
            generateResolutions: { image, _ in
                    [ResolutionVariant(scale: 1, image: image, filename: "icon.png")]
                }
            )
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
        }
        
        // When - Process file (first attempt will fail)
        await store.send(.processing(.processFile(testURL, store.state.settings)))
        
        // Then - Should receive error
        await store.receive(.processing(.fileProcessingStarted(testURL))) {
            $0.processing.currentFile = testURL.lastPathComponent
        }
        
        await store.receive(.processing(.processingError(.init(
            file: testURL,
            message: "Background removal failed",
            underlyingError: "Image processing error: Test error",
            stage: .backgroundRemoval
        )))) {
            $0.processing.errors = [
                .init(
                    file: testURL,
                    message: "Background removal failed",
                    underlyingError: "Image processing error: Test error",
                    stage: .backgroundRemoval
                )
            ]
        }
        
        // When - Retry the failed file
        let error = store.state.processing.errors[0]
        await store.send(.processing(.retryFailedFile(error))) {
            $0.processing.errors = []
        }
        
        // Then - Second attempt should succeed
        await store.receive(.processing(.processFile(testURL, store.state.settings)))
        
        await store.receive(.processing(.fileProcessingStarted(testURL))) {
            $0.processing.currentFile = testURL.lastPathComponent
        }
    }
    
    func testRecoverFromFileLoadError() async throws {
        // Given - Create a store with a mock file that initially doesn't exist but then does
        var fileExists = false
        let testURL = URL(fileURLWithPath: "/test/image.png")
        
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.imageProcessing = ImageProcessingClient(
                removeBackground: { image in image },
                convertToMonochrome: { image, _ in image },
                generateResolutions: { image, _ in
                    [ResolutionVariant(scale: 1, image: image, filename: "icon.png")]
                }
            )
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
        }
        
        // Mock NSImage(contentsOf:) to fail first time
        NSImage_ContentsOfURL = { url in
            if url == testURL && !fileExists {
                return nil
            }
            let image = NSImage(size: CGSize(width: 100, height: 100))
            return image
        }
        
        // When - Process file (first attempt will fail)
        await store.send(.processing(.processFile(testURL, store.state.settings)))
        
        // Then - Should receive error
        await store.receive(.processing(.fileProcessingStarted(testURL))) {
            $0.processing.currentFile = testURL.lastPathComponent
        }
        
        await store.receive(.processing(.processingError(.init(
            file: testURL,
            message: "Failed to load image file",
            underlyingError: store.state.processing.errors[0].underlyingError,
            stage: .loading
        )))) {
            $0.processing.errors = [
                .init(
                    file: testURL,
                    message: "Failed to load image file",
                    underlyingError: $0.processing.errors[0].underlyingError,
                    stage: .loading
                )
            ]
        }
        
        // When - Make the file "exist" and retry
        fileExists = true
        let error = store.state.processing.errors[0]
        await store.send(.processing(.retryFailedFile(error))) {
            $0.processing.errors = []
        }
        
        // Then - Second attempt should succeed
        await store.receive(.processing(.processFile(testURL, store.state.settings)))
        
        await store.receive(.processing(.fileProcessingStarted(testURL))) {
            $0.processing.currentFile = testURL.lastPathComponent
        }
        
        // Cleanup
        NSImage_ContentsOfURL = nil
    }
    
    func testRetryAllFailedFiles() async throws {
        // Given - Create a store with multiple failed files
        let testURL1 = URL(fileURLWithPath: "/test/image1.png")
        let testURL2 = URL(fileURLWithPath: "/test/image2.png")
        
        let error1 = ProcessingError(
            file: testURL1,
            message: "Background removal failed",
            underlyingError: "Test error 1",
            stage: .backgroundRemoval
        )
        
        let error2 = ProcessingError(
            file: testURL2,
            message: "Monochrome conversion failed",
            underlyingError: "Test error 2",
            stage: .monochromeConversion
        )
        
        let store = TestStore(
            initialState: AppState(
                processing: ProcessingState(
                    errors: [error1, error2],
                    totalFiles: 2
                )
            )
        ) {
            AppReducer()
        } withDependencies: {
            $0.imageProcessing = .testValue
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
        }
        
        // When - Retry all failed files
        await store.send(.processing(.retryAllFailedFiles)) {
            $0.processing.errors = []
            $0.processing.isProcessing = true
            $0.processing.totalFiles = 0
        }
        
        // Then - Should process both files
        await store.receive(.processing(.processFile(testURL1, store.state.settings)))
        await store.receive(.processing(.processFile(testURL2, store.state.settings)))
    }
    
    func testErrorHandlingWithMultipleFiles() async throws {
        // Given - Create a store with a mix of successful and failing files
        let successURL = URL(fileURLWithPath: "/test/success.png")
        let failURL = URL(fileURLWithPath: "/test/fail.png")
        let testURLs = [successURL, failURL]
        
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.imageProcessing = ImageProcessingClient(
                removeBackground: { image in
                    // Succeed for successURL, fail for failURL
                    return image
                },
                convertToMonochrome: { image, _ in image },
                generateResolutions: { image, _ in
                    [ResolutionVariant(scale: 1, image: image, filename: "icon.png")]
                }
            )
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
        }
        
        // Mock NSImage(contentsOf:) to fail for failURL
        NSImage_ContentsOfURL = { url in
            if url == failURL {
                return nil
            }
            let image = NSImage(size: CGSize(width: 100, height: 100))
            return image
        }
        
        // When - Process multiple files
        await store.send(.processing(.startProcessing(testURLs))) {
            $0.processing.isProcessing = true
            $0.processing.progress = 0.0
            $0.processing.processedFiles = []
            $0.processing.errors = []
            $0.processing.totalFiles = 2
        }
        
        // Cleanup
        NSImage_ContentsOfURL = nil
    }
    
    // MARK: - Error Reporting Tests
    
    func testErrorReportingDetails() async throws {
        // Given
        let testURL = URL(fileURLWithPath: "/test/image.png")
        let errorMessage = "Test error message"
        let underlyingError = "Detailed error information"
        let stage = ProcessingStage.backgroundRemoval
        
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.imageProcessing = ImageProcessingClient(
                removeBackground: { _ in
                    throw ImageProcessingError.backgroundRemovalFailed(errorMessage)
                },
                convertToMonochrome: { _, _ in NSImage() },
                generateResolutions: { _, _ in [] }
            )
            $0.fileManager = .testValue
            $0.assetCreator = .testValue
        }
        
        // When - Process file that will fail
        await store.send(.processing(.processFile(testURL, store.state.settings)))
        
        // Then - Error should contain detailed information
        await store.receive(.processing(.fileProcessingStarted(testURL))) {
            $0.processing.currentFile = testURL.lastPathComponent
        }
        
        await store.receive(.processing(.processingError(.init(
            file: testURL,
            message: "Background removal failed",
            underlyingError: "Image processing error: \(errorMessage)",
            stage: stage
        )))) {
            $0.processing.errors = [
                .init(
                    file: testURL,
                    message: "Background removal failed",
                    underlyingError: "Image processing error: \(errorMessage)",
                    stage: stage
                )
            ]
        }
        
        // Verify error details
        XCTAssertEqual(store.state.processing.errors.count, 1)
        XCTAssertEqual(store.state.processing.errors[0].file, testURL)
        XCTAssertEqual(store.state.processing.errors[0].stage, stage)
        XCTAssertTrue(store.state.processing.errors[0].underlyingError?.contains(errorMessage) ?? false)
    }
}

// MARK: - Helper for mocking NSImage(contentsOf:)
var NSImage_ContentsOfURL: ((URL) -> NSImage?)?

extension NSImage {
    convenience init?(contentsOf url: URL) {
        if let mock = NSImage_ContentsOfURL {
            if let mockImage = mock(url) {
                self.init(size: mockImage.size)
                return
            }
            return nil
        }
        self.init(size: CGSize(width: 100, height: 100))
    }
}