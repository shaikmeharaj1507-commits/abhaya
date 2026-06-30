# ABHAYA: Fearless Emergency Telemetry

<p align="center">
  <img src="assets/abhaya logo.png" alt="Abhaya Logo" width="128" height="128" />
</p>

**ABHAYA** is a state-of-the-art personal safety and emergency telemetry mobile application built with Flutter. It is designed to act as a resilient digital guardian, ensuring rapid alert dispatch, encrypted real-time location streaming, and automated front/back camera audio-visual recordings to safety contacts during critical situations.

---

## 🚀 Key Features

*   🌍 **Dynamic Multi-Language System:** Seamlessly toggle the entire application UI between **English**, **Telugu (తెలుగు)**, and **Hindi (हिंदी)** at runtime.
*   🔒 **Secure Real-Time Location Telemetry:** Streams encrypted coordinates to a Supabase database. Decryption is only possible via a secure session key shared directly with your trusted contact.
*   📹 **Dual-Camera Vault Capture:** Sequential front and back camera recording (video + audio) automatically uploads to a secure Supabase bucket and logs URLs in the emergency database.
*   📞 **Multi-Channel Guardian Alerts:**
    *   **Voice Calls:** Automatically dispatches automated voice alerts to primary guardians via Twilio.
    *   **SMS & WhatsApp:** Sends direct tracking links containing coordinates and real-time maps.
    *   **Native App Fallback:** Instantly launches the native system messenger application (SMS client) pre-filled with the message and recipient number as a bulletproof backup.
*   🛠️ **Android 13+ Compatibility:** Intelligent settings redirection dialogs when background permissions (Location, Notifications, SMS, Battery Optimization exemption) are restricted or blocked.

---

## 🛠️ Tech Stack

*   **Frontend Framework:** Flutter & Dart
*   **Backend & DB:** Supabase (Database, Auth, Storage)
*   **Communications API:** Twilio (SMS, WhatsApp, Voice Calls)
*   **Geospatial Services:** Geolocator (Background service) & flutter_map (OpenStreetMap tile rendering)
*   **Device Native Integrations:** Camera, path_provider, permission_handler, and url_launcher

---

## 📋 Getting Started

### 1. Prerequisites
Ensure you have the Flutter SDK installed on your system.
*   [Flutter SDK Installation Guide](https://docs.flutter.dev/get-started/install)

### 2. Configuration Setup
Create a `.env` file in the root directory of the project and populate it with your environment credentials:
```env
SUPABASE_URL="https://your-project-id.supabase.co"
SUPABASE_ANON_KEY="your-anon-key-here"

TWILIO_ACCOUNT_SID="your-twilio-sid"
TWILIO_AUTH_TOKEN="your-twilio-auth-token"
TWILIO_PHONE_NUMBER="your-twilio-phone-number"

TRACKING_WEB_URL="http://localhost:5500/tracking.html"
```

### 3. Database & Storage Policies
Configure Row Level Security (RLS) policies for your Supabase buckets (`sos_media` and `profiles`) as detailed in [supabase_storage_policies.md](.agents/../supabase_storage_policies.md) or use our direct SQL configuration scripts to allow upload and select capabilities.

---

## 💻 Developer Commands Reference

Use these standard commands during development:

### Get Dependencies
Downloads all third-party dependencies required for the project:
```bash
flutter pub get
```

### Build Launcher Icons
Regenerates Android launcher icons using the Abhaya asset:
```bash
dart run flutter_launcher_icons
```

### Run Project Locally
Launches the application on a connected mobile emulator, physical device, or web browser:
```bash
flutter run
```

### Clean Build Folder
Clears intermediate build files (useful if encountering Gradle file locks on Windows):
```bash
flutter clean
```
*(Windows lock workaround command: `powershell "Remove-Item -Recurse -Force -LiteralPath '\\?\C:\path\to\abhaya\build'"`)*

### Build Debug APK
Compiles the application into a debug APK:
```bash
flutter build apk --debug
```

### Build Production Release APK
Compiles the application into an optimized, release-ready APK:
```bash
flutter build apk --release
```
