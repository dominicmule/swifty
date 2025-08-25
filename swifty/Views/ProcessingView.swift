//
//  ProcessingView.swift
//  swifty
//
//  Created by Dominic Mule on 13/08/2025.
//

import SwiftUI
import ComposableArchitecture
import UserNotifications

struct ProcessingView: View {
    let store: Store<ProcessingState, ProcessingAction>
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            if viewStore.isProcessing || !viewStore.processedFiles.isEmpty || !viewStore.errors.isEmpty {
                VStack(spacing: 0) {
                    Divider()
                    
                    VStack(alignment: .leading, spacing: 12) {
                        // Header with overall progress
                        HStack {
                            Text("Processing")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            Spacer()
                            
                            if viewStore.isProcessing {
                                HStack(spacing: 8) {
                                    ProgressView()
                                        .scaleEffect(0.8)
                                    Text("\(Int(viewStore.progress * 100))%")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            } else {
                                Button("Clear") {
                                    viewStore.send(.resetProcessing)
                                }
                                .buttonStyle(.plain)
                                .foregroundColor(.accentColor)
                            }
                        }
                        
                        // Progress bar
                        ProgressView(value: viewStore.progress)
                            .progressViewStyle(LinearProgressViewStyle())
                        
                        // Current file being processed
                        if let currentFile = viewStore.currentFile {
                            HStack {
                                Image(systemName: "doc.circle")
                                    .foregroundColor(.accentColor)
                                Text("Processing: \(currentFile)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Spacer()
                            }
                        }
                        
                        // Processing summary
                        if !viewStore.processedFiles.isEmpty || !viewStore.errors.isEmpty {
                            ProcessingSummaryView(
                                processedFiles: viewStore.processedFiles,
                                errors: viewStore.errors,
                                isProcessing: viewStore.isProcessing,
                                onRetry: { error in
                                    viewStore.send(.retryFailedFile(error))
                                },
                                onRetryAll: {
                                    viewStore.send(.retryAllFailedFiles)
                                }
                            )
                        }
                    }
                    .padding()
                }
                .background(Color(NSColor.controlBackgroundColor))
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }
}

struct ProcessingSummaryView: View {
    let processedFiles: [ProcessedFile]
    let errors: [ProcessingError]
    let isProcessing: Bool
    let onRetry: (ProcessingError) -> Void
    let onRetryAll: () -> Void
    
    @State private var isExpanded: Bool
    
    init(processedFiles: [ProcessedFile], errors: [ProcessingError], isProcessing: Bool, onRetry: @escaping (ProcessingError) -> Void, onRetryAll: @escaping () -> Void) {
        self.processedFiles = processedFiles
        self.errors = errors
        self.isProcessing = isProcessing
        self.onRetry = onRetry
        self.onRetryAll = onRetryAll
        // Auto-expand when there are errors
        self._isExpanded = State(initialValue: !errors.isEmpty)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Summary header
            HStack {
                HStack(spacing: 16) {
                    if !processedFiles.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("\(processedFiles.count) completed")
                                .font(.caption)
                        }
                    }
                    
                    if !errors.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .foregroundColor(.red)
                            Text("\(errors.count) failed")
                                .font(.caption)
                        }
                        
                        if !isProcessing {
                            Button("Retry All") {
                                onRetryAll()
                            }
                            .buttonStyle(.plain)
                            .font(.caption2)
                            .foregroundColor(.accentColor)
                        }
                    }
                }
                
                Spacer()
                
                Button(action: { isExpanded.toggle() }) {
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                }
                .buttonStyle(.plain)
            }
            
            // Expanded details
            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    if !errors.isEmpty {
                        Text("Failed Files:")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.red)
                    }
                    
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 4) {
                            // Failed files first for visibility
                            ForEach(errors) { error in
                                ErrorFileRow(error: error, onRetry: onRetry)
                                    .padding(6)
                                    .background(Color.red.opacity(0.05))
                                    .cornerRadius(6)
                            }
                            
                            // Completed files
                            if !processedFiles.isEmpty {
                                Text("Completed Files:")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.green)
                                    .padding(.top, 8)
                                
                                ForEach(processedFiles) { file in
                                    ProcessedFileRow(file: file)
                                }
                            }
                        }
                    }
                }
                .frame(maxHeight: 300)
            }
            
            // Output location (shown when processing is complete)
            if !isProcessing && !processedFiles.isEmpty {
                CompletionNotificationView(processedFiles: processedFiles, errors: errors)
            }
        }
    }
}

struct ProcessedFileRow: View {
    let file: ProcessedFile
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
                .font(.caption)
            
            Text(file.originalURL.lastPathComponent)
                .font(.caption)
                .lineLimit(1)
                .truncationMode(.middle)
            
            Spacer()
            
            Text(String(format: "%.1fs", file.processingTime))
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 2)
    }
}

