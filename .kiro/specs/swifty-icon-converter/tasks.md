# Implementation Plan

- [x] 1. Set up project dependencies and TCA foundation

  - Add The Composable Architecture package dependency to the Xcode project
  - Create basic TCA structure with AppState, AppAction, and AppReducer
  - Update swiftyApp.swift to use TCA Store
  - _Requirements: 8.1, 8.2_

- [x] 2. Implement core data models and types

  - Create OutputColor enum with white/black cases
  - Create OutputSize enum with original and custom options
  - Create ProcessedFile, ProcessingError, and ResolutionVariant models
  - Create ContentsJSON model for Xcode asset metadata
  - _Requirements: 6.1, 6.2, 5.3, 5.2_

- [x] 3. Create TCA state management structure
- [x] 3.1 Implement AppState and sub-states

  - Create SettingsState with output color, size, and folder properties
  - Create ProcessingState with progress tracking and file lists
  - Create DropZoneState for drag-and-drop interactions
  - Create AppState combining all sub-states
  - _Requirements: 6.1, 6.2, 6.3, 7.1, 7.2_

- [x] 3.2 Implement action types and reducers

  - Create SettingsAction enum for configuration changes
  - Create ProcessingAction enum for file processing events
  - Create DropZoneAction enum for drag-and-drop events
  - Create AppAction combining all action types
  - Implement basic AppReducer with action routing
  - _Requirements: 6.4, 7.3, 1.2, 1.3_

- [x] 4. Create file validation and management services
- [x] 4.1 Implement FileManagerService protocol and implementation

  - Create validatePNGFiles method to filter valid PNG files
  - Create createAssetFolder method for Xcode-compatible folders
  - Create saveResolutions method to save multiple image variants
  - Write unit tests for file validation and folder creation
  - _Requirements: 1.3, 1.4, 5.1, 5.2_

- [x] 4.2 Implement AssetCreatorService for Xcode integration

  - Create createImageSet method to generate asset folders
  - Create generateContentsJSON method with "Template Image" metadata
  - Implement proper file naming with @1x, @2x, @3x suffixes
  - Write unit tests for asset creation and metadata generation
  - _Requirements: 5.2, 5.3, 5.4_

- [x] 5. Implement image processing pipeline
- [x] 5.1 Create ImageProcessingService protocol and Core Image implementation

  - Implement removeBackground method using Core Image filters
  - Create convertToMonochrome method with color options
  - Implement generateResolutions method for @1x, @2x, @3x variants
  - Write unit tests for each image processing operation
  - _Requirements: 2.1, 2.2, 3.1, 3.2, 4.1, 4.2_

- [x] 5.2 Integrate async image processing with TCA effects

  - Create Effect wrappers for async image processing operations
  - Implement error handling for processing failures
  - Add progress tracking for batch processing operations
  - Write integration tests for the complete processing pipeline
  - _Requirements: 2.4, 7.1, 7.2, 7.3_

- [x] 6. Build drag-and-drop interface components
- [x] 6.1 Implement DropZoneView with SwiftUI drag-and-drop

  - Create drop zone UI with highlight states
  - Implement onDrop handler for file URL providers
  - Add visual feedback for drag enter/exit events
  - Integrate with TCA store for state management
  - _Requirements: 1.1, 1.2, 8.1, 8.2_

- [x] 6.2 Add file type validation and user feedback

  - Filter dropped files to accept only PNG types
  - Display appropriate messages for rejected files
  - Handle mixed file type drops with partial acceptance
  - Write UI tests for drag-and-drop interactions
  - _Requirements: 1.3, 1.4, 7.3_

- [x] 7. Create settings and configuration UI
- [x] 7.1 Implement SettingsView for user preferences

  - Create output color picker (white/black options)
  - Add custom size input fields with validation
  - Implement output folder selection with file picker
  - Connect all settings to TCA store actions
  - _Requirements: 6.1, 6.2, 6.3, 6.5_

- [x] 7.2 Add settings persistence and default values

  - Implement UserDefaults integration for settings persistence
  - Set appropriate default values for all settings
  - Add settings validation and error handling
  - Write unit tests for settings management
  - _Requirements: 6.4, 6.5_

- [x] 8. Build processing progress and feedback UI
- [x] 8.1 Implement ProcessingView with progress indicators

  - Create progress bar showing overall completion
  - Display current file being processed
  - Show list of completed and failed files
  - Add processing summary with output location
  - _Requirements: 7.1, 7.2, 7.4_

- [x] 8.2 Add error handling and user notifications

  - Display specific error messages for processing failures
  - Implement retry functionality for failed files
  - Add completion notifications with output folder access
  - Write UI tests for progress and error states
  - _Requirements: 7.3, 7.4_

- [x] 9. Implement main application window and layout
- [x] 9.1 Create MainView with proper layout structure

  - Implement HSplitView layout with drop zone and settings
  - Add processing overlay at bottom of window
  - Configure proper window sizing and constraints
  - Integrate all view components with TCA store
  - _Requirements: 8.1, 8.2_

- [x] 9.2 Add macOS-specific window behaviors

  - Configure window to stay open during processing
  - Implement proper app lifecycle handling
  - Add confirmation dialog for quit during processing
  - Write integration tests for complete user workflows
  - _Requirements: 8.3, 8.4_

- [-] 10. Integrate complete processing workflow
- [x] 10.1 Connect all services through TCA effects

  - Wire file validation to processing pipeline
  - Connect image processing to asset creation
  - Implement batch processing with progress updates
  - Add comprehensive error handling throughout pipeline
  - _Requirements: 2.1, 3.1, 4.1, 5.1, 7.1_

- [x] 10.2 Add end-to-end workflow testing
  - Create integration tests for complete drag-to-output workflow
  - Test error scenarios and recovery paths
  - Validate generated assets can be imported into Xcode
  - Performance test with large batches of files
  - _Requirements: 5.4, 7.4_
