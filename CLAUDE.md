# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Flutter mobile application for tourism in Djibouti called "Visit Djibouti". The app features a progressive onboarding system with anonymous users, providing 0% friction entry and intelligent conversion triggers.

## Key Development Commands

### Flutter Commands
- `flutter run` - Run the app in development mode
- `flutter build apk` - Build Android APK  
- `flutter build ios` - Build iOS app
- `flutter test` - Run all tests
- `flutter analyze` - Run static analysis
- `flutter clean` - Clean build artifacts
- `flutter pub get` - Install dependencies
- `flutter pub upgrade` - Upgrade dependencies

### Code Generation
- `dart run build_runner build` - Generate JSON serialization code
- `dart run build_runner build --delete-conflicting-outputs` - Regenerate with conflicts
- `flutter gen-l10n` - Generate localization files

### Testing
- `flutter test test/widget_test.dart` - Run specific widget test
- `flutter test --coverage` - Run tests with coverage report

## Architecture Overview

### Core Architecture
The app follows a layered architecture pattern:

**Core Layer (`lib/core/`)**:
- `api/` - HTTP client setup with Dio, API endpoints, and authentication interceptors
- `models/` - Data models with JSON serialization (using json_annotation/json_serializable)
- `services/` - Business logic services (authentication, localization, favorites, etc.)
- `enums/` - Application enums and constants

**Presentation Layer (`lib/presentation/`)**:
- `pages/` - Screen widgets organized by feature
- `widgets/` - Reusable UI components

### State Management
- **Current**: StatefulWidget with setState
- **Services**: Singleton services for shared state (LocalizationService, AnonymousAuthService)
- **Future**: Planned migration to BLoC pattern

### API Integration
**Backend**: Laravel API at `http://197.241.32.130:8080/api`

**Authentication**: Anonymous user system with automatic token generation and management via `AnonymousAuthService`. The `ApiClient` automatically injects bearer tokens via Dio interceptors.

**Key Services**:
- `PoiService` - Points of Interest management
- `EventService` - Events and registrations
- `FavoritesService` - User favorites management
- `AnonymousAuthService` - Anonymous authentication flow
- `ReviewService` - Review and rating system for POIs
- `LocationService` - **NEW** Geolocation with geolocator package (permissions, position tracking, distance calculation)
- `DirectionsService` - Opens the Google Maps app for turn-by-turn directions (no API key)

### Navigation Architecture
**Main Structure**: `MainNavigationPage` with bottom navigation using `IndexedStack`

**5 Main Tabs**:
- Home - Tourism highlights
- Discover - POIs exploration with category filtering
- Events - Event calendar and registration system
- Map - MapLibre + OpenFreeMap with clustering, category markers, geolocation; directions open Google Maps app
- Favorites - Saved places with modern card design

**Additional Navigation**: `AppDrawer` with profile access and settings

### Data Models
All models use `json_annotation` for serialization:
- `Poi` - Points of Interest with media, categories, ratings
- `Event` - Tourism events with registration capabilities
- `Category` - Content categorization
- `AnonymousUser` - User data for anonymous authentication
- `Review` - User reviews with ratings, comments, and statistics
- `ReviewAuthor` - Review author information with verification status
- `ReviewStatistics` - Aggregated review data with rating distribution
- `OperatorResponse` - Operator responses to reviews
- Response wrappers (`ApiResponse`, `PoiListResponse`, `ReviewListResponse`, etc.)

### Localization
**Supported Languages**: French (default), English, Arabic
**Implementation**: 
- `flutter_localizations` with ARB files in `lib/l10n/`
- `LocalizationService` manages locale switching
- Generated files in `lib/generated/l10n/`

## Key Features

**Implemented**:
- Tourism content (POIs, events, categories) connected to live API
- Progressive anonymous user onboarding
- Multilingual support (French, English, Arabic)
- Event registration system
- Favorites management
- Review and rating system for POIs
- **MapLibre maps (OpenFreeMap tiles)** with:
  - Native marker clustering (GeoJSON source)
  - Custom category-based marker icons (color-coded by POI type)
  - Geolocation with real-time user position
  - Directions delegated to the Google Maps app (no API key)
  - Distance calculation from user position
  - Search and filter POIs on map
  - Offline map fallback with cached POIs
- Modern Material Design 3 UI

**In Development**:
- Activity system (similar to events)

## API Endpoints

Backend organized in categories (see `ApiConstants`):
- **Authentication**: `/auth/*` - register, login, logout, profile
- **POIs**: `/pois/*` - listing, nearby, by category, details
- **Events**: `/events/*` - listing, details, registration
- **Activities**: `/activities/*` - listing, details, registration
- **Favorites**: `/favorites/*` - POIs/events, toggle, stats
- **Reviews**: `/pois/{id}/reviews` - CRUD operations, vote helpful, statistics
- **Reservations**: `/reservations` - create, cancel, delete (by confirmation number)
- **Organization**: `/organization`, `/external-links`
- **Additional**: embassies, tour operators, app settings

## Design System

**Color Scheme** (Djibouti-inspired):
- Primary Blue: `#3860F8` - Main brand color
- Dark Blue: `#1D2233`
- Djibouti Blue: `#0072CE` (flag inspired)
- Djibouti Green: `#009639` (flag inspired)
- Desert Sand: `#E8D5A3`

