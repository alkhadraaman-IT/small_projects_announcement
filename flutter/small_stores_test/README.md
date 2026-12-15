# Dukkani — Small Stores Announcement

An Arabic Flutter app and Laravel API for browsing local stores and publishing products and announcements, with admin, store-owner, and viewer roles.

## Tech stack

- Flutter **3.47.1** and Dart **3.13.1** used for verification.
- Riverpod **3.3.2**, Dio **5.11.1**, and Flutter ScreenUtil **5.9.3**.
- Laravel **12.20.0**, Sanctum **4.2.0**, and PHP **8.2+**. Configure the database in Laravel's `.env`.
- Secure storage holds the session token and role. SharedPreferences holds profile details and app preferences.

## Architecture

Flutter layout at `7e94977`:

```text
lib/
├── main.dart           App entry point and provider container
├── style.dart          Theme and shared styles
├── variables.dart      Shared strings and preferences
├── core/
│   ├── network/        Shared Dio client and auth interceptor
│   └── utils/          AppLogger
├── models/             Data models
├── services/           API and storage operations
├── providers/          Riverpod state and actions
├── views/              Screens, app bar, and drawer
└── widgets/            Shared widgets, including PermissionGate
```

The target dependency direction is **views/widgets → providers → services → models**. Views render state and dispatch actions. Providers own network state, while services perform requests. The Dio interceptor attaches the token and handles expired sessions. Some legacy screens still call services directly. See [AI_RULES.md](AI_RULES.md) for contribution rules.

## Refactoring history

**Phase 1** laid the foundation in five commits: shared Dio and logging, secure token migration, Riverpod auth for login and session restore, and a shared permission widget.

**Phase 2** used 15 code commits to consolidate role navigation, apply permission gates, and move feature state to Riverpod across home, favorites, profile, products, comments, stores, and announcements. It also corrected loading, error, and credential handling. The final view move brought the implementation total to **21 commits**, plus **two README commits** through `7e94977`.

### Commit list

```text
Phase 1 (5)
f49807b refactor(network): add shared Dio client and debug logger
d0601cb refactor(auth): add secure token storage and Dio auth
07891c6 refactor(api): migrate services to shared Dio + wire login to authProvider
dee32a9 refactor(auth): wire splashscreen and drawer to authProvider
0833c9b refactor(permissions): add PermissionGate widget + fix drawer logout

Phase 2 (15)
f6ce9cf refactor(navigation): merge role-specific main pages
d5d7809 refactor(permissions): gate admin navigation and drawer actions
1a49753 refactor(home): migrate network state to Riverpod
be291d6 refactor(favorites): migrate network state to Riverpod
31b9bf6 refactor(profile): migrate user state to Riverpod
e244553 fix(profile): refetch user after EditProfile pops
80a9c49 refactor(product): migrate product detail to Riverpod
eb79056 refactor(comments): migrate to Riverpod + fix addComment response key + defensive parser + proper error states
089b579 fix(product): display proper error states on connection failure
85da7b2 fix(home): distinguish connection error from empty state
e199370 refactor(store): migrate to Riverpod + fix infinite spinner
2ed467b refactor(mystore): migrate to Riverpod
b30a51d refactor(announcements): migrate feed, my list, and detail
26fad93 fix(product,profile): bound loading spinner height to visible body area
fa9f01a fix(auth): stop persisting user password in SharedPreferences

Documentation and final view move
d50df8b docs(readme): document Phase 2b deferred items
7732eed docs(readme): expand with architecture, history, and CORS notes
7e94977 refactor(views): move screens to lib/views + update imports
```

## Bonus fixes

- Profile and product details handle failed loads without a `LateInitializationError`. Profile reloads after returning from Edit Profile, and the unused product availability field was removed.
- Home and product distinguish a connection failure from an empty result. Store detail exits its loading state on failure.
- The missing Laravel comments controller and endpoints were added in the backend working tree, outside the Flutter commits. Flutter now reads the add-comment payload from `data`, accepts both a bare list and a `data` envelope when fetching comments, and distinguishes errors from an empty list.
- Login and session restore no longer write or read the password in SharedPreferences.
- Owner Product and Profile center their loading spinners in the visible scaffold body. Loaded content keeps its scroll layout.

## How to run

From the repository root, set up Laravel in `laravel/small_stores_test`:

```powershell
cd laravel/small_stores_test
composer install
Copy-Item .env.example .env # First-time setup only
php artisan key:generate
```

Set `APP_URL=http://127.0.0.1:8000` and your database settings in `.env`. For XAMPP/MySQL, select `DB_CONNECTION=mysql` and create the configured database. Run `php artisan migrate`, then `php artisan serve --host=127.0.0.1 --port=8000`. Use a database with sample accounts and image data for feature testing. The comments feature requires the backend comments endpoints and table.

In a second terminal at the repository root:

```powershell
cd flutter/small_stores_test
flutter pub get
flutter run -d chrome
```

## Testing

- Run `flutter analyze`. The verified baseline at `7e94977` is **0 errors, 134 warnings, 690 info**.
- With Laravel running, test admin, store owner, and viewer navigation. Check lists, edit refresh, favorites, and comment fetch and submission.
- Stop Laravel to exercise connection errors and verify that owner Product and Profile center their loading indicators.
- Sign in, restart to verify session restore, then log out and confirm that the next launch stays signed out.

### Chrome image loading

The browser requests public images under `http://127.0.0.1:8000/storage/…`. Laravel already includes `storage/*` in its CORS config and adds an origin header on its storage route. Static files served directly by Apache or PHP can bypass Laravel. For a broken image, inspect the exact URL, HTTP status, and response headers in Chrome Network. Check relative URLs for an unintended `/api/storage/` prefix before changing CORS.

## Phase 2b deferrals

- Migrate the remaining direct API and service calls, including add/edit forms, catalog and admin lists, registration, product-to-store lookup, sign-in, and password recovery.
- Move the nine remaining widget-owned network states to Riverpod: product catalog, statistics, requests and registration lists, product type and store class lookups on four add/edit screens, and the redundant store-detail copy.
- Review unused screens `ShowProFav`, `CreateUserView`, `RegistratiOnUser`, and `UserData`. Handle the remaining snake_case filenames and their imports in a dedicated change.

## Known issues and Phase 3

- The viewer starts on announcements, preserving the original default.
- The displayed likes count can stay stale after a favorite toggle.
- Replace the transitional global `appContainer`, move theme and locale to Riverpod, and read the comments user ID from `authProvider`.
- Remove any password preference left on devices that ran older builds.
