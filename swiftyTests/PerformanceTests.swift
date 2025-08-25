//
//  PerformanceTests.swift
//  swiftyTests
//
//  Created by Dominic Mule on 13/08/2025.
//

import XCTest
import ComposableArchitecture
import AppKit
@testable import swifty

final class PerformanceTests: XCTestCase {
    
    private var tempDirectory: URL!
    private var outputDirectory: URL!
    
    override func setUpWithError() throws {
        super.setUp()
        
        tempDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("SwiftyPerformanceTests")
            .appendingPathComponent(UUID().uuidString)
        
        outputDirectory = tempDirectory.appendingPathComponent("Output")
        
        try FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
    }
    
    override func tearDownWithError() throws {
        if let tempDirectory = tempDirectory {
            try? FileManager.default.removeItem(at: tempDirectory)
        }
        super.tearDown()
    }
    
    // MARK: - Batch Processing Performance
    
    func testSmallBatchProcessingPerformance() async throws {
        // Given: Small batch of files (typical user scenario)
        let batchSize = 5
        let testFiles = try createTestPNGFiles(count: batchSize, size: CGSize(width: 64, height: 64))
        
        // When: Measure processing time
        let startTime = Date()
        let results = try await processBatchWithLiveServices(testFiles)
        let processingTime = Date().timeIntervalSince(startTime)
        
        // Then: Verify performance expectations
        XCTAssertLessThan(processingTime, 15.0, "Small batch processing took too long: \(processingTime)s")
        
        let averageTimePerFile = processingTime / Double(batchSize)
        XCTAssertLessThan(averageTimePerFile, 3.0, "Average processing time per file too high: \(averageTimePerFile)s")
        
        // Verify all files were processed
        XCTAssertEqual(results.processedFiles.count + results.errors.count, batchSize)
        
        print("✅ Small batch (\(batchSize) files): \(processingTime)s total, \(averageTimePerFile)s per file")
    }
    
    func testMediumBatchProcessingPerformance() async throws {
        // Given: Medium batch of files
        let batchSize = 15
        let testFiles = try createTestPNGFiles(count: batchSize, size: CGSize(width: 128, height: 128))
        
        // When: Measure processing time
        let startTime = Date()
        let results = try await processBatchWithLiveServices(testFiles)
        let processingTime = Date().timeIntervalSince(startTime)
        
        // Then: Verify performance expectations
        XCTAssertLessThan(processingTime, 45.0, "Medium batch processing took too long: \(processingTime)s")
        
        let averageTimePerFile = processingTime / Double(batchSize)
        XCTAssertLessThan(averageTimePerFile, 3.0, "Average processing time per file too high: \(averageTimePerFile)s")
        
        // Verify all files were processed
        XCTAssertEqual(results.processedFiles.count + results.errors.count, batchSize)
        
        print("✅ Medium batch (\(batchSize) files): \(processingTime)s total, \(averageTimePerFile)s per file")
    }
    
    func testLargeBatchProcessingPerformance() async throws {
        // Given: Large batch of files (stress test)
        let batchSize = 30
        let testFiles = try createTestPNGFiles(count: batchSize, size: CGSize(width: 64, height: 64))
        
        // When: Measure processing time
        let startTime = Date()
        let results = try await processBatchWithLiveServices(testFiles)
        let processingTime = Date().timeIntervalSince(startTime)
        
        // Then: Verify performance expectations
        XCTAssertLessThan(processingTime, 90.0, "Large batch processing took too long: \(processingTime)s")
        
        let averageTimePerFile = processingTime / Double(batchSize)
        XCTAssertLessThan(averageTimePerFile, 3.0, "Average processing time per file too high: \(averageTimePerFile)s")
        
        // Verify all files were processed
        XCTAssertEqual(results.processedFiles.count + results.errors.count, batchSize)
        
        print("✅ Large batch (\(batchSize) files): \(processingTime)s total, \(averageTimePerFile)s per file")
    }
    
    // MARK: - Memory Performance Tests
    
    func testMemoryUsageWithLargeImages() async throws {
        // Given: Large images that could cause memory issues
        let imageCount = 8
        let testFiles = try createTestPNGFiles(count: imageCount, size: CGSize(width: 512, height: 512))
        
        // When: Process large images
        let startTime = Date()
        let results = try await processBatchWithLiveServices(testFiles)
        let processingTime = Date().timeIntervalSince(startTime)
        
        // Then: Should complete without memory issues
        XCTAssertEqual(results.processedFiles.count + results.errors.count, imageCount)
        XCTAssertLessThan(processingTime, 60.0, "Large image processing took too long: \(processingTime)s")
        
        print("✅ Large images (\(imageCount) files): \(processingTime)s total")
    }
    