**UI Framework**: Material Design 3 with consistent theming:
- Cards with 12px border radius and elevation 4
- Bottom navigation with custom icon states
- AppBar with primary color background
- Responsive design for multiple screen sizes

## Dependencies

**Core Dependencies**:
- `flutter_localizations` & `intl` - Internationalization
- `dio: ^5.3.0` - HTTP client with interceptors
- `json_annotation: ^4.8.1` - JSON serialization annotations

**Storage & State**:
- `shared_preferences: ^2.2.0` - Simple key-value storage
- `flutter_secure_storage: ^9.0.0` - Secure token storage

**Maps & External**:
- `maplibre_gl` - MapLibre maps (OpenFreeMap vector tiles), native clustering
- `geolocator: ^12.0.0` - **NEW** Geolocation and permissions management
- `url_launcher: ^6.2.0` - External URL handling

**UI & Performance**:
- `cached_network_image: ^3.3.1` - Image caching
- `shimmer: ^3.0.0` - Loading state animations

**Device Information**:
- `device_info_plus: ^10.1.0` - Device details
- `package_info_plus: ^8.0.0` - App version info
- `connectivity_plus: ^6.0.5` - Network status

**Development**:
- `flutter_lints: ^5.0.0` - Linting rules
- `json_serializable: ^6.7.1` & `build_runner: ^2.4.6` - Code generation
- `flutter_launcher_icons: ^0.13.1` - App icon generation

## Implementation Status

### ✅ Completed
- Anonymous user authentication system with automatic token management
- Complete API client setup with Dio interceptors for auth and logging
- Full data model layer with JSON serialization
- Service layer for POIs, events, favorites, reviews, and localization
- 5-tab navigation with IndexedStack preservation
- Modern Material Design 3 UI with Djibouti theming
- Multilingual support (French, English, Arabic)
- Comprehensive reservation system with creation, cancellation, and deletion
- Complete offline mode with intelligent caching and synchronization
- Review and rating system for POIs with statistics and voting

### 🚀 Next Steps
1. ~~Connect live API endpoints~~ ✅ **DONE** - All endpoints connected and functional
2. Implement Google Maps with POI markers
3. ~~Add offline caching and synchronization~~ ✅ **DONE** - Full offline system implemented
4. Migrate to BLoC for state management
5. Add comprehensive testing suite

## Development Notes

### Anonymous User Flow
The app implements a "0% friction" onboarding:
1. `AnonymousAuthService` automatically creates anonymous users on first launch
2. Tokens are managed transparently via secure storage
3. Conversion prompts encourage account creation at strategic moments
4. `ConversionTriggerService` tracks user engagement for optimal conversion timing

### API Client Architecture
`ApiClient` (singleton) with Dio configuration:
- Automatic bearer token injection via interceptors
- Request/response logging in debug builds only (`LogInterceptor` behind `kDebugMode`, headers never logged)
- Configurable timeout settings (30s)
- Language header management for localization

### Logging
- Never use `print()`/`debugPrint()`: use `logDebug()` from `lib/core/utils/app_logger.dart`, which is a no-op in release/profile.
- Never log headers, tokens, passwords, OTPs, or request/response bodies outside `kDebugMode`.
- Safety net: `main.dart` overrides `print` in the `runZonedGuarded` zone so release builds print nothing.

### Offline Mode Architecture
Complete offline system implemented with intelligent caching and synchronization:

**Core Services:**
- `ConnectivityService` - Automatic network detection with `connectivity_plus`
- `CacheService` - Smart caching with expiration (15min normal, 7 days offline)
- `SyncService` - Automatic sync on connectivity restoration

**Features:**
- Automatic offline detection with visual indicators
- Data persistence for POIs, events, and favorites
- Background synchronization when network returns
- Region-based data download (all 6 Djibouti regions)
- Cache statistics and management UI
- Smart cache expiration with offline fallback

**UI Components:**
- `OfflineIndicator` - Animated connectivity status bar
- `OfflineSettingsPage` - Complete offline management interface
- `ConnectivityIcon` - AppBar status indicator

**Integration:**
- Services initialized at app startup
- POI and Event services use cache automatically
- Seamless online/offline experience
- Navigation available from Settings and App Drawer

### Reservation System
Full-featured reservation management:

**Core Features:**
- Create reservations for POIs and Events that accept reservations
- Unified form with date/time pickers and contact information
- Real-time validation and availability checking
- Confirmation number-based operations (not ID-based)

**Management:**
- List all reservations with filtering (All, Confirmed, Pending, Cancelled)
- Cancel pending reservations
- Delete cancelled reservations permanently
- Detailed reservation information modal

**API Integration:**
- `POST /api/reservations` - Create new reservations
- `PATCH /api/reservations/{confirmation_number}/cancel` - Cancel reservations
- `DELETE /api/reservations/{confirmation_number}` - Delete cancelled reservations
- `GET /api/reservations` - List user reservations with filtering

### Review System (POIs Only)
Complete review and rating system for Points of Interest:

**Core Features:**
- 1-5 star rating system (required)
- Optional title (max 100 characters)
- Optional comment (max 1000 characters)
- Review statistics with rating distribution
- "Helpful" voting system
- Operator responses to reviews
- Review author verification badges

