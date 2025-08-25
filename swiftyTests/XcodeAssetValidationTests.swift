//
//  XcodeAssetValidationTests.swift
//  swiftyTests
//
//  Created by Dominic Mule on 13/08/2025.
//

import XCTest
import AppKit
@testable import swifty

final class XcodeAssetValidationTests: XCTestCase {
    
    private var tempDirectory: URL!
    private var outputDirectory: URL!
    
    override func setUpWithError() throws {
        super.setUp()
        
        tempDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("XcodeAssetValidation")
            .appendingPathComponent(UUID().uuidString)
        
        outputDirectory = tempDirectory.appendingPathComponent("Assets")
        
        try FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
    }
    
    override func tearDownWithError() throws {
        if let tempDirectory = tempDirectory {
            try? FileManager.default.removeItem(at: tempDirectory)
        }
        super.tearDown()
    }
    
    // MARK: - Asset Structure Validation
    
    func testAssetFolderStructureCompliance() throws {
        // Given: Create asset using the service
        let assetCreator = ConcreteAssetCreatorService()
        let testImage = createTestImage()
        let variants = [
            ResolutionVariant(scale: 1, image: testImage, filename: "icon.png"),
            ResolutionVariant(scale: 2, image: testImage, filename: "icon@2x.png"),
            ResolutionVariant(scale: 3, image: testImage, filename: "icon@3x.png")
        ]
        
        // When: Create image set
        try assetCreator.createImageSet(name: "test-icon", variants: variants, in: outputDirectory)
        
        // Then: Verify Xcode-compatible structure
        let assetFolder = outputDirectory.appendingPathComponent("test-icon.imageset")
        XCTAssertTrue(FileManager.default.fileExists(atPath: assetFolder.path))
        
        // Verify Contents.json
        let contentsJSON = assetFolder.appendingPathComponent("Contents.json")
        XCTAssertTrue(FileManager.default.fileExists(atPath: contentsJSON.path))
        
        let contentsData = try Data(contentsOf: contentsJSON)
        let contents = try JSONDecoder().decode(ContentsJSON.self, from: contentsData)
        
        // Validate Contents.json structure
        XCTAssertEqual(contents.images.count, 3)
        XCTAssertEqual(contents.info.version, 1)
        XCTAssertEqual(contents.info.author, "xcode")
        XCTAssertEqual(contents.properties?.templateRenderingIntent, "template")
        
        // Verify image entries
        let scales = contents.images.map { $0.scale }.sorted()
        XCTAssertEqual(scales, ["1x", "2x", "3x"])
        
        let filenames = contents.images.map { $0.filename }.sorted()
        XCTAssertEqual(filenames, ["icon.png", "icon@2x.png", "icon@3x.png"])
        
        // Verify all entries have universal idiom
        XCTAssertTrue(contents.images.allSatisfy { $0.idiom == "universal" })
    }
    
    func testContentsJSONValidation() throws {
        // Given: Create Contents.json using the service
        let assetCreator = ConcreteAssetCreatorService()
        let contentsData = assetCreator.createContentsJSON(for: "test-asset")
        
        // When: Parse the JSON
        let contents = try JSONDecoder().decode(ContentsJSON.self, from: contentsData)
        
        // Then: Verify all required fields are present and valid
        XCTAssertEqual(contents.images.count, 3)
        
        // Verify each image entry
        for imageInfo in contents.images {
            XCTAssertFalse(imageInfo.filename.isEmpty)
            XCTAssertEqual(imageInfo.idiom, "universal")
            XCTAssertTrue(["1x", "2x", "3x"].contains(imageInfo.scale))
        }
        
        // Verify info section
        XCTAssertEqual(contents.info.author, "xcode")
        XCTAssertEqual(contents.info.version, 1)
        
        // Verify properties section
        XCTAssertNotNil(contents.properties)
        XCTAssertEqual(contents.properties?.templateRenderingIntent, "template")
    }
    
