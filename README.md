[العربية](README.ar.md) | English

# Personal Library Manager | مكتبتي الشخصية

> **A cross-platform (Windows & Android) Flutter application for managing your personal Games & Anime library with full privacy and encryption.**  
> **Developed by Eskander AlObrat**

[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20Android-blue.svg)](#)
[![Framework](https://img.shields.io/badge/Flutter-3.x%20%7C%20Dart%203-02569B.svg)](#)
[![Security](https://img.shields.io/badge/Encryption-AES--256--GCM-green.svg)](#)
[![Version](https://img.shields.io/badge/Version-1.1.0-purple.svg)](./CHANGELOG.md)
[![License](https://img.shields.io/badge/License-All%20Rights%20Reserved-red.svg)](./LICENSE)

---

## 📥 Download Latest Releases (Windows & Android)

Builds are automatically compiled by **GitHub Actions** and published under **Releases** whenever a version tag (e.g., `v1.1.0`) is pushed:

| Platform | Download |
|---|---|
| **Windows (x64)** | [![Download Windows](https://img.shields.io/badge/Download-Windows%20(.zip)-0078D6?style=for-the-badge&logo=windows)](https://github.com/Alexander-AlObrat/library-manger/releases/latest/download/personal-library-windows-x64.zip) |
| **Android (APK)** | [![Download Android](https://img.shields.io/badge/Download-Android%20(.apk)-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://github.com/Alexander-AlObrat/library-manger/releases/latest/download/personal-library-android.apk) |
| **All Releases** | [View All Releases](https://github.com/Alexander-AlObrat/library-manger/releases) |

---

## 🔒 Copyright & Portfolio Notice

**All Rights Reserved © 2026 Eskander AlObrat.**  
This repository is made publicly visible strictly as a **portfolio and proof-of-work showcase**.  
This is **NOT** open-source software. Copying, modifying, distributing, or using this source code (personally or commercially) without explicit prior written permission from the author is strictly prohibited. See [`LICENSE`](./LICENSE).

---

## ✨ Key Features

### 1. Games & Anime Management
- **Dedicated Libraries:** Separate views for Games and Anime with real-time search (by title, genre, or synopsis), sorting, and advanced filtering.
- **AND / OR Genre Filtering:** Filter by multiple genres using either **Any (OR)** or **All (AND)** matching inside an in-page wrapped genre selector.
- **Clickable Genres in Details:** Tap any genre chip on an item's detail page to jump straight to the filtered library list for that genre.
- **Smart Filename Parser:** Automatically extracts game titles/versions or anime titles, part numbers, seasons, and years from file/folder paths (supports Arabic & English).
- **Versions, Parts & Extra Gallery:**
  - **Games:** Track multiple game versions with update dates, plus an extra screenshot gallery.
  - **Anime:** Organize multiple parts/seasons with season & year metadata (e.g., Winter 2026).
- **Direct Game Launch (`.exe` Auto-Detection):** Automatically detects the main playable `.exe` in a linked game folder and replaces the folder link button with a **"Play"** button.
- **Safe Read-Only View & Save Confirmation:** Item details are read-only; editing requires confirmation, and saving changes asks for explicit confirmation.

### 2. Media Playback & Watch Progress Tracking
- **Built-in Player (`media_kit` / `libmpv`):** Browse and play anime episodes directly inside the app with playlist switching, playback speed controls, or handoff to a preferred external player.
- **Episode Watch Tracking:** Automatically saves playback position, resumes where you left off, distinguishes **Watched**, **In-Progress**, and **Unwatched** episodes, and lets you manually toggle watched status.

### 3. Security, Privacy & Encrypted Backups
- **App Lock & Biometrics:** Password lock + biometric unlock (`local_auth`).
- **Encrypted Recovery Key (`.rkey`):** Generate and download an encrypted recovery key file that enforces a password change upon use.
- **Strong Cryptography:** **AES-256-GCM** encryption with **PBKDF2-HMAC-SHA256** (100,000 iterations) for local `.vault` backups and recovery keys.
- **Google Drive Sync:** Browser-based **OAuth2 PKCE** sign-in with automatic return to the app to upload and restore encrypted backups.

### 4. Localization & UX
- **Bilingual UI:** Supports **Arabic (`ar` / RTL)** and **English (`en` / LTR)**, switchable live in Settings.
- **Themes & Skeletons:** Light, Dark, and System themes, animated skeleton loaders, and a splash screen showing version and developer info.

---

## 🚀 What's New in v1.1.0

See [`CHANGELOG.md`](./CHANGELOG.md) for the full list of changes:
- Added **Language Setting** (`ar` / `en`) and split bilingual documentation (`README.md` & `README.ar.md`).
- Upgraded **Genre Filters** with **AND / OR** matching and fixed genre chips to wrap cleanly inside the page instead of overflowing sideways.
- Added **Anime Episode Watch Tracking** (auto-resume from last position, watched/unwatched indicators, manual mark-as-watched toggle).
- Added **Game `.exe` Auto-Detection** showing a **"Play"** button instead of "Go to Game File" when an executable is found.
- Made **Genre Chips Clickable** on item detail pages to filter/search by that genre.
- Added **Save Confirmation Dialog** before committing changes in the item form.
- Improved **Google Drive Browser Sign-In** flow with an in-app waiting/cancel dialog and smoother return-to-app feedback.
- Added **Developer Attribution** (`Developed by Eskander AlObrat` / `تطوير: اسكندر العبرات`) in fixed app locations.

---

## 🏗️ Architecture

```text
lib/
├── main.dart                         # App entry point & media_kit initialization
├── app.dart                          # Root bootstrap (Splash → Lock → Home) & Locale
├── domain/                           # Models & pure domain logic
│   ├── models/                       # LibraryItem, GameVersion, AnimePart, WatchProgress...
│   └── utils/                        # FilenameParser
├── data/                             # Services & Repositories
│   ├── services/                     # SQLite (FFI), Crypto, Security, Backup, Drive, Scanner
│   └── repositories/                 # LibraryRepository, SettingsRepository
└── ui/                               # Presentation layer (ViewModels + Views)
    ├── core/                         # Themes, Genres, AppStrings (l10n), Skeletons
    └── features/                     # Splash, Lock, Home, Library, Form, Detail, Player, Settings
```

---

## 🧪 Tests

Run static analysis and unit/widget tests:
```bash
flutter analyze
flutter test
```