struct ErrorFileRow: View {
    let error: ProcessingError
    let onRetry: (ProcessingError) -> Void
    @State private var showDetails = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // Main row with file name and retry button
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundColor(.red)
                    .font(.caption)
                
                Text(error.file.lastPathComponent)
                    .font(.caption)
                    .fontWeight(.medium)
                    .lineLimit(1)
                    .truncationMode(.middle)
                
                Spacer()
                
                Button(showDetails ? "Hide Details" : "Show Details") {
                    showDetails.toggle()
                }
                .buttonStyle(.plain)
                .font(.caption2)
                .foregroundColor(.blue)
                
                Button("Retry") {
                    onRetry(error)
                }
                .buttonStyle(.plain)
                .font(.caption2)
                .foregroundColor(.accentColor)
                .padding(.leading, 8)
            }
            
            // Error details section - expanded when showDetails is true
            if showDetails {
                VStack(alignment: .leading, spacing: 6) {
                    Group {
                        Text("Error: \(error.message)")
                            .foregroundColor(.red)
                        
                        Text("Processing Stage: \(error.stage.rawValue)")
                            .foregroundColor(.secondary)
                        
                        if let underlyingError = error.underlyingError {
                            Text("Details: \(underlyingError)")
                                .foregroundColor(.secondary)
                        }
                    }
                    .font(.caption2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(8)
                .background(Color.red.opacity(0.05))
                .cornerRadius(4)
                .transition(.opacity)
            }
        }
        .padding(.vertical, 4)
        .animation(.easeInOut(duration: 0.2), value: showDetails)
        .onAppear {
            // Auto-expand all errors
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                showDetails = true
            }
        }
    }
}

struct CompletionNotificationView: View {
    let processedFiles: [ProcessedFile]
    let errors: [ProcessingError]
    
    var outputFolder: URL? {
        processedFiles.first?.outputURL.deletingLastPathComponent()
    }
    
    var completionMessage: String {
        let successCount = processedFiles.count
        let errorCount = errors.count
        
        if errorCount == 0 {
            return "✅ Successfully processed \(successCount) file\(successCount == 1 ? "" : "s")"
        } else if successCount == 0 {
            return "❌ Failed to process \(errorCount) file\(errorCount == 1 ? "" : "s")"
        } else {
            return "⚠️ Processed \(successCount) file\(successCount == 1 ? "" : "s"), \(errorCount) failed"
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Completion message
            HStack {
                Text(completionMessage)
                    .font(.caption)
                    .foregroundColor(.primary)
                
                Spacer()
            }
            
            // Output location
            if let folder = outputFolder {
                HStack(spacing: 8) {
                    Image(systemName: "folder.fill")
                        .foregroundColor(.accentColor)
                    
                    Text("Output: \(folder.lastPathComponent)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Button("Show in Finder") {
                        NSWorkspace.shared.open(folder)
                    }
                    .buttonStyle(.plain)
                    .font(.caption)
                    .foregroundColor(.accentColor)
                }
            }
        }
        .padding(.top, 4)
        .onAppear {
            // Send system notification when processing completes
            sendCompletionNotification()
        }
    }
    
    private func sendCompletionNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Swifty Icon Converter"
        content.body = completionMessage
        content.sound = .default
        
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Failed to send notification: \(error)")
            }
        }
    }
}

// MARK: - Preview
struct ProcessingView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            // Processing state
            ProcessingView(
                store: Store(
                    initialState: ProcessingState(
                        isProcessing: true,
                        currentFile: "icon-home.png",
                        progress: 0.6,
                        processedFiles: [
                            ProcessedFile(
                                originalURL: URL(fileURLWithPath: "/path/to/icon1.png"),
                                outputURL: URL(fileURLWithPath: "/output/icon1.imageset"),
                                processingTime: 1.2
                            )
                        ],
                        errors: [
                            ProcessingError(
                                file: URL(fileURLWithPath: "/path/to/icon2.png"),
                                message: "Failed to remove background",
                                underlyingError: nil,
                                stage: .backgroundRemoval
                            )
                        ]
                    )
                ) {
                    ProcessingReducer()
                }
            )
            .previewDisplayName("Processing")
            
            // Completed state
            ProcessingView(
                store: Store(
                    initialState: ProcessingState(
                        isProcessing: false,
                        currentFile: nil,
                        progress: 1.0,
                        processedFiles: [
                            ProcessedFile(
                                originalURL: URL(fileURLWithPath: "/path/to/icon1.png"),
                                outputURL: URL(fileURLWithPath: "/output/icon1.imageset"),
                                processingTime: 1.2
                            ),
                            ProcessedFile(
                                originalURL: URL(fileURLWithPath: "/path/to/icon2.png"),
                                outputURL: URL(fileURLWithPath: "/output/icon2.imageset"),
                                processingTime: 0.8
                            )
                        ],
                        errors: []
                    )
                ) {
                    ProcessingReducer()
                }
            )
            .previewDisplayName("Completed")
        }
        .frame(width: 400)
    }
}
