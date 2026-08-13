# Requirements Documentation: Notester Application Upgrade

## 1. Introduction and Scope
This document outlines the technical requirements, architectural standards, and feature enhancements for upgrading the `Notester` application. The upgrade focuses on establishing a robust, offline-first architecture, standardizing UI elements, integrating monetization via Google Ads, and ensuring a maintainable codebase.

---

## 2. Standard Coding Architecture and Approach
To resolve current architectural fragmentations, the application will adopt **Clean Architecture** combined with the **Repository Pattern**.

### 2.1 Clean Architecture Layers
1. **Presentation Layer**: Contains UI widgets and state management classes (`Cubit`). It handles user interactions and listens to state changes.
2. **Domain Layer**: The core of the app. It contains abstract Repositories (e.g., `NoteRepository`) and Business Entities. It has no dependencies on external packages.
3. **Data Layer**: Implements the repositories. It manages data retrieval and synchronization between **Local Data Sources** (ObjectBox) and **Remote Data Sources** (Firebase).

### 2.2 Technical Stack & Tooling
*   **State Management**: Standardized entirely on **`Cubit`** (from the `flutter_bloc` package). All complex event-driven logic (currently in BLoC) and simple state (currently in Provider) will be refactored into `Cubit` classes. The use of `ChangeNotifier`, `Provider`, and `Bloc` will be fully deprecated to maintain a single, consistent state management approach.
*   **Dependency Injection (DI)**: **`get_it`** coupled with **`injectable`** (for code generation) will act as the single source of truth for injecting Repositories, Data Sources, and Services.
*   **Routing**: **`go_router`** will replace traditional string-based navigation to provide type safety, nested routing, and deep linking support.

---

## 3. Offline-First Database Strategy (ObjectBox)
To provide true offline capabilities and fast local reads, **ObjectBox** will be integrated as the primary NoSQL database.

### 3.1 Implementation Strategy
1. **ObjectBox Initialization**: Initialize the ObjectBox `Store` during app startup (`main.dart`) using a singleton service managed by `get_it`.
2. **Entities**: Define `@Entity()` classes for `Note` and `Checklist` reflecting the data structure.
   ```dart
   @Entity()
   class LocalNote {
     @Id()
     int obId = 0; // ObjectBox ID
     String firebaseId;
     String title;
     String content;
     DateTime updatedAt;
     // ...
   }
   ```
3. **Repository Pattern Syncing**: 
   - `NoteRepositoryImpl` will first fetch data from the ObjectBox local cache to display to the UI instantly.
   - It will then perform a background fetch from Firebase.
   - If changes are detected, it updates ObjectBox and streams the new data back to the UI.
   - Outgoing changes (creates/updates) will write to ObjectBox immediately (optimistic update) and queue a Firebase sync.

---

## 4. UI Standardization: Themes, Colors, and Typography
The UI will be strictly standardized using Material 3 `ThemeData`, leveraging the existing `AppColors` and `euclid` typography.

### 4.1 Typography Standard
All text elements must use the **"euclid"** font family. The Material `TextTheme` will be configured as follows (using standard weights like `black`, `bold`, `semibold`):
*   **Display**: Large hero text (20-24px, bold).
*   **Title**: Standard screen titles and headers (20-28px, bold/black).
*   **Body**: Regular text content (12-16px, regular/semibold).
*   **Label**: Small auxiliary text (12-16px, semibold).

### 4.2 Standardized Color Palette
The app uses a predominantly Blue and White/Light dynamic, with distinct Light and Dark modes.

**Core Shared Colors**:
*   *Brand Accents*: Deep Blue (`#223E6D`), Blue Accent (`#40c4ff`), Red Accent (`#be4d25`), Yellow (`#F5E612`).
*   *Neutral*: White (`#FFFFFF`), Light (`#fafafa`), Black (`#202020`), Grey (`#a8a8a8`).

**Light Theme Mapping**:
*   `scaffoldBackgroundColor`: Light Shade (`#e9f5f9`)
*   `primary`: Dark Blue Accent (`#164F64`)
*   `surface`: Dark Blue (`#0b2d39`)
*   `error`: Red Accent (`#be4d25`)
*   `Text Color`: Black (`#202020`)

**Dark Theme Mapping**:
*   `scaffoldBackgroundColor`: Dark Blue Accent (`#164F64`)
*   `primary`: Dark Blue (`#0b2d39`)
*   `surface`: Light (`#fafafa`)
*   `error`: Red Accent (`#be4d25`)
*   `Text Color`: Light (`#fafafa`)

