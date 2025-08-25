//
//  swiftyApp.swift
//  swifty
//
//  Created by Dominic Mule on 13/08/2025.
//

import SwiftUI
import ComposableArchitecture
import UserNotifications
import AppKit

@main
struct swiftyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    let store = Store(initialState: AppState()) {
        AppReducer()
    }
    
    init() {
        // Request notification permissions
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, error in
            if let error = error {
                print("Failed to request notification permissions: \(error)")
            }
        }
    }
    
    var body: some Scene {
        WindowGroup {
            MainView(store: store)
                .frame(minWidth: 700, minHeight: 500)
                .onAppear {
                    // Load settings when app starts
                    ViewStore(store, observe: { $0 }).send(.settings(.loadSettings))
                }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                    // Handle app termination
                    ViewStore(store, observe: { $0 }).send(.processing(.resetProcessing))
                }
        }
        .windowResizability(.contentSize)
        .windowToolbarStyle(.unified)
        .commands {
            // Remove "New Window" command since we only want one window
            CommandGroup(replacing: .newItem) { }
        }
    }
}

// MARK: - App Delegate
class AppDelegate: NSObject, NSApplicationDelegate {
    var store: Store<AppState, AppAction>?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Configure app to stay open when all windows are closed
        NSApp.setActivationPolicy(.regular)
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        // Keep app running even when window is closed
        return false
    }
    
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        // Check if processing is in progress
        guard let store = store else { return .terminateNow }
        
        let state = ViewStore(store, observe: { $0 }).state
        
        if state.processing.isProcessing {
            // Show confirmation dialog
            let alert = NSAlert()
            alert.messageText = "Processing in Progress"
            alert.informativeText = "Icon processing is currently in progress. Are you sure you want to quit? This will cancel all pending operations."
            alert.alertStyle = .warning
            alert.addButton(withTitle: "Cancel Processing and Quit")
            alert.addButton(withTitle: "Continue Processing")
            
            let response = alert.runModal()
            
            if response == .alertFirstButtonReturn {
                // User chose to quit - cancel processing
                ViewStore(store, observe: { $0 }).send(.processing(.resetProcessing))
                return .terminateNow
            } else {
                // User chose to continue processing
                return .terminateCancel
            }
        }
        
        return .terminateNow
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        // Clean up any resources
        if let store = store {
            ViewStore(store, observe: { $0 }).send(.processing(.resetProcessing))
        }
    }
}

