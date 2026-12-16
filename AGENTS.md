# AGENTS.md — TaskFlow

## Mission

Build the TaskFlow Flutter application according to the requirements in `PROJECT_PLAN.md` and the visual specification in `UI_DESIGN.md`.

The supplied reference image at `design/Task Manager UI.webp` is the authoritative UI target.

## Non-negotiable UI rules

1. Reproduce the reference; do not redesign it.
2. Do not add bottom navigation, dashboard panels, onboarding carousels, illustrations, gradients, glass effects, or extra screens unless explicitly requested.
3. Do not replace the supplied reference with generated mockups.
4. Keep the four primary screens aligned with the reference: Sign In, Task List, Add New Task, Task Details.
5. Centralize colors, spacing, typography, radii, and elevation.
6. Build reusable widgets for repeated visual elements.
7. Preserve the same visual identity on Android and iOS.
8. Before marking a screen complete, run it and compare a screenshot against the relevant reference screen. If screenshot capture is unavailable, state that limitation instead of claiming exactness.

## Development workflow

- Work in small, reviewable phases.
- Before changing architecture or adding dependencies, explain why the change is needed.
- Inspect the existing project before creating or overwriting files.
- Do not overwrite user code or configuration without checking it first.
- After each phase, run `dart format`, `flutter analyze`, and relevant tests.
- Fix errors introduced by the changes before proceeding.
- Keep code readable and split responsibilities by feature/service.
- Avoid giant files and duplicated business logic.
- Do not leave placeholder buttons or fake success flows.
- Do not hardcode secrets, service-account credentials, or private API keys.
- Do not claim Firebase is configured until the platform configuration files and a real device/emulator run have been verified.

## Suggested architecture

Use a feature-oriented structure. Keep UI, state, models, and Firebase access separated. A reasonable starting structure is:

```text
lib/
  main.dart
  app.dart
  core/
    theme/
    constants/
    utils/
  features/
    auth/
      data/
      models/
      providers/
      screens/
      widgets/
    tasks/
      data/
      models/
      providers/
      screens/
      widgets/
    notifications/
      services/
      providers/
  shared/
    widgets/
  routing/
```

Do not force this structure if the existing project already has a clean, working architecture. Avoid creating empty folders or abstractions without a concrete use.

## State management and data

- Use Provider / ChangeNotifier for app state unless the user approves a different approach.
- Keep Firebase Auth operations in an authentication service/repository.
- Keep Firestore task operations in a task repository/service.
- Use a typed Task model with serialization/deserialization.
- Scope every task query and write to the authenticated user's UID.
- Enforce ownership in Firestore Security Rules; client-side filtering is not sufficient.
- Handle loading, empty, error, and success states.
- Use Firestore server timestamps for created/updated timestamps where appropriate.
- Store due date as a Firestore Timestamp.
- Use a stable priority enum/string: `low`, `medium`, `high`.
- Store completion as a boolean.

## Authentication

- Support email/password registration and sign-in.
- Support Google Sign-In.
- Handle sign-out.
- Handle auth state changes and route users appropriately.
- Show useful validation and Firebase error messages.
- Never store plaintext passwords in Firestore.

## Notifications

- Implement FCM token retrieval and token refresh handling.
- Request notification permission where required.
- Create Android notification channels.
- Handle foreground messages with `flutter_local_notifications`.
- Register a top-level background message handler and initialize Firebase correctly before using Firebase APIs there.
- Handle `onMessageOpenedApp` and `getInitialMessage()` for notification taps.
- Use notification data containing a task identifier when available.
- Validate the task ID and confirm the signed-in user owns the task before opening it.
- Prevent duplicate local notifications when the OS already displays a notification payload.
- Explain platform-specific limitations and test on a real device where necessary.
- Do not put FCM server keys, service-account JSON, or privileged credentials in the Flutter client.
- FCM does not automatically send a push when a Firestore task is created. For automatic task-created notifications, propose a trusted backend such as Firebase Cloud Functions. For initial testing, Firebase Console/manual test sends are acceptable.

## Security and reliability

- Add Firestore Security Rules that restrict users to their own documents.
- Validate incoming notification data before navigation.
- Handle missing/deleted tasks and signed-out notification taps safely.
- Avoid logging passwords, tokens, or sensitive user data.
- Do not weaken security rules to make testing easier.

## Dependencies

Use current mutually compatible package versions when implementing. Check package documentation and platform setup requirements before adding packages. Do not blindly pin old versions or add unnecessary dependencies.

Expected packages may include:
- `firebase_core`
- `firebase_auth`
- `cloud_firestore`
- `firebase_messaging`
- `flutter_local_notifications`
- `google_sign_in`
- `provider`

Add only what the implementation actually needs.

## Definition of done

A phase is complete only when:
- The code compiles.
- `flutter analyze` has no new errors.
- Relevant tests pass.
- The feature works in the app, not just in isolated placeholder code.
- UI changes have been visually checked against the reference where applicable.
- Setup steps and remaining manual Firebase-console steps are documented.