    func testMemoryUsageWithManySmallImages() async throws {
        // Given: Many small images to test memory accumulation
        let imageCount = 50
        let testFiles = try createTestPNGFiles(count: imageCount, size: CGSize(width: 32, height: 32))
        
        // When: Process many small images
        let startTime = Date()
        let results = try await processBatchWithLiveServices(testFiles)
        let processingTime = Date().timeIntervalSince(startTime)
        
        // Then: Should complete efficiently
        XCTAssertEqual(results.processedFiles.count + results.errors.count, imageCount)
        XCTAssertLessThan(processingTime, 120.0, "Many small images processing took too long: \(processingTime)s")
        
        let averageTimePerFile = processingTime / Double(imageCount)
        XCTAssertLessThan(averageTimePerFile, 2.5, "Average time per small image too high: \(averageTimePerFile)s")
        
        print("✅ Many small images (\(imageCount) files): \(processingTime)s total, \(averageTimePerFile)s per file")
    }
    
    // MARK: - Concurrency Performance Tests
    
    func testConcurrencyEfficiency() async throws {
        // Given: Files that can benefit from concurrent processing
        let fileCount = 12
        let testFiles = try createTestPNGFiles(count: fileCount, size: CGSize(width: 128, height: 128))
        
        // When: Process with concurrency (using live services which should use concurrency)
        let concurrentStartTime = Date()
        let concurrentResults = try await processBatchWithLiveServices(testFiles)
        let concurrentTime = Date().timeIntervalSince(concurrentStartTime)
        
        // Process sequentially for comparison
        let sequentialStartTime = Date()
        let sequentialResults = try await processBatchSequentially(testFiles)
        let sequentialTime = Date().timeIntervalSince(sequentialStartTime)
        
        // Then: Concurrent processing should be faster
        XCTAssertLessThan(concurrentTime, sequentialTime * 0.8, 
                         "Concurrent processing (\(concurrentTime)s) should be significantly faster than sequential (\(sequentialTime)s)")
        
        // Both should process the same number of files
        XCTAssertEqual(concurrentResults.processedFiles.count + concurrentResults.errors.count, fileCount)
        XCTAssertEqual(sequentialResults.processedFiles.count + sequentialResults.errors.count, fileCount)
        
        print("✅ Concurrency test: Concurrent \(concurrentTime)s vs Sequential \(sequentialTime)s")
        print("📈 Speedup: \(sequentialTime / concurrentTime)x")
    }
    
    func testConcurrencyLimits() async throws {
        // Given: Many files to test concurrency limits
        let fileCount = 20
        let testFiles = try createTestPNGFiles(count: fileCount, size: CGSize(width: 64, height: 64))
        
        var maxConcurrentOperations = 0
        var currentConcurrentOperations = 0
        let operationCountLock = NSLock()
        
        // Create a custom image processing client that tracks concurrency
        let trackingImageProcessing = ImageProcessingClient(
            removeBackground: { image in
                operationCountLock.lock()
                currentConcurrentOperations += 1
                maxConcurrentOperations = max(maxConcurrentOperations, currentConcurrentOperations)
                operationCountLock.unlock()
                
                // Simulate processing time
                try await Task.sleep(nanoseconds: 50_000_000) // 50ms
                
                operationCountLock.lock()
                currentConcurrentOperations -= 1
                operationCountLock.unlock()
                
                return image
            },
            convertToMonochrome: { image, _ in image },
            generateResolutions: { image, _ in
                [ResolutionVariant(scale: 1, image: image, filename: "test.png")]
            }
        )
        
        // When: Process files with tracking
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.imageProcessing = trackingImageProcessing
            $0.fileManager = .liveValue
            $0.assetCreator = .liveValue
            $0.userDefaults = createMockUserDefaults()
        }
        
        await store.send(.settings(.outputFolderSelected(outputDirectory))) {
            $0.settings.outputFolder = self.outputDirectory
        }
        
        await store.send(.processing(.startProcessing(testFiles))) {
            $0.processing.isProcessing = true
        }
        
        // Wait for completion - we'll receive fileProcessingStarted for each file
        for _ in 0..<fileCount {
            await store.receive { action in
                if case .processing(.fileProcessingStarted) = action {
                    return true
                }
                return false
            }
        }
        
        // Then receive completion events
        for _ in 0..<fileCount {
            await store.receive { action in
                if case .processing(.fileProcessed) = action {
                    return true
                } else if case .processing(.processingError) = action {
                    return true
                }
                return false
            }
        }
        
        // Then: Verify concurrency was limited appropriately
        XCTAssertLessThanOrEqual(maxConcurrentOperations, 5, "Too many concurrent operations: \(maxConcurrentOperations)")
        XCTAssertGreaterThan(maxConcurrentOperations, 1, "Should have some concurrency: \(maxConcurrentOperations)")
        
