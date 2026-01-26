# C-Alert: Smart Crime Reporting System

C-Alert is a community-driven mobile application that enables citizens to report crimes directly to authorities with verified photos, location data, and detailed descriptions. It bridges the gap between the public and law enforcement to create safer communities.

## ✅ Completed Features

- [x] **Project Setup**: Initial Flutter project structure and configuration.
- [x] **Authentication Flow**:
  - [x] Splash screen with role-based routing (Authority vs. Citizen).
  - [x] Basic Login screen (placeholder logic for now).
- [x] **Home Dashboard**:
  - [x] User-friendly citizen dashboard.
  - [x] Quick access to "Report Incident" and "My Reports".
- [x] **Incident Reporting**:
  - [x] **Camera Integration**: Custom camera screen with front/back toggle.
  - [x] **Photo Capture**: Capture images and normalize orientation.
  - [x] **Location Verification**:
    - [x] Fetch device GPS location.
    - [x] Extract image EXIF GPS data.
    - [x] **Mismatch Detection**: Warning if device location is >200m away from photo location.
  - [x] **Report Preview**: Review photo, location details, and add description.
- [x] **Backend Integration**:
  - [x] **Supabase Setup**: Connected app to Supabase project.
  - [x] **Data Persistence**: Real report submission to Supabase database.
  - [x] **Removed Mock Data**: App reads/writes actual live data.
- [x] **Project Cleanup**:
  - [x] Removed unused screens and services (`sqflite`, old API services).
  - [x] Updated `.gitignore` for security.

## 🚀 Upcoming Features (To-Do)

- [ ] **Authorities Dashboard**:
  - [ ] Fetch and display list of reported incidents from Supabase.
  - [ ] Filter reports by status (Pending, Verified, Dismissed).
  - [ ] Map view of recent incidents.
- [ ] **My Reports Screen**:
  - [ ] Display history of user's submitted reports.
  - [ ] Show real-time status updates (e.g., "Police Investigating").
- [ ] **Crime Heatmap**:
  - [ ] Interactive map on 'Report Incident' screen.
  - [ ] Visualize crime density/hotspots based on report history.
- [x] **Advanced Authentication** (Implemented via Supabase Auth).
- [ ] **Push Notifications**:
  - [ ] Notify users when their report status changes.
  - [ ] Alert authorities of new high-priority incidents.

## Getting Started

1.  Clone the repository.
2.  Run `flutter pub get`.
3.  Set up your `.env` file with Supabase credentials.
4.  Run `flutter run`.
