# Design Document

## Overview

Swifty is a macOS application built using SwiftUI and The Composable Architecture (TCA) that converts Flaticon PNGs into SwiftUI-compatible template images. The app features a drag-and-drop interface for batch processing icons with automatic background removal, monochrome conversion, and multi-resolution output generation.

The architecture follows TCA principles with clear separation of concerns through State, Actions, Reducers, and Effects. The app leverages Core Image for image processing, FileManager for file operations, and SwiftUI's native drag-and-drop APIs.

## Architecture

### High-Level Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                        SwiftUI Views                        │
├─────────────────────────────────────────────────────────────┤
│                    TCA Store & Reducers                     │
├─────────────────────────────────────────────────────────────┤
│                    Business Logic Layer                     │
│  ┌─────────────────┐ ┌─────────────────┐ ┌───────────────┐  │
│  │ Image Processor │ │ File Manager    │ │ Asset Creator │  │
│  └─────────────────┘ └─────────────────┘ └───────────────┘  │
├─────────────────────────────────────────────────────────────┤
│                      System Frameworks                      │
│     Core Image • FileManager • UniformTypeIdentifiers      │
└─────────────────────────────────────────────────────────────┘
```

### TCA Structure

The app follows TCA's unidirectional data flow with the following main components:

- **AppState**: Root state containing settings and processing state
- **AppAction**: All possible user actions and system events
- **AppReducer**: Main reducer coordinating all business logic
- **AppEnvironment**: Dependencies and external services

## Components and Interfaces

### 1. State Management

#### AppState
```swift
struct AppState: Equatable {
    var settings: SettingsState
    var processing: ProcessingState
    var dropZone: DropZoneState
}

struct SettingsState: Equatable {
    var outputColor: OutputColor = .white
    var outputSize: OutputSize = .original
    var outputFolder: URL?
}

struct ProcessingState: Equatable {
    var isProcessing: Bool = false
    var currentFile: String?
    var progress: Double = 0.0
    var processedFiles: [ProcessedFile] = []
    var errors: [ProcessingError] = []
}

struct DropZoneState: Equatable {
    var isHighlighted: Bool = false
    var draggedFiles: [URL] = []
}
```

#### Actions
```swift
enum AppAction: Equatable {
    case settings(SettingsAction)
    case processing(ProcessingAction)
    case dropZone(DropZoneAction)
}

enum SettingsAction: Equatable {
    case setOutputColor(OutputColor)
    case setOutputSize(OutputSize)
    case selectOutputFolder
    case outputFolderSelected(URL?)
}

enum ProcessingAction: Equatable {
    case startProcessing([URL])
    case fileProcessed(ProcessedFile)
    case processingError(ProcessingError)
    case processingCompleted
    case resetProcessing
}

enum DropZoneAction: Equatable {
    case dragEntered([URL])
    case dragExited
    case filesDropped([URL])
}
```

### 2. Core Services

#### ImageProcessingService
Handles all image manipulation operations using Core Image:

```swift
protocol ImageProcessingService {
    func removeBackground(from image: NSImage) async throws -> NSImage
    func convertToMonochrome(_ image: NSImage, color: OutputColor) async throws -> NSImage
    func generateResolutions(_ image: NSImage, baseSize: CGSize) async throws -> [ResolutionVariant]
}
```

#### FileManagerService
Manages file operations and asset folder creation:

```swift
protocol FileManagerService {
    func validatePNGFiles(_ urls: [URL]) -> [URL]
    func createAssetFolder(name: String, in directory: URL) throws -> URL
    func saveResolutions(_ variants: [ResolutionVariant], to folder: URL) throws
    func createContentsJSON(for assetName: String) -> Data
}
```

#### AssetCreatorService
Creates Xcode-compatible asset folders with proper metadata:

```swift
protocol AssetCreatorService {
    func createImageSet(name: String, variants: [ResolutionVariant], in directory: URL) throws
    func generateContentsJSON(renderAs: RenderMode) -> [String: Any]
}
```

### 3. View Components

#### MainView
Root view containing the drop zone and settings panel:

```swift
struct MainView: View {
    let store: Store<AppState, AppAction>
    
