//
//  AppFeature.swift
//  swifty
//
//  Created by Dominic Mule on 13/08/2025.
//

import Foundation
import ComposableArchitecture
import AppKit

// MARK: - App State
struct AppState: Equatable {
    var settings: SettingsState = SettingsState()
    var processing: ProcessingState = ProcessingState()
    var dropZone: DropZoneState = DropZoneState()
}

// MARK: - App Action
enum AppAction: Equatable {
    case onAppear
    case appWillTerminate
    case settings(SettingsAction)
    case processing(ProcessingAction)
    case dropZone(DropZoneAction)
}

// MARK: - App Reducer
@Reducer
struct AppReducer {
    var body: some Reducer<AppState, AppAction> {
        Scope(state: \.settings, action: /AppAction.settings) {
            SettingsReducer()
        }
        Scope(state: \.processing, action: /AppAction.processing) {
            ProcessingReducer()
        }
        Scope(state: \.dropZone, action: /AppAction.dropZone) {
            DropZoneReducer()
        }
        
        Reduce<AppState, AppAction> { state, action in
            switch action {
            case .appWillTerminate:
                // Clean up processing state on app termination
                return .send(.processing(.resetProcessing))
                
            case .dropZone(.filesValidated(let dropResult)):
                // Start processing accepted files if any
                if !dropResult.acceptedFiles.isEmpty {
                    return .send(.processing(.startProcessing(dropResult.acceptedFiles)))
                }
                return .none
                
            case .processing(.startProcessing(let urls)):
                // Start processing each file with current settings
                let settings = state.settings
                state.processing.totalFiles = urls.count
                return .run { send in
                    await withTaskGroup(of: Void.self) { group in
                        let semaphore = AsyncSemaphore(value: 3) // Limit concurrent operations
                        
                        for url in urls {
                            group.addTask {
                                await semaphore.wait()
                                do {
                                    await send(.processing(.processFile(url, settings)))
                                } catch {
                                    // Handle any errors if needed
                                }
                                await semaphore.signal()
                            }
                        }
                    }
                }
                
            case .processing(.fileProcessed), .processing(.processingError):
                // Update progress based on completed files
                let completedFiles = state.processing.processedFiles.count + state.processing.errors.count
                let totalFiles = state.processing.totalFiles
                
                var effects: [Effect<AppAction>] = []
                
                if totalFiles > 0 {
                    let progress = Double(completedFiles) / Double(totalFiles)
                    effects.append(.send(.processing(.updateProgress(progress))))
                    
                    // Check if all files are completed
                    if completedFiles >= totalFiles {
                        effects.append(.send(.processing(.processingCompleted)))
                    }
                }
                
                return .merge(effects)
                
            case .processing(.retryFailedFile(let error)):
                // Retry a single failed file with current settings
                let settings = state.settings
                return .send(.processing(.processFile(error.file, settings)))
                
            case .processing(.retryAllFailedFiles):
                // Retry all failed files with current settings
                let failedFiles = state.processing.errors.map { $0.file }
                let settings = state.settings
                
                if !failedFiles.isEmpty {
                    // Update total files count to include retries
                    state.processing.totalFiles = state.processing.processedFiles.count + failedFiles.count
                    state.processing.isProcessing = true
                    
                    return .run { send in
                        await withTaskGroup(of: Void.self) { group in
                            let semaphore = AsyncSemaphore(value: 3)
                            
                            for url in failedFiles {
                                group.addTask {
                                    await semaphore.wait()
                                    do {
                                        await send(.processing(.processFile(url, settings)))
                                    } catch {
                                        // Handle any errors if needed
                                    }
                                    await semaphore.signal()
                                }
                            }
                        }
                    }
                }
                return .none
                
            default:
                return .none
            }
        }
    }
}

// MARK: - Dependencies
extension DependencyValues {
    var imageProcessing: ImageProcessingClient {
        get { self[ImageProcessingClient.self] }
        set { self[ImageProcessingClient.self] = newValue }
    }
    
    var fileManager: FileManagerClient {
        get { self[FileManagerClient.self] }
        set { self[FileManagerClient.self] = newValue }
    }
    
    var assetCreator: AssetCreatorClient {
        get { self[AssetCreatorClient.self] }
        set { self[AssetCreatorClient.self] = newValue }
    }
    
    var userDefaults: UserDefaultsClient {
        get { self[UserDefaultsClient.self] }
        set { self[UserDefaultsClient.self] = newValue }
    }
}

@DependencyClient
struct ImageProcessingClient {
    var removeBackground: @Sendable (NSImage) async throws -> NSImage
    var convertToMonochrome: @Sendable (NSImage, OutputColor) async throws -> NSImage
    var generateResolutions: @Sendable (NSImage, CGSize) async throws -> [ResolutionVariant]
}

extension ImageProcessingClient: DependencyKey {
    static let liveValue = ImageProcessingClient(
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
    
    static let testValue = ImageProcessingClient(
        removeBackground: { _ in NSImage() },
        convertToMonochrome: { _, _ in NSImage() },
        generateResolutions: { _, _ in [] }
    )
}

@DependencyClient
struct FileManagerClient {
    // Provide default values for non-throwing closures so the macro can synthesize an unimplemented client
    var validatePNGFiles: @Sendable ([URL]) -> [URL] = { _ in [] }
    var createAssetFolder: @Sendable (String, URL) throws -> URL
    var saveResolutions: @Sendable ([ResolutionVariant], URL) throws -> Void
}

extension FileManagerClient: DependencyKey {
    static let liveValue = FileManagerClient(
        validatePNGFiles: { urls in
            let service = ConcreteFileManagerService()
            return service.validatePNGFiles(urls)
        },
        createAssetFolder: { name, directory in
            let service = ConcreteFileManagerService()
            return try service.createAssetFolder(name: name, in: directory)
        },
        saveResolutions: { variants, folder in
            let service = ConcreteFileManagerService()
            try service.saveResolutions(variants, to: folder)
        }
    )
    
