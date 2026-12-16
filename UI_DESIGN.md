# TaskFlow UI Design Specification

## 1. Source of truth

The image `design/Task Manager UI.webp` is the authoritative visual reference for the app UI.

**Implementation rule:** reproduce the four app screens shown in that image as closely as Flutter reasonably allows. Do not redesign, reinterpret, embellish, or add new visual patterns. Do not use AI-generated replacement mockups as a substitute for the supplied reference.

The reference image contains four phone screens:
1. Sign In
2. Task List
3. Add New Task
4. Task Details

The notification banners and iPhone device frames are presentation/context in the reference. They are not part of the app screen layout. Implement the app content inside normal Flutter screens, respecting each platform's safe areas and system UI.

If a detail cannot be measured confidently from the reference, use the closest visually consistent value and keep it easy to tune in one centralized theme/component.

## 2. Global visual language

- Light, near-white / very pale cool-grey screen background.
- Strong purple primary color for app bars, primary buttons, selected filter, and brand mark.
- White cards and form fields.
- Dark charcoal text.
- Thin cool-grey borders on inputs.
- Small, restrained corner radii.
- Subtle card shadows, not heavy elevation.
- Compact, practical spacing; avoid oversized modern dashboard styling.
- Use a consistent sans-serif font close to the reference. Prefer the platform default unless a bundled font is explicitly approved.
- No gradients, glassmorphism, illustrations, decorative backgrounds, or extra animations unless present in the reference.

### Color tokens (initial visual estimates; tune against the reference screenshot)

These are starting estimates, not extracted pixel-perfect measurements:
- Primary purple: `#5148D8`
- Deep purple: `#433ACB`
- Screen background: `#F5F7FA`
- Surface: `#FFFFFF`
- Main text: `#17191D`
- Secondary text: `#666B73`
- Border: `#BFC4CC`
- Low priority: pale green background with muted green text
- Medium priority: pale warm-yellow background with ochre text
- High priority: red background with white text

Keep all colors in centralized theme/token files. Do not scatter literal color values throughout widgets.

## 3. Screen 1 — Sign In

Match the first phone screen in the reference.

Layout, top to bottom:
1. Large flexible blank area at the top.
2. Centered purple outlined checkmark/task logo.
3. App name `TaskFlow`, bold and centered.
4. Subtitle: `Manage tasks & stay notified`.
5. Email input with leading mail icon and hint `Email Address`.
6. Password input with leading lock icon and hint `Password`; obscure the password and provide a visibility toggle only if it does not change the reference appearance at rest.
7. Full-width purple `Sign In` button.
8. Thin horizontal divider lines with centered `OR`.
9. White outlined `Continue with Google` button with Google mark.
10. Centered footer: `Don't have an account? Sign Up`, with `Sign Up` styled purple.

Behavior:
- Email/password sign-in.
- Google sign-in.
- Sign Up navigates to a matching registration screen.
- Show validation and authentication errors without shifting the overall layout unnecessarily.
- Keyboard appearance must not obscure the active field or primary action.

## 4. Screen 2 — Task List

Match the second phone screen in the reference.

Top app bar:
- Purple background.
- Title `My Tasks` aligned left in white.
- Notification/bell action and sign-out action on the right, matching the reference.

Body, top to bottom:
1. Search field with search icon and hint `Search tasks...`.
2. Three compact rounded filter chips: `All`, `Pending`, `Completed`.
   - Selected chip is purple with white text.
   - Unselected chips are white/light with a thin grey border and dark text.
3. Scrollable vertical list of white task cards.
4. Purple floating `+ New Task` button near the lower-right, matching the reference's compact extended-FAB appearance.

Task card content:
- Completion checkbox at left.
- Task title, allowing wrapping.
- Priority badge.
- Due date/time row with calendar icon.
- Completed task: checked checkbox and strikethrough title, with subdued visual treatment.
- Pending task: unchecked checkbox and normal title.
- Use subtle shadow and rounded corners.

Behavior:
- Live task stream from the signed-in user's Firestore collection.
- Search by task title (and description if practical).
- All/Pending/Completed filters.
- Checkbox updates completion status.
- Tap card opens Task Details.
- New Task button opens Add New Task.
- Bell action can open a simple notification status/testing screen only if required; do not add a new dashboard or bottom navigation.
- Sign-out action signs out and returns to Sign In.

## 5. Screen 3 — Add New Task

Match the third phone screen in the reference.

Top app bar:
- Purple background.
- Back arrow on the left.
- Title `Add New Task` in white.

Form, top to bottom:
1. Label `Task Title`.
2. Single-line outlined text field.
3. Label `Description`.
4. Multi-line outlined text field.
5. Label `Due Date`.
6. Outlined date/time field with calendar icon.
7. Label `Priority`.
8. Three-part segmented selector: `Low`, `Medium`, `High`.
   - Selected segment uses the appropriate priority color.
   - Unselected segments are light with thin borders.
9. Flexible whitespace.
10. Full-width purple `Save Task` button close to the bottom, respecting safe area.

Behavior:
- Validate title as required.
- Description may be optional unless assignment requirements say otherwise.
- Select due date and time.
- Default priority should be `Medium` unless the user changes it.
- Save to Firestore under the current user's own tasks collection.
- On edit, reuse the same form and prepopulate values; change app-bar title and button label to `Edit Task` / `Update Task` only where appropriate.

## 6. Screen 4 — Task Details

Match the fourth phone screen in the reference.

Top app bar:
- Purple background.
- Back arrow left.
- Title `Task Details`.
- Edit and delete icon actions on the right.

Body:
1. Row containing status badge (`Pending` or `Completed`) on the left and priority badge on the right.
2. Task title in bold, large dark text; allow wrapping.
3. Description in regular dark text.
4. Due date/time row with calendar icon.
5. Created date row with calendar icon.
6. Flexible whitespace.
7. Full-width purple completion action at the bottom:
   - `Mark as Completed` for pending task.
   - A suitable reverse action such as `Mark as Pending` for completed task, if supported.

Behavior:
- Edit icon opens the same Add/Edit Task form with values populated.
- Delete icon opens a confirmation dialog before deletion.
- Completion action updates Firestore.
- Task ID is retained for notification deep-link navigation.

## 7. Shared components

Create reusable components rather than styling each screen independently:
- Primary app bar
- Outlined text field
- Primary button
- Priority badge
- Status badge
- Task card
- Filter chip
- Priority segmented selector
- Confirmation dialog
- Empty state (keep simple and visually consistent; do not invent illustrations)

## 8. Responsive and platform behavior

- The reference is a portrait phone UI. Prioritize portrait mobile layouts.
- Use `SafeArea` and scrollable forms where needed.
- Keep the same app design on Android and iOS; only system status/navigation areas may differ.
- Avoid fixed pixel dimensions for entire screen layouts. Use constraints, padding, and flexible space so the composition scales to common phone sizes.
- Do not add tablet-specific redesign unless requested.
- Test at least one Android emulator/device size. If iOS tooling is unavailable, document that iOS visual verification remains outstanding.

## 9. Pixel-comparison workflow

For each screen:
1. Run the app at a known emulator resolution and device scale.
2. Capture a screenshot.
3. Compare it side-by-side with the corresponding phone screen in `design/Task Manager UI.webp`.
4. Correct, in this order:
   - overall proportions and positioning
   - horizontal margins and vertical spacing
   - field/card/button dimensions
   - typography size and weight
   - colors and borders
   - corner radii and shadows
   - icons and small alignment details
5. Repeat until visually close.

Do not claim pixel-perfect matching without a screenshot comparison on the target device. Keep tunable values centralized.