    var body: some View {
        HSplitView {
            DropZoneView(store: store.scope(state: \.dropZone, action: AppAction.dropZone))
            SettingsView(store: store.scope(state: \.settings, action: AppAction.settings))
        }
        .overlay(alignment: .bottom) {
            ProcessingView(store: store.scope(state: \.processing, action: AppAction.processing))
        }
    }
}
```

#### DropZoneView
Handles drag-and-drop interactions:

```swift
struct DropZoneView: View {
    let store: Store<DropZoneState, DropZoneAction>
    
    var body: some View {
        WithViewStore(store) { viewStore in
            RoundedRectangle(cornerRadius: 12)
                .fill(viewStore.isHighlighted ? Color.accentColor.opacity(0.2) : Color.gray.opacity(0.1))
                .overlay {
                    VStack(spacing: 16) {
                        Image(systemName: "square.and.arrow.down")
                            .font(.system(size: 48))
                        Text("Drop PNG files here")
                            .font(.headline)
                    }
                }
                .onDrop(of: [.fileURL], isTargeted: nil) { providers in
                    // Handle drop logic
                }
        }
    }
}
```

## Data Models

### Core Models

```swift
enum OutputColor: String, CaseIterable, Equatable {
    case white = "white"
    case black = "black"
}

enum OutputSize: Equatable {
    case original
    case custom(width: Int, height: Int)
}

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
}

struct ResolutionVariant: Equatable {
    let scale: Int // 1, 2, or 3
    let image: NSImage
    let filename: String
}
```

### Asset Metadata Models

```swift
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
```

## Error Handling

### Error Types

```swift
enum SwiftyError: Error, Equatable {
    case imageProcessingFailed(String)
    case fileOperationFailed(String)
    case invalidImageFormat(URL)
    case backgroundRemovalFailed(String)
    case assetCreationFailed(String)
}
```

### Error Handling Strategy

1. **Graceful Degradation**: Continue processing other files when one fails
2. **User Feedback**: Display specific error messages for each failure
3. **Retry Logic**: Allow users to retry failed operations
4. **Logging**: Comprehensive logging for debugging purposes

## Testing Strategy

### Unit Testing

1. **Reducer Testing**: Test all state transitions and action handling
2. **Service Testing**: Mock external dependencies and test business logic
3. **Model Testing**: Validate data model behavior and transformations
4. **Error Handling**: Test all error scenarios and recovery paths

### Integration Testing

1. **File Processing Pipeline**: End-to-end testing of image processing workflow
2. **Asset Creation**: Verify proper Xcode asset folder generation
3. **Drag-and-Drop**: Test file validation and processing initiation

### UI Testing

1. **Drop Zone Interactions**: Test drag-and-drop behavior
2. **Settings Panel**: Verify all configuration options work correctly
3. **Progress Feedback**: Test progress indicators and completion states

### Test Structure

```swift
// Example test structure
class AppReducerTests: XCTestCase {
    func testFileProcessingFlow() {
        let store = TestStore(
            initialState: AppState(),
            reducer: appReducer,
            environment: AppEnvironment.mock
        )
        
        store.send(.dropZone(.filesDropped([mockURL]))) {
            $0.processing.isProcessing = true
        }
        
        store.receive(.processing(.fileProcessed(mockProcessedFile))) {
            $0.processing.processedFiles.append(mockProcessedFile)
        }
    }
}
```

## Implementation Considerations

### Performance Optimizations

1. **Async Processing**: Use async/await for image processing operations
2. **Background Queues**: Process images on background queues to maintain UI responsiveness
3. **Memory Management**: Properly dispose of large image objects
4. **Batch Processing**: Process multiple files concurrently with controlled concurrency

### macOS Integration

1. **Sandboxing**: Handle file access permissions properly
2. **File Bookmarks**: Store security-scoped bookmarks for output folders
3. **Native UI**: Use macOS-specific UI patterns and behaviors
4. **Accessibility**: Implement proper accessibility support

### Dependencies

- **The Composable Architecture**: State management and architecture
- **Core Image**: Image processing and filtering
- **UniformTypeIdentifiers**: File type validation
- **SwiftUI**: User interface framework