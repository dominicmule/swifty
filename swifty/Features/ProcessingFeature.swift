//
//  ProcessingFeature.swift
//  swifty
//
//  Created by Dominic Mule on 13/08/2025.
//

import Foundation
import ComposableArchitecture
import AppKit

// MARK: - Processing State
struct ProcessingState: Equatable {
    var isProcessing: Bool = false
    var currentFile: String?
    var progress: Double = 0.0
    var processedFiles: [ProcessedFile] = []
    var errors: [ProcessingError] = []
    var totalFiles: Int = 0
}

// MARK: - Processing Actions
enum ProcessingAction: Equatable {
    case startProcessing([URL])
    case processFile(URL, SettingsState)
    case fileProcessingStarted(URL)
    case fileProcessed(ProcessedFile)
    case processingError(ProcessingError)
    case processingCompleted
    case resetProcessing
    case updateProgress(Double)
    case retryFailedFile(ProcessingError)
    case retryAllFailedFiles
}

// MARK: - Processing Reducer
@Reducer
struct ProcessingReducer {
    @Dependency(\.imageProcessing) var imageProcessing
    @Dependency(\.fileManager) var fileManager
    @Dependency(\.assetCreator) var assetCreator
    
    var body: some Reducer<ProcessingState, ProcessingAction> {
        Reduce<ProcessingState, ProcessingAction> { state, action in
            switch action {
            case let .startProcessing(urls):
                state.isProcessing = true
                state.progress = 0.0
                state.processedFiles = []
                state.errors = []
                state.totalFiles = urls.count
                
                // Files will be processed by the parent reducer
                return .none
                
            case let .processFile(url, settings):
                return .run { send in
                    do {
                        let startTime = Date()
                        
                        // Update current file being processed
                        await send(.fileProcessingStarted(url))
                        
                        // Step 1: Load the image
                        let image: NSImage
                        do {
                            guard let loadedImage = NSImage(contentsOf: url) else {
                                // Check if file exists and get additional info
                                let fileManager = FileManager.default
                                let fileExists = fileManager.fileExists(atPath: url.path)
                                var fileInfo = "File exists: \(fileExists)"
                                
                                if fileExists {
                                    do {
                                        let attributes = try fileManager.attributesOfItem(atPath: url.path)
                                        let fileSize = attributes[.size] as? UInt64 ?? 0
                                        fileInfo += ", Size: \(fileSize) bytes"
                                        
                                        if let fileType = attributes[.type] as? String {
                                            fileInfo += ", Type: \(fileType)"
                                        }
                                    } catch {
                                        fileInfo += ", Error reading attributes: \(error.localizedDescription)"
                                    }
                                }
                                
                                await send(.processingError(ProcessingError(
                                    file: url,
                                    message: "Failed to load image file",
                                    underlyingError: "Image file may be corrupted or in an unsupported format. \(fileInfo)",
                                    stage: .loading
                                )))
                                return
                            }
                            image = loadedImage
                        }
                        
                        // Step 2: Remove background
                        let backgroundRemoved: NSImage
                        do {
                            // Add image size info for debugging
                            let imageSize = image.size
                            let hasRepresentations = !image.representations.isEmpty
                            let representationsInfo = image.representations.map { rep in
                                return "(\(rep.pixelsWide)x\(rep.pixelsHigh))"
                            }.joined(separator: ", ")
                            
                            print("Processing image: \(url.lastPathComponent), Size: \(imageSize.width)x\(imageSize.height), Has representations: \(hasRepresentations), Representations: \(representationsInfo)")
                            
                            backgroundRemoved = try await imageProcessing.removeBackground(image)
                        } catch {
                            // Get more detailed error info
                            let errorDetails: String
                            if let imageError = error as? ImageProcessingError {
                                errorDetails = "Image processing error: \(imageError.localizedDescription)"
                            } else {
                                errorDetails = "Error: \(error.localizedDescription), Type: \(type(of: error))"
                            }
                            
                            await send(.processingError(ProcessingError(
                                file: url,
                                message: "Background removal failed",
                                underlyingError: errorDetails,
                                stage: .backgroundRemoval
                            )))
                            return
                        }
                        
                        // Step 3: Convert to monochrome
                        let monochrome: NSImage
                        do {
                            monochrome = try await imageProcessing.convertToMonochrome(
                                backgroundRemoved,
                                settings.outputColor
                            )
                        } catch {
                            await send(.processingError(ProcessingError(
                                file: url,
                                message: "Monochrome conversion failed",
                                underlyingError: error.localizedDescription,
                                stage: .monochromeConversion
                            )))
                            return
                        }
                        
                        // Step 4: Generate resolutions
                        let variants: [ResolutionVariant]
                        do {
                            let baseSize: CGSize
                            switch settings.outputSize {
                            case .original:
                                baseSize = image.size
                            case .custom(let width, let height):
                                baseSize = CGSize(width: width, height: height)
                            }
                            
                            variants = try await imageProcessing.generateResolutions(monochrome, baseSize)
                        } catch {
                            await send(.processingError(ProcessingError(
                                file: url,
                                message: "Resolution generation failed",
                                underlyingError: error.localizedDescription,
                                stage: .resolutionGeneration
                            )))
                            return
                        }
                        
                        // Step 5: Create asset folder and save files
                        do {
                            let outputDirectory = settings.outputFolder ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
                            let assetName = url.deletingPathExtension().lastPathComponent
                            
                            // Create the complete asset set with Contents.json
                            try assetCreator.createImageSet(assetName, variants, outputDirectory)
                            
                            let assetFolderURL = outputDirectory.appendingPathComponent("\(assetName).imageset")
                            let processingTime = Date().timeIntervalSince(startTime)
                            let processedFile = ProcessedFile(
                                originalURL: url,
                                outputURL: assetFolderURL,
                                processingTime: processingTime
                            )
                            
                            await send(.fileProcessed(processedFile))
                        } catch {
                            await send(.processingError(ProcessingError(
                                file: url,
                                message: "Asset creation failed",
                                underlyingError: error.localizedDescription,
                                stage: .assetCreation
                            )))
                            return
                        }
                        
                    } catch {
                        await send(.processingError(ProcessingError(
                            file: url,
                            message: "Unexpected processing error",
                            underlyingError: error.localizedDescription,
                            stage: .loading
                        )))
                    }
                }
                
            case let .fileProcessingStarted(url):
                state.currentFile = url.lastPathComponent
                return .none
                
            case let .fileProcessed(file):
                state.processedFiles.append(file)
                let totalFiles = state.processedFiles.count + state.errors.count
                // Progress will be updated by parent reducer based on total files
                return .none
                
            case let .processingError(error):
                state.errors.append(error)
                return .none
                
            case let .updateProgress(progress):
                state.progress = progress
                return .none
                
            case .processingCompleted:
                state.isProcessing = false
                state.currentFile = nil
                state.progress = 1.0
                return .none
                
            case .resetProcessing:
                state.isProcessing = false
                state.currentFile = nil
                state.progress = 0.0
                state.processedFiles = []
                state.errors = []
                state.totalFiles = 0
                return .none
                
            case let .retryFailedFile(error):
                // Remove the error from the list - retry will be handled by parent reducer
                state.errors.removeAll { $0.id == error.id }
                return .none
                
            case .retryAllFailedFiles:
                // Clear errors - retry will be handled by parent reducer
                state.errors = []
                return .none
            }
        }
    }
}

// MARK: - Supporting Types
struct ProcessedFile: Equatable, Identifiable {
    let id = UUID()
    let originalURL: URL
    let outputURL: URL
    let processingTime: TimeInterval
}

struct ProcessingError: Equatable, Identifiable {
    let id = UUID()
    let file: URL
    let message: String
    let underlyingError: String?
    let stage: ProcessingStage
}

enum ProcessingStage: String, CaseIterable, Equatable {
    case loading = "Loading Image"
    case backgroundRemoval = "Background Removal"
    case monochromeConversion = "Monochrome Conversion"
    case resolutionGeneration = "Resolution Generation"
    case assetCreation = "Asset Creation"
    case fileSaving = "File Saving"
}

struct ResolutionVariant: Equatable {
    let scale: Int // 1, 2, or 3
    let image: NSImage
    let filename: String
}

// MARK: - Asset Metadata Models
struct ContentsJSON: Codable {
    let images: [ImageInfo]
    let info: Info
    let properties: Properties?
    
    struct ImageInfo: Codable {
        let filename: String
        let idiom: String
        let scale: String
    }
    
    struct Info: Codable {
        let author: String
        let version: Int
    }
    
    struct Properties: Codable {
        let templateRenderingIntent: String
    }
}
