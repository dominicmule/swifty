//
//  FileManagerServiceTests.swift
//  swiftyTests
//
//  Created by Dominic Mule on 13/08/2025.
//

import XCTest
import AppKit
@testable import swifty

class FileManagerServiceTests: XCTestCase {
    var service: ConcreteFileManagerService!
    var tempDirectory: URL!
    
    override func setUp() {
        super.setUp()
        service = ConcreteFileManagerService()
        tempDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try! FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
    }
    
    override func tearDown() {
        try? FileManager.default.removeItem(at: tempDirectory)
        super.tearDown()
    }
    
    // MARK: - validatePNGFiles Tests
    
    func testValidatePNGFiles_WithValidPNGFiles_ReturnsValidFiles() {
        // Create test PNG files
        let pngFile1 = createTestPNGFile(named: "test1.png")
        let pngFile2 = createTestPNGFile(named: "test2.png")
        
        let urls = [pngFile1, pngFile2]
        let validFiles = service.validatePNGFiles(urls)
        
        XCTAssertEqual(validFiles.count, 2)
        XCTAssertTrue(validFiles.contains(pngFile1))
        XCTAssertTrue(validFiles.contains(pngFile2))
    }
    
    func testValidatePNGFiles_WithNonPNGFiles_FiltersOutInvalidFiles() {
        let pngFile = createTestPNGFile(named: "valid.png")
        let jpgFile = createTestFile(named: "invalid.jpg", content: Data())
        let txtFile = createTestFile(named: "invalid.txt", content: "text".data(using: .utf8)!)
        
        let urls = [pngFile, jpgFile, txtFile]
        let validFiles = service.validatePNGFiles(urls)
        
        XCTAssertEqual(validFiles.count, 1)
        XCTAssertEqual(validFiles.first, pngFile)
    }
    
    func testValidatePNGFiles_WithNonExistentFiles_FiltersOutMissingFiles() {
        let existingFile = createTestPNGFile(named: "existing.png")
        let nonExistentFile = tempDirectory.appendingPathComponent("nonexistent.png")
        
        let urls = [existingFile, nonExistentFile]
        let validFiles = service.validatePNGFiles(urls)
        
        XCTAssertEqual(validFiles.count, 1)
        XCTAssertEqual(validFiles.first, existingFile)
    }
    
    func testValidatePNGFiles_WithDirectories_FiltersOutDirectories() {
        let pngFile = createTestPNGFile(named: "valid.png")
        let directory = tempDirectory.appendingPathComponent("testdir.png")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        
        let urls = [pngFile, directory]
        let validFiles = service.validatePNGFiles(urls)
        
        XCTAssertEqual(validFiles.count, 1)
        XCTAssertEqual(validFiles.first, pngFile)
    }
    
    // MARK: - createAssetFolder Tests
    
    func testCreateAssetFolder_CreatesCorrectFolderStructure() throws {
        let assetName = "TestIcon"
        let assetFolder = try service.createAssetFolder(name: assetName, in: tempDirectory)
        
        let expectedPath = tempDirectory.appendingPathComponent("\(assetName).imageset")
        XCTAssertEqual(assetFolder, expectedPath)
        
        var isDirectory: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: assetFolder.path, isDirectory: &isDirectory)
        XCTAssertTrue(exists)
        XCTAssertTrue(isDirectory.boolValue)
    }
    
    func testCreateAssetFolder_WithExistingFolder_DoesNotThrow() throws {
        let assetName = "ExistingIcon"
        
        // Create folder first time
        let assetFolder1 = try service.createAssetFolder(name: assetName, in: tempDirectory)
        
        // Create same folder again - should not throw
        let assetFolder2 = try service.createAssetFolder(name: assetName, in: tempDirectory)
        
        XCTAssertEqual(assetFolder1, assetFolder2)
    }
    
    // MARK: - saveResolutions Tests
    
    func testSaveResolutions_SavesAllVariants() throws {
        let assetFolder = try service.createAssetFolder(name: "TestIcon", in: tempDirectory)
        
        let variants = [
            ResolutionVariant(scale: 1, image: createTestNSImage(), filename: "icon.png"),
            ResolutionVariant(scale: 2, image: createTestNSImage(), filename: "icon@2x.png"),
            ResolutionVariant(scale: 3, image: createTestNSImage(), filename: "icon@3x.png")
        ]
        
        try service.saveResolutions(variants, to: assetFolder)
        
        // Verify all files were created
        for variant in variants {
            let fileURL = assetFolder.appendingPathComponent(variant.filename)
            XCTAssertTrue(FileManager.default.fileExists(atPath: fileURL.path))
            
            // Verify file is not empty
            let fileSize = try FileManager.default.attributesOfItem(atPath: fileURL.path)[.size] as! Int
            XCTAssertGreaterThan(fileSize, 0)
        }
    }
    
    // MARK: - Helper Methods
    
    private func createTestPNGFile(named name: String) -> URL {
        let fileURL = tempDirectory.appendingPathComponent(name)
        let image = createTestNSImage()
        
        guard let tiffData = image.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData),
              let pngData = bitmapRep.representation(using: .png, properties: [:]) else {
            fatalError("Failed to create test PNG data")
        }
        
        try! pngData.write(to: fileURL)
        return fileURL
    }
    
    private func createTestFile(named name: String, content: Data) -> URL {
        let fileURL = tempDirectory.appendingPathComponent(name)
        try! content.write(to: fileURL)
        return fileURL
    }
    
    private func createTestNSImage() -> NSImage {
        let size = NSSize(width: 32, height: 32)
        let image = NSImage(size: size)
        
        image.lockFocus()
        NSColor.blue.setFill()
        NSRect(origin: .zero, size: size).fill()
        image.unlockFocus()
        
        return image
    }
}