        print("📊 Max concurrent operations: \(maxConcurrentOperations)")
    }
    
    // MARK: - Individual Operation Performance
    
    func testImageProcessingStepPerformance() async throws {
        // Given: Test image
        let testImage = createTestImage(size: CGSize(width: 256, height: 256))
        let imageProcessing = CoreImageProcessingService()
        
        // When: Measure each processing step
        
        // Background removal
        let bgRemovalStart = Date()
        let backgroundRemoved = try await imageProcessing.removeBackground(from: testImage)
        let bgRemovalTime = Date().timeIntervalSince(bgRemovalStart)
        
        // Monochrome conversion
        let monochromeStart = Date()
        let monochrome = try await imageProcessing.convertToMonochrome(backgroundRemoved, color: .white)
        let monochromeTime = Date().timeIntervalSince(monochromeStart)
        
        // Resolution generation
        let resolutionStart = Date()
        let variants = try await imageProcessing.generateResolutions(monochrome, CGSize(width: 64, height: 64))
        let resolutionTime = Date().timeIntervalSince(resolutionStart)
        
        // Then: Verify individual step performance
        XCTAssertLessThan(bgRemovalTime, 2.0, "Background removal too slow: \(bgRemovalTime)s")
        XCTAssertLessThan(monochromeTime, 1.0, "Monochrome conversion too slow: \(monochromeTime)s")
        XCTAssertLessThan(resolutionTime, 1.0, "Resolution generation too slow: \(resolutionTime)s")
        
        XCTAssertEqual(variants.count, 3)
        
        print("⏱️ Processing steps: BG removal \(bgRemovalTime)s, Monochrome \(monochromeTime)s, Resolutions \(resolutionTime)s")
    }
    
    func testFileOperationPerformance() async throws {
        // Given: Test files and services
        let testFiles = try createTestPNGFiles(count: 10, size: CGSize(width: 64, height: 64))
        let fileManager = ConcreteFileManagerService()
        let assetCreator = ConcreteAssetCreatorService()
        
        // When: Measure file operations
        
        // File validation
        let validationStart = Date()
        let validFiles = fileManager.validatePNGFiles(testFiles)
        let validationTime = Date().timeIntervalSince(validationStart)
        
        // Asset creation (for one file)
        let testImage = createTestImage(size: CGSize(width: 64, height: 64))
        let variants = [ResolutionVariant(scale: 1, image: testImage, filename: "test.png")]
        
        let assetCreationStart = Date()
        try assetCreator.createImageSet(name: "perf-test", variants: variants, in: outputDirectory)
        let assetCreationTime = Date().timeIntervalSince(assetCreationStart)
        
        // Then: Verify file operation performance
        XCTAssertLessThan(validationTime, 0.5, "File validation too slow: \(validationTime)s")
        XCTAssertLessThan(assetCreationTime, 1.0, "Asset creation too slow: \(assetCreationTime)s")
        XCTAssertEqual(validFiles.count, testFiles.count)
        
        print("📁 File operations: Validation \(validationTime)s, Asset creation \(assetCreationTime)s")
    }
    
    // MARK: - Stress Tests
    
    func testStressTestWithMixedSizes() async throws {
        // Given: Mixed file sizes to stress test the system
        var testFiles: [URL] = []
        
        // Add small images
        testFiles += try createTestPNGFiles(count: 10, size: CGSize(width: 32, height: 32))
        
        // Add medium images
        testFiles += try createTestPNGFiles(count: 8, size: CGSize(width: 128, height: 128))
        
        // Add large images
        testFiles += try createTestPNGFiles(count: 5, size: CGSize(width: 256, height: 256))
        
        // When: Process mixed batch
        let startTime = Date()
        let results = try await processBatchWithLiveServices(testFiles)
        let processingTime = Date().timeIntervalSince(startTime)
        
        // Then: Should handle mixed sizes efficiently
        XCTAssertEqual(results.processedFiles.count + results.errors.count, testFiles.count)
        XCTAssertLessThan(processingTime, 120.0, "Mixed size processing took too long: \(processingTime)s")
        
        print("🔥 Stress test (\(testFiles.count) mixed files): \(processingTime)s")
    }
    
    // MARK: - Helper Methods
    
    private func createTestPNGFiles(count: Int, size: CGSize) throws -> [URL] {
        var files: [URL] = []
        
        for i in 0..<count {
            let filename = "perf_test_\(i)_\(Int(size.width))x\(Int(size.height)).png"
            let fileURL = tempDirectory.appendingPathComponent(filename)
            
            let image = createTestImage(size: size)
            let pngData = try createPNGData(from: image)
            try pngData.write(to: fileURL)
            
            files.append(fileURL)
        }
        
        return files
    }
    
    private func createTestImage(size: CGSize) -> NSImage {
        let image = NSImage(size: size)
        
        image.lockFocus()
        NSColor.blue.setFill()
        NSRect(origin: .zero, size: size).fill()
        image.unlockFocus()
        
        return image
    }
    
    private func createPNGData(from image: NSImage) throws -> Data {
        guard let tiffData = image.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData),
              let pngData = bitmapRep.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "TestError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to create PNG data"])
        }
        return pngData
    }
    
    private func createMockUserDefaults() -> UserDefaultsClient {
        return UserDefaultsClient(
            setOutputColor: { _ in },
            getOutputColor: { .white },
            setOutputSize: { _ in },
            getOutputSize: { .original },
            setOutputFolder: { _ in },
            getOutputFolder: { nil }
        )
    }
    
    private func processBatchWithLiveServices(_ files: [URL]) async throws -> (processedFiles: [ProcessedFile], errors: [ProcessingError]) {
        let store = TestStore(initialState: AppState()) {
            AppReducer()
        } withDependencies: {
            $0.imageProcessing = .liveValue
            $0.fileManager = .liveValue
            $0.assetCreator = .liveValue
            $0.userDefaults = createMockUserDefaults()
        }
        
        await store.send(.settings(.outputFolderSelected(outputDirectory))) {
            $0.settings.outputFolder = self.outputDirectory
        }
        
        await store.send(.processing(.startProcessing(files))) {
            $0.processing.isProcessing = true
        }
        
        // Wait for all files to complete - receive fileProcessingStarted for each file
        for _ in 0..<files.count {
            await store.receive { action in
                if case .processing(.fileProcessingStarted) = action {
                    return true
                }
                return false
            }
        }
        
        // Then receive completion events
        for _ in 0..<files.count {
            await store.receive { action in
                if case .processing(.fileProcessed) = action {
                    return true
                } else if case .processing(.processingError) = action {
                    return true
                }
                return false
            }
        }
        
        let finalState = store.state
        return (processedFiles: finalState.processing.processedFiles, errors: finalState.processing.errors)
    }
    
    private func processBatchSequentially(_ files: [URL]) async throws -> (processedFiles: [ProcessedFile], errors: [ProcessingError]) {
        // Create a sequential processing client (no concurrency)
        let sequentialImageProcessing = ImageProcessingClient(
            removeBackground: { image in
                let service = CoreImageProcessingService()
                return try await service.removeBackground(from: image)
            },
            convertToMonochrome: { image, color in
                let service = CoreImageProcessingService()
                return try await service.convertToMonochrome(image, color: color)
            },
            generateResolutions: { image, baseSize in
                let service = CoreImageProcessingService()
                return try await service.generateResolutions(image, baseSize)
            }
        )
        
        var processedFiles: [ProcessedFile] = []
        var errors: [ProcessingError] = []
        
        let settings = SettingsState(outputFolder: outputDirectory)
        let fileManager = ConcreteFileManagerService()
        let assetCreator = ConcreteAssetCreatorService()
        
        // Process files one by one
        for file in files {
            do {
                let startTime = Date()
                
                guard let image = NSImage(contentsOf: file) else {
                    errors.append(ProcessingError(
                        file: file,
                        message: "Failed to load image",
                        underlyingError: nil,
                        stage: .loading
                    ))
                    continue
                }
                
                let backgroundRemoved = try await sequentialImageProcessing.removeBackground(image)
                let monochrome = try await sequentialImageProcessing.convertToMonochrome(backgroundRemoved, settings.outputColor)
                
                let baseSize: CGSize
                switch settings.outputSize {
                case .original:
                    baseSize = image.size
                case .custom(let width, let height):
                    baseSize = CGSize(width: width, height: height)
                }
                
                let variants = try await sequentialImageProcessing.generateResolutions(monochrome, baseSize)
                
                let assetName = file.deletingPathExtension().lastPathComponent
                try assetCreator.createImageSet(name: assetName, variants: variants, in: outputDirectory)
                
                let assetFolderURL = outputDirectory.appendingPathComponent("\(assetName).imageset")
                let processingTime = Date().timeIntervalSince(startTime)
                
                processedFiles.append(ProcessedFile(
                    originalURL: file,
                    outputURL: assetFolderURL,
                    processingTime: processingTime
                ))
                
            } catch {
                errors.append(ProcessingError(
                    file: file,
                    message: "Processing failed",
                    underlyingError: error.localizedDescription,
                    stage: .loading
                ))
            }
        }
        
        return (processedFiles: processedFiles, errors: errors)
    }
}

// MARK: - Performance Measurement Extensions
extension PerformanceTests {
    
    func measureAsync<T>(_ operation: () async throws -> T) async rethrows -> (result: T, time: TimeInterval) {
        let startTime = Date()
        let result = try await operation()
        let time = Date().timeIntervalSince(startTime)
        return (result: result, time: time)
    }
}
