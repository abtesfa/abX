# abX implementation notes

## Applied in this revision

- Rebranded the visible Flutter application as **abX** and applied the sixth logo palette (Teal & Coral) from the supplied logo options PDF.
- Added the supplied abX logo artwork to `frontend/assets/branding/abx_logo.png`; the Flutter asset and launcher configuration already point to this path.
- Changed the authenticated landing route to Explorer World.
- Updated Explorer World to present the eight main destinations shown in the supplied UI showcase: Dashboard, Notes, Videos, Links, To-Do, Documents, Photos, and AI Assistant.
- Removed the old global navigation shell/header; feature pages open as independent routes without a left sidebar.
- Replaced the demo-only login navigation with Spring Boot credential verification and persistent JWT storage.
- Connected account creation to the existing Spring Boot signup endpoint.
- Added profile endpoints for reading profile details, uploading and retrieving a profile image, and changing the password.
- Added a profile dropdown in Explorer with View Profile, Upload Profile Photo, Change Password, and Logout.
- Added MySQL profile image columns and a migration.

## Backend endpoints added

All profile endpoints require `Authorization: Bearer <accessToken>`.

- `GET /api/users/me` — current user's profile metadata.
- `POST /api/users/me/avatar` — multipart upload using form field `file`; accepts JPG, PNG, or WebP up to 5 MB.
- `GET /api/users/me/avatar` — current user's uploaded profile image.
- `PUT /api/users/me/password` — JSON body with `currentPassword` and `newPassword` (minimum 8 characters).

## Database update

For an existing MySQL database, run:

```sql
USE myvault;
SOURCE database/migrations/mysql/V3__user_profile.sql;
```

For a fresh database, `database/schema.sql` now includes the profile image columns.

## Run the application

1. Configure the backend database settings in environment variables `DB_URL`, `DB_USERNAME`, and `DB_PASSWORD`.
2. Configure `APP_JWT_SECRET` as a Base64-encoded secret containing at least 32 bytes.
3. Start Spring Boot on port 8080.
4. From `frontend`, run `flutter pub get`, then regenerate launcher artwork with `dart run flutter_launcher_icons`, and then run `flutter run`.
5. For a physical Android device, pass the computer's reachable API address, for example:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8080/api
```

The default Android emulator URL remains `http://10.0.2.2:8080/api`.

## Validation note

The source archive was updated, but Flutter/Dart and Maven executables were not available in the editing environment. Run `flutter analyze`, `flutter test`, and `mvn test` in your development environment before deployment.

## Remaining work

The provided UI showcase is a visual target. This revision establishes the brand, Explorer-first navigation, authentication, profile flow, and database/API support. Detailed pixel-level reconstruction of all eight module content layouts and category-specific data filtering still needs a separate UI implementation pass; the Explorer child categories currently route to their corresponding module screens but do not all apply a distinct category filter yet.
