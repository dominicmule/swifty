//
//  DropZoneFeature.swift
//  swifty
//
//  Created by Dominic Mule on 13/08/2025.
//

import Foundation
import ComposableArchitecture

// MARK: - Drop Zone State
struct DropZoneState: Equatable {
    var isHighlighted: Bool = false
    var draggedFiles: [URL] = []
    var validationMessage: String?
    var lastDropResult: DropResult?
}

// MARK: - Drop Zone Actions
enum DropZoneAction: Equatable {
    case dragEntered([URL])
    case dragExited
    case filesDropped([URL])
    case filesValidated(DropResult)
    case clearValidationMessage
}

// MARK: - Drop Zone Reducer
@Reducer
struct DropZoneReducer {
    @Dependency(\.fileManager) var fileManager
    
    var body: some Reducer<DropZoneState, DropZoneAction> {
        Reduce<DropZoneState, DropZoneAction> { state, action in
            switch action {
            case let .dragEntered(urls):
                state.isHighlighted = true
                state.draggedFiles = urls
                // Clear any previous validation messages
                state.validationMessage = nil
                return .none
                
            case .dragExited:
                state.isHighlighted = false
                state.draggedFiles = []
                return .none
                
            case let .filesDropped(urls):
                state.isHighlighted = false
                state.draggedFiles = []
                
                // Validate files and provide feedback
                return .run { send in
                    let validFiles = fileManager.validatePNGFiles(urls)
                    let rejectedFiles = urls.compactMap { url -> RejectedFile? in
                        if !validFiles.contains(url) {
                            let fileExtension = url.pathExtension.lowercased()
                            let reason = fileExtension.isEmpty ? 
                                "File has no extension" : 
                                "Only PNG files are supported (found .\(fileExtension))"
                            return RejectedFile(url: url, reason: reason)
                        }
                        return nil
                    }
                    
                    let dropResult = DropResult(
                        acceptedFiles: validFiles,
                        rejectedFiles: rejectedFiles,
                        timestamp: Date()
                    )
                    
                    await send(.filesValidated(dropResult))
                }
                
            case let .filesValidated(dropResult):
                state.lastDropResult = dropResult
                
                // Generate user feedback message
                let acceptedCount = dropResult.acceptedFiles.count
                let rejectedCount = dropResult.rejectedFiles.count
                
                if acceptedCount > 0 && rejectedCount == 0 {
                    state.validationMessage = "✅ \(acceptedCount) PNG file(s) ready for processing"
                } else if acceptedCount > 0 && rejectedCount > 0 {
                    state.validationMessage = "⚠️ \(acceptedCount) PNG file(s) accepted, \(rejectedCount) file(s) rejected"
                } else if rejectedCount > 0 {
                    state.validationMessage = "❌ All \(rejectedCount) file(s) rejected - only PNG files are supported"
                } else {
                    state.validationMessage = "No files to process"
                }
                
                return .none
                
            case .clearValidationMessage:
                state.validationMessage = nil
                state.lastDropResult = nil
                return .none
            }
        }
    }
}

// MARK: - Supporting Types
struct DropResult: Equatable {
    let acceptedFiles: [URL]
    let rejectedFiles: [RejectedFile]
    let timestamp: Date
}

struct RejectedFile: Equatable, Identifiable {
    let id = UUID()
    let url: URL
    let reason: String
}
