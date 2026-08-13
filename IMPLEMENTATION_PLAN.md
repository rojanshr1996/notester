# Notester Upgrade — Implementation Plan

> **Total Phases**: 11 (6 architectural + 5 feature enhancements)

This plan breaks the upgrade into **6 sequential phases**. Each phase is processed by a three-agent pipeline: **Developer → Tester → Reviewer**. If the Reviewer finds bugs, the cycle repeats.

---

## Agent Workflow

```mermaid
graph LR
    A[Developer Agent] -->|writes code| B[Tester Agent]
    B -->|runs analysis & tests| C[Reviewer Agent]
    C -->|PASS| D[✅ Phase Complete]
    C -->|FAIL — bugs found| A
```

| Agent | Responsibility |
|---|---|
| **Developer** | Writes, refactors, and creates new code following Clean Architecture + Cubit. |
| **Tester** | Runs `dart analyze`, `flutter test`, and verifies the app builds without errors. |
| **Reviewer** | Reads code diffs, verifies conformance to the Requirements Doc, and checks for logic/architecture bugs. Reports PASS or FAIL with actionable feedback. |

---

## Phase 1 — Foundation: Clean Architecture Scaffold & DI Consolidation

**Goal**: Restructure the project to Clean Architecture layers and unify all DI on `get_it`.

### Changes

#### [MODIFY] `lib/core/service_locator.dart`
- Register all services as singletons: `AuthServices`, `FirebaseCloudStorage`, `NotesterRemoteConfigService`, `FcmServices`, `PdfDownloadService`.

#### [NEW] `lib/domain/repositories/note_repository.dart`
- Abstract `NoteRepository` interface with methods: `getAllNotes`, `createNote`, `updateNote`, `deleteNote`, `getNote`.

#### [NEW] `lib/domain/repositories/checklist_repository.dart`
- Abstract `ChecklistRepository` interface.

#### [NEW] `lib/data/repositories/note_repository_impl.dart`
- Concrete implementation delegating to remote data source (Firebase) for now; ObjectBox added in Phase 2.

#### [NEW] `lib/data/repositories/checklist_repository_impl.dart`
- Concrete implementation.

#### [MODIFY] `lib/main.dart`
- Remove `MultiRepositoryProvider` and `MultiProvider`.
- Initialize `get_it` before `runApp`.
- Keep only truly global Cubits in `MultiBlocProvider` (Auth, AppUpdate). Remove `PdfDownloadCubit`.

---

## Phase 2 — ObjectBox Offline Database

**Goal**: Integrate ObjectBox, define entities, and implement the offline-first repository pattern.

### Changes

#### [MODIFY] `pubspec.yaml`
- Add `objectbox`, `objectbox_flutter_libs` as dependencies.
- Add `objectbox_generator` and `build_runner` as dev dependencies.

#### [NEW] `lib/data/local/objectbox_store.dart`
- Singleton `ObjectBoxStore` class: opens the store, exposes `Box<LocalNote>` and `Box<LocalChecklist>`.

#### [NEW] `lib/data/local/entities/local_note.dart`
- `@Entity()` class mirroring `CloudNote` fields + `obId` + `firebaseId` + `syncStatus`.

#### [NEW] `lib/data/local/entities/local_checklist.dart`
- `@Entity()` class mirroring `CloudChecklist`.

#### [MODIFY] `lib/data/repositories/note_repository_impl.dart`
- Read from ObjectBox first → stream to UI.
- Background-fetch from Firebase → diff → update ObjectBox.
- Writes go to ObjectBox immediately (optimistic) then sync to Firebase.

#### [MODIFY] `lib/core/service_locator.dart`
- Register `ObjectBoxStore` singleton.

---

## Phase 3 — State Management: Migrate to Cubit

**Goal**: Replace all `Bloc` and `Provider` usage with `Cubit`.

### Changes

#### [DELETE] `lib/bloc/authBloc/auth_bloc.dart`
#### [DELETE] `lib/bloc/authBloc/auth_event.dart`
#### [DELETE] `lib/bloc/authBloc/auth_state.dart`

#### [NEW] `lib/presentation/cubits/auth/auth_cubit.dart`
- `AuthCubit` with methods: `initialize()`, `login()`, `signUp()`, `logout()`, `googleSignIn()`, `forgotPassword()`, `sendEmailVerification()`.

