# Changelog

All notable changes to **Personal Library Manager** (`personal_library`) are documented in this file.

## [1.1.0] - 2026-11-27

### Added
- **Bilingual Support (`ar` / `en`):** Added language switcher in Settings (`SettingsRepository`, `SettingsViewModel`, `AppStrings`), supporting Arabic (RTL) and English (LTR).
- **Bilingual Documentation:** Added English [`README.md`](./README.md) and Arabic [`README.ar.md`](./README.ar.md) with cross-links.
- **AND / OR Genre Filtering:** Added `GenreMatchMode` (`or` / `and`) to `LibraryFilter` and `LibraryRepository`, allowing users to match any or all selected genres.
- **Anime Watch Tracking:** Added `WatchProgress` model and `episode_progress` SQLite table (DB v2) to track playback position, auto-resume from last stopped timestamp, distinguish watched/in-progress/unwatched episodes, and manually toggle watched status.
- **Game `.exe` Auto-Detection:** Added `FileScannerService.detectGameExecutable` and `launchGameExecutable` to detect playable `.exe` files in linked game folders and display a primary **"Play" / "لعب"** button.
- **Clickable Genre Chips:** Tapping any genre chip in `ItemDetailPage` navigates back to the corresponding library list filtered by that genre.
- **Save Confirmation Dialog:** Added confirmation dialog in `ItemFormPage` before saving item changes.
- **Developer Attribution:** Added fixed developer credits (`تطوير: اسكندر العبرات` / `Developed by Eskander AlObrat`) in Splash, Settings, `LICENSE`, and documentation.

### Improved
- **In-Page Wrapped Genre Filter:** Replaced the overflowing horizontal genre bar in `MediaListPage` with a clean expandable in-page `Wrap` panel.
- **Google Drive Browser Sign-In:** Improved OAuth2 PKCE browser flow with a cancellable waiting dialog and bilingual auto-closing callback page for smooth return to the app.

## [1.0.0] - 2026-11-27
- Initial release with separate Games & Anime libraries, SQLite storage, AES-256-GCM encrypted backups, Google Drive sync, app lock + biometrics + encrypted `.rkey` recovery key, built-in `media_kit` video player, splash screen, and skeleton loaders.
