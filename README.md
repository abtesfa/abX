# abX

**A personal space for everything important.**

abX is a personal organization application designed to bring everyday digital content and useful tools together in one place. It helps users manage notes, tasks, documents, photos, videos, bookmarks, reminders, and other personal information without switching between multiple applications.

Built with Flutter and Spring Boot, abX combines local device storage with a backend for account management and supported synchronization.

## Features

- **Notes and Tasks** – Create, organize, and manage everyday information.
- **Documents and Media** – Manage personal files, photos, and videos.
- **Vaults** – Organize content in personal and shared spaces.
- **Bookmarks** – Save useful websites and links.
- **Reminders** – Keep track of important activities and dates.
- **Reading Sessions** – Record and manage reading activity.
- **AI Assistant** – Interact with an AI service.
- **Profile and Settings** – Manage account information, security, and preferences.

## Technologies

| Component      | Technology                    |
| -------------- | ----------------------------- |
| Frontend       | Flutter and Dart              |
| Backend        | Java and Spring Boot          |
| Cloud Database | TiDB Cloud (MySQL-compatible) |
| Local Database | SQLite                        |
| API            | REST                          |
| Platforms      | Android and Windows           |

## Project Structure

```text
abX/
├── .github/          # GitHub workflows
├── backend/          # Spring Boot backend
├── database/         # Schema and migrations
├── frontend/         # Flutter application
│   ├── android/
│   ├── assets/
│   ├── lib/
│   ├── test/
│   └── windows/
└── README.md
```

## Getting Started

### Requirements

- Flutter SDK
- Java JDK
- Maven
- Android Studio or Visual Studio Code
- MySQL-compatible database

### 1. Clone the repository

```powershell
git clone https://github.com/abtesfa/abX.git
cd abX
```

### 2. Configure the database and backend

Use the schema and migration files inside the `database/` directory. Configure the required environment variables for database access, JWT authentication, and any optional services.

Start the backend:

```powershell
cd backend
mvn spring-boot:run
```

### 3. Run the Flutter application

In another terminal:

```powershell
cd frontend
flutter pub get
flutter run
```

For Windows:

```powershell
flutter run -d windows
```

For Android, connect a device or start an emulator and run:

```powershell
flutter devices
flutter run -d <device-id>
```

### 4. API Configuration

The API configuration is located at:

```text
frontend/lib/core/config/app_config.dart
```

You can override the backend URL during development:

```powershell
flutter run --dart-define=API_BASE_URL=http://localhost:8080
```

For an Android emulator, use `http://10.0.2.2:8080` instead of localhost.

## Building Android

Generate a release APK:

```powershell
cd frontend
flutter build apk --release
```

Output:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Keep signing credentials and keystore files private. Never commit them to the public repository.

**Latest releases:** [https://github.com/abtesfa/abX/releases](https://github.com/abtesfa/abX/releases)

## Development Status

abX is actively developed, with its core application features and backend integrations progressively implemented and improved.

Ongoing work includes:

- Completing synchronization coverage and improving multi-device conflict handling.
- Further strengthening shared-vault membership and server-side authorization.
- Expanding backup and restore capabilities.



Some features and integrations may still have limitations. A successful build does not necessarily mean every feature has been fully tested or is production-ready.

## Testing

Run the following checks during development:

**Flutter:**

```powershell
cd frontend
flutter analyze
flutter test
```

**Backend:**

```powershell
cd backend
mvn test
```

Test important application flows on the intended devices and backend environment before relying on a release.

## Contributing

Suggestions and bug reports are welcome. Open a GitHub issue with a clear description and reproduction steps.

## License

No open-source license has been added. All rights are reserved by the project owner.
