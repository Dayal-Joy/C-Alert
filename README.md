# C-Alert: Smart Crime Reporting System

C-Alert is a high-performance, community-driven mobile application that empowers citizens to report incidents with cryptographic-level integrity. By leveraging AI-driven deepfake detection, real-time GPS verification, and a premium modern UI, C-Alert bridges the gap between the public and law enforcement to create safer, more responsive communities.

## ✨ Core Features (Project Complete)

### 🛡️ Authentication & Access
- [x] **Role-Based Portal**: Seamless routing between Authority and Citizen profiles.
- [x] **Modern Login Flow**: Premium glassmorphic interface with secure session management.

### 📸 High-Integrity Reporting
- [x] **Secure Camera Engine**: Custom capture interface with orientation normalization.
- [x] **AI Forensic Analysis**: Dual-model TFLite integration (Base + Hyperreal) to detect deepfakes and manipulated evidence.
- [x] **Location Verification Protocol**:
  - [x] Parallel processing of device GPS and Image EXIF metadata.
  - [x] **Discrepancy Analytics**: Automated flagging system for location drift (mismatch detection).
  - [x] Visual comparison dashboard for coordinate verification.
- [x] **Dynamic Preview**: Immersive review screen with Hero transitions and glass-card layouts.

### 🏛️ Authorities Portal
- [x] **Intelligence Dashboard**: Modernized command center with Sliver-based performance.
- [x] **Case Management**: Intelligent searching, filtering, and status-priority visualization.
- [x] **Clustered Reports**: Advanced visual grouping for managing large-scale incident data.

### 🗺️ Crime Analysis
- [x] **Interactive Heatmaps**: Real-time visualization of community safety data using `flutter_map_heatmap`.
- [x] **Citizen Dashboard**: Quick-action center for reporting, report tracking, and local awareness.

### ☁️ Infrastructure & Backend
- [x] **Supabase Ecosystem**: Real-time data persistence and encrypted storage.
- [x] **Secure Transactional Logic**: Robust schema design for case logging and audit trails.
- [x] **Premium Success Flow**: High-fidelity completion experience with digital receipting.

## �️ Technical Stack
- **Framework**: Flutter (Multi-platform)
- **State Management**: Provider
- **Backend**: Supabase (Database & Storage)
- **AI**: TensorFlow Lite
- **Mapping**: OpenStreetMap with Heatmap Layers

## 🏁 App Status: Finished

1.  Clone the repository.
2.  Run `flutter pub get`.
3.  Set up your `.env` file with Supabase credentials.
4.  Run `flutter run`.