**Data Models:**
- `Review` - Complete review with rating, title, comment, helpful count
- `ReviewAuthor` - Author info with verified status and "is_me" flag
- `ReviewStatistics` - Average rating, total count, distribution by stars
- `OperatorResponse` - Responses from POI operators
- `ReviewListResponse` - Paginated list with meta and statistics
- `ReviewResponse` - Single review response wrapper

**UI Components:**
- `ReviewsSection` - Main widget displaying reviews list, statistics, and filters
- `ReviewFormWidget` - Modal bottom sheet for creating/editing reviews
- Empty state with call-to-action for first review
- Star rating visualization (gold #FFB800)
- Pagination support with "Load More" button
- Rating filter buttons (All, 5⭐, 4⭐, etc.)

**Service Layer (`ReviewService`):**
- `getPoiReviews()` - Fetch reviews with pagination, sorting, and filtering
- `createReview()` - Create new review (rating required, title/comment optional)
- `updateReview()` - Edit existing review
- `deleteReview()` - Delete user's own review
- `voteHelpful()` - Vote review as helpful (once per user)
- `getMyReviews()` - Get current user's reviews across all POIs

**API Endpoints:**
- `GET /pois/{id}/reviews` - List reviews with stats (params: sort_by, sort_order, rating, page, per_page)
- `POST /pois/{id}/reviews` - Create review
- `PUT /pois/{id}/reviews/{review_id}` - Update review
- `DELETE /pois/{id}/reviews/{review_id}` - Delete review
- `POST /pois/{id}/reviews/{review_id}/vote-helpful` - Vote helpful
- `GET /reviews/my-reviews` - Get user's reviews

**Integration:**
- Reviews section integrated into `PoiDetailPage` below reservation section
- Only logged-in users can write reviews (anonymous users see login prompt)
- Real-time statistics update after review submission
- Automatic refresh after create/edit/delete operations

**Known Issues Fixed:**
- `helpfulCount` is nullable (`int?`) with default value 0 to handle new reviews with no votes
- `poiId` is optional in Review model (not returned by API in review lists)
- Better display of helpful count: only shows number when > 0
- Button wrapped in `Flexible` to prevent BoxConstraints errors
- Mounted checks for async operations to prevent state updates after disposal

### Maps (MapLibre + OpenFreeMap)
No Google Maps SDK and no API key. Maps use `maplibre_gl` (native MapLibre SDK) with OpenFreeMap vector tiles (`liberty` style) - free, keyless, production use allowed.

- `MapConfig` (`lib/core/config/map_config.dart`) - style URL, label font, Djibouti center, zoom and clustering settings.
- `MapPage` - a GeoJSON source with native clustering (`cluster: true`, off above zoom 16) and 3 layers: cluster circles, cluster counts, category icons. Taps go through `onMapClick` + `queryRenderedFeatures`: tapping a cluster zooms in, tapping a point opens its bottom sheet. Native user-location dot.
- `MapMarkerHelper` - category -> color/icon, and `renderMarkerPng()` draws each category icon to PNG once, registered with `addImage` on style load.
- `MapLocationPreview` (`lib/presentation/widgets/`) - mini-map used by POI/event detail pages.
- Attribution (OpenFreeMap / OpenMapTiles / OpenStreetMap) comes from the style via MapLibre's native attribution button - keep it enabled.
- **Directions**: no in-app routing. `DirectionsService.openGoogleMapsDirections()` opens the Google Maps app (or browser) via a `google.com/maps/dir/?api=1` URL, which needs no API key.
- iOS minimum deployment target is 15.5 (required by maplibre_gl).

### Code Generation
- `dart run build_runner build` - Generate JSON serialization code
- `dart run build_runner build --delete-conflicting-outputs` - Regenerate with conflicts
- `flutter gen-l10n` - Generate localization files

### Testing
- `flutter test test/widget_test.dart` - Run specific widget test
- `flutter test --coverage` - Run tests with coverage report

## Architecture Overview

### Core Architecture
The app follows a layered architecture pattern:

**Core Layer (`lib/core/`)**:
- `api/` - HTTP client setup with Dio, API endpoints, and authentication interceptors
- `models/` - Data models with JSON serialization (using json_annotation/json_serializable)
- `services/` - Business logic services (authentication, localization, favorites, etc.)
- `enums/` - Application enums and constants

**Presentation Layer (`lib/presentation/`)**:
- `pages/` - Screen widgets organized by feature
- `widgets/` - Reusable UI components

### State Management
- **Current**: StatefulWidget with setState
- **Services**: Singleton services for shared state (LocalizationService, AnonymousAuthService)
- **Future**: Planned migration to BLoC pattern

### API Integration
**Backend**: Laravel API at `http://197.241.32.130:8080/api`

**Authentication**: Anonymous user system with automatic token generation and management via `AnonymousAuthService`. The `ApiClient` automatically injects bearer tokens via Dio interceptors.

**Key Services**:
- `PoiService` - Points of Interest management
- `EventService` - Events and registrations
- `FavoritesService` - User favorites management
- `AnonymousAuthService` - Anonymous authentication flow
- `ReviewService` - Review and rating system for POIs
- `LocationService` - **NEW** Geolocation with geolocator package (permissions, position tracking, distance calculation)
- `DirectionsService` - Opens the Google Maps app for turn-by-turn directions (no API key)

### Navigation Architecture
**Main Structure**: `MainNavigationPage` with bottom navigation using `IndexedStack`

**5 Main Tabs**:
- Home - Tourism highlights
- Discover - POIs exploration with category filtering
- Events - Event calendar and registration system
- Map - MapLibre + OpenFreeMap with clustering, category markers, geolocation; directions open Google Maps app
- Favorites - Saved places with modern card design

**Additional Navigation**: `AppDrawer` with profile access and settings

### Data Models
All models use `json_annotation` for serialization:
- `Poi` - Points of Interest with media, categories, ratings
- `Event` - Tourism events with registration capabilities
- `Category` - Content categorization
- `AnonymousUser` - User data for anonymous authentication
- `Review` - User reviews with ratings, comments, and statistics
- `ReviewAuthor` - Review author information with verification status
- `ReviewStatistics` - Aggregated review data with rating distribution
- `OperatorResponse` - Operator responses to reviews
- Response wrappers (`ApiResponse`, `PoiListResponse`, `ReviewListResponse`, etc.)

### Localization
**Supported Languages**: French (default), English, Arabic
**Implementation**: 
- `flutter_localizations` with ARB files in `lib/l10n/`
- `LocalizationService` manages locale switching
- Generated files in `lib/generated/l10n/`

## Key Features

**Implemented**:
- Tourism content (POIs, events, categories) connected to live API
- Progressive anonymous user onboarding
- Multilingual support (French, English, Arabic)
- Event registration system
- Favorites management
- Review and rating system for POIs
- **MapLibre maps (OpenFreeMap tiles)** with:
  - Native marker clustering (GeoJSON source)
  - Custom category-based marker icons (color-coded by POI type)
  - Geolocation with real-time user position
  - Directions delegated to the Google Maps app (no API key)
  - Distance calculation from user position
  - Search and filter POIs on map
  - Offline map fallback with cached POIs
- Modern Material Design 3 UI

**In Development**:
- Activity system (similar to events)

## API Endpoints

Backend organized in categories (see `ApiConstants`):
- **Authentication**: `/auth/*` - register, login, logout, profile
- **POIs**: `/pois/*` - listing, nearby, by category, details
- **Events**: `/events/*` - listing, details, registration
- **Activities**: `/activities/*` - listing, details, registration
- **Favorites**: `/favorites/*` - POIs/events, toggle, stats
- **Reviews**: `/pois/{id}/reviews` - CRUD operations, vote helpful, statistics
- **Reservations**: `/reservations` - create, cancel, delete (by confirmation number)
- **Organization**: `/organization`, `/external-links`
- **Additional**: embassies, tour operators, app settings

## Design System

**Color Scheme** (Djibouti-inspired):
- Primary Blue: `#3860F8` - Main brand color
- Dark Blue: `#1D2233`
- Djibouti Blue: `#0072CE` (flag inspired)
- Djibouti Green: `#009639` (flag inspired)
- Desert Sand: `#E8D5A3`

**UI Framework**: Material Design 3 with consistent theming:
- Cards with 12px border radius and elevation 4
- Bottom navigation with custom icon states
- AppBar with primary color background
- Responsive design for multiple screen sizes

## Dependencies

**Core Dependencies**:
- `flutter_localizations` & `intl` - Internationalization
- `dio: ^5.3.0` - HTTP client with interceptors
- `json_annotation: ^4.8.1` - JSON serialization annotations

**Storage & State**:
- `shared_preferences: ^2.2.0` - Simple key-value storage
- `flutter_secure_storage: ^9.0.0` - Secure token storage

**Maps & External**:
- `maplibre_gl` - MapLibre maps (OpenFreeMap vector tiles), native clustering
- `geolocator: ^12.0.0` - **NEW** Geolocation and permissions management
- `url_launcher: ^6.2.0` - External URL handling

**UI & Performance**:
- `cached_network_image: ^3.3.1` - Image caching
- `shimmer: ^3.0.0` - Loading state animations

**Device Information**:
- `device_info_plus: ^10.1.0` - Device details
- `package_info_plus: ^8.0.0` - App version info
- `connectivity_plus: ^6.0.5` - Network status

**Development**:
- `flutter_lints: ^5.0.0` - Linting rules
- `json_serializable: ^6.7.1` & `build_runner: ^2.4.6` - Code generation
- `flutter_launcher_icons: ^0.13.1` - App icon generation

## Implementation Status

### ✅ Completed
- Anonymous user authentication system with automatic token management
- Complete API client setup with Dio interceptors for auth and logging
- Full data model layer with JSON serialization
- Service layer for POIs, events, favorites, reviews, and localization
- 5-tab navigation with IndexedStack preservation
- Modern Material Design 3 UI with Djibouti theming
- Multilingual support (French, English, Arabic)
- Comprehensive reservation system with creation, cancellation, and deletion
- Complete offline mode with intelligent caching and synchronization
- Review and rating system for POIs with statistics and voting

### 🚀 Next Steps
1. ~~Connect live API endpoints~~ ✅ **DONE** - All endpoints connected and functional
2. Implement Google Maps with POI markers
3. ~~Add offline caching and synchronization~~ ✅ **DONE** - Full offline system implemented
4. Migrate to BLoC for state management
5. Add comprehensive testing suite

## Development Notes

### Anonymous User Flow
The app implements a "0% friction" onboarding:
1. `AnonymousAuthService` automatically creates anonymous users on first launch
2. Tokens are managed transparently via secure storage
3. Conversion prompts encourage account creation at strategic moments
4. `ConversionTriggerService` tracks user engagement for optimal conversion timing

### API Client Architecture
`ApiClient` (singleton) with Dio configuration:
- Automatic bearer token injection via interceptors
- Request/response logging in debug builds only (`LogInterceptor` behind `kDebugMode`, headers never logged)
- Configurable timeout settings (30s)
- Language header management for localization

### Offline Mode Architecture
Complete offline system implemented with intelligent caching and synchronization:

**Core Services:**
- `ConnectivityService` - Automatic network detection with `connectivity_plus`
- `CacheService` - Smart caching with expiration (15min normal, 7 days offline)
- `SyncService` - Automatic sync on connectivity restoration

**Features:**
- Automatic offline detection with visual indicators
- Data persistence for POIs, events, and favorites
- Background synchronization when network returns
- Region-based data download (all 6 Djibouti regions)
- Cache statistics and management UI
- Smart cache expiration with offline fallback

**UI Components:**
- `OfflineIndicator` - Animated connectivity status bar
- `OfflineSettingsPage` - Complete offline management interface
- `ConnectivityIcon` - AppBar status indicator

**Integration:**
- Services initialized at app startup
- POI and Event services use cache automatically
- Seamless online/offline experience
- Navigation available from Settings and App Drawer

### Reservation System
Full-featured reservation management:

**Core Features:**
- Create reservations for POIs and Events that accept reservations
- Unified form with date/time pickers and contact information
- Real-time validation and availability checking
- Confirmation number-based operations (not ID-based)

**Management:**
- List all reservations with filtering (All, Confirmed, Pending, Cancelled)
- Cancel pending reservations
- Delete cancelled reservations permanently
- Detailed reservation information modal

**API Integration:**
- `POST /api/reservations` - Create new reservations
- `PATCH /api/reservations/{confirmation_number}/cancel` - Cancel reservations
- `DELETE /api/reservations/{confirmation_number}` - Delete cancelled reservations
- `GET /api/reservations` - List user reservations with filtering

### Review System (POIs Only)
Complete review and rating system for Points of Interest:

**Core Features:**
- 1-5 star rating system (required)
- Optional title (max 100 characters)
- Optional comment (max 1000 characters)
- Review statistics with rating distribution
- "Helpful" voting system
- Operator responses to reviews
- Review author verification badges

**Data Models:**
- `Review` - Complete review with rating, title, comment, helpful count
- `ReviewAuthor` - Author info with verified status and "is_me" flag
- `ReviewStatistics` - Average rating, total count, distribution by stars
- `OperatorResponse` - Responses from POI operators
- `ReviewListResponse` - Paginated list with meta and statistics
- `ReviewResponse` - Single review response wrapper

**UI Components:**
- `ReviewsSection` - Main widget displaying reviews list, statistics, and filters
- `ReviewFormWidget` - Modal bottom sheet for creating/editing reviews
- Empty state with call-to-action for first review
- Star rating visualization (gold #FFB800)
- Pagination support with "Load More" button
- Rating filter buttons (All, 5⭐, 4⭐, etc.)

**Service Layer (`ReviewService`):**
- `getPoiReviews()` - Fetch reviews with pagination, sorting, and filtering
- `createReview()` - Create new review (rating required, title/comment optional)
- `updateReview()` - Edit existing review
- `deleteReview()` - Delete user's own review
- `voteHelpful()` - Vote review as helpful (once per user)
- `getMyReviews()` - Get current user's reviews across all POIs

**API Endpoints:**
- `GET /pois/{id}/reviews` - List reviews with stats (params: sort_by, sort_order, rating, page, per_page)
- `POST /pois/{id}/reviews` - Create review
- `PUT /pois/{id}/reviews/{review_id}` - Update review
- `DELETE /pois/{id}/reviews/{review_id}` - Delete review
- `POST /pois/{id}/reviews/{review_id}/vote-helpful` - Vote helpful
- `GET /reviews/my-reviews` - Get user's reviews

**Integration:**
- Reviews section integrated into `PoiDetailPage` below reservation section
- Only logged-in users can write reviews (anonymous users see login prompt)
- Real-time statistics update after review submission
- Automatic refresh after create/edit/delete operations

**Known Issues Fixed:**
- `helpfulCount` is nullable (`int?`) with default value 0 to handle new reviews with no votes
- `poiId` is optional in Review model (not returned by API in review lists)
- Better display of helpful count: only shows number when > 0
- Button wrapped in `Flexible` to prevent BoxConstraints errors
- Mounted checks for async operations to prevent state updates after disposal

### Maps (MapLibre + OpenFreeMap)
No Google Maps SDK and no API key. Maps use `maplibre_gl` (native MapLibre SDK) with OpenFreeMap vector tiles (`liberty` style) - free, keyless, production use allowed.

- `MapConfig` (`lib/core/config/map_config.dart`) - style URL, label font, Djibouti center, zoom and clustering settings.
- `MapPage` - a GeoJSON source with native clustering (`cluster: true`, off above zoom 16) and 3 layers: cluster circles, cluster counts, category icons. Taps go through `onMapClick` + `queryRenderedFeatures`: tapping a cluster zooms in, tapping a point opens its bottom sheet. Native user-location dot.
- `MapMarkerHelper` - category -> color/icon, and `renderMarkerPng()` draws each category icon to PNG once, registered with `addImage` on style load.
- `MapLocationPreview` (`lib/presentation/widgets/`) - mini-map used by POI/event detail pages.
- Attribution (OpenFreeMap / OpenMapTiles / OpenStreetMap) comes from the style via MapLibre's native attribution button - keep it enabled.
- **Directions**: no in-app routing. `DirectionsService.openGoogleMapsDirections()` opens the Google Maps app (or browser) via a `google.com/maps/dir/?api=1` URL, which needs no API key.
- iOS minimum deployment target is 15.5 (required by maplibre_gl).

### Code Generation
- `dart run build_runner build` - Generate JSON serialization code
- `dart run build_runner build --delete-conflicting-outputs` - Regenerate with conflicts
- `flutter gen-l10n` - Generate localization files

### Testing
- `flutter test test/widget_test.dart` - Run specific widget test
- `flutter test --coverage` - Run tests with coverage report

## Architecture Overview

### Core Architecture
The app follows a layered architecture pattern:

**Core Layer (`lib/core/`)**:
- `api/` - HTTP client setup with Dio, API endpoints, and authentication interceptors
- `models/` - Data models with JSON serialization (using json_annotation/json_serializable)
- `services/` - Business logic services (authentication, localization, favorites, etc.)
- `enums/` - Application enums and constants

**Presentation Layer (`lib/presentation/`)**:
- `pages/` - Screen widgets organized by feature
- `widgets/` - Reusable UI components

### State Management
- **Current**: StatefulWidget with setState
- **Services**: Singleton services for shared state (LocalizationService, AnonymousAuthService)
- **Future**: Planned migration to BLoC pattern

### API Integration
**Backend**: Laravel API at `http://197.241.32.130:8080/api`

**Authentication**: Anonymous user system with automatic token generation and management via `AnonymousAuthService`. The `ApiClient` automatically injects bearer tokens via Dio interceptors.

**Key Services**:
- `PoiService` - Points of Interest management
- `EventService` - Events and registrations
- `FavoritesService` - User favorites management
- `AnonymousAuthService` - Anonymous authentication flow
- `ReviewService` - Review and rating system for POIs
- `LocationService` - **NEW** Geolocation with geolocator package (permissions, position tracking, distance calculation)
- `DirectionsService` - Opens the Google Maps app for turn-by-turn directions (no API key)

### Navigation Architecture
**Main Structure**: `MainNavigationPage` with bottom navigation using `IndexedStack`

**5 Main Tabs**:
- Home - Tourism highlights
- Discover - POIs exploration with category filtering
- Events - Event calendar and registration system
- Map - MapLibre + OpenFreeMap with clustering, category markers, geolocation; directions open Google Maps app
- Favorites - Saved places with modern card design

**Additional Navigation**: `AppDrawer` with profile access and settings

### Data Models
All models use `json_annotation` for serialization:
- `Poi` - Points of Interest with media, categories, ratings
- `Event` - Tourism events with registration capabilities
- `Category` - Content categorization
- `AnonymousUser` - User data for anonymous authentication
- `Review` - User reviews with ratings, comments, and statistics
- `ReviewAuthor` - Review author information with verification status
- `ReviewStatistics` - Aggregated review data with rating distribution
- `OperatorResponse` - Operator responses to reviews
- Response wrappers (`ApiResponse`, `PoiListResponse`, `ReviewListResponse`, etc.)

### Localization
**Supported Languages**: French (default), English, Arabic
**Implementation**: 
- `flutter_localizations` with ARB files in `lib/l10n/`
- `LocalizationService` manages locale switching
- Generated files in `lib/generated/l10n/`

## Key Features

**Implemented**:
- Tourism content (POIs, events, categories) connected to live API
- Progressive anonymous user onboarding
- Multilingual support (French, English, Arabic)
- Event registration system
- Favorites management
- Review and rating system for POIs
- **MapLibre maps (OpenFreeMap tiles)** with:
  - Native marker clustering (GeoJSON source)
  - Custom category-based marker icons (color-coded by POI type)
  - Geolocation with real-time user position
  - Directions delegated to the Google Maps app (no API key)
  - Distance calculation from user position
  - Search and filter POIs on map
  - Offline map fallback with cached POIs
- Modern Material Design 3 UI

**In Development**:
- Activity system (similar to events)

## API Endpoints

Backend organized in categories (see `ApiConstants`):
- **Authentication**: `/auth/*` - register, login, logout, profile
- **POIs**: `/pois/*` - listing, nearby, by category, details
- **Events**: `/events/*` - listing, details, registration
- **Activities**: `/activities/*` - listing, details, registration
- **Favorites**: `/favorites/*` - POIs/events, toggle, stats
- **Reviews**: `/pois/{id}/reviews` - CRUD operations, vote helpful, statistics
- **Reservations**: `/reservations` - create, cancel, delete (by confirmation number)
- **Organization**: `/organization`, `/external-links`
- **Additional**: embassies, tour operators, app settings

## Design System

**Color Scheme** (Djibouti-inspired):
- Primary Blue: `#3860F8` - Main brand color
- Dark Blue: `#1D2233`
- Djibouti Blue: `#0072CE` (flag inspired)
- Djibouti Green: `#009639` (flag inspired)
- Desert Sand: `#E8D5A3`

**UI Framework**: Material Design 3 with consistent theming:
- Cards with 12px border radius and elevation 4
- Bottom navigation with custom icon states
- AppBar with primary color background
- Responsive design for multiple screen sizes

## Dependencies

**Core Dependencies**:
- `flutter_localizations` & `intl` - Internationalization
- `dio: ^5.3.0` - HTTP client with interceptors
- `json_annotation: ^4.8.1` - JSON serialization annotations

**Storage & State**:
- `shared_preferences: ^2.2.0` - Simple key-value storage
- `flutter_secure_storage: ^9.0.0` - Secure token storage

**Maps & External**:
- `maplibre_gl` - MapLibre maps (OpenFreeMap vector tiles), native clustering
- `geolocator: ^12.0.0` - **NEW** Geolocation and permissions management
- `url_launcher: ^6.2.0` - External URL handling

**UI & Performance**:
- `cached_network_image: ^3.3.1` - Image caching
- `shimmer: ^3.0.0` - Loading state animations

**Device Information**:
- `device_info_plus: ^10.1.0` - Device details
- `package_info_plus: ^8.0.0` - App version info
- `connectivity_plus: ^6.0.5` - Network status

**Development**:
- `flutter_lints: ^5.0.0` - Linting rules
- `json_serializable: ^6.7.1` & `build_runner: ^2.4.6` - Code generation
- `flutter_launcher_icons: ^0.13.1` - App icon generation

## Implementation Status

### ✅ Completed
- Anonymous user authentication system with automatic token management
- Complete API client setup with Dio interceptors for auth and logging
- Full data model layer with JSON serialization
- Service layer for POIs, events, favorites, reviews, and localization
- 5-tab navigation with IndexedStack preservation
- Modern Material Design 3 UI with Djibouti theming
- Multilingual support (French, English, Arabic)
- Comprehensive reservation system with creation, cancellation, and deletion
- Complete offline mode with intelligent caching and synchronization
- Review and rating system for POIs with statistics and voting

### 🚀 Next Steps
1. ~~Connect live API endpoints~~ ✅ **DONE** - All endpoints connected and functional
2. Implement Google Maps with POI markers
3. ~~Add offline caching and synchronization~~ ✅ **DONE** - Full offline system implemented
4. Migrate to BLoC for state management
5. Add comprehensive testing suite

## Development Notes

### Anonymous User Flow
The app implements a "0% friction" onboarding:
1. `AnonymousAuthService` automatically creates anonymous users on first launch
2. Tokens are managed transparently via secure storage
3. Conversion prompts encourage account creation at strategic moments
4. `ConversionTriggerService` tracks user engagement for optimal conversion timing

### API Client Architecture
`ApiClient` (singleton) with Dio configuration:
- Automatic bearer token injection via interceptors
- Request/response logging in debug builds only (`LogInterceptor` behind `kDebugMode`, headers never logged)
- Configurable timeout settings (30s)
- Language header management for localization

### Offline Mode Architecture
Complete offline system implemented with intelligent caching and synchronization:

**Core Services:**
- `ConnectivityService` - Automatic network detection with `connectivity_plus`
- `CacheService` - Smart caching with expiration (15min normal, 7 days offline)
- `SyncService` - Automatic sync on connectivity restoration

**Features:**
- Automatic offline detection with visual indicators
- Data persistence for POIs, events, and favorites
- Background synchronization when network returns
- Region-based data download (all 6 Djibouti regions)
- Cache statistics and management UI
- Smart cache expiration with offline fallback

**UI Components:**
- `OfflineIndicator` - Animated connectivity status bar
- `OfflineSettingsPage` - Complete offline management interface
- `ConnectivityIcon` - AppBar status indicator

**Integration:**
- Services initialized at app startup
- POI and Event services use cache automatically
- Seamless online/offline experience
- Navigation available from Settings and App Drawer

### Reservation System
Full-featured reservation management:

**Core Features:**
- Create reservations for POIs and Events that accept reservations
- Unified form with date/time pickers and contact information
- Real-time validation and availability checking
- Confirmation number-based operations (not ID-based)

**Management:**
- List all reservations with filtering (All, Confirmed, Pending, Cancelled)
- Cancel pending reservations
- Delete cancelled reservations permanently
- Detailed reservation information modal

**API Integration:**
- `POST /api/reservations` - Create new reservations
- `PATCH /api/reservations/{confirmation_number}/cancel` - Cancel reservations
- `DELETE /api/reservations/{confirmation_number}` - Delete cancelled reservations
- `GET /api/reservations` - List user reservations with filtering

### Review System (POIs Only)
Complete review and rating system for Points of Interest:

**Core Features:**
- 1-5 star rating system (required)
- Optional title (max 100 characters)
- Optional comment (max 1000 characters)
- Review statistics with rating distribution
- "Helpful" voting system
- Operator responses to reviews
- Review author verification badges

**Data Models:**
- `Review` - Complete review with rating, title, comment, helpful count
- `ReviewAuthor` - Author info with verified status and "is_me" flag
- `ReviewStatistics` - Average rating, total count, distribution by stars
- `OperatorResponse` - Responses from POI operators
- `ReviewListResponse` - Paginated list with meta and statistics
- `ReviewResponse` - Single review response wrapper

**UI Components:**
- `ReviewsSection` - Main widget displaying reviews list, statistics, and filters
- `ReviewFormWidget` - Modal bottom sheet for creating/editing reviews
- Empty state with call-to-action for first review
- Star rating visualization (gold #FFB800)
- Pagination support with "Load More" button
- Rating filter buttons (All, 5⭐, 4⭐, etc.)

**Service Layer (`ReviewService`):**
- `getPoiReviews()` - Fetch reviews with pagination, sorting, and filtering
- `createReview()` - Create new review (rating required, title/comment optional)
- `updateReview()` - Edit existing review
- `deleteReview()` - Delete user's own review
- `voteHelpful()` - Vote review as helpful (once per user)
- `getMyReviews()` - Get current user's reviews across all POIs

**API Endpoints:**
- `GET /pois/{id}/reviews` - List reviews with stats (params: sort_by, sort_order, rating, page, per_page)
- `POST /pois/{id}/reviews` - Create review
- `PUT /pois/{id}/reviews/{review_id}` - Update review
- `DELETE /pois/{id}/reviews/{review_id}` - Delete review
- `POST /pois/{id}/reviews/{review_id}/vote-helpful` - Vote helpful
- `GET /reviews/my-reviews` - Get user's reviews

**Integration:**
- Reviews section integrated into `PoiDetailPage` below reservation section
- Only logged-in users can write reviews (anonymous users see login prompt)
- Real-time statistics update after review submission
- Automatic refresh after create/edit/delete operations

**Known Issues Fixed:**
- `helpfulCount` is nullable (`int?`) with default value 0 to handle new reviews with no votes
- `poiId` is optional in Review model (not returned by API in review lists)
- Better display of helpful count: only shows number when > 0
- Button wrapped in `Flexible` to prevent BoxConstraints errors
- Mounted checks for async operations to prevent state updates after disposal

### Maps (MapLibre + OpenFreeMap)
No Google Maps SDK and no API key. Maps use `maplibre_gl` (native MapLibre SDK) with OpenFreeMap vector tiles (`liberty` style) - free, keyless, production use allowed.

- `MapConfig` (`lib/core/config/map_config.dart`) - style URL, label font, Djibouti center, zoom and clustering settings.
- `MapPage` - a GeoJSON source with native clustering (`cluster: true`, off above zoom 16) and 3 layers: cluster circles, cluster counts, category icons. Taps go through `onMapClick` + `queryRenderedFeatures`: tapping a cluster zooms in, tapping a point opens its bottom sheet. Native user-location dot.
- `MapMarkerHelper` - category -> color/icon, and `renderMarkerPng()` draws each category icon to PNG once, registered with `addImage` on style load.
- `MapLocationPreview` (`lib/presentation/widgets/`) - mini-map used by POI/event detail pages.
- Attribution (OpenFreeMap / OpenMapTiles / OpenStreetMap) comes from the style via MapLibre's native attribution button - keep it enabled.
- **Directions**: no in-app routing. `DirectionsService.openGoogleMapsDirections()` opens the Google Maps app (or browser) via a `google.com/maps/dir/?api=1` URL, which needs no API key.
- iOS minimum deployment target is 15.5 (required by maplibre_gl).

### Code Generation
Models use `json_serializable` - run `dart run build_runner build` after model changes.

### Error Handling and Retry Logic

Complete error handling system with retry logic and user-friendly error messages:

**Error Handling Components** (`lib/presentation/widgets/error_state_widget.dart`):
- `ErrorStateWidget` - Reusable error display widget with retry button
- `ErrorSnackBar` - Enhanced snackbars (error, success, warning, info)
- `ErrorDialog` - Error dialogs with retry options

**Factory Constructors**:
- `ErrorStateWidget.connection()` - Connection errors
- `ErrorStateWidget.loading()` - Loading errors
- `ErrorStateWidget.generic()` - Generic errors
- `ErrorStateWidget.permission()` - Permission errors
- `ErrorStateWidget.timeout()` - Timeout errors

**Retry Helper** (`lib/core/utils/retry_helper.dart`):
- Automatic retry with exponential backoff
- Configurable max attempts (default: 3)
- Smart error detection (network, server, timeout)
- Readable error messages from DioException

**Usage Example**:
```dart
// Automatic retry for API calls
try {
  final result = await RetryHelper.apiCall(
    apiRequest: () => _poiService.getPois(),
    maxAttempts: 3,
    operationName: "Loading POIs",
  );
} catch (e) {
  ErrorSnackBar.show(
    context,
    message: RetryHelper.getErrorMessage(e),
    onRetry: _loadData,
  );
}
```

**Features**:
- Exponential backoff: 1s → 2s → 4s → 8s (max 10s)
- Automatic retry for: timeouts, connection errors, server errors (5xx)
- Skip retry for: cancelled requests, client errors (4xx), certificate errors
- Comprehensive logging with `[RETRY]` tags
- Error message localization (FR/EN/AR)

**Documentation**: See `ERROR_HANDLING_GUIDE.md` for complete guide with examples.

### Testing Strategy
- Widget tests in `test/widget_test.dart`
- Services can be unit tested independently
- API integration testable via `ApiTestPage`
- Offline functionality testable by disabling network

## Getting Started

1. Install Flutter 3.8.1+
2. Run `flutter pub get`
3. Generate code: `dart run build_runner build`
4. Run app: `flutter run`
5. Test API integration via drawer → "Test API" (when backend is available)