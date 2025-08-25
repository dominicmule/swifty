//
//  AssetCreatorService.swift
//  swifty
//
//  Created by Dominic Mule on 13/08/2025.
//

import Foundation
import AppKit

// MARK: - Asset Creator Service Protocol
protocol AssetCreatorService {
    func createImageSet(name: String, variants: [ResolutionVariant], in directory: URL) throws
    func createContentsJSON(for assetName: String) -> Data
}

// MARK: - Concrete Implementation
class ConcreteAssetCreatorService: AssetCreatorService {
    
    private let fileManager = FileManager.default
    private let fileManagerService = ConcreteFileManagerService()
    
    func createImageSet(name: String, variants: [ResolutionVariant], in directory: URL) throws {
        // Create asset folder
        let assetFolder = try fileManagerService.createAssetFolder(name: name, in: directory)
        
        // Save image files
        try fileManagerService.saveResolutions(variants, to: assetFolder)
        
        // Create Contents.json
        let contentsJSON = createContentsJSON(for: name)
        let contentsURL = assetFolder.appendingPathComponent("Contents.json")
        try contentsJSON.write(to: contentsURL)
    }
    
    func createContentsJSON(for assetName: String) -> Data {
        let images: [[String: String]] = [
            ["filename": "\(assetName).png", "idiom": "universal", "scale": "1x"],
            ["filename": "\(assetName)@2x.png", "idiom": "universal", "scale": "2x"],
            ["filename": "\(assetName)@3x.png", "idiom": "universal", "scale": "3x"]
        ]
        
        let info = ["author": "xcode", "version": 1] as [String : Any]
        let properties = ["templateRenderingIntent": "template"]
        
        let json: [String: Any] = [
            "images": images,
            "info": info,
            "properties": properties
        ]
        
        return try! JSONSerialization.data(withJSONObject: json, options: .prettyPrinted)
    }
}