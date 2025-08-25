//
//  AssetCreatorServiceTests.swift
//  swiftyTests
//
//  Created by Dominic Mule on 13/08/2025.
//

import XCTest
import AppKit
@testable import swifty

class AssetCreatorServiceTests: XCTestCase {
    var service: ConcreteAssetCreatorService!
    var tempDirectory: URL!
    
    override func setUp() {
        super.setUp()
        service = ConcreteAssetCreatorService()
        tempDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try! FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
    }
    
    override func tearDown() {
        try? FileManager.default.removeItem(at: tempDirectory)
        super.tearDown()
    }
    
    // MARK: - createImageSet Tests
    
    func testCreateImageSet_CreatesCorrectFolderStructure() throws {
        // Given
        let assetName = "TestIcon"
        let variants = createTestVariants()
        
        // When
        try service.createImageSet(name: assetName, variants: variants, in: tempDirectory)
        
        // Then
        let imageSetFolder = tempDirectory.appendingPathComponent("\(assetName).imageset")
        
        // Verify folder exists
        var isDirectory: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: imageSetFolder.path, isDirectory: &isDirectory)
        XCTAssertTrue(exists)
        XCTAssertTrue(isDirectory.boolValue)
    }
    
    func testCreateImageSet_CreatesCorrectImageFiles() throws {
        // Given
        let assetName = "TestIcon"
        let variants = createTestVariants()
        
        // When
        try service.createImageSet(name: assetName, variants: variants, in: tempDirectory)
        
        // Then
        let imageSetFolder = tempDirectory.appendingPathComponent("\(assetName).imageset")
        
        // Verify image files exist with correct naming
        let expectedFiles = [
            "\(assetName).png",
            "\(assetName)@2x.png",
            "\(assetName)@3x.png"
        ]
        
        for filename in expectedFiles {
            let fileURL = imageSetFolder.appendingPathComponent(filename)
            XCTAssertTrue(FileManager.default.fileExists(atPath: fileURL.path), "File \(filename) should exist")
            
            // Verify file is not empty
            let fileSize = try FileManager.default.attributesOfItem(atPath: fileURL.path)[.size] as! Int
            XCTAssertGreaterThan(fileSize, 0, "File \(filename) should not be empty")
        }
    }
    
    func testCreateImageSet_CreatesContentsJSON() throws {
        // Given
        let assetName = "TestIcon"
        let variants = createTestVariants()
        
        // When
        try service.createImageSet(name: assetName, variants: variants, in: tempDirectory)
        
        // Then
        let imageSetFolder = tempDirectory.appendingPathComponent("\(assetName).imageset")
        let contentsURL = imageSetFolder.appendingPathComponent("Contents.json")
        
        // Verify Contents.json exists
        XCTAssertTrue(FileManager.default.fileExists(atPath: contentsURL.path))
        
        // Verify Contents.json structure
        let contentsData = try Data(contentsOf: contentsURL)
        let contents = try JSONDecoder().decode(ContentsJSON.self, from: contentsData)
        
        // Check images array
        XCTAssertEqual(contents.images.count, 3)
        
        // Check first image entry
        let firstImage = contents.images[0]
        XCTAssertEqual(firstImage.filename, "\(assetName).png")
        XCTAssertEqual(firstImage.idiom, "universal")
        XCTAssertEqual(firstImage.scale, "1x")
        
        // Check template rendering intent
        XCTAssertNotNil(contents.properties)
        XCTAssertEqual(contents.properties?.templateRenderingIntent, "template")
        
        // Check info
        XCTAssertEqual(contents.info.author, "xcode")
        XCTAssertEqual(contents.info.version, 1)
    }
    
    // MARK: - createContentsJSON Tests
    
    func testCreateContentsJSON_ReturnsValidJSON() {
        // Given
        let assetName = "TestAsset"
        
        // When
        let jsonData = service.createContentsJSON(for: assetName)
        
        // Then
        // Verify it's valid JSON
        XCTAssertNoThrow(try JSONSerialization.jsonObject(with: jsonData))
        
        // Verify structure
        let contents = try! JSONDecoder().decode(ContentsJSON.self, from: jsonData)
        
        XCTAssertEqual(contents.images.count, 3)
        XCTAssertEqual(contents.info.author, "xcode")
        XCTAssertEqual(contents.info.version, 1)
        XCTAssertEqual(contents.properties?.templateRenderingIntent, "template")
        
        // Verify image entries
        let scales = contents.images.map { $0.scale }.sorted()
        XCTAssertEqual(scales, ["1x", "2x", "3x"])
        
        let filenames = contents.images.map { $0.filename }.sorted()
        XCTAssertEqual(filenames, ["\(assetName).png", "\(assetName)@2x.png", "\(assetName)@3x.png"])
    }
    
    func testCreateImageSet_WithExistingFolder_OverwritesContent() throws {
        // Given
        let assetName = "ExistingIcon"
        let variants = createTestVariants()
        
        // When - Create first time
        try service.createImageSet(name: assetName, variants: variants, in: tempDirectory)
        
        // Then - Create again - should not throw and should overwrite
        XCTAssertNoThrow(try service.createImageSet(name: assetName, variants: variants, in: tempDirectory))
        
        let imageSetFolder = tempDirectory.appendingPathComponent("\(assetName).imageset")
        XCTAssertTrue(FileManager.default.fileExists(atPath: imageSetFolder.path))
    }
    
    // MARK: - Helper Methods
    
    private func createTestVariants() -> [ResolutionVariant] {
        return [
            ResolutionVariant(scale: 1, image: createTestNSImage(size: 32), filename: "temp1x.png"),
            ResolutionVariant(scale: 2, image: createTestNSImage(size: 64), filename: "temp2x.png"),
            ResolutionVariant(scale: 3, image: createTestNSImage(size: 96), filename: "temp3x.png")
        ]
    }
    
    private func createTestNSImage(size: Int = 32) -> NSImage {
        let imageSize = NSSize(width: size, height: size)
        let image = NSImage(size: imageSize)
        
        image.lockFocus()
        NSColor.red.setFill()
        NSRect(origin: .zero, size: imageSize).fill()
        image.unlockFocus()
        
        return image
    }
}