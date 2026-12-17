# abX – Flutter Application



This directory contains the Flutter application for abX.



The frontend provides the interface for managing notes, tasks, files, photos, videos, vaults, bookmarks, reminders, and other personal content.



It communicates with the Spring Boot backend through REST APIs and also uses local SQLite storage.



\## Requirements



Before running the application, install:



\- Flutter SDK

\- Dart SDK (included with Flutter)

\- Android Studio or Visual Studio Code

\- Android SDK (for Android development)



For Windows desktop development, Visual Studio with the Desktop development with C++ workload is also required.



\## Installation



Open a terminal in this directory and run:



```powershell

flutter pub get

```



\## Running the application



To run on Windows:



```powershell

flutter run -d windows

```



To run on a connected Android device:



```powershell

flutter devices

flutter run

```



\## API configuration



The backend URL is configured in:



```text

lib/core/config/app\_config.dart

```



The application has a default hosted API address. You can override it when running the application:



```powershell

flutter run --dart-define=API\_BASE\_URL=http://localhost:8080

```



For an Android emulator:



```powershell

flutter run --dart-define=API\_BASE\_URL=http://10.0.2.2:8080

```



The application handles the `/api` suffix in its API configuration.



\## Project checks



Run the Dart analyzer:



```powershell

flutter analyze

```



Run the Flutter tests:



```powershell

flutter test

```



\## Building Android



To generate a release APK:



```powershell

flutter build apk --release

```



The APK will be generated at:



```text

build/app/outputs/flutter-apk/app-release.apk

```



Keep signing keys and passwords outside version control.



\## Development notes



The frontend is still under active development. Some backend integrations and synchronization features are incomplete.



Local data, account behavior, synchronization, and platform-specific features should be tested before publishing a release.



For the complete project overview, database setup, backend instructions, and current development status, see the main \[README.md](../README.md).


