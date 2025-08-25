//
//  EndToEndWorkflowTests.swift
//  swiftyTests
//
//  Created by Dominic Mule on 13/08/2025.
//

import XCTest
import ComposableArchitecture
import AppKit
@testable import swifty

@MainActor
class EndToEndWorkflowTests: XCTestCase {
    
    // MARK: - Complete Workflow Tests
    
    func testCompleteWorkflow_SingleFile() async throws {
        // Given - Create test image and dependencies
        let testImage = createTestImage()
        let testURL = createTestImageFile(testImage)
        let outputFolder = FileManager.default.temporaryDirectory
        
        // Create test store with controlled dependencies
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            // Configure mock dependencies
            $0.userDefaults = UserDefaultsClient(
                setOutputColor: { _ in },
                getOutputColor: { .white },
                setOutputSize: { _ in },
                getOutputSize: { .original },
                setOutputFolder: { _ in },
                getOutputFolder: { outputFolder }
            )
            
            $0.imageProcessing = ImageProcessingClient(
                removeBackground: { image in
                    // Simple mock that returns the original image
                    return image
                },
                convertToMonochrome: { image, color in
                    // Simple mock that returns the original image
                    return image
                },
                generateResolutions: { image, baseSize in
                    // Generate test variants
                    return [
                        ResolutionVariant(scale: 1, image: image, filename: "icon.png"),
                        ResolutionVariant(scale: 2, image: image, filename: "icon@2x.png"),
                        ResolutionVariant(scale: 3, image: image, filename: "icon@3x.png")
                    ]
                }
            )
            
            $0.fileManager = FileManagerClient(
                validatePNGFiles: { urls in urls },
                createAssetFolder: { name, directory in
                    let folderURL = directory.appendingPathComponent("\(name).imageset")
                    try? FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
                    return folderURL
                },
                saveResolutions: { _, _ in }
            )
            
            $0.assetCreator = AssetCreatorClient(
                createImageSet: { name, variants, directory in
                    let folderURL = directory.appendingPathComponent("\(name).imageset")
                    try? FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
                },
                generateContentsJSON: { _ in Data() }
            )
        }
        
        // When - Simulate complete workflow
        
        // Step 1: Load settings
        await store.send(.onAppear)
        
        await store.receive(.settings(.loadSettings)) {
            $0.settings.outputFolder = outputFolder
        }
        
        // Step 2: Drop file
        await store.send(.dropZone(.filesDropped([testURL]))) {
            $0.dropZone.isHighlighted = false
            $0.dropZone.draggedFiles = []
        }
        
        // Step 3: File validation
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
        
        // Step 4: Start processing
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
    
    func testCompleteWorkflow_MultipleFiles() async throws {
        // Given - Create multiple test images
        let imageCount = 3
        let testImages = (1...imageCount).map { _ in createTestImage() }
        let testURLs = testImages.enumerated().map { index, image in
            createTestImageFile(image, name: "test_\(index).png")
        }
        let outputFolder = FileManager.default.temporaryDirectory
        
        // Create test store with controlled dependencies
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            // Configure mock dependencies
            $0.userDefaults = UserDefaultsClient(
                setOutputColor: { _ in },
                getOutputColor: { .white },
                setOutputSize: { _ in },
                getOutputSize: { .original },
                setOutputFolder: { _ in },
                getOutputFolder: { outputFolder }
            )
            
            $0.imageProcessing = ImageProcessingClient(
                removeBackground: { image in image },
                convertToMonochrome: { image, color in image },
                generateResolutions: { image, baseSize in
                    [
                        ResolutionVariant(scale: 1, image: image, filename: "icon.png"),
                        ResolutionVariant(scale: 2, image: image, filename: "icon@2x.png"),
                        ResolutionVariant(scale: 3, image: image, filename: "icon@3x.png")
                    ]
                }
            )
            
            $0.fileManager = FileManagerClient(
                validatePNGFiles: { urls in urls },
                createAssetFolder: { name, directory in
                    let folderURL = directory.appendingPathComponent("\(name).imageset")
                    try? FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
                    return folderURL
                },
                saveResolutions: { _, _ in }
            )
            
            $0.assetCreator = AssetCreatorClient(
                createImageSet: { name, variants, directory in
                    let folderURL = directory.appendingPathComponent("\(name).imageset")
                    try? FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
                },
                generateContentsJSON: { _ in Data() }
            )
        }
        
