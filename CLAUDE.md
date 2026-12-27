# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

RP Pay (`rppay`) is a fictional payments app built as a personal Flutter/Dart study project. The README is written in English and in-code comments in Portuguese; match each when editing.

## Working rules

- **Keep the README in sync.** Whenever it makes sense, update `README.md` in the same change: if you change behavior, commands, flavors, CI, security headers or the architecture described there, edit the matching README section so it keeps describing what the code does.
- **Write tests.** New features and bug fixes come with tests: cubit tests (`bloc_test` + fake repositories), widget tests for views, and repository tests with `MockClient` for API calls, as described in "Tests" below. Run `flutter analyze` and `flutter test` before opening a PR and fix any failure.
- **Pull requests** are opened as drafts targeting `dev` (`gh pr create --draft --base dev`).

## Commands

```bash
flutter pub get              # install dependencies
flutter run -d chrome        # run on web (no flavor)
flutter run --flavor prod    # Android: --flavor is required (prod | dev)
flutter run --flavor dev --dart-define=API_BASE_URL=https://dev.api.rppay.ronipaschoal.com.br
flutter build apk --release --flavor prod   # → build/app/outputs/flutter-apk/app-prod-release.apk
flutter analyze              # static analysis (uses analysis_options.yaml + flutter_lints)
flutter test                 # run all tests
flutter test test/widget_test.dart   # run a single test file
flutter test --plain-name "test name"  # run a single test by name
```

Flutter SDK: 3.44, Dart SDK: `^3.12.0` (see `pubspec.yaml`).

App icon: the 1024×1024 sources in `assets/icon/` (`icon.png` full/opaque, `icon_foreground.png` + `icon_background.png` for the Android adaptive icon, `icon_monochrome.png` for Android 13 themed icons) reproduce the splash logo (wallet glyph on a white rounded square over the primary → primaryDark gradient). `flutter_launcher_icons` is configured in `pubspec.yaml`; run `dart run flutter_launcher_icons` after changing them, commit the generated Android/iOS/web/macOS/Windows files, and discard its edit to `ios/Runner.xcodeproj/project.pbxproj` (it breaks `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS`). If the logo changes, update the icon sources too and keep the README's "App icon" section in sync.

Android flavors (Android only; iOS/macOS/web/desktop have none and build without `--flavor`): dimension `env` in `android/app/build.gradle.kts`, `prod` (`br.com.ronipaschoal.rppay`, label "RP Pay") and `dev` (`applicationIdSuffix ".dev"` → `br.com.ronipaschoal.rppay.dev`, label "RP Pay Dev"); the label comes from the `appName` manifest placeholder (`android:label="${appName}"`; `resValue` would need `buildFeatures.resValues` on this AGP). The namespace/`MainActivity` package stays `br.com.ronipaschoal.rppay`. The flavor doesn't select the API: dev builds need `--dart-define=API_BASE_URL=https://dev.api.rppay.ronipaschoal.com.br`. Don't add `default-flavor` to `pubspec.yaml`: Flutter applies it to iOS/macOS, which then fail looking for a `prod` Xcode scheme. The dev icon (orange DEV badge) is in `android/app/src/dev/res/` (mipmap + adaptive foreground/monochrome drawables, overriding `main`), resized from `assets/icon/dev/`; `flutter_launcher_icons` doesn't touch it. Each flavor is a separate package, so secure storage/cache are separate. Keep the README's "Android flavors" section in sync.

## CI

Branch flow: feature → `dev` → `main` (feature PRs target `dev`; a release is a PR `dev` → `main`). `main` deploys production (`rppay.ronipaschoal.com.br`, admin `admin.rppay…`, API `api.rppay…`); `dev` deploys development (`dev.rppay.ronipaschoal.com.br`, `dev.admin.rppay…`, `dev.api.rppay…`).