#### [NEW] `lib/presentation/cubits/auth/auth_state.dart`
- State classes: `AuthInitial`, `AuthLoading`, `AuthLoggedIn`, `AuthLoggedOut`, `AuthNeedsVerification`, `AuthForgotPassword`, `AuthError`.

#### [DELETE] `lib/bloc/app_update_bloc/`
#### [NEW] `lib/presentation/cubits/app_update/app_update_cubit.dart`
- `AppUpdateCubit` replacing the existing `AppUpdateBloc`.

#### [DELETE] `lib/provider/dark_theme_provider.dart`
#### [NEW] `lib/presentation/cubits/theme/theme_cubit.dart`
- `ThemeCubit` with `toggleTheme()` method, persisting via `SharedPreferences`.

#### [MODIFY] `lib/main.dart`
- Replace `MultiBlocProvider` entries and `ChangeNotifierProvider` with the new Cubits.
- Replace `Consumer<DarkThemeProvider>` with `BlocBuilder<ThemeCubit, ThemeState>`.

---

## Phase 4 — Routing: Migrate to GoRouter

**Goal**: Replace string-based named routing with type-safe `go_router`.

### Changes

#### [MODIFY] `pubspec.yaml`
- Add `go_router` dependency.

#### [NEW] `lib/presentation/router/app_router.dart`
- `GoRouter` configuration with all routes, guards (auth redirect), and scoped `BlocProvider` for screen-specific Cubits (e.g., `PdfDownloadCubit` only on the PDF screen).

#### [DELETE] `lib/view/route/routes.dart`
#### [DELETE] `lib/view/route/app_router.dart`

#### [MODIFY] `lib/main.dart`
- Replace `onGenerateRoute` and `initialRoute` with `MaterialApp.router(routerConfig: appRouter)`.

---

## Phase 5 — Theme & Typography Standardization

**Goal**: Enforce the standardized color palette and typography from the Requirements Doc across all screens.

### Changes

#### [MODIFY] `lib/utils/app_colors.dart`
- Clean up unused colors.
- Refactor `ThemeClass` to use `ColorScheme.fromSeed` with Material 3 and ensure all component themes (Card, Dialog, BottomSheet, Input, etc.) are defined.

#### [MODIFY] All view files in `lib/view/`
- Replace hardcoded `TextStyle` and `Color` references with `Theme.of(context).textTheme.*` and `Theme.of(context).colorScheme.*`.

#### [DELETE] `lib/utils/custom_text_style.dart` (if all styles can be resolved via the theme)

---

## Phase 6 — Google Ads Integration

**Goal**: Add `google_mobile_ads` with the placement strategy from the Requirements Doc.

### Changes

#### [MODIFY] `pubspec.yaml`
- Add `google_mobile_ads` dependency.

#### [NEW] `lib/data/services/google_ads_service.dart`
- Singleton service: initializes MobileAds SDK, pre-loads banner/native/interstitial ads, exposes methods to show/dispose.

#### [NEW] `lib/presentation/widgets/inline_ad_widget.dart`
- A reusable widget for native/banner ad rendering.

#### [MODIFY] `lib/view/notes/notes_screen.dart`
- Insert `InlineAdWidget` every 5th item in the notes list.

#### [MODIFY] `lib/view/checklists/checklists_screen.dart`
- Insert `InlineAdWidget` every 5th item.

#### [MODIFY] `lib/core/service_locator.dart`
- Register `GoogleAdsService`.

#### [MODIFY] Android `AndroidManifest.xml` and iOS `Info.plist`
- Add AdMob App ID metadata.

---

## Phase 7 — Rich Text Formatting

**Goal**: Upgrade the note editor from plain text to a rich text experience supporting bold, italics, lists, and headings.

### Changes

#### [MODIFY] `pubspec.yaml`
- Add `flutter_quill` dependency.

#### [MODIFY] `lib/data/local/entities/local_note.dart`
- Change `content` field from `String` to store Quill Delta JSON format.

#### [MODIFY] `lib/services/cloud/cloud_note.dart`
- Update the `CloudNote` model to handle Delta JSON content.

#### [NEW] `lib/presentation/cubits/note_editor/note_editor_cubit.dart`
- `NoteEditorCubit` managing the Quill controller state, toolbar toggle states (bold active, italic active, etc.), and auto-save debouncing.