    static let testValue = FileManagerClient(
        validatePNGFiles: { urls in urls },
        createAssetFolder: { _, _ in URL(fileURLWithPath: "/tmp") },
        saveResolutions: { _, _ in }
    )
}

@DependencyClient
struct AssetCreatorClient {
    var createImageSet: @Sendable (String, [ResolutionVariant], URL) throws -> Void
    // Default value for non-throwing closure
    var generateContentsJSON: @Sendable (String) -> Data = { _ in Data() }
}

extension AssetCreatorClient: DependencyKey {
    static let liveValue = AssetCreatorClient(
        createImageSet: { name, variants, directory in
            let service = ConcreteAssetCreatorService()
            try service.createImageSet(name: name, variants: variants, in: directory)
        },
        generateContentsJSON: { assetName in
            let service = ConcreteAssetCreatorService()
            return service.createContentsJSON(for: assetName)
        }
    )
    
    static let testValue = AssetCreatorClient(
        createImageSet: { _, _, _ in },
        generateContentsJSON: { _ in Data() }
    )
}

@DependencyClient
struct UserDefaultsClient {
    var setOutputColor: @Sendable (OutputColor) -> Void
    // Default values for non-throwing getters
    var getOutputColor: @Sendable () -> OutputColor = { .white }
    var setOutputSize: @Sendable (OutputSize) -> Void
    var getOutputSize: @Sendable () -> OutputSize = { .original }
    var setOutputFolder: @Sendable (URL?) -> Void
    var getOutputFolder: @Sendable () -> URL?
}

extension UserDefaultsClient: DependencyKey {
    static let liveValue = UserDefaultsClient(
        setOutputColor: { color in
            UserDefaults.standard.set(color.rawValue, forKey: "outputColor")
        },
        getOutputColor: {
            let colorString = UserDefaults.standard.string(forKey: "outputColor") ?? OutputColor.white.rawValue
            return OutputColor(rawValue: colorString) ?? .white
        },
        setOutputSize: { size in
            switch size {
            case .original:
                UserDefaults.standard.set("original", forKey: "outputSizeType")
                UserDefaults.standard.removeObject(forKey: "outputSizeWidth")
                UserDefaults.standard.removeObject(forKey: "outputSizeHeight")
            case .custom(let width, let height):
                UserDefaults.standard.set("custom", forKey: "outputSizeType")
                UserDefaults.standard.set(width, forKey: "outputSizeWidth")
                UserDefaults.standard.set(height, forKey: "outputSizeHeight")
            }
        },
        getOutputSize: {
            let sizeType = UserDefaults.standard.string(forKey: "outputSizeType") ?? "original"
            if sizeType == "custom" {
                let width = UserDefaults.standard.integer(forKey: "outputSizeWidth")
                let height = UserDefaults.standard.integer(forKey: "outputSizeHeight")
                if width > 0 && height > 0 {
                    return .custom(width: width, height: height)
                }
            }
            return .original
        },
        setOutputFolder: { url in
            if let url = url {
                // Store security-scoped bookmark for sandboxed apps
                do {
                    let bookmarkData = try url.bookmarkData(
                        options: [.withSecurityScope],
                        includingResourceValuesForKeys: nil,
                        relativeTo: nil
                    )
                    UserDefaults.standard.set(bookmarkData, forKey: "outputFolderBookmark")
                    UserDefaults.standard.set(url.path, forKey: "outputFolderPath")
                } catch {
                    // Fallback to just storing the path
                    UserDefaults.standard.set(url.path, forKey: "outputFolderPath")
                    UserDefaults.standard.removeObject(forKey: "outputFolderBookmark")
                }
            } else {
                UserDefaults.standard.removeObject(forKey: "outputFolderBookmark")
                UserDefaults.standard.removeObject(forKey: "outputFolderPath")
            }
        },
        getOutputFolder: {
            // Try to restore from security-scoped bookmark first
            if let bookmarkData = UserDefaults.standard.data(forKey: "outputFolderBookmark") {
                do {
                    var isStale = false
                    let url = try URL(
                        resolvingBookmarkData: bookmarkData,
                        options: [.withSecurityScope, .withoutUI],
                        relativeTo: nil,
                        bookmarkDataIsStale: &isStale
                    )
                    if !isStale {
                        _ = url.startAccessingSecurityScopedResource()
                        return url
                    }
                } catch {
                    // Bookmark is invalid, fall through to path-based restoration
                }
            }
            
            // Fallback to path-based restoration
            if let path = UserDefaults.standard.string(forKey: "outputFolderPath") {
                let url = URL(fileURLWithPath: path)
                if FileManager.default.fileExists(atPath: path) {
                    return url
                }
            }
            
            return nil
        }
    )
    
    static let testValue = UserDefaultsClient(
        setOutputColor: { _ in },
        getOutputColor: { .white },
        setOutputSize: { _ in },
        getOutputSize: { .original },
        setOutputFolder: { _ in },
        getOutputFolder: { nil }
    )
}