`.github/workflows/main.yaml` runs on push and pull request to `main` and `dev` (and manually). The `build` job (every run) uses Flutter 3.44.0 to run `flutter pub get`, `flutter test` and `flutter build web --release`. The `web-deploy` job runs only on push/manual runs of `main` or `dev`, with GitHub environment `production` (main) or `development` (dev): it rebuilds with `--dart-define=API_BASE_URL=${vars.API_BASE_URL}` (production URL when unset; a `development` deploy fails if `API_BASE_URL` or `ADMIN_URL` is unset), rewrites the admin origin in `build/web/.htaccess`'s CSP `frame-ancestors` to `vars.ADMIN_URL` (failing if the production string is missing, so keep that step in sync when editing the CSP), adds `X-Robots-Tag: noindex` on development, and deploys `build/web` via FTP (`FTP_SERVER` repo secret; `FTP_USERNAME`/`FTP_PASSWORD` from the environment, else repo). CI does not run `flutter analyze`, so run it locally. `web/.htaccess` (copied into `build/web/` by the web build, kept as the production version) redirects HTTP→HTTPS, sends HSTS and security headers, sends `Cache-Control: no-cache` for the HTML and the small Flutter entry files (`flutter_bootstrap.js`, `flutter_service_worker.js`, `version.json`, `manifest.json`) so a stale `index.html` with old headers is never reused, and sets CSP `frame-ancestors` so only the app itself and `rppay_admin` (whose simulator embeds the app in an iframe) can frame it. Keep the README's CI/CD section in sync when changing either.

## Tests

Test files under `test/` mirror the `lib/` structure (e.g. `lib/features/home/presentation/cubits/home_cubit.dart` → `test/features/home/presentation/cubits/home_cubit_test.dart`). `test/widget_test.dart` pumps `App(authRepository: FakeAuthRepository(...))` and checks the auth gate after `SplashPage` (stored session → `MainNavigationPage`; none/expired/rejected → `LoginPage`), login, registration and logout. `test/helpers/fake_auth.dart` has the shared `FakeAuthRepository`, `testUser`/`testSession()` and `withAuth(page)`, which wraps a page in a `MaterialApp` with the `AuthRepository` and a logged-in `AuthCubit` — use it for any widget test that builds `MainNavigationPage` (it needs `user:` and an `AuthCubit` for logout).

