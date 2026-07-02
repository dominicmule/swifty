# Requirements Document

## Introduction

Swifty is a macOS application that streamlines the process of converting Flaticon PNGs into SwiftUI-compatible template images. The app provides a simple drag-and-drop interface that automatically processes icons by removing backgrounds, converting to monochrome, generating multiple resolutions, and preparing them for direct import into Xcode projects with proper metadata configuration.

## Requirements

### Requirement 1

**User Story:** As a SwiftUI developer, I want to drag and drop PNG files into the app, so that I can quickly convert multiple icons without manual file selection.

#### Acceptance Criteria

1. WHEN a user drags PNG files over the app window THEN the system SHALL highlight the drop zone to indicate acceptance
2. WHEN a user drops PNG files onto the app window THEN the system SHALL accept and queue all valid PNG files for processing
3. WHEN a user drops non-PNG files THEN the system SHALL reject them and display an appropriate message
4. WHEN a user drops a mix of PNG and non-PNG files THEN the system SHALL accept only the PNG files and notify about rejected files

### Requirement 2

**User Story:** As a developer, I want the app to automatically remove backgrounds from icons, so that I can use them as template images in SwiftUI.

#### Acceptance Criteria

1. WHEN processing a PNG file THEN the system SHALL remove the background automatically
2. WHEN the background removal is complete THEN the system SHALL preserve the original icon shape and details
3. IF the PNG already has a transparent background THEN the system SHALL process it without modification
4. WHEN background removal fails THEN the system SHALL notify the user and skip that file

### Requirement 3

**User Story:** As a SwiftUI developer, I want icons converted to monochrome, so that they can be properly tinted in my app interface.

#### Acceptance Criteria

1. WHEN processing an icon THEN the system SHALL convert it to monochrome by default
2. WHEN converting to monochrome THEN the system SHALL use white as the default foreground color
3. WHEN the user selects black as output color THEN the system SHALL use black as the foreground color
4. WHEN conversion is complete THEN the system SHALL maintain the icon's original shape and proportions

### Requirement 4

**User Story:** As an iOS developer, I want the app to generate @1x, @2x, and @3x versions, so that my icons work properly across all device resolutions.

#### Acceptance Criteria

1. WHEN processing an icon THEN the system SHALL generate three resolution variants: @1x, @2x, and @3x
2. WHEN generating multiple resolutions THEN the system SHALL maintain aspect ratio and quality
3. WHEN the user specifies a custom output size THEN the system SHALL use that as the @1x base size
4. WHEN no custom size is specified THEN the system SHALL use the original image dimensions as @1x

### Requirement 5

**User Story:** As a developer, I want icons saved in a format ready for Xcode import, so that I can directly add them to my Assets.xcassets without additional configuration.

#### Acceptance Criteria

1. WHEN saving processed icons THEN the system SHALL create a folder structure compatible with Assets.xcassets
2. WHEN creating the asset folder THEN the system SHALL include Contents.json with "Render As: Template Image" metadata
3. WHEN organizing output files THEN the system SHALL name files with proper @1x, @2x, @3x suffixes
4. WHEN the process is complete THEN the system SHALL provide a ready-to-import asset folder

### Requirement 6

**User Story:** As a user, I want to customize output settings, so that I can control the color, size, and destination of processed icons.

#### Acceptance Criteria

1. WHEN the app launches THEN the system SHALL provide options for output color (white/black)
2. WHEN the app launches THEN the system SHALL provide options for custom output size
3. WHEN the app launches THEN the system SHALL provide options for output folder selection
4. WHEN settings are changed THEN the system SHALL apply them to all subsequent processing operations
5. WHEN no output folder is specified THEN the system SHALL use a default location in the user's Documents folder

### Requirement 7

**User Story:** As a user, I want real-time feedback during processing, so that I know the status of my icon conversions.

#### Acceptance Criteria

1. WHEN files are being processed THEN the system SHALL display a progress indicator
2. WHEN each file completes processing THEN the system SHALL update the progress status
3. WHEN processing encounters an error THEN the system SHALL display specific error messages
4. WHEN all files are processed THEN the system SHALL display a completion summary with the output location

### Requirement 8

**User Story:** As a macOS user, I want the app to follow platform conventions, so that it feels native and familiar.

#### Acceptance Criteria

1. WHEN the app launches THEN the system SHALL display a native macOS window with standard controls
2. WHEN using the app THEN the system SHALL follow macOS Human Interface Guidelines
3. WHEN the app is minimized or backgrounded THEN the system SHALL continue processing operations
4. WHEN the user quits the app during processing THEN the system SHALL ask for confirmation before terminating