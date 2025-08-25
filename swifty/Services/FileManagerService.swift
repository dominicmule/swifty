//
//  FileManagerService.swift
//  swifty
//
//  Created by Dominic Mule on 13/08/2025.
//

import Foundation
import AppKit

// MARK: - File Manager Service Protocol
protocol FileManagerService {
    func validatePNGFiles(_ urls: [URL]) -> [URL]
    func createAssetFolder(name: String, in directory: URL) throws -> URL
    func saveResolutions(_ variants: [ResolutionVariant], to folder: URL) throws
}

// MARK: - Concrete Implementation
class ConcreteFileManagerService: FileManagerService {
    
    private let fileManager = FileManager.default
    
    func validatePNGFiles(_ urls: [URL]) -> [URL] {
        return urls.filter { url in
            let pathExtension = url.pathExtension.lowercased()
            guard pathExtension == "png" else { return false }
            
            // Check if file exists and is readable
            return fileManager.fileExists(atPath: url.path) && 
                   fileManager.isReadableFile(atPath: url.path)
        }
    }
    
    func createAssetFolder(name: String, in directory: URL) throws -> URL {
        let assetFolderName = "\(name).imageset"
        let assetFolderURL = directory.appendingPathComponent(assetFolderName)
        
        // Create folder if it doesn't exist, or clear it if it does
        if fileManager.fileExists(atPath: assetFolderURL.path) {
            // Remove existing content
            let contents = try fileManager.contentsOfDirectory(at: assetFolderURL, includingPropertiesForKeys: nil)
            for item in contents {
                try fileManager.removeItem(at: item)
            }
        } else {
            // Create new folder
            try fileManager.createDirectory(at: assetFolderURL, withIntermediateDirectories: true)
        }
        
        return assetFolderURL
    }
    
    func saveResolutions(_ variants: [ResolutionVariant], to folder: URL) throws {
        for variant in variants {
            let fileURL = folder.appendingPathComponent(variant.filename)
            
            // Convert NSImage to PNG data
            guard let tiffData = variant.image.tiffRepresentation,
                  let bitmapRep = NSBitmapImageRep(data: tiffData),
                  let pngData = bitmapRep.representation(using: .png, properties: [:]) else {
                throw ImageProcessingError.fileOperationFailed("Failed to convert image to PNG data")
            }
            
            // Write to file
            try pngData.write(to: fileURL)
        }
    }
}