# My Vault — project package

This package preserves the uploaded Flutter + Spring Boot + MySQL project and includes the current Batch 13 integration fixes.

## Project structure

- `frontend/` — Flutter application (Windows and Android project files, feature screens, local SQLite database, shared widgets and theme).
- `backend/` — Spring Boot API project.
- `database/schema.sql` — MySQL starter schema.

## Changes included in this package

- Applied the Explorer keyboard/hover/reduced-motion/zoom improvements from Batch 13.
- Explorer search now forwards the submitted search phrase into the search screen.
- Added the missing `ContentVaultSelector` widget used by the content detail screen.
- Added an optional initial query to `UtilityScreen` and connected it to the search field.
- Fixed collection creation metadata and soft-delete behavior.
- Added synchronization metadata when creating/updating bookmarks and collection items.
- Changed member removal to a locally synchronized `removed` status rather than immediately deleting the row.
- Expanded the local pending-change count to include reminders, collection items, vaults and vault members.
- Kept the existing centralized `AppColors` theme and the existing eight Explorer islands. There is no “More Islands” entry.

## Run the Flutter frontend on Windows

Open PowerShell in `frontend/`:

```powershell
flutter pub get
flutter run -d windows
```

If Windows desktop files need regeneration on your machine:

```powershell
flutter create --platforms=windows .
flutter pub get
flutter run -d windows
```

## Run the Android app

Open PowerShell in `frontend/`:

```powershell
flutter pub get
flutter run
```

Use your Android device with USB debugging enabled, or start an Android emulator.

## Run the backend

Requirements: JDK 25, Maven, and MySQL.

1. Create a MySQL database/user or adjust the environment variables.
2. From `backend/`, run:

```powershell
$env:DB_URL="jdbc:mysql://localhost:3306/myvault?createDatabaseIfNotExist=true&useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC"
$env:DB_USERNAME="myvault"
$env:DB_PASSWORD="YOUR_LOCAL_PASSWORD"
mvn spring-boot:run
```

The health endpoint is `http://localhost:8080/api/health`.

For the Android emulator, the frontend defaults to `http://10.0.2.2:8080/api`. Windows and other desktop platforms default to `http://localhost:8080/api`. Override with:

```powershell
flutter run -d windows --dart-define=API_BASE_URL=http://localhost:8080/api
```

## Important completion and testing status

This is an updated project package, **not a claim that every planned feature is production-complete**.

The existing project has local SQLite implementations for many features, but the uploaded backend is still an MVP. In particular:

- Full end-to-end synchronization for every local entity is not implemented yet.
- Shared vault invitations, authentication-backed membership, and server-side access control are not production-ready.
- The backend currently contains only the existing auth, notes, files, tasks, comments and health API areas; server APIs for all other local entities still need implementation.
- The current API includes a user-ID header approach in places and must be replaced with verified authenticated-user authorization before production.
- Export currently exports selected metadata/content records; it is not a complete backup/restore of every original file and database entity.
- Platform notification behavior still depends on OS permissions and platform configuration.

## Testing

The packaging environment used to prepare this ZIP does not have Flutter/Dart or Maven installed. Therefore, a full `flutter analyze`, Windows build, Android build, backend Maven build, and live database integration test could not be run here. Run these checks on your Windows development machine before relying on the package:

```powershell
cd frontend
flutter pub get
flutter analyze
flutter test
flutter run -d windows
```

Then test the backend separately with Maven and your local MySQL database. Keep a backup of your existing `my_vault.db` before testing migrations on important personal data.
