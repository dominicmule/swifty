//
//  SettingsFeature.swift
//  swifty
//
//  Created by Dominic Mule on 13/08/2025.
//

import Foundation
import ComposableArchitecture
import AppKit

// MARK: - Settings State
struct SettingsState: Equatable {
    var outputColor: OutputColor = .white
    var outputSize: OutputSize = .original
    var outputFolder: URL?
}

// MARK: - Settings Actions
enum SettingsAction: Equatable {
    case loadSettings
    case setOutputColor(OutputColor)
    case setOutputSize(OutputSize)
    case selectOutputFolder
    case outputFolderSelected(URL?)
}

// MARK: - Settings Reducer
@Reducer
struct SettingsReducer {
    @Dependency(\.userDefaults) var userDefaults
    
    var body: some Reducer<SettingsState, SettingsAction> {
        Reduce<SettingsState, SettingsAction> { state, action in
            switch action {
            case .loadSettings:
                state.outputColor = userDefaults.getOutputColor()
                state.outputSize = userDefaults.getOutputSize()
                state.outputFolder = userDefaults.getOutputFolder()
                return .none
                
            case let .setOutputColor(color):
                state.outputColor = color
                userDefaults.setOutputColor(color)
                return .none
                
            case let .setOutputSize(size):
                // Validate custom size values
                let validatedSize: OutputSize
                switch size {
                case .original:
                    validatedSize = .original
                case .custom(let width, let height):
                    let validWidth = max(1, min(2048, width)) // Clamp between 1 and 2048
                    let validHeight = max(1, min(2048, height)) // Clamp between 1 and 2048
                    validatedSize = .custom(width: validWidth, height: validHeight)
                }
                
                state.outputSize = validatedSize
                userDefaults.setOutputSize(validatedSize)
                return .none
                
            case .selectOutputFolder:
                return .run { send in
                    await MainActor.run {
                        let panel = NSOpenPanel()
                        panel.canChooseFiles = false
                        panel.canChooseDirectories = true
                        panel.allowsMultipleSelection = false
                        panel.prompt = "Choose Output Folder"
                        panel.message = "Select a folder where processed icons will be saved"
                        
                        let response = panel.runModal()
                        if response == .OK {
                            Task {
                                await send(.outputFolderSelected(panel.url))
                            }
                        } else {
                            Task {
                                await send(.outputFolderSelected(nil))
                            }
                        }
                    }
                }
                
            case let .outputFolderSelected(url):
                state.outputFolder = url
                userDefaults.setOutputFolder(url)
                return .none
            }
        }
    }
}

// MARK: - Supporting Types
enum OutputColor: String, CaseIterable, Equatable {
    case white = "white"
    case black = "black"
}

enum OutputSize: Equatable {
    case original
    case custom(width: Int, height: Int)
}