*(Note: Direct usage of `AppColors.c...` in UI widgets should be minimized. Widgets should instead use `Theme.of(context).colorScheme...` to respect the current theme.)*

---

## 5. Google Ads Integration Mechanism
To monetize the application without severely disrupting the user experience, `google_mobile_ads` will be integrated.

### 5.1 Ad Placement Strategy
> [!TIP]
> **Optimizing User Experience**
> Ads should feel organic and not interrupt core workflows (like typing a note).

1. **Native Advanced Ads (Highly Recommended)**:
   - **Placement**: Inline within the Notes and Checklists feed (e.g., every 5th or 10th item).
   - **Design**: Styled to look like a standard Note card with a small "Ad" label. This provides the highest engagement with the least disruption.
2. **Banner Ads**:
   - **Placement**: At the very bottom of the Home/List screens, positioned above the bottom navigation bar or floating action button. 
   - **Restriction**: Do NOT place banner ads on the actual Note Editing screen, as it consumes valuable keyboard and writing space.
3. **Interstitial Ads**:
   - **Placement**: Triggered after significant, completed actions—such as immediately after saving a Checklist or returning to the main menu from a deeply nested setting.
   - **Restriction**: Must be heavily rate-limited (e.g., maximum 1 interstitial ad per 2-hour session) to prevent user churn.

### 5.2 Implementation Approach
- Create a `GoogleAdsService` singleton via `get_it`.
- Handle initialization in `main.dart`.
- Pre-load ads in the background to ensure they display instantly when the UI requests them.

---

## 6. Suggested Features and Enhancements Integration Plan

To increase the application's value proposition, the following features are recommended, along with strategies for integrating them into the current architecture.

### 6.1 Rich Text Formatting
*   **Feature**: Upgrade the note editor to support bold, italics, lists, and markdown parsing, rather than plain text.
*   **Integration Approach**: 
    - Replace the standard `TextField` with a package like `flutter_quill` or `zefyr` in the `createUpdateNote` view.
    - The `Note` model and ObjectBox `@Entity` will be updated to store JSON or Delta formats instead of plain `String` content.
    - A dedicated `NoteEditorCubit` will manage the text styling state (e.g., toggling bold/italic).

### 6.2 Folders, Tags, and Organization
*   **Feature**: Allow users to categorize notes using custom tags or group them into folders.
*   **Integration Approach**:
    - Add a `List<String> tags` and an optional `String folderId` to the `Note` and `Checklist` models.
    - Create a new ObjectBox `@Entity` for `Folder` and `Tag` to allow relational querying (e.g., querying all notes belonging to a specific tag).
    - Update `NoteRepository` to support querying by tag/folder. Create a `TagsCubit` to load and filter tags on the UI.

### 6.3 Note Reminders and Alarms
*   **Feature**: Allow users to set time-based reminders on specific notes or checklists.
*   **Integration Approach**:
    - Add a `DateTime? reminderTime` to the data models.
    - Integrate the `flutter_local_notifications` package.
    - Create a `NotificationService` injected via `get_it`.
    - When a user sets a reminder via the UI, the `NoteCubit` calls `NotificationService.scheduleReminder(note.id, time)`. The service communicates with the native OS to schedule a local push notification.

### 6.4 Collaborative Sharing (Real-time Co-editing)
*   **Feature**: Leverage Firebase's real-time capabilities to allow users to share a Checklist with another user via email.
*   **Integration Approach**:
    - Add an `accessControlList` (List of user emails or IDs) to the `Checklist` Firebase document.
    - The `ChecklistCubit` will listen to a `Stream` provided by `FirebaseCloudStorage` for real-time document updates.
    - To avoid conflict with ObjectBox local syncing, shared checklists will prioritize the real-time Firebase stream over the local cache while the app is open.

### 6.5 Biometric App Lock
*   **Feature**: Allow users to lock sensitive notes behind FaceID or Fingerprint authentication.
*   **Integration Approach**:
    - Add a `bool isLocked` property to the `Note` model.
    - Integrate the `local_auth` package.
    - Create an `AuthCubit` extension or `BiometricCubit` to handle the prompt state. When navigating to a locked note, `go_router` will intercept the route via a redirect and prompt the biometric challenge before granting access to the screen.