#### [MODIFY] `lib/view/notes/create_update_notes_view.dart`
- Replace `TextField` with `QuillEditor` and `QuillToolbar`.
- Wrap the screen with `BlocProvider<NoteEditorCubit>`.

#### [MODIFY] `lib/view/notes/notes_list_view.dart`
- Render a plain-text preview extracted from the Delta JSON for the list card subtitle.

---

## Phase 8 — Folders, Tags, and Organization

**Goal**: Allow users to categorize notes and checklists using custom tags and group them into folders.

### Changes

#### [NEW] `lib/data/local/entities/local_folder.dart`
- `@Entity()` class with fields: `obId`, `firebaseId`, `name`, `color`, `createdAt`.

#### [NEW] `lib/data/local/entities/local_tag.dart`
- `@Entity()` class with fields: `obId`, `name`, `color`.

#### [MODIFY] `lib/data/local/entities/local_note.dart`
- Add `List<String> tags` and `String? folderId` fields.

#### [MODIFY] `lib/services/cloud/cloud_note.dart`
- Add `tags` and `folderId` to the Firestore document schema.

#### [NEW] `lib/domain/repositories/folder_repository.dart`
- Abstract `FolderRepository` interface.

#### [NEW] `lib/data/repositories/folder_repository_impl.dart`
- Implementation with ObjectBox + Firebase sync.

#### [NEW] `lib/presentation/cubits/folder/folder_cubit.dart`
- `FolderCubit` to manage folder CRUD and selection state.

#### [NEW] `lib/presentation/cubits/tags/tags_cubit.dart`
- `TagsCubit` to load, create, and filter by tags.

#### [MODIFY] `lib/view/notes/notes_screen.dart`
- Add a folder sidebar/drawer and a tag filter chip bar above the notes list.

#### [NEW] `lib/view/notes/folder_management_screen.dart`
- UI for creating, renaming, and deleting folders.

---

## Phase 9 — Note Reminders and Alarms

**Goal**: Allow users to set time-based reminders on specific notes or checklists that trigger local push notifications.

### Changes

#### [MODIFY] `pubspec.yaml`
- Add `flutter_local_notifications` and `timezone` dependencies.

#### [MODIFY] `lib/data/local/entities/local_note.dart`
- Add `int? reminderTimestamp` field.

#### [MODIFY] `lib/data/local/entities/local_checklist.dart`
- Add `int? reminderTimestamp` field.

#### [NEW] `lib/data/services/notification_service.dart`
- `NotificationService` singleton registered via `get_it`.
- Methods: `initialize()`, `scheduleReminder(id, title, body, dateTime)`, `cancelReminder(id)`, `cancelAll()`.
- Handles platform-specific channel setup (Android notification channel, iOS permissions).

#### [NEW] `lib/presentation/cubits/reminder/reminder_cubit.dart`
- `ReminderCubit` managing the reminder picker state: selected date/time, active reminder display, and calls to `NotificationService`.

#### [MODIFY] `lib/view/notes/create_update_notes_view.dart`
- Add a "Set Reminder" action button in the app bar or bottom toolbar.
- Show a date/time picker dialog.
- Display an active reminder chip when a reminder is set.

#### [MODIFY] `lib/view/checklists/checklists_screen.dart`
- Add the same reminder capability to individual checklists.

#### [MODIFY] Android `AndroidManifest.xml`
- Add `SCHEDULE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED`, and notification permissions.

---

## Phase 10 — Collaborative Sharing (Real-time Co-editing)

**Goal**: Enable users to share checklists with other users via email for real-time collaborative editing using Firebase and ObjectBox offline-first synchronization.

### Root Cause Fixes & Updated Architecture

1. **ObjectBox Filter Fix**:
   - `ChecklistRepositoryImpl.allChecklists` now maps and filters local ObjectBox items in-memory checking `ownerUserId == ownerUserId || ownerUid == ownerUserId || (userEmail != null && userEmail.isNotEmpty && sharedWith.contains(userEmail))`.
   - Prevents local queries from ignoring checklists owned by another user that were shared with `userEmail`.

2. **Continuous Real-Time Stream Synchronization**:
   - `ChecklistRepositoryImpl` maintains a continuous live subscription to `cloudStorage.allChecklists(ownerUserId: ownerUserId, userEmail: userEmail)`.
   - Incoming snapshots continuously upsert into ObjectBox. When items are unshared or deleted remotely, local entities not owned by the user are purged from ObjectBox.
   - ObjectBox `.watch()` streams fire automatically to update the UI across all connected collaborators in real-time.

