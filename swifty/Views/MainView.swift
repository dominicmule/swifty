//
//  MainView.swift
//  swifty
//
//  Created by Dominic Mule on 13/08/2025.
//

import SwiftUI
import ComposableArchitecture

struct MainView: View {
    let store: StoreOf<AppReducer>
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            VStack(spacing: 0) {
                // Main content area with HSplitView
                HSplitView {
                    // Drop Zone - Left side
                    DropZoneView(
                        store: store.scope(
                            state: \.dropZone,
                            action: AppAction.dropZone
                        )
                    )
                    .frame(minWidth: 400, idealWidth: 500, maxWidth: .infinity)
                    
                    // Settings Panel - Right side
                    SettingsView(
                        store: store.scope(
                            state: \.settings,
                            action: AppAction.settings
                        )
                    )
                    .frame(minWidth: 300, idealWidth: 350, maxWidth: 400)
                    .background(Color(NSColor.controlBackgroundColor))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // Processing View - Bottom section (always visible when processing)
                if viewStore.processing.isProcessing || !viewStore.processing.processedFiles.isEmpty || !viewStore.processing.errors.isEmpty {
                    ProcessingView(
                        store: store.scope(
                            state: \.processing,
                            action: AppAction.processing
                        )
                    )
                    .frame(height: 120)
                    .background(Color(NSColor.windowBackgroundColor))
                    .overlay(alignment: .top) {
                        Divider()
                    }
                }
            }
        }
        .frame(minWidth: 700, idealWidth: 900, maxWidth: .infinity, minHeight: 500, idealHeight: 600, maxHeight: .infinity)
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear {
            // Connect store to app delegate for lifecycle handling
            if let appDelegate = NSApp.delegate as? AppDelegate {
                appDelegate.store = store
            }
        }
    }
}

#Preview {
    MainView(store: Store(initialState: AppState()) {
        AppReducer()
    })
}
