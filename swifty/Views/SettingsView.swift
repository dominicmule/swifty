//
//  SettingsView.swift
//  swifty
//
//  Created by Dominic Mule on 13/08/2025.
//

import SwiftUI
import ComposableArchitecture

struct SettingsView: View {
    let store: Store<SettingsState, SettingsAction>
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            VStack(alignment: .leading, spacing: 20) {
                // Header with app icon
                HStack(spacing: 12) {
                    if let nsImage = NSImage(named: "AppIcon") {
                        Image(nsImage: nsImage)
                            .resizable()
                            .frame(width: 32, height: 32)
                            .cornerRadius(6)
                    }
                    
                    Text("Settings")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Spacer()
                }
                
                // Output Color Picker
                VStack(alignment: .leading, spacing: 8) {
                    Text("Output Color")
                        .font(.headline)
                    
                    Picker("Output Color", selection: viewStore.binding(
                        get: \.outputColor,
                        send: SettingsAction.setOutputColor
                    )) {
                        ForEach(OutputColor.allCases, id: \.self) { color in
                            HStack {
                                Circle()
                                    .fill(color == .white ? Color.white : Color.black)
                                    .stroke(Color.gray, lineWidth: 1)
                                    .frame(width: 16, height: 16)
                                Text(color.rawValue.capitalized)
                            }
                            .tag(color)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                // Custom Size Input
                VStack(alignment: .leading, spacing: 8) {
                    Text("Output Size")
                        .font(.headline)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        // Original size option
                        HStack {
                            Button(action: {
                                viewStore.send(.setOutputSize(.original))
                            }) {
                                HStack {
                                    Image(systemName: viewStore.outputSize == .original ? "largecircle.fill.circle" : "circle")
                                        .foregroundColor(.accentColor)
                                    Text("Use original size")
                                }
                            }
                            .buttonStyle(.plain)
                            Spacer()
                        }
                        
                        // Custom size option
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Button(action: {
                                    if case .original = viewStore.outputSize {
                                        viewStore.send(.setOutputSize(.custom(width: 24, height: 24)))
                                    }
                                }) {
                                    HStack {
                                        Image(systemName: isCustomSize(viewStore.outputSize) ? "largecircle.fill.circle" : "circle")
                                            .foregroundColor(.accentColor)
                                        Text("Custom size")
                                    }
                                }
                                .buttonStyle(.plain)
                                Spacer()
                            }
                            
                            if isCustomSize(viewStore.outputSize) {
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Width")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                        TextField("Width", text: viewStore.binding(
                                            get: { state in String(getCustomWidth(state.outputSize) ?? 24) },
                                            send: { text in
                                                let width = Int(text) ?? 24
                                                let height = getCustomHeight(viewStore.outputSize) ?? 24
                                                return .setOutputSize(.custom(width: width, height: height))
                                            }
                                        ))
                                        .textFieldStyle(.roundedBorder)
                                        .frame(width: 80)
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Height")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                        TextField("Height", text: viewStore.binding(
                                            get: { state in String(getCustomHeight(state.outputSize) ?? 24) },
                                            send: { text in
                                                let height = Int(text) ?? 24
                                                let width = getCustomWidth(viewStore.outputSize) ?? 24
                                                return .setOutputSize(.custom(width: width, height: height))
                                            }
                                        ))
                                        .textFieldStyle(.roundedBorder)
                                        .frame(width: 80)
                                    }
                                    
                                    Spacer()
                                }
                                .padding(.leading, 24)
                            }
                        }
                    }
                }
                
                // Output Folder Selection
                VStack(alignment: .leading, spacing: 8) {
                    Text("Output Folder")
                        .font(.headline)
                    
                    HStack {
                        if let folder = viewStore.outputFolder {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(folder.lastPathComponent)
                                    .font(.body)
                                Text(folder.path)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }
                        } else {
                            Text("No folder selected")
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Button("Choose Folder") {
                            viewStore.send(.selectOutputFolder)
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding(12)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(8)
                }
                
                Spacer()
            }
            .padding(20)
            .frame(minWidth: 300, maxWidth: 400)
        }
    }
    
    // Helper functions for custom size handling
    private func isCustomSize(_ outputSize: OutputSize) -> Bool {
        if case .custom = outputSize {
            return true
        }
        return false
    }
    
    private func getCustomWidth(_ outputSize: OutputSize) -> Int? {
        if case .custom(let width, _) = outputSize {
            return width
        }
        return nil
    }
    
    private func getCustomHeight(_ outputSize: OutputSize) -> Int? {
        if case .custom(_, let height) = outputSize {
            return height
        }
        return nil
    }
}

// MARK: - Preview
struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView(
            store: Store(initialState: SettingsState()) {
                SettingsReducer()
            }
        )
        .frame(width: 400, height: 600)
    }
}