    func testImageFileNamingConventions() throws {
        // Given: Various asset names
        let testCases = [
            ("simple-icon", ["simple-icon.png", "simple-icon@2x.png", "simple-icon@3x.png"]),
            ("icon_with_underscores", ["icon_with_underscores.png", "icon_with_underscores@2x.png", "icon_with_underscores@3x.png"]),
            ("IconWithCamelCase", ["IconWithCamelCase.png", "IconWithCamelCase@2x.png", "IconWithCamelCase@3x.png"]),
            ("icon123", ["icon123.png", "icon123@2x.png", "icon123@3x.png"])
        ]
        
        let assetCreator = ConcreteAssetCreatorService()
        let testImage = createTestImage()
        
        for (assetName, expectedFilenames) in testCases {
            let variants = [
                ResolutionVariant(scale: 1, image: testImage, filename: expectedFilenames[0]),
                ResolutionVariant(scale: 2, image: testImage, filename: expectedFilenames[1]),
                ResolutionVariant(scale: 3, image: testImage, filename: expectedFilenames[2])
            ]
            
            // When: Create asset
            try assetCreator.createImageSet(name: assetName, variants: variants, in: outputDirectory)
            
            // Then: Verify files exist with correct names
            let assetFolder = outputDirectory.appendingPathComponent("\(assetName).imageset")
            
            for filename in expectedFilenames {
                let fileURL = assetFolder.appendingPathComponent(filename)
                XCTAssertTrue(FileManager.default.fileExists(atPath: fileURL.path), 
                             "Missing file: \(filename) for asset: \(assetName)")
            }
        }
    }
    
    // MARK: - Template Image Configuration
    
    func testTemplateImageMetadata() throws {
        // Given: Create asset with template rendering
        let assetCreator = ConcreteAssetCreatorService()
        let testImage = createTestImage()
        let variants = [
            ResolutionVariant(scale: 1, image: testImage, filename: "template-icon.png")
        ]
        
        // When: Create image set
        try assetCreator.createImageSet(name: "template-icon", variants: variants, in: outputDirectory)
        
        // Then: Verify template rendering intent is set
        let assetFolder = outputDirectory.appendingPathComponent("template-icon.imageset")
        let contentsJSON = assetFolder.appendingPathComponent("Contents.json")
        
        let contentsData = try Data(contentsOf: contentsJSON)
        let contents = try JSONDecoder().decode(ContentsJSON.self, from: contentsData)
        
        XCTAssertNotNil(contents.properties)
        XCTAssertEqual(contents.properties?.templateRenderingIntent, "template")
    }
    
    func testImageResolutionScaling() async throws {
        // Given: Base image with known dimensions
        let baseSize = CGSize(width: 24, height: 24)
        let baseImage = createTestImage(size: baseSize)
        
        let imageProcessing = CoreImageProcessingService()
        
        // When: Generate resolutions
        let variants = try await imageProcessing.generateResolutions(baseImage, baseSize)
        
        // Then: Verify correct scaling
        XCTAssertEqual(variants.count, 3)
        
        let sortedVariants = variants.sorted { $0.scale < $1.scale }
        
        // @1x should match base size
        XCTAssertEqual(sortedVariants[0].scale, 1)
        XCTAssertEqual(sortedVariants[0].image.size.width, baseSize.width, accuracy: 1.0)
        XCTAssertEqual(sortedVariants[0].image.size.height, baseSize.height, accuracy: 1.0)
        
        // @2x should be double
        XCTAssertEqual(sortedVariants[1].scale, 2)
        XCTAssertEqual(sortedVariants[1].image.size.width, baseSize.width * 2, accuracy: 1.0)
        XCTAssertEqual(sortedVariants[1].image.size.height, baseSize.height * 2, accuracy: 1.0)
        
        // @3x should be triple
        XCTAssertEqual(sortedVariants[2].scale, 3)
        XCTAssertEqual(sortedVariants[2].image.size.width, baseSize.width * 3, accuracy: 1.0)
        XCTAssertEqual(sortedVariants[2].image.size.height, baseSize.height * 3, accuracy: 1.0)
    }
    
    // MARK: - Asset Import Simulation
    
    func testAssetCatalogImportSimulation() throws {
        // Given: Create multiple assets as would be generated by the app
        let assetCreator = ConcreteAssetCreatorService()
        let testImage = createTestImage()
        
        let assetNames = ["home-icon", "settings-icon", "profile-icon"]
        
        for assetName in assetNames {
            let variants = [
                ResolutionVariant(scale: 1, image: testImage, filename: "\(assetName).png"),
                ResolutionVariant(scale: 2, image: testImage, filename: "\(assetName)@2x.png"),
                ResolutionVariant(scale: 3, image: testImage, filename: "\(assetName)@3x.png")
            ]
            
            try assetCreator.createImageSet(name: assetName, variants: variants, in: outputDirectory)
        }
        
        // When: Simulate Xcode asset catalog validation
        let assetFolders = try FileManager.default.contentsOfDirectory(at: outputDirectory, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "imageset" }
        
        // Then: Verify all assets are valid
        XCTAssertEqual(assetFolders.count, 3)
        
        for assetFolder in assetFolders {
            // Verify Contents.json is valid
            let contentsJSON = assetFolder.appendingPathComponent("Contents.json")
            XCTAssertTrue(FileManager.default.fileExists(atPath: contentsJSON.path))
            
            let contentsData = try Data(contentsOf: contentsJSON)
            let contents = try JSONDecoder().decode(ContentsJSON.self, from: contentsData)
            
            // Verify all referenced images exist
            for imageInfo in contents.images {
                let imageFile = assetFolder.appendingPathComponent(imageInfo.filename)
                XCTAssertTrue(FileManager.default.fileExists(atPath: imageFile.path))
                
                // Verify image can be loaded
                let image = NSImage(contentsOf: imageFile)
                XCTAssertNotNil(image)
            }
        }
    }
    
