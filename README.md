# CodeLock

Offline password and document vault, made with Flutter and GetX.

## Code structure (MVC)

| Part | Folder | Work |
|---|---|---|
| Model | `lib/models`, `lib/app_database`, `lib/preferences` | Records, database, saved settings |
| View | `lib/modules/<feature>/*_screen.dart`, `lib/widget` | Only what the user sees |
| Controller | `*_controller.dart` next to its screen | Data of the screen and its work |
| Service | `lib/services`, `lib/backup`, `lib/premium` | Rules and outside systems: ads, Google Drive, Google Play |

Rules for new code:

- A screen does not read the database or call Google. Its controller does.
- A controller calls `update()` after a change. The screen shows messages and
  opens other screens.
- A screen that can be open twice uses `OwnsController`
  (`lib/custom/owns_controller.dart`). Others get their controller from the
  binding in `lib/get_page.dart`.
- Every web address is in `lib/app_urls.dart`. For another server, change only
  `liveServer` there.

## Checks

    flutter analyze
    flutter test
