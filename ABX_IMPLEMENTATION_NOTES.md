# ABX implementation notes

This working copy contains the first full cleanup and integration pass. It is not a claim that the app has passed device or database integration tests; those tests still need to be run against the user's MySQL instance and target devices.

## Changes included

### Settings and profile
- Settings is the central home for Light / Dark / System appearance, preset accent colors, custom ARGB/Hex colors, account password changes, app lock, biometric unlock, manual sync, external sharing, and About ABX.
- Custom accent colors are persisted and applied through the shared `AppColors` palette. Example: `0xFFC2541F`.
- Profile contains profile photo, full name, email, Edit Profile, Logout, and Delete Account.
- Password change is in Settings, not duplicated in Profile.
- The shared feature header exposes Settings and Profile shortcuts. Explorer has the same shortcuts.
- Logout attempts a sync first. It then clears device-local content and AI chat history to prevent one account's local data appearing under another account; the confirmation warns that AI chat history is device-local and is not uploaded.
- Account deletion requires the current password and clears local content after the server confirms deletion.
- App lock uses secure device storage for a 4–8 digit PIN, with optional biometric unlock.

### Explorer and dashboard
- Explorer keeps its original island-map layout and positions; island cards, icons, and labels are smaller.
- Dashboard analytics now query actual local SQLite data: notes, documents, videos, photos, links, tasks, weekly updates, storage usage, and recent activity. The chart and accent colors follow the selected theme.

### Feature and sync integration
- AI requests now send the signed-in user's Bearer token. The backend can start without an AI key; the AI endpoint reports that the provider must be configured when a chat is attempted.
- File sync now uses the existing `VaultFileContent` entity/repository rather than calling nonexistent methods on `VaultFile`. File bytes are stored separately from metadata, and missing local files are not marked as synced.
- Added backend and sync endpoints for vault metadata, vault memberships, collections, collection items, folders, reminders, and reading sessions.
- Existing sync for notes, tasks, bookmarks, files, and comments remains in place.
- Reading-session history is now included in account sync.
- Reminder data syncs and Android reminders are scheduled locally when downloaded.
- Local logout/account deletion clears the SQLite content tables and the app's `vault_files` directory. Scheduled Android notifications are cancelled too.

### Gmail password reset
- Forgot Password now sends an 8-digit, 15-minute reset code through Gmail SMTP.
- Reset codes are stored as SHA-256 hashes, limited to five verification attempts, and old tokens are cleaned up during new requests.
- Configure a Gmail App Password; do not use your normal Gmail password.

## Database migrations

The existing database already had earlier migrations in the project history. Do not rerun an older migration if its columns/tables are already present.

For an existing `myvault` database, apply these new files in order, once each, after the previous V2–V4 migrations:

1. `database/migrations/mysql/V5__password_reset_tokens.sql`
2. `database/migrations/mysql/V6__vault_file_content.sql`
3. `database/migrations/mysql/V7__vault_and_collection_sync.sql`
4. `database/migrations/mysql/V8__reading_sessions.sql`

V6 copies any existing `vault_items.file_content` bytes into the new `vault_file_content` table. V7 adds the metadata columns required by the new vault/collection/folder sync endpoints. V8 creates the MySQL reading-session table.

For a brand-new database, use `database/schema.sql` instead of applying the incremental migrations on top of it.

## Environment variables

Set these outside source control (PowerShell example):

```powershell
$env:DB_URL = "jdbc:mysql://localhost:3306/myvault?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC"
$env:DB_USERNAME = "root"
$env:DB_PASSWORD = "YOUR_DATABASE_PASSWORD"
$env:APP_JWT_SECRET = "YOUR_LONG_RANDOM_SECRET"
$env:OPENROUTER_API_KEY = "YOUR_OPENROUTER_KEY"
$env:GMAIL_USERNAME = "your-gmail-address@gmail.com"
$env:GMAIL_APP_PASSWORD = "YOUR_GOOGLE_APP_PASSWORD"
```

The application config reads those environment variables. Never commit the real values to GitHub.

## Required local verification

The working environment used to prepare this copy did not have Flutter/Dart or Maven installed, and it was not connected to the user's MySQL database. Therefore no Flutter build, Maven test, Gmail delivery test, AI provider test, or live sync test is claimed.

Run:

```powershell
cd frontend
flutter pub get
flutter analyze
flutter test
```

Then:

```powershell
cd ..\backend
mvn test
mvn spring-boot:run
```

Finally test signup/login, forgot password, profile update/photo upload, change password, app lock/biometrics, file upload/download, and sync on the target device. On Android emulator, confirm `AppConfig.apiBaseUrl` uses `http://10.0.2.2:8080/api`; on Windows desktop it should use `http://localhost:8080/api`.

## Known limitations to address in a later pass

- Vault metadata and membership records sync, but invitation acceptance and role-aware synchronization of shared-vault content still need a complete access-control/UI pass. Do not treat shared-vault collaboration as production-complete yet.
- AI conversation history remains local to the device; only AI requests are sent to the configured provider.
- Sync conflict handling is still the existing timestamp/pending-status approach; it is not a full multi-device merge engine.
- `spring.jpa.hibernate.ddl-auto` remains `update` in the supplied configuration because the live database could not be inspected or validated here. After confirming every migration and matching entity column definition against the real database, consider switching to `validate` to prevent automatic schema changes.
- `pubspec.lock` must be refreshed by `flutter pub get` for the new `local_auth` and `flutter_secure_storage` dependencies.