Cubits are tested with `bloc_test` (dev dependency) against hand-written fake repositories (implementing the feature's abstract `Repository` interface) rather than a mocking framework — simple enough given each repository has one or two methods. Repositories with simulated data are tested directly against it; repositories that call the API (`navigation`, `drawer`, `auth`) are tested with `MockClient` from `package:http/testing.dart` passed through `ApiClient(client: ...)`. Follow this pattern for new features: fake the repository, assert emitted state sequences with `blocTest`.

## MCP

This project uses the `dart-flutter` Claude Code plugin (MCP server `plugin:dart-flutter:dart-mcp-server`), installed at the user scope (not per-project config), which exposes tools for analysis, hot reload/restart, LSP, pub, and runtime error inspection. Install/enable it with `claude plugin install dart-flutter@dart-flutter`; verify with `claude mcp list`.

## Architecture

Feature-First organization under `lib/features/`, each feature module structured the same way:

```
features/<feature>/
  presentation/   # depends on domain/
    cubits/       # <Feature>Cubit (state/business logic) + <Feature>State (Equatable, sealed via abstract base class)
    views/        # <Feature>Page (StatelessWidget, wires BlocProvider) + <Feature>View (renders based on state); widgets/ for widgets local to the view
  domain/         # pure Dart, depends on nothing
    entities/     # <Feature>...Entity — plain business data classes (no Flutter types such as IconData)
    repositories/ # abstract <Feature>Repository (the contract)
  data/           # depends on domain/
    models/       # <Feature>...Model extends the entity (where fromJson/toJson will live)
    repositories/ # concrete <Feature>RepositoryImpl (file: <feature>_repository_impl.dart)
```

Features with no business rules or data access (`splash`) only have `presentation/`; features with no screen of their own (`user`) only have `domain/` and `data/`. Cubits, states and widgets import entities from `domain/`, never models from `data/`; the only `presentation/` → `data/` reference is the `<Feature>Page` instantiating the `RepositoryImpl`.

The app root lives in `lib/app/app.dart` (`App`, run by `main.dart`); its `MaterialApp.builder` wraps everything in `DeviceFrame` (`lib/core/widgets/device_frame.dart`), which on screens ≥ 600px wide renders the app at phone size (390×844) inside a simulated phone frame, overriding `MediaQuery` size/padding. Shared/global code lives in `lib/core/`: `constants/app_colors.dart` (color palette), `theme/app_theme.dart` (Material 3 `ThemeData`), `constants/app_icons.dart` (icon names the API may use, shared by bottom bar and drawer), `network/api_client.dart` (`ApiClient` against `rppay_api`: `getList` for public lists, `get`/`post` returning `ApiResponse(statusCode, body)` with an optional Bearer token; only network failures throw `ApiException`), `storage/local_cache.dart` (`LocalCache`, JSON lists in `shared_preferences`; read/write errors are swallowed), `storage/secure_storage.dart` (`SecureStorage`: `flutter_secure_storage` on Android/iOS, `shared_preferences` on web; never throws), `widgets/` (reusable widgets like `custom_button.dart`).

Current features: `splash`, `auth`, `navigation`, `drawer`, `home`, `pix`, `user`.

### Auth

Login is required. `App` provides a `RepositoryProvider<AuthRepository>` (`App(authRepository: ...)` lets tests inject a fake) and an `AuthCubit` above the `MaterialApp`, and calls `AuthCubit.checkSession()` when the cubit is created — lazily, by `AuthGate` after the splash, so the gate is already listening when the "session expired" message is emitted (don't make it `lazy: false`). This app-wide provider is the one exception to "the Page instantiates the RepositoryImpl": `LoginPage`/`RegisterPage` read the repository with `context.read<AuthRepository>()`. `auth/data/` has two data sources: `AuthRemoteDataSource` (`/auth/register`, `/auth/login`, `/auth/me`, `/auth/logout`; maps status codes to `AuthFailure(type, message, fields)` from `domain/entities/auth_failure.dart`) and `AuthLocalDataSource` (session JSON in `SecureStorage`). `AuthState`: `AuthInitialState`, `AuthCheckingState`, `AuthAuthenticatedState(user)`, `AuthUnauthenticatedState(message?)` (message = SnackBar shown by the gate: "Sessão expirada. Entre novamente." or "Você saiu da conta"). Stored session within `expiresAt` → authenticated at once, then `/auth/me` in the background: 401 → unauthenticated with the expired message; network/other errors → stay in. `LoginCubit`/`RegisterCubit` follow Initial/Loading/Success/Error (`RegisterErrorState` carries `fieldErrors`, shown with `forceErrorText` and cleared on edit); on success the view calls `AuthCubit.signedIn(user)`. Client-side rules live in `AuthValidators` (`views/widgets/auth_layout.dart`) and mirror the API's. `AuthGate` (pushed by the splash) renders `LoginPage` or `MainNavigationPage(user: ...)` and pops to the first route whenever the state type changes. Menus and drawer items stay public (no token).

### State management pattern

Every feature follows the same wiring convention — replicate it exactly for new features:

- A `<Feature>Page` (`StatelessWidget`) creates the `BlocProvider` and instantiates the Cubit with a concrete repository implementation, e.g. `HomeCubit(repository: HomeRepositoryImpl())..loadData()`.
- The `<Feature>View` consumes state via `BlocBuilder`/`BlocListener` and contains no business logic or direct data access.
- Cubits depend on the repository's *abstract* interface, never the concrete implementation (dependency inversion — see the "SOLID principles" section in `README.md`), which is what makes them swappable/mockable in tests.
- States extend an abstract `Equatable` base class per feature (e.g. `HomeState` → `HomeInitialState`, `HomeLoadingState`, `HomeSuccessState`, `HomeErrorState`). Follow this Initial/Loading/Success/Error shape for new features.
- `NavigationRepositoryImpl` (`GET /menus`) and `DrawerRepositoryImpl` (`GET /drawer-items`) read from the real backend, `rppay_api` (PHP + MySQL, sibling repo at `~/Documents/programs/roni/php/rppay_api`), through `ApiClient`; its base URL defaults to `https://api.rppay.ronipaschoal.com.br` and can be overridden with `--dart-define=API_BASE_URL=...`. The items are edited in the separate `rppay_admin` Flutter web app. Both repositories save the raw response to `LocalCache` on every successful fetch and expose it through `getCachedMenus()` / `getCachedItems()`: `NavigationCubit.loadMenus()` / `DrawerCubit.loadItems()` emit the cached data first (if any) and then fetch, emitting an error only when nothing is on screen; `refresh()` (called by `MainNavigationView`'s `AppLifecycleListener.onResume`) fetches without a loading state, keeps the data on failure, keeps the selected tab when it still exists and dedupes concurrent fetches. The `DrawerCubit` is created with `lazy: false` so its items are cached at startup. Draft preview: `PreviewMode.token` (`lib/core/preview/preview_mode.dart`) reads `?preview=<token>` from `Uri.base` once, on web only (the `rppay_admin` simulator opens the app with it); both repositories take `previewToken` (defaults to `PreviewMode.token`) and, when set, call `/menus?preview=…` / `/drawer-items?preview=…`, never read/write `LocalCache`, and turn a `401` into `PreviewExpiredException` ("Pré-visualização expirada — recarregue o simulador", shown as is by both cubits). `ApiException.statusCode` carries the HTTP status of `getList` errors. Keep the README's "Draft preview" section in sync. The other repositories still return hardcoded/simulated data with an artificial `Future.delayed`.

### Navigation flow

`main.dart` (calls `lockPortrait()` from `lib/app/orientation.dart`; the Android manifest and iOS Info.plist also declare portrait only, checked by `test/app/orientation_test.dart`) → `App` (`lib/app/app.dart`, the auth providers + `MaterialApp` with theme and initial page) → `SplashPage` (runs `SplashCubit.initApp()`, a timed delay) → on `SplashCompletedState`, replaces itself with `AuthGate` (fade transition), which shows `LoginPage` or `MainNavigationPage(user: ...)`. `MainNavigationPage` owns a `NavigationCubit` that loads the bottom-bar menus from `NavigationRepository` (`GET /menus`) and tracks the selected index. Each menu has a `label`, an `icon` name and a `NavigationMenuType`: `page` (native page, looked up by `route` in `navigationPages`), `webview` (opens `url` with `WebViewPage` from the `webview_page` git package, restricted to `WebViewConstants.allowedHosts` in `lib/core/constants/`) or `drawer` (opens `AppDrawer` instead of switching tabs). Invalid/unknown menus are dropped by `NavigationMenuModel.fromJson`, and `page` menus whose route isn't registered are dropped by the cubit (`pageRoutes`). `NavigationCubit` also loads the user (`UserRepositoryImpl(account: <logged-in AuthUserEntity>)`: real name, simulated agency `0001` and an account number derived from the user id; in parallel with the menus), keeps it in `NavigationSuccessState.user` (the view passes name/account to `AppDrawer`) and replaces `{user.name}`, `{user.firstName}`, `{user.agency}`, `{user.account}` placeholders in webview urls (`UserEntity.fillUrlPlaceholders`, url-encoded); a menu with an unknown placeholder is dropped. `MainNavigationPage` also provides a `DrawerCubit` that loads the drawer items (`GET /drawer-items`): `item` (label, icon, optional `#RRGGBB` color and an action: `tab` route, `webview` url, `externalLink` url via `url_launcher`, `snackbar` message, `logout`), `section` (title) or `divider`. `AppDrawer` (`features/drawer/presentation/views/`) renders them and `MainNavigationView._onDrawerItem` runs the action: `tab` switches tab when `NavigationCubit.selectPage` finds the route in the bar, otherwise pushes the registered page from `navigationPages` (its own `AppBar` shows the back button; unknown routes are ignored); `logout` asks for confirmation (`showLogoutDialog`, `drawer/presentation/views/widgets/logout_dialog.dart`) and then calls `AuthCubit.logout()`, so `AuthGate` goes back to `LoginPage` with "Você saiu da conta". While the drawer is open, a full-screen `PointerInterceptor` keeps it clickable over webview iframes on web. To expose a new native page to the API, register it in `lib/features/navigation/presentation/views/navigation_registry.dart`; for a new icon, in `lib/core/constants/app_icons.dart`. Mirror both in `rppay_admin` (`lib/core/constants/app_routes.dart` / `app_icons.dart`) so the admin offers them. Widget tests that build `MainNavigationPage` must call `FakeWebViewPlatform.install()` (from `package:webview_page/testing.dart`) and run inside `http.runWithClient(..., () => mockClient)` so the API calls hit a `MockClient` (see `test/widget_test.dart`), and call `SharedPreferences.setMockInitialValues(...)` so the cache works (pre-fill `cache:menus` / `cache:drawer-items` to simulate an offline start). Drawer actions are covered in `test/features/navigation/presentation/views/drawer_actions_test.dart`, which swaps `UrlLauncherPlatform.instance` for a fake.

### SOLID notes

The "SOLID principles" section in `README.md` documents how each SOLID principle maps onto this codebase (per-feature repository abstractions in `domain/`, Cubit constructor injection, Equatable state hierarchies, etc.) — read it before making architectural changes, since new code is expected to follow the same reasoning.