    func testAssetCompatibilityWithDifferentXcodeVersions() throws {
        // Given: Create asset with current format
        let assetCreator = ConcreteAssetCreatorService()
        let contentsData = assetCreator.createContentsJSON(for: "compatibility-test")
        
        // When: Parse and validate JSON structure
        let contents = try JSONDecoder().decode(ContentsJSON.self, from: contentsData)
        
        // Then: Verify compatibility with Xcode asset catalog format
        
        // Version should be 1 (current standard)
        XCTAssertEqual(contents.info.version, 1)
        
        // Author should be "xcode" (standard)
        XCTAssertEqual(contents.info.author, "xcode")
        
        // Images array should have proper structure
        for imageInfo in contents.images {
            // Filename should not be empty
            XCTAssertFalse(imageInfo.filename.isEmpty)
            
            // Idiom should be "universal" for iOS/macOS compatibility
            XCTAssertEqual(imageInfo.idiom, "universal")
            
            // Scale should be valid
            XCTAssertTrue(["1x", "2x", "3x"].contains(imageInfo.scale))
        }
        
        // Properties should include template rendering intent
        XCTAssertNotNil(contents.properties)
        XCTAssertEqual(contents.properties?.templateRenderingIntent, "template")
    }
    
    // MARK: - Edge Cases and Error Handling
    
    func testAssetCreationWithSpecialCharacters() throws {
        // Given: Asset names with special characters
        let problematicNames = [
            "icon-with-dashes",
            "icon_with_underscores", 
            "icon.with.dots",
            "icon with spaces" // This should be handled gracefully
        ]
        
        let assetCreator = ConcreteAssetCreatorService()
        let testImage = createTestImage()
        
        for assetName in problematicNames {
            let variants = [
                ResolutionVariant(scale: 1, image: testImage, filename: "test.png")
            ]
            
            // When: Create asset (should not throw)
            XCTAssertNoThrow(try assetCreator.createImageSet(name: assetName, variants: variants, in: outputDirectory))
            
            // Then: Verify asset was created
            let expectedFolderName = assetName.replacingOccurrences(of: " ", with: "-") + ".imageset"
            let assetFolder = outputDirectory.appendingPathComponent(expectedFolderName)
            
            // Asset folder should exist (with sanitized name if necessary)
            let actualFolders = try FileManager.default.contentsOfDirectory(at: outputDirectory, includingPropertiesForKeys: nil)
                .filter { $0.lastPathComponent.contains(assetName.prefix(5)) } // Check prefix match
            
            XCTAssertFalse(actualFolders.isEmpty, "No asset folder found for: \(assetName)")
        }
    }
    
    func testLargeAssetHandling() throws {
        // Given: Large image asset
        let largeImage = createTestImage(size: CGSize(width: 1024, height: 1024))
        let assetCreator = ConcreteAssetCreatorService()
        
        let variants = [
            ResolutionVariant(scale: 1, image: largeImage, filename: "large-icon.png"),
            ResolutionVariant(scale: 2, image: largeImage, filename: "large-icon@2x.png"),
            ResolutionVariant(scale: 3, image: largeImage, filename: "large-icon@3x.png")
        ]
        
        // When: Create large asset
        XCTAssertNoThrow(try assetCreator.createImageSet(name: "large-icon", variants: variants, in: outputDirectory))
        
        // Then: Verify asset was created successfully
        let assetFolder = outputDirectory.appendingPathComponent("large-icon.imageset")
        XCTAssertTrue(FileManager.default.fileExists(atPath: assetFolder.path))
        
        // Verify all image files exist and are valid
        for variant in variants {
            let imageFile = assetFolder.appendingPathComponent(variant.filename)
            XCTAssertTrue(FileManager.default.fileExists(atPath: imageFile.path))
            
            let loadedImage = NSImage(contentsOf: imageFile)
            XCTAssertNotNil(loadedImage)
        }
    }
    
    // MARK: - Helper Methods
    
    private func createTestImage(size: CGSize = CGSize(width: 64, height: 64)) -> NSImage {
        let image = NSImage(size: size)
        
        image.lockFocus()
        NSColor.blue.setFill()
        NSRect(origin: .zero, size: size).fill()
        image.unlockFocus()
        
        return image
    }
}
