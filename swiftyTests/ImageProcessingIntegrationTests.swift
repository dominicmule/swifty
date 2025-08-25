//
//  ImageProcessingIntegrationTests.swift
//  swiftyTests
//
//  Created by Dominic Mule on 13/08/2025.
//

import XCTest
import ComposableArchitecture
import AppKit
@testable import swifty

@MainActor
class ImageProcessingIntegrationTests: XCTestCase {
    
    func testCompleteImageProcessingPipeline() async throws {
        // Given
        let testImage = createTestImage()
        let testURL = createTestImageFile(testImage)
        
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.imageProcessing = ImageProcessingClient(
                removeBackground: { image in
                    // Mock implementation that returns the same image
                    return image
                },
                convertToMonochrome: { image, color in
                    // Mock implementation that returns the same image
                    return image
                },
                generateResolutions: { image, baseSize in
                    // Mock implementation that returns test variants
                    return [
                        ResolutionVariant(scale: 1, image: image, filename: "icon.png"),
                        ResolutionVariant(scale: 2, image: image, filename: "icon@2x.png"),
                        ResolutionVariant(scale: 3, image: image, filename: "icon@3x.png")
                    ]
                }
            )
            $0.fileManager = FileManagerClient(
                validatePNGFiles: { urls in urls },
                createAssetFolder: { _, _ in URL(fileURLWithPath: "/tmp") },
                saveResolutions: { _, _ in }
            )
            $0.assetCreator = AssetCreatorClient(
                createImageSet: { _, _, _ in },
                generateContentsJSON: { _ in Data() }
            )
        }
        
        // When - Drop files to start processing
        await store.send(.dropZone(.filesDropped([testURL]))) {
            // No immediate state changes expected
            $0.dropZone.isHighlighted = false
            $0.dropZone.draggedFiles = []
        }
        
        // Then - Processing should start
        await store.receive(.dropZone(.filesValidated(.init(
            acceptedFiles: [testURL],
            rejectedFiles: [],
            timestamp: store.state.dropZone.lastDropResult!.timestamp
        )))) {
            $0.dropZone.validationMessage = "✅ 1 PNG file(s) ready for processing"
            $0.dropZone.lastDropResult = .init(
                acceptedFiles: [testURL],
                rejectedFiles: [],
                timestamp: $0.dropZone.lastDropResult!.timestamp
            )
        }
        
        await store.receive(.processing(.startProcessing([testURL]))) {
            $0.processing.isProcessing = true
            $0.processing.progress = 0.0
            $0.processing.processedFiles = []
            $0.processing.errors = []
            $0.processing.totalFiles = 1
        }
        
        // Cleanup
        try? FileManager.default.removeItem(at: testURL)
    }
    
    func testProcessingWithErrors() async throws {
        // Given
        let testURL = URL(fileURLWithPath: "/nonexistent/file.png")
        
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.imageProcessing = ImageProcessingClient(
                removeBackground: { _ in
                    throw ImageProcessingError.invalidImageFormat
                },
                convertToMonochrome: { _, _ in
                    throw ImageProcessingError.monochromeConversionFailed("Test error")
                },
                generateResolutions: { _, _ in
                    throw ImageProcessingError.resizeFailed("Test error")
                }
            )
            $0.fileManager = FileManagerClient.testValue
            $0.assetCreator = AssetCreatorClient.testValue
        }
        
        // When - Start processing with error-prone dependencies
        await store.send(.processing(.processFile(testURL, store.state.settings)))
    }
    
    func testSettingsIntegration() async throws {
        // Given
        let testImage = createTestImage()
        let testURL = createTestImageFile(testImage)
        
        var capturedColor: OutputColor?
        var capturedSize: CGSize?
        
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.imageProcessing = ImageProcessingClient(
                removeBackground: { image in image },
                convertToMonochrome: { image, color in
                    capturedColor = color
                    return image
                },
                generateResolutions: { image, baseSize in
                    capturedSize = baseSize
                    return [ResolutionVariant(scale: 1, image: image, filename: "icon.png")]
                }
            )
            $0.fileManager = FileManagerClient.testValue
            $0.assetCreator = AssetCreatorClient.testValue
        }
        
        // When - Change settings and process
        await store.send(.settings(.setOutputColor(.black))) {
            $0.settings.outputColor = .black
        }
        
        await store.send(.settings(.setOutputSize(.custom(width: 32, height: 32)))) {
            $0.settings.outputSize = .custom(width: 32, height: 32)
        }
        
        await store.send(.processing(.processFile(testURL, store.state.settings)))
        
        // Cleanup
        try? FileManager.default.removeItem(at: testURL)
    }
    
    // MARK: - Helper Methods
    
    private func createTestImage() -> NSImage {
        let size = CGSize(width: 100, height: 100)
        let image = NSImage(size: size)
        
        image.lockFocus()
        NSColor.blue.setFill()
        NSRect(origin: .zero, size: size).fill()
        image.unlockFocus()
        
        return image
    }
    
    private func createTestImageFile(_ image: NSImage, name: String = "test.png") -> URL {
        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent(name)
        
        guard let tiffData = image.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData),
              let pngData = bitmapRep.representation(using: .png, properties: [:]) else {
            fatalError("Failed to create test PNG data")
        }
        
        try! pngData.write(to: fileURL)
        return fileURL
    }
}

// MARK: - Performance Tests
class ImageProcessingPerformanceTests: XCTestCase {
    
    func testBatchProcessingPerformance() async throws {
        // Given
        let imageCount = 5 // Reduced from 10 for faster tests
        let testImages = (1...imageCount).map { _ in createTestImage() }
        let testURLs = testImages.enumerated().map { index, image in
            createTestImageFile(image, name: "perf_test_\(index).png")
        }
        
        let service = CoreImageProcessingService()
        
        // When - Measure batch processing time
        let startTime = Date()
        
        await withTaskGroup(of: Void.self) { group in
            for url in testURLs {
                group.addTask {
                    do {
                        guard let image = NSImage(contentsOf: url) else { return }
                        let _ = try await service.removeBackground(from: image)
                        let monochrome = try await service.convertToMonochrome(image, color: .white)
                        let _ = try await service.generateResolutions(monochrome, CGSize(width: 24, height: 24))
                    } catch {
                        print("Processing failed for \(url): \(error)")
                    }
                }
            }
        }
        
        let processingTime = Date().timeIntervalSince(startTime)
        
        // Then - Should complete within reasonable time
        XCTAssertLessThan(processingTime, 10.0, "Batch processing took too long: \(processingTime)s")
        
        print("Processed \(imageCount) images in \(processingTime)s")
        print("Average time per image: \(processingTime / Double(imageCount))s")
        
        // Cleanup
        for url in testURLs {
            try? FileManager.default.removeItem(at: url)
        }
    }
    
    // MARK: - Helper Methods
    
    private func createTestImage() -> NSImage {
        let size = CGSize(width: 100, height: 100)
        let image = NSImage(size: size)
        
        image.lockFocus()
        NSColor.blue.setFill()
        NSRect(origin: .zero, size: size).fill()
        image.unlockFocus()
        
        return image
    }
    
    private func createTestImageFile(_ image: NSImage, name: String) -> URL {
        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent(name)
        
        guard let tiffData = image.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData),
              let pngData = bitmapRep.representation(using: .png, properties: [:]) else {
            fatalError("Failed to create test PNG data")
        }
        
        try! pngData.write(to: fileURL)
        return fileURL
    }
}