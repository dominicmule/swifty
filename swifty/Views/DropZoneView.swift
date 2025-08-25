//
//  DropZoneView.swift
//  swifty
//
//  Created by Dominic Mule on 13/08/2025.
//

import SwiftUI
import ComposableArchitecture
import UniformTypeIdentifiers

struct DropZoneView: View {
    let store: StoreOf<DropZoneReducer>
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            RoundedRectangle(cornerRadius: 12)
                .fill(viewStore.isHighlighted ? Color.accentColor.opacity(0.2) : Color.gray.opacity(0.1))
                .stroke(
                    viewStore.isHighlighted ? Color.accentColor : Color.gray.opacity(0.3),
                    style: StrokeStyle(lineWidth: 2, dash: [8, 4])
                )
                .overlay {
                    VStack(spacing: 20) {
                        // App icon at the top
                        if let nsImage = NSImage(named: "AppIcon") {
                            Image(nsImage: nsImage)
                                .resizable()
                                .frame(width: 64, height: 64)
                                .cornerRadius(12)
                                .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
                        }
                        
                        VStack(spacing: 16) {
                            Image(systemName: viewStore.isHighlighted ? "square.and.arrow.down.fill" : "square.and.arrow.down")
                                .font(.system(size: 40))
                                .foregroundColor(viewStore.isHighlighted ? .accentColor : .secondary)
                            
                            VStack(spacing: 4) {
                                Text("Drop PNG files here")
                                    .font(.headline)
                                    .foregroundColor(viewStore.isHighlighted ? .accentColor : .primary)
                                
                                Text("Drag and drop PNG icons to convert them")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        if !viewStore.draggedFiles.isEmpty {
                            Text("\(viewStore.draggedFiles.count) file(s) ready to drop")
                                .font(.caption)
                                .foregroundColor(.accentColor)
                        }
                        
                        // Validation feedback
                        if let message = viewStore.validationMessage {
                            VStack(spacing: 8) {
                                Text(message)
                                    .font(.caption)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal)
                                
                                // Show rejected files details if any
                                if let dropResult = viewStore.lastDropResult,
                                   !dropResult.rejectedFiles.isEmpty {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Rejected files:")
                                            .font(.caption2)
                                            .fontWeight(.semibold)
                                        
                                        ForEach(dropResult.rejectedFiles.prefix(3)) { rejectedFile in
                                            HStack {
                                                Text("• \(rejectedFile.url.lastPathComponent)")
                                                    .font(.caption2)
                                                    .lineLimit(1)
                                                Spacer()
                                                Text(rejectedFile.reason)
                                                    .font(.caption2)
                                                    .foregroundColor(.secondary)
                                            }
                                        }
                                        
                                        if dropResult.rejectedFiles.count > 3 {
                                            Text("... and \(dropResult.rejectedFiles.count - 3) more")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                    .padding(.horizontal)
                                    .padding(.vertical, 8)
                                    .background(Color.red.opacity(0.1))
                                    .cornerRadius(6)
                                }
                                
                                // Clear button
                                Button("Clear") {
                                    viewStore.send(.clearValidationMessage)
                                }
                                .font(.caption)
                                .buttonStyle(.borderless)
                            }
                            .padding(.top, 8)
                        }
                    }
                }
                .frame(minHeight: 200)
                .animation(.easeInOut(duration: 0.2), value: viewStore.isHighlighted)
                .onDrop(of: [.fileURL], delegate: DropZoneDelegate(viewStore: viewStore))
        }
    }
}

// MARK: - Custom Drop Delegate for Enhanced Drag Tracking
struct DropZoneDelegate: DropDelegate {
    let viewStore: ViewStore<DropZoneState, DropZoneAction>
    
    func dropEntered(info: DropInfo) {
        // Send drag entered event - URLs will be processed on drop
        viewStore.send(.dragEntered([]))
    }
    
    func dropExited(info: DropInfo) {
        viewStore.send(.dragExited)
    }
    
    func performDrop(info: DropInfo) -> Bool {
        // Extract URLs asynchronously
        extractURLsAsync(from: info) { urls in
            if !urls.isEmpty {
                DispatchQueue.main.async {
                    viewStore.send(.filesDropped(urls))
                }
            }
        }
        return true
    }
    
    func validateDrop(info: DropInfo) -> Bool {
        // Check if any of the items are file URLs
        return info.hasItemsConforming(to: [.fileURL])
    }
    
    private func extractURLsAsync(from info: DropInfo, completion: @escaping ([URL]) -> Void) {
        var urls: [URL] = []
        let providers = info.itemProviders(for: [.fileURL])
        let group = DispatchGroup()
        
        for provider in providers {
            if provider.canLoadObject(ofClass: URL.self) {
                group.enter()
                provider.loadObject(ofClass: URL.self) { url, error in
                    defer { group.leave() }
                    if let url = url {
                        urls.append(url)
                    }
                }
            }
        }
        
        group.notify(queue: .global(qos: .userInitiated)) {
            completion(urls)
        }
    }
}

#Preview {
    DropZoneView(store: Store(initialState: DropZoneState()) {
        DropZoneReducer()
    })
    .frame(width: 400, height: 300)
    .padding()
}