3. **Repository-Managed Sharing**:
   - `SharingCubit` uses `ChecklistRepository` to execute `shareChecklist` and `unshareChecklist` operations, ensuring local ObjectBox and remote Firestore stay synchronized instantaneously.

### Changes

#### [MODIFY] `lib/services/cloud/cloud_checklist.dart`
- Add `List<String> sharedWith` and `String ownerUid` fields to the Firestore document schema.

#### [MODIFY] `lib/data/local/entities/local_checklist.dart`
- Add corresponding `sharedWith` and `ownerUid` fields.

#### [MODIFY] `lib/services/cloud/firebase_cloud_storage.dart`
- Add methods: `shareChecklist(checklistId, email)`, `unshareChecklist(checklistId, email)`, `getSharedChecklists(userEmail)`.

#### [MODIFY] `lib/data/repositories/checklist_repository_impl.dart`
- Implement continuous live sync subscription for `allChecklists` stream.
- In-memory ObjectBox query filter for owned and shared checklists.
- Immediate local and remote updates in `shareChecklist` and `unshareChecklist`.

#### [MODIFY] `lib/presentation/cubits/sharing/sharing_cubit.dart`
- `SharingCubit` managing share dialog state, adding/removing emails, and live stream updates.

#### [MODIFY] `lib/presentation/widgets/share_dialog.dart`
- Dialog UI for adding/removing collaborators by email, displaying active collaborators, and showing feedback.

#### [MODIFY] `lib/view/checklists/checklists_screen.dart`
- Pass `userEmail` to `_notesService.allChecklists(ownerUserId: userId!, userEmail: userEmail)`.
- Display shared indicator badge and share action on checklist cards.

---

## Phase 11 — Biometric App Lock

**Goal**: Allow users to lock the entire app or individual sensitive notes behind FaceID or Fingerprint authentication.

### Changes

#### [MODIFY] `pubspec.yaml`
- Add `local_auth` dependency.

#### [NEW] `lib/data/services/biometric_service.dart`
- `BiometricService` singleton registered via `get_it`.
- Methods: `isBiometricAvailable()`, `authenticate(reason)`, `getAvailableBiometrics()`.

#### [NEW] `lib/presentation/cubits/biometric/biometric_cubit.dart`
- `BiometricCubit` managing states: `BiometricInitial`, `BiometricPrompting`, `BiometricAuthenticated`, `BiometricFailed`.
- Used both for app-level lock (on resume) and per-note lock.

#### [MODIFY] `lib/data/local/entities/local_note.dart`
- Add `bool isLocked` field (default `false`).

#### [MODIFY] `lib/services/cloud/cloud_note.dart`
- Add `isLocked` to the Firestore document.

#### [NEW] `lib/presentation/screens/biometric_lock_screen.dart`
- A full-screen overlay shown when the app resumes from background (if app lock is enabled) or when navigating to a locked note.
- Displays a fingerprint/face icon and a "Tap to unlock" prompt.

#### [MODIFY] `lib/presentation/router/app_router.dart`
- Add a `redirect` guard: when navigating to a locked note's detail route, check `isLocked` → if true, redirect to `BiometricLockScreen` first, then proceed on success.

#### [MODIFY] `lib/view/settings/` (settings screen)
- Add a "Security" section with toggles: "Enable App Lock", "Lock individual notes".
- Persist the app-lock preference in `SharedPreferences`.

#### [MODIFY] `lib/view/notes/notes_list_view.dart`
- Show a lock icon on note cards that have `isLocked: true`.

#### [MODIFY] `lib/view/notes/create_update_notes_view.dart`
- Add a "Lock this note" toggle in the note options menu.

---

## Verification Plan

### Automated (run by Tester Agent each phase)
```bash
dart analyze lib/
flutter test
flutter build apk --debug   # ensures no compile errors
```

### Manual (flagged by Reviewer Agent)
- UI theme consistency across light/dark mode.
- Offline behavior with network disabled.
- Ad placement UX review.
- Rich text editor save/load fidelity.
- Folder filtering and tag queries.
- Notification scheduling and delivery.
- Real-time sync on shared checklists.
- Biometric prompt on locked notes and app resume.
