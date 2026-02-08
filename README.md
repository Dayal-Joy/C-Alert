# C-Alert: Smart Crime Reporting System

C-Alert is a community-driven mobile application that enables citizens to report crimes directly to authorities with verified photos, location data, and detailed descriptions. It bridges the gap between the public and law enforcement to create safer communities.

## ✅ Completed Features

- [x] **Project Setup**: Initial Flutter project structure and configuration.
- [x] **Authentication Flow**:
  - [x] Splash screen with role-based routing (Authority vs. Citizen).
  - [x] Basic Login screen.
- [x] **Home Dashboard**:
  - [x] User-friendly citizen dashboard.
  - [x] Quick access to "Report Incident", "My Reports", and "Heatmap".
- [x] **Incident Reporting & Integrity**:
  - [x] **Camera Integration**: Custom camera screen with front/back toggle.
  - [x] **Photo Capture**: Capture images and normalize orientation.
  - [x] **AI Deepfake Detection**:
    - [x] Integrated dual TFLite models (Base + Hyperreal) to detect manipulated images.
    - [x] Automatic brightness adjustment and image preprocessing.
  - [x] **Location Verification**:
    - [x] Fetch device GPS location.
    - [x] Extract image EXIF GPS data.
    - [x] **Mismatch Detection**: Warning if device location is >200m away from photo location.
  - [x] **Trust Score**: Automatic calculation of report credibility based on AI analysis, metadata, and location consistency.
  - [x] **Report Preview**: Review photo, partial AI analysis, and add details.
- [x] **Crime Analysis**:
  - [x] **Interactive Heatmap**: Visualizing crime density using `flutter_map_heatmap`.
- [x] **Backend Integration**:
  - [x] **Supabase Setup**: Connected app to Supabase project.
  - [x] **Data Persistence**: Real report submission to Supabase database & storage.
  - [x] **Schema**: Added `supabase_schema.sql` for database initialization.
- [x] **Project Cleanup**:
  - [x] Removed unused screens and services.
  - [x] Updated `.gitignore` for security.

## 🚀 Upcoming Features (To-Do)

- [ ] **Authorities Dashboard**:
  - [ ] Advanced filtering and case management.
  - [ ] Assign officers to specific reports.
- [ ] **Offline Mode**:
  - [ ] Cache reports locally when offline and sync when online.

## Getting Started

1.  Clone the repository.
2.  Run `flutter pub get`.
3.  Set up your `.env` file with Supabase credentials.
4.  Run `flutter run`.
