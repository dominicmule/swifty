//
//  ImageProcessingService.swift
//  swifty
//
//  Created by Dominic Mule on 13/08/2025.
//

import Foundation
import AppKit

// MARK: - Image Processing Service Protocol
protocol ImageProcessingService {
    func removeBackground(from image: NSImage) async throws -> NSImage
    func convertToMonochrome(_ image: NSImage, color: OutputColor) async throws -> NSImage
    func generateResolutions(_ image: NSImage, _ baseSize: CGSize) async throws -> [ResolutionVariant]
}

// MARK: - Core Implementation
class CoreImageProcessingService: ImageProcessingService {
    
    func removeBackground(from image: NSImage) async throws -> NSImage {
        // In a real implementation, this would use Vision/CoreML/CoreImage
        // For now, just return the image for testing
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw ImageProcessingError.invalidImageFormat
        }
        
        // Simulate processing time
        try await Task.sleep(nanoseconds: 100_000_000) // 100ms
        
        return NSImage(cgImage: cgImage, size: image.size)
    }
    
    func convertToMonochrome(_ image: NSImage, color: OutputColor) async throws -> NSImage {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw ImageProcessingError.monochromeConversionFailed("Invalid image format")
        }
        
        // Simulate processing time
        try await Task.sleep(nanoseconds: 50_000_000) // 50ms
        
        // In a real implementation, would convert to monochrome with the specified color
        return NSImage(cgImage: cgImage, size: image.size)
    }
    
    func generateResolutions(_ image: NSImage, _ baseSize: CGSize) async throws -> [ResolutionVariant] {
        guard image.isValid else {
            throw ImageProcessingError.resizeFailed("Invalid image")
        }
        
        // Simulate processing time
        try await Task.sleep(nanoseconds: 50_000_000) // 50ms
        
        // Generate 1x, 2x, 3x variants
        let baseName = "icon"
        let variants = [
            createVariant(image, scale: 1, baseSize: baseSize, name: baseName),
            createVariant(image, scale: 2, baseSize: baseSize, name: baseName),
            createVariant(image, scale: 3, baseSize: baseSize, name: baseName)
        ]
        
        return variants
    }
    
    // MARK: - Helper Methods
    
    private func createVariant(_ image: NSImage, scale: Int, baseSize: CGSize, name: String) -> ResolutionVariant {
        let scaledSize = CGSize(
            width: baseSize.width * CGFloat(scale),
            height: baseSize.height * CGFloat(scale)
        )
        
        let resizedImage = resize(image, to: scaledSize)
        let suffix = scale > 1 ? "@\(scale)x" : ""
        let filename = "\(name)\(suffix).png"
        
        return ResolutionVariant(scale: scale, image: resizedImage, filename: filename)
    }
    
    private func resize(_ image: NSImage, to newSize: CGSize) -> NSImage {
        let resizedImage = NSImage(size: newSize)
        
        resizedImage.lockFocus()
        image.draw(in: NSRect(origin: .zero, size: newSize),
                  from: NSRect(origin: .zero, size: image.size),
                  operation: .copy,
                  fraction: 1.0)
        resizedImage.unlockFocus()
        
        return resizedImage
    }
}