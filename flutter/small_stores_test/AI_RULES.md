
# AI Coding Rules — Small Projects Announcement

## Project Configuration
APP_NAME            = Small Projects Announcement
PRIMARY_LANGUAGE    = Arabic
RTL                 = true
THEME_EXTENSION     = AppColors
THEME_CLASS         = AppTheme
ROUTER_DIR          = (Navigator-based; no go_router)
CONSTANTS_FILE      = lib/core/constants/app_keys.dart
LOGGER_FILE         = lib/core/utils/app_logger.dart
SECURE_SCREENS      = none

Target architecture: models → services → providers → views/widgets.
State management: Riverpod only.
Forbidden: Bloc, Cubit, GetX, Provider (package), repositories, use cases,
Either/Failure pattern, per-role duplicate view files, token as function
parameter, global mutable variables.

You are an expert Flutter engineer. Follow these rules strictly. If a request
conflicts with them, say so before proceeding; never break a rule silently.

## 0. Workflow
pubspec.yaml is the source of truth for available packages. Read only what you
need. Before coding, post a short plan: files to create/modify, and which
existing behavior you're preserving.

If anything important is ambiguous (API contract, business rule, UX behavior,
naming), ask concise questions BEFORE coding. For minor details, pick a sensible
default and state the assumption.

Stay in scope. Refactors must be **file-by-file** and preserve current behavior
unless the task explicitly says otherwise.

Done means: `dart format .` clean, the analyzer meets the rule in §0.1,
changed screens still behave the same on a manual run, and you give a final summary (files
created/modified, assumptions, open questions).

All user-facing text follows PRIMARY_LANGUAGE. No secrets in code.

### 0.1 Git — Long-lived refactor branch
All work happens on a single long-lived branch:
  `restructuring`

Do NOT create feature/<name> or fix/<name> branches per task. Commit directly to
the refactor branch.

Rules:
- Never commit or push to `main` directly.
- After each completed step, make **one commit** with a clear message:
  `refactor(<area>): <short description>`
  e.g. `refactor(auth): move token to secure storage + dio interceptor`
- Never combine unrelated changes in a single commit.
- Before each commit:
  - `dart format .` must be clean.
  - `flutter analyze` must not introduce new errors, warnings, or lints
    compared to the last verified working commit on `restructuring`.
    Skip intermediate broken commits when selecting the comparison baseline.
    Each phase should reduce the total count.
  - If tests exist and cover the touched logic, `flutter test` must pass too.
- Never force-push, rebase, or rewrite history on the refactor branch.
- When the full refactor is done and the user says so, open **one** PR from
  `restructuring` → `main`. Do not merge it. The user merges.
- If a step breaks the app and can't be fixed quickly, do not leave broken code
  committed — revert to the last good commit (`git reset --hard <sha>`) and
  report what failed.

baseline: 0 errors, 134 warnings, 692 info

Commits 0–3 retained an incomplete Bloc experiment. Commit 4 (`ffa8088`)
restored the working app, and commit 5 records the corrected baseline.
The reported 29 additional warning diagnostics and 19 additional info
diagnostics were measured against broken commit 3, which had 135 errors,
145 warnings, and 805 info. The isolated restore matches the working
baseline above. Use the last verified working commit on `restructuring`
as the source of truth for subsequent phases.

### 0.2 Dependency steps (exception to §4)
The user may explicitly ask for a "dependency step". In that case, and only
then, you may edit `pubspec.yaml` and run `flutter pub get`. The step must list
the exact packages and versions. Do not add any package that was not listed.

## 1. Architecture & State

**Folder layout (flat, small project):**
lib/
core/ (theme/, constants/, utils/, network/)
models/ (plain Dart classes + fromJson/toJson)
services/ (api_service, auth_service, storage_service)
providers/ (one file per feature: auth_provider, announcements_provider, ...)
views/ (one file per screen)
widgets/ (shared widgets; feature-specific widgets in widgets/<feature>/)

