# abX



**A personal space for everything important.**



abX is a personal organization application I'm developing to bring everyday digital content and useful tools together in one place.



The idea is simple: notes, tasks, documents, photos, videos, links, reminders, and other personal information should be easier to organize and access without constantly switching between different applications.



The project is built with Flutter and Spring Boot, with a local database for device storage and a backend for account management and supported synchronization features.



## Features



The application includes several areas for managing personal information:



\- **Notes** – Create, edit, organize, and manage notes.

\- **Tasks** – Keep track of tasks and everyday activities.

\- **Documents and files** – Access and organize personal files.

\- **Photos and videos** – Browse personal media.

\- **Vaults** – Organize content into personal and shared spaces.

\- **Bookmarks** – Save useful links and websites.

\- **Reminders** – Keep track of important dates and activities.

\- **Reading sessions** – Record reading activity.

\- **AI assistant** – Interact with an AI service through the application.

\- **Profile and settings** – Manage account details, appearance, security, and application preferences.



The application is still evolving, and features are being improved as development continues.



## Technologies



| Component | Technology |

|---|---|

| Frontend | Flutter and Dart |

| Backend | Java and Spring Boot |

| Database | TiDB Cloud (MySQL-compatible) |

| Local storage | SQLite |

| API | REST |

| Android application | Flutter |

| Windows application | Flutter |



## Project structure



```text

abX/

│

├── .github/                  # GitHub workflows

├── .vscode/                  # Editor configuration

│

├── backend/                  # Spring Boot application

│

├── database/

│   ├── migrations/

│   │   └── mysql/            # Database migration scripts

│   └── schema.sql            # Database schema

│

├── frontend/

│   ├── android/              # Android configuration

│   ├── assets/               # Images, icons and other assets

│   ├── lib/                  # Flutter source code

│   ├── test/                 # Flutter tests

│   ├── windows/              # Windows configuration

│   └── pubspec.yaml

│

└── README.md

```



## Getting started



### Requirements



Install the following tools before running the project:



\- Flutter SDK

\- Java Development Kit (JDK)

\- Maven

\- Android Studio or Visual Studio Code

\- MySQL-compatible database



### 1. Clone the repository



```powershell

git clone https://github.com/abtesfa/abX.git

cd abX

```



### 2. Set up the database



The `database` directory contains the database schema and migration history.



For a new database, use `database/schema.sql` as the starting schema.



For an existing database, apply only the migrations that have not already been applied, in version order. Do not rerun migrations that have already been applied.



Keep the migration files in version control. They document how the database structure changes over time.



### 3. Configure the backend



Open the backend directory:



```powershell

cd backend

```



Configure the required environment variables for your database and services.



The application uses configuration such as:



```powershell

$env:DB_URL = "jdbc:mysql://localhost:3306/myvault?useSSL=false\&allowPublicKeyRetrieval=true\&serverTimezone=UTC"

$env:DB_USERNAME = "your_database_username"

$env:DB_PASSWORD = "your_database_password"

$env:APP_JWT_SECRET = "your_long_random_secret"

```



Depending on the features being tested, additional configuration may be needed:



```powershell

$env:OPENROUTER_API_KEY = "your_openrouter_key"

$env:GMAIL_USERNAME = "your_gmail_address"

$env:GMAIL_APP_PASSWORD = "your_gmail_app_password"

```



Use a Gmail App Password for SMTP configuration rather than your normal Gmail password.



Never commit real passwords, API keys, or other private credentials to GitHub.



Start the backend:



```powershell

mvn spring-boot:run

```



### 4. Set up the Flutter application



Open another terminal and navigate to the frontend:



```powershell

cd frontend

```



Install the dependencies:



```powershell

flutter pub get

```



Run the application:



```powershell

flutter run

```



To run on Windows:



```powershell

flutter run -d windows

```



To run on a connected Android device:



```powershell

flutter devices

flutter run -d <device-id>

```



### 5. API configuration



The API URL is configured in:



```text

frontend/lib/core/config/app_config.dart

```



The application currently has a hosted backend URL configured by default. For local development, you can override it when launching Flutter:



```powershell

flutter run --dart-define=API_BASE_URL=http://localhost:8080

```



For an Android emulator, use the emulator's host-machine address instead:



```powershell

flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080

```



The application handles the `/api` suffix in its API configuration.



Use the appropriate backend address for the device or environment being tested.



## Building the Android APK



To create a release APK:



```powershell

cd frontend

flutter build apk --release

```



The generated APK is located at:



```text

build/app/outputs/flutter-apk/app-release.apk

```



Keep the Android signing keystore and signing configuration private. They should never be uploaded to the public repository.



The latest Android release, when published, will be available from:



https://github.com/abtesfa/abX/releases



## Current development status



abX is an active development project. The main application features and backend integrations are being built and improved, but there are still areas that need further work before the application can be considered production-ready.



Some current limitations include:



\- Synchronization does not yet cover every local entity.

\- Shared-vault invitations, authenticated membership, and server-side access control need further implementation.

\- Backend APIs for several locally stored entities are still missing.

\- Some existing API operations use a user-ID header approach. These need to be replaced with verified authenticated-user authorization before production use.

\- Export currently covers selected records and content. It is not yet a complete backup and restore of all files and database entities.

\- AI conversation history is currently device-local.

\- Notification behavior depends on operating-system permissions and platform configuration.

\- Synchronization conflict handling still needs improvement for reliable multi-device use.



These are known areas for continued development, not features that should be assumed complete.



## Testing



Before relying on a new version, run the checks from the development machine.



For Flutter:



```powershell

cd frontend

flutter pub get

flutter analyze

flutter test

flutter run -d windows

```



For the backend:



```powershell

cd backend

mvn test

mvn spring-boot:run

```



Also test the main application flows on the target device, including registration, login, logout, profile updates, file operations, reminders, and synchronization.



Testing should be performed against the intended database and backend environment. A successful local build alone does not confirm that every integration works correctly.



## Contributing



This project is developed and maintained as an ongoing personal software project.



If you find a bug or have a suggestion, feel free to open an issue in the repository. Please include a description of the problem and the steps needed to reproduce it.



## License



No open-source license has been added yet. All rights are reserved by the project owner unless a license is published.