        // When - Simulate workflow with multiple files
        
        // Step 1: Load settings
        await store.send(.onAppear)
        
        await store.receive(.settings(.loadSettings)) {
            $0.settings.outputFolder = outputFolder
        }
        
        // Step 2: Drop files
        await store.send(.dropZone(.filesDropped(testURLs))) {
            $0.dropZone.isHighlighted = false
            $0.dropZone.draggedFiles = []
        }
        
        // Step 3: Files validation
        await store.receive(.dropZone(.filesValidated(.init(
            acceptedFiles: testURLs,
            rejectedFiles: [],
            timestamp: store.state.dropZone.lastDropResult!.timestamp
        )))) {
            $0.dropZone.validationMessage = "✅ \(imageCount) PNG file(s) ready for processing"
            $0.dropZone.lastDropResult = .init(
                acceptedFiles: testURLs,
                rejectedFiles: [],
                timestamp: $0.dropZone.lastDropResult!.timestamp
            )
        }
        
        // Step 4: Start processing
        await store.receive(.processing(.startProcessing(testURLs))) {
            $0.processing.isProcessing = true
            $0.processing.progress = 0.0
            $0.processing.processedFiles = []
            $0.processing.errors = []
            $0.processing.totalFiles = imageCount
        }
        
        // Cleanup
        for url in testURLs {
            try? FileManager.default.removeItem(at: url)
        }
    }
    
    func testWorkflow_WithMixedValidAndInvalidFiles() async throws {
        // Given - Create test images with mixed valid and invalid types
        let pngURL = createTestImageFile(createTestImage())
        let jpgURL = URL(fileURLWithPath: "/test/photo.jpg")
        let testURLs = [pngURL, jpgURL]
        
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.fileManager = FileManagerClient(
                validatePNGFiles: { urls in
                    urls.filter { $0.pathExtension.lowercased() == "png" }
                },
                createAssetFolder: { _, _ in URL(fileURLWithPath: "/tmp") },
                saveResolutions: { _, _ in }
            )
            $0.imageProcessing = .testValue
            $0.assetCreator = .testValue
        }
        
        // When - Drop mixed files
        await store.send(.dropZone(.filesDropped(testURLs))) {
            $0.dropZone.isHighlighted = false
            $0.dropZone.draggedFiles = []
        }
        
        // Then - Only PNG files should be accepted
        await store.receive(.dropZone(.filesValidated(.init(
            acceptedFiles: [pngURL],
            rejectedFiles: [
                .init(url: jpgURL, reason: "Only PNG files are supported (found .jpg)")
            ],
            timestamp: store.state.dropZone.lastDropResult!.timestamp
        )))) {
            $0.dropZone.validationMessage = "⚠️ 1 PNG file(s) accepted, 1 file(s) rejected"
            $0.dropZone.lastDropResult = .init(
                acceptedFiles: [pngURL],
                rejectedFiles: [
                    .init(url: jpgURL, reason: "Only PNG files are supported (found .jpg)")
                ],
                timestamp: $0.dropZone.lastDropResult!.timestamp
            )
        }
        
        // Then - Only accepted files should be processed
        await store.receive(.processing(.startProcessing([pngURL]))) {
            $0.processing.isProcessing = true
            $0.processing.progress = 0.0
            $0.processing.processedFiles = []
            $0.processing.errors = []
            $0.processing.totalFiles = 1
        }
        
        // Cleanup
        try? FileManager.default.removeItem(at: pngURL)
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