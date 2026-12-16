# TaskFlow — Project Plan

## Product summary

TaskFlow is a cross-platform Flutter task-management app backed by Firebase. Users authenticate, manage their own tasks in Cloud Firestore, and receive task-related push notifications. Foreground FCM messages are displayed as local notifications.

## Required screens

1. Sign In
2. Sign Up
3. Task List
4. Add/Edit Task
5. Task Details

Sign Up is required by the assignment even though the supplied visual reference shows only the Sign In screen. Keep its design consistent with Sign In.

## Functional requirements

### Firebase setup
- Firebase Core initialization.
- Firebase Authentication.
- Cloud Firestore.
- Firebase Cloud Messaging.
- Platform-specific Firebase configuration for Android and iOS.

### Authentication
- Email/password sign-up and sign-in.
- Google sign-in.
- Sign-out.
- Auth-state-based routing.
- Input validation and useful error feedback.

### Task management
Each task must include:
- `id`
- `title`
- `description`
- `dueDate`
- `priority` (`low`, `medium`, `high`)
- `isCompleted`
- `createdAt`

Recommended additional field:
- `updatedAt`

Operations:
- Read/list tasks belonging to the current user.
- Create task.
- Edit task.
- Delete task.
- Mark complete/incomplete.
- Search tasks.
- Filter All, Pending, Completed.

Suggested Firestore path:
`users/{uid}/tasks/{taskId}`

### Notifications
- Request notification permissions.
- Retrieve and refresh the device FCM token.
- Handle foreground FCM messages and show a local notification.
- Handle background notifications.
- Handle notification taps while backgrounded.
- Handle notification taps that launch a terminated app.
- Include a task ID in notification data when applicable.
- Navigate to the relevant task after validating that it belongs to the signed-in user.

Example data payload:
```json
{
  "type": "task",
  "taskId": "FIRESTORE_TASK_DOCUMENT_ID"
}
```

### Notification delivery distinction
FCM is a delivery mechanism; creating a Firestore task does not itself cause FCM to send a push. Initial testing can use Firebase Console or a trusted test sender. Automatic notifications triggered by task creation require trusted backend code, such as Firebase Cloud Functions. Never send privileged FCM credentials from the Flutter client.

## Suggested implementation phases

### Phase 0 — Inspect and prepare
- Inspect the existing Flutter project and current Git state.
- Confirm Flutter/Dart versions and target platforms.
- Preserve existing files unless changes are necessary.
- Add the reference image and these documentation files to the repository.

### Phase 1 — Project foundation and Firebase
- Establish app entry point and theme.
- Configure Firebase Core for Android and iOS.
- Verify initialization on a device/emulator.
- Add routing and Provider setup.

### Phase 2 — Authentication
- Build Sign In to match the reference.
- Build a visually consistent Sign Up screen.
- Implement email/password and Google authentication.
- Verify auth-state routing and sign-out.

### Phase 3 — Task data and CRUD
- Implement Task model and Firestore repository.
- Add secure Firestore rules.
- Implement create, read, update, delete, and completion.
- Verify user data isolation.

### Phase 4 — Task UI
- Build Task List to match the reference.
- Build Add/Edit Task to match the reference.
- Build Task Details to match the reference.
- Add search, filters, and delete confirmation.
- Compare screenshots against the reference.

### Phase 5 — FCM and local notifications
- Configure permissions and Android channel.
- Retrieve token and handle refresh.
- Handle foreground FCM with local notification display.
- Handle background and terminated states.
- Handle notification tap navigation and task ID validation.

### Phase 6 — Testing and handover
- Run formatter, analyzer, and tests.
- Test auth and task CRUD on device/emulator.
- Test notifications in foreground, background, and terminated states.
- Document Firebase Console steps, platform limitations, and any remaining manual setup.

## Acceptance checklist

- [ ] Firebase initializes successfully on Android.
- [ ] Firebase initializes successfully on iOS (when an iOS build environment is available).
- [ ] Email/password registration and login work.
- [ ] Google sign-in works.
- [ ] Sign-out works.
- [ ] Users can only access their own tasks.
- [ ] Task create/edit/delete works.
- [ ] Completion status persists.
- [ ] Due date and priority persist.
- [ ] Search and filters work.
- [ ] FCM token is retrieved and refreshed.
- [ ] Foreground FCM displays a local notification.
- [ ] Background notification is displayed as expected.
- [ ] Terminated notification tap is handled on launch.
- [ ] Notification tap opens the correct task when possible.
- [ ] UI screens are compared with the supplied reference image.
- [ ] `flutter analyze` and relevant tests pass.
