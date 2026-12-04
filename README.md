# Logger

A Flutter-based developer logging application built with Clean Architecture, Riverpod, and an encrypted local database.

## Overview

Logger provides a foundation for capturing, storing, browsing, and managing application logs. It is designed around local-first persistence, database encryption, and maintainable separation of application responsibilities.

## Features

- **Structured logging** — log entries with categories and severity levels.
- **Local persistence** — persist logs using Drift and SQLite.
- **Database encryption** — encrypted database storage using SQLCipher.
- **Batch persistence** — buffer and persist log entries efficiently.
- **Log pagination** — retrieve recent logs using cursor-based pagination.
- **Automatic retention** — periodically remove expired log entries.
- **Persistent retention settings** — configure retention enablement and retention duration.
- **Application lifecycle integration** — trigger retention cleanup when the application resumes.
- **Database migrations** — versioned schema migrations.
- **Testing** — unit tests, database integration tests, persistence tests, and pagination performance tests.

## Technology Stack

- Flutter and Dart
- Riverpod for dependency injection and state management
- Drift for database access
- SQLite / SQLCipher for encrypted local storage
- Equatable for value-based comparisons
- Flutter Secure Storage for secure key management

## Project Structure

```text
lib/
├── main.dart
│
├── app/
│   ├── app_providers/
│   ├── app_router/
│   └── logger_app/
│
├── bootstrap/
│   ├── bootstrap.dart
│   └── error_handler.dart
│
├── core/
│   ├── applications/
│   │   ├── data/
│   │   │   ├── datasources/
│   │   │   └── repositories/
│   │   ├── models/
│   │   ├── providers/
│   │   ├── repositories/
│   │   └── services/
│   │
│   ├── database/
│   │   ├── migrations/
│   │   ├── models/
│   │   ├── provider/
│   │   └── tables/
│   │
│   ├── logging/
│   │   ├── data/
│   │   │   ├── datasources/
│   │   │   └── repositories/
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   ├── enums/
│   │   │   └── repositories/
│   │   └── presentation/
│   │       ├── pages/
│   │       └── providers/
│   │
│   ├── resources/
│   │   ├── assets/
│   │   ├── colors/
│   │   ├── dims/
│   │   ├── drawables/
│   │   ├── themes/
│   │   └── typography/
│   │
│   ├── security/
│   ├── sync/
│   ├── constants/
│   ├── errors/
│   ├── extensions/
│   └── utils/
│
├── features/
│   └── developer_logs/
│       ├── data/
│       ├── domain/
│       └── presentation/
│           ├── controllers/
│           ├── pages/
│           ├── providers/
│           └── widgets/
│
├── shared/
│   ├── models/
│   ├── presentation/
│   │   └── widgets/
│   └── utils/
│
├── widgets/
├── layouts/
├── dialogs/
└── presentations/

test/
└── core/
    ├── applications/
    │   └── services/
    ├── database/
    └── logging/
```

## Architecture

The project follows a Clean Architecture-inspired organization:

- **Domain:** business entities, enums, and repository contracts.
- **Data:** local data sources and repository implementations.
- **Applications:** application-level services, models, and orchestration.
- **Presentation:** pages, widgets, controllers, and providers.
- **Core:** shared infrastructure, database, security, resources, and synchronization.
- **Bootstrap:** application initialization and error handling.

## Database

The application uses Drift for type-safe database access.

Database responsibilities include:

- Encrypted local database storage.
- Versioned schema migrations.
- Log entry persistence.
- Cursor-based log pagination.
- Persistent log retention settings.
- Automatic deletion of expired entries.

## Log Retention

Log retention is configurable and persisted locally.

Default configuration:

| Setting | Default |
|---|---:|
| Retention enabled | Yes |
| Retention duration | 30 days |
| Scheduled cleanup interval | 24 hours |

Expired entries are removed through the retention service. Cleanup is also triggered when the application resumes.

## Getting Started

### Requirements

- Flutter SDK
- Dart SDK
- Android Studio or Xcode for platform-specific development

### Install dependencies

```bash
flutter pub get
```

### Generate Drift code

```bash
dart run build_runner build --delete-conflicting-outputs
```

### Run the application

```bash
flutter run
```

## Code Quality and Testing

Format the project:

```bash
dart format lib test
```

Run static analysis:

```bash
flutter analyze
```
Run the complete test suite:

```bash
flutter test --reporter expanded
```
