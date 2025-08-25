//
//  ImageProcessingServiceTests.swift
//  swiftyTests
//
//  Created by Dominic Mule on 13/08/2025.
//

import XCTest
import AppKit
@testable import swifty

class ImageProcessingServiceTests: XCTestCase {
    
    var service: CoreImageProcessingService!
    
    override func setUp() {
        super.setUp()
        service = CoreImageProcessingService()
    }
    
    // MARK: - Background Removal Tests
    
    func testRemoveBackground_ReturnsValidImage() async throws {
        // Given
        let inputImage = createTestImage(color: .blue, size: 100)
        
        // When
        let result = try await service.removeBackground(from: inputImage)
        
        // Then
        XCTAssertNotNil(result)
        XCTAssertTrue(result.isValid)
        XCTAssertEqual(result.size, inputImage.size)
    }
    
    func testRemoveBackground_WithInvalidImage_ThrowsError() async {
        // Given
        let invalidImage = NSImage()
        
        // When & Then
        do {
            _ = try await service.removeBackground(from: invalidImage)
            XCTFail("Expected error to be thrown")
        } catch {
            XCTAssertTrue(error is ImageProcessingError)
        }
    }
    
    // MARK: - Monochrome Conversion Tests
    
    func testConvertToMonochrome_WithWhiteColor() async throws {
        // Given
        let inputImage = createTestImage(color: .blue, size: 100)
        
        // When
        let result = try await service.convertToMonochrome(inputImage, color: .white)
        
        // Then
        XCTAssertNotNil(result)
        XCTAssertTrue(result.isValid)
        XCTAssertEqual(result.size, inputImage.size)
    }
    
    func testConvertToMonochrome_WithBlackColor() async throws {
        // Given
        let inputImage = createTestImage(color: .red, size: 100)
        
        // When
        let result = try await service.convertToMonochrome(inputImage, color: .black)
        
        // Then
        XCTAssertNotNil(result)
        XCTAssertTrue(result.isValid)
        XCTAssertEqual(result.size, inputImage.size)
    }
    
    func testConvertToMonochrome_WithInvalidImage_ThrowsError() async {
        // Given
        let invalidImage = NSImage()
        
        // When & Then
        do {
            _ = try await service.convertToMonochrome(invalidImage, color: .white)
            XCTFail("Expected error to be thrown")
        } catch {
            XCTAssertTrue(error is ImageProcessingError)
        }
    }
    
    // MARK: - Resolution Generation Tests
    
    func testGenerateResolutions_CreatesCorrectScales() async throws {
        // Given
        let inputImage = createTestImage(color: .green, size: 100)
        let baseSize = CGSize(width: 32, height: 32)
        
        // When
        let variants = try await service.generateResolutions(inputImage, baseSize)
        
        // Then
        XCTAssertEqual(variants.count, 3)
        
        // Verify scales
        let scales = variants.map { $0.scale }.sorted()
        XCTAssertEqual(scales, [1, 2, 3])
        
        // Verify image sizes
        for variant in variants {
            let expectedSize = CGSize(
                width: baseSize.width * CGFloat(variant.scale),
                height: baseSize.height * CGFloat(variant.scale)
            )
            XCTAssertEqual(variant.image.size, expectedSize)
        }
        
        // Verify filenames
        let filenames = variants.map { $0.filename }.sorted()
        XCTAssertEqual(filenames, ["icon.png", "icon@2x.png", "icon@3x.png"])
    }
    
    func testGenerateResolutions_WithInvalidImage_ThrowsError() async {
        // Given
        let invalidImage = NSImage()
        let baseSize = CGSize(width: 32, height: 32)
        
        // When & Then
        do {
            _ = try await service.generateResolutions(invalidImage, baseSize)
            XCTFail("Expected error to be thrown")
        } catch {
            XCTAssertTrue(error is ImageProcessingError)
        }
    }
    
    func testGenerateResolutions_WithCustomSize() async throws {
        // Given
        let inputImage = createTestImage(color: .blue, size: 100)
        let customSize = CGSize(width: 48, height: 48)
        
        // When
        let variants = try await service.generateResolutions(inputImage, customSize)
        
        // Then
        XCTAssertEqual(variants.count, 3)
        
        // Verify 1x size
        let variant1x = variants.first { $0.scale == 1 }!
        XCTAssertEqual(variant1x.image.size, customSize)
        
        // Verify 2x size
        let variant2x = variants.first { $0.scale == 2 }!
        XCTAssertEqual(variant2x.image.size, CGSize(width: 96, height: 96))
        
        // Verify 3x size
        let variant3x = variants.first { $0.scale == 3 }!
        XCTAssertEqual(variant3x.image.size, CGSize(width: 144, height: 144))
    }
    
    // MARK: - Helper Methods
    
    private func createTestImage(color: NSColor, size: CGFloat) -> NSImage {
        let imageSize = NSSize(width: size, height: size)
        let image = NSImage(size: imageSize)
        
        image.lockFocus()
        color.setFill()
        NSRect(origin: .zero, size: imageSize).fill()
        image.unlockFocus()
        
        return image
    }
}

// MARK: - NSImage Extensions for Testing
extension NSImage {
    var isValid: Bool {
        return size.width > 0 && size.height > 0 && !representations.isEmpty
    }
    
    var cgImage: CGImage? {
        return cgImage(forProposedRect: nil, context: nil, hints: nil)
    }
}