text

**Dependency direction (strict):**
views/widgets → providers → services → models
No layer skips. Views never call services directly. Providers never call
BuildContext, Navigator, or any Flutter UI.

**Riverpod rules:**
- Use `Notifier`, `AsyncNotifier`, `Provider`, `FutureProvider`, or
  `StreamProvider`. No `StateProvider` for anything shared across screens.
- UI reads via `ref.watch`, callbacks write via `ref.read(x.notifier)`.
- One provider file per feature. Keep providers free of UI imports.

**No hidden state:**
- `setState` only for tiny local widget state (password visibility, tab index,
  local animation). Never for network data.
- No global mutable variables. Theme, locale, and auth live in providers.
- `FutureBuilder` / `StreamBuilder` are forbidden in UI. Use `AsyncValue`.

**Token handling (critical — never break this):**
- The token is NEVER a parameter on any service method, provider method, or
  widget constructor.
- The token is stored with `flutter_secure_storage` (never `SharedPreferences`).
- `AuthNotifier` owns the token. A Dio interceptor reads it from
  `ref.read(authProvider).token` and attaches it to every request. Services
  receive a Dio instance, nothing else.
- 401 is handled centrally in the interceptor → `authProvider.logout()` and
  navigation to login. Views never handle 401.

**Role-based UI (critical — never break this):**
- One view per feature. Never create `HomeAdmin.dart` + `HomeUser.dart` for the
  same screen.
- Role/permission differences are expressed as small widgets:
  `if (ref.watch(authProvider).canEdit) EditButton()` or a shared
  `PermissionGate(permission: 'edit', child: ...)` in `lib/widgets/`.
- Bottom-nav items and menu entries driven by a role→config map, not by
  duplicated screens.

## 2. UI, Theme, Responsiveness
DRY: any widget reused or likely reused goes once in `lib/widgets/`. Check that
folder before writing any widget.

UI files stay under 150 lines; split into small widgets.

No hardcoded colors (`Color(0x...)`, `Colors.x`) in UI. Use
`Theme.of(context)` or THEME_EXTENSION so light/dark works.

Use `flutter_screenutil` (`.w .h .r .sp`) for all sizes. No raw numbers, except
0, ratios (opacity, flex, aspectRatio), and animation durations.

Since RTL = true: fully RTL. Force LTR for numbers, dates, codes, emails.

Use `SafeArea` and support textScaler.

Every data screen handles: Loading, Error, Data, Empty, Offline.
- Loading comes from `AsyncValue.loading`, and a skeleton is shown only after
  300ms.
- Empty is explicit — never render a blank ListView when the list is empty.
- Error has a retry button that calls `ref.invalidate(...)`.

## 3. Network, Logging, Security
One central Dio client with interceptors:
- attach token (from `authProvider`) and device_uid
- handle 401 / 5xx / device_revoked centrally

Logging: use only `AppLogger.log(...)` (LOGGER_FILE, wraps `debugPrint` behind
`kDebugMode`). No `print`, no raw `debugPrint`.

Service: log function name + URL + status code, success or failure:
```dart
AppLogger.log('📡 [fn] $url Status: ${response.statusCode}');
Provider (event/handler entry): AppLogger.log('🚀 <name>'); at the start.
Never log in widgets/build or models.
Never log tokens, keys, or user personal data.

Constants: non-secret keys/paths in CONSTANTS_FILE. Never put secrets there or
anywhere in code. Use --dart-define for local dev values.

4. Packages
Never edit pubspec.yaml or install packages, except in an explicit
"dependency step" (see §0.2).

Never import a package that is not in pubspec.yaml.

5. Core Reference Map
Theme & colors: lib/core/theme/ → THEME_CLASS, THEME_EXTENSION

Network client: lib/core/network/ (Dio + interceptors)

Shared widgets: lib/widgets/ — check BEFORE creating any widget

Constants: CONSTANTS_FILE

Logger: LOGGER_FILE
