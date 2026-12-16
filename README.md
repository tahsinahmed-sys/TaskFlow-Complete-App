# TaskFlow – Task Management Application

TaskFlow is a cross-platform task management application built with Flutter and Firebase. It helps users organize daily activities, manage priorities, track deadlines, and receive notifications.

## Features

### Authentication
- Email and password registration.
- Email and password sign-in.
- Google Sign-In integration (configuration and live verification pending).
- Authentication state management.
- Secure sign-out.

### Task Management
- Create new tasks.
- View all tasks.
- Edit existing tasks.
- Delete tasks.
- Mark tasks as completed or pending.
- Assign Low, Medium, or High priority.
- Set task due dates and times.
- View task creation dates.

### Search and Filtering
- Search tasks.
- Filter by All, Pending, and Completed.
- Organize tasks by priority and completion status.

### Notifications
- Firebase Cloud Messaging integration.
- Foreground notification handling.
- Local notifications.
- Notification permission handling.
- Notification tap navigation.

## Screenshots

Add screenshots of the following application screens:

- Sign In
- Sign Up
- My Tasks
- Add New Task
- Task Details

Place screenshot files inside a `screenshots/` directory and link them here.

## Technologies Used

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform UI development |
| Dart | Application programming language |
| Firebase Authentication | User authentication |
| Cloud Firestore | Cloud database |
| Firebase Cloud Messaging | Push notifications |
| flutter_local_notifications | Local notifications |
| Provider | State management |

## Project Structure

```text
lib/
├── core/
│   └── theme/
├── features/
│   ├── auth/
│   │   ├── providers/
│   │   └── screens/
│   ├── notifications/
│   │   ├── providers/
│   │   └── services/
│   └── tasks/
│       ├── data/
│       ├── models/
│       ├── providers/
│       └── screens/
├── shared/
│   └── widgets/
├── app.dart
├── firebase_options.dart
└── main.dart
```

## Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK
- Android Studio or another Flutter-compatible IDE
- Firebase project

### Installation

1. Clone the repository:

```bash
git clone YOUR_GITHUB_REPOSITORY_URL
```

2. Navigate to the project directory:

```bash
cd TaskFlow
```

3. Install dependencies:

```bash
flutter pub get
```

4. Configure Firebase for your platform.

5. Run the application:

```bash
flutter run
```

## Firebase Configuration

TaskFlow uses Firebase Authentication, Cloud Firestore, and Firebase Cloud Messaging.

Before running the application:

- Configure Firebase for your target platform.
- Enable Email/Password authentication.
- Configure Firestore.
- Apply the security rules from `firestore.rules`.
- Configure notification permissions and platform-specific notification settings.

Google Sign-In and some platform-specific notification configurations require additional setup.

## Firestore Data Structure

Tasks are stored under each authenticated user's account:

```text
users/
  └── userId/
      ├── tasks/
      │   └── taskId/
      └── deviceTokens/
          └── tokenId/
```

Each task contains information such as:

- Title
- Description
- Due date
- Priority
- Completion status
- Creation timestamp

Firestore security rules restrict access to the authenticated user's own data.

## Testing

The project has been checked using:

```bash
dart format .
flutter analyze
flutter test
flutter build apk --release
```

**Latest recorded results:**
- Dart formatting: Passed
- Flutter analysis: No issues
- Automated tests: 12 passed
- Android release build: Successful

The Android release APK was also installed and launched on an emulator.

Live Google Sign-In, live FCM delivery, and iOS runtime behavior have not yet been fully verified.

## Build APK

To generate an Android release APK:

```bash
flutter build apk --release
```

The generated APK can be found at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Future Improvements

- Automated task-created push notifications using a trusted backend.
- Complete Google Sign-In configuration and testing.
- Complete iOS notification configuration and testing.
- Production Android signing and distribution.

## License

This project was developed as an academic project.

---

**TaskFlow – Organize your tasks, manage your time.**
