# RP Pay

Fictional payments app built as a **personal study of Flutter and Artificial Intelligence**, focused on applying development best practices, code organization, and building an experience close to a real financial app.

Deployed at [`https://rppay.ronipaschoal.com.br`](https://rppay.ronipaschoal.com.br).

> 🚧 **Project in development**
>
> This project is being used as a lab for studying Flutter, architecture, state management, and the use of AI throughout the development process.

## 📱 About the project

The app simulates the experience of a payments app, presenting financial information and features common to this type of product.

Currently, the project includes:

* Splash Screen
* Login and registration (required to use the app), with accounts kept in [`rppay_api`](https://github.com/ronipaschoal/rppay_api) and the session stored securely on the device
* Home
* Real account balance from [`rppay_api`](https://github.com/ronipaschoal/rppay_api) (every account starts at R$ 0,00), with the show/hide toggle
* Quick actions (Pix and deposit are real; the others are still simulated)
* Card information
* Current invoice amount
* Real statement (deposits and Pix sent), newest first, with "Ver mais" pagination; each item opens its receipt
* Deposit: the user adds money to their own account (for now it is only added to the balance, no external payment)
* Pix to any key (CPF, CNPJ, e-mail, phone or random key, validated on the device with the API rules), simulated: it only debits the sender
* Pix confirmed with the account password, and a receipt (comprovante) after every Pix and deposit
* Limits of R$ 10.000,00 per deposit and per Pix, amount input with a currency mask, and idempotent requests (`Idempotency-Key`), so a retry never applies an operation twice
* Pix area
* Bottom bar and side menu (drawer) loaded from [`rppay_api`](https://github.com/ronipaschoal/rppay_api), so they can change without a new app version
* Webview tabs and drawer items, opened with [`webview_page`](https://github.com/ronipaschoal/webview_page) and restricted to an allowlist of hosts
* `{user.*}` placeholders in webview and link urls, filled with the logged-in user's data
* Phone frame on wide screens (`DeviceFrame`): from 600px wide, the app is drawn at phone size (390×844) inside a simulated phone, scaled down in short windows
* Offline cache of the menus and drawer items, so the app opens without a connection (see [Offline cache](#offline-cache))
* Draft preview: inside the [`rppay_admin`](https://github.com/ronipaschoal/rppay_admin) simulator the app shows the unpublished version of the menus (see [Draft preview](#draft-preview-admin-simulator))
* Dev build only: a DEV/PROD/DRAFT corner ribbon to load the menus and drawer items from the dev API, production (published) or the production draft (see [Items source ribbon](#items-source-ribbon-dev-build))
* Portrait only on Android and iOS (see [Platform settings](#platform-settings))
* Android `prod` and `dev` flavors that can be installed side by side (see [Android flavors](#android-flavors)), with a launcher icon that reproduces the splash logo
* In-app account deletion ("Excluir conta" in the drawer, confirmed with the password), required by Google Play (see [Authentication](#authentication))
* Demo notice ("App de demonstração — nenhum dinheiro real é movimentado") on login/registration, the home, deposit, Pix and receipts; the Pix is always called "Pix (simulado)" and is not integrated with the real Pix
* Privacy policy and account deletion pages on the site ([`privacy.html`](https://rppay.ronipaschoal.com.br/privacy.html), [`delete-account.html`](https://rppay.ronipaschoal.com.br/delete-account.html)), linked from the login/registration screens and the drawer
* Google Play release: signed AAB from `android/key.properties` or the CI secrets, plus the store listing drafts in `docs/play-store/` (see [Google Play release](#google-play-release))

New features and improvements will be added as the study evolves.

## 🔗 Related projects

RP Pay is split into three repositories:

| Project | What it does | Relation to this app |
| ------- | ------------ | -------------------- |
| [`rppay`](https://github.com/ronipaschoal/rppay) | This app (the fictional bank) | – |
| [`rppay_api`](https://github.com/ronipaschoal/rppay_api) | PHP + MySQL API | The app reads `GET /menus` and `GET /drawer-items` on startup and signs users in with `/auth/*` |
| [`rppay_admin`](https://github.com/ronipaschoal/rppay_admin) | Flutter web panel | Edits the menus and items the app reads; shows the deployed app in a simulator |

```text
rppay (app) ──GET /menus, /drawer-items──▶ rppay_api ◀──/admin/... (token)── rppay_admin (panel)
     ▲                                                                              │
     └────────────────────────────── simulator iframe ──────────────────────────────┘
```

| | Production (`main`) | Development (`dev`) |
| --- | --- | --- |
| App | [`https://rppay.ronipaschoal.com.br`](https://rppay.ronipaschoal.com.br) | [`https://dev.rppay.ronipaschoal.com.br`](https://dev.rppay.ronipaschoal.com.br) |
| Admin panel | [`https://admin.rppay.ronipaschoal.com.br`](https://admin.rppay.ronipaschoal.com.br) | [`https://dev.admin.rppay.ronipaschoal.com.br`](https://dev.admin.rppay.ronipaschoal.com.br) |
| API | [`https://api.rppay.ronipaschoal.com.br`](https://api.rppay.ronipaschoal.com.br) | [`https://dev.api.rppay.ronipaschoal.com.br`](https://dev.api.rppay.ronipaschoal.com.br) |

Each environment has its own API and database, so menus, drawer items and app accounts are separate between production and development (see [CI/CD](#-cicd)).

## 🖼️ Screenshots

### Home

![Home](docs/images/home.png)

### Pix

![Pix](docs/images/pix.png)

### Drawer

![Drawer](docs/images/drawer.png)

## 🏗️ Architecture

The project uses **MVVM (Model-View-ViewModel)** as its architectural reference, aiming to keep responsibilities well defined between presentation, state, and application rules. Each feature is additionally organized in `presentation/`, `domain/`, and `data/` layers (see [Project structure](#-project-structure)).

Some **SOLID** principles are also applied, mainly with the goal of keeping the code organized, decoupled, and easier to evolve.

### SOLID principles

How each principle is applied in the project's MVVM (Feature-First) + Cubit architecture:

* **S — Single Responsibility**: each layer has a single responsibility (`presentation/views/` only builds UI, `presentation/cubits/` only manages state, `domain/` only defines entities and contracts, `data/repositories/` only accesses data, `data/models/` only structures data).
* **O — Open/Closed**: states (`AccountState`, `PixState`, etc.) are closed for contract changes but open for extension via subclasses. New features can be added without modifying the existing ones (e.g. `account/` or `pix/`) — the exception is the app's composition point: to make a new page or icon available to the API, register it in `navigation_registry.dart` and `core/constants/app_icons.dart` (see [Registering a new page or icon](#registering-a-new-page-or-icon)).
* **L — Liskov Substitution**: any repository implementation (e.g. `AccountRepositoryImpl` or the `FakeAccountRepository` of the tests) can substitute the abstraction without breaking the corresponding `Cubit`.
* **I — Interface Segregation**: repositories are segregated per feature (`AccountRepository` for balance, statement, deposit and Pix, `PixRepository.getPixActions()` for the Pix area actions), avoiding a monolithic repository with methods a feature doesn't use.
* **D — Dependency Inversion**: Cubits depend on the repository's abstraction (`domain/repositories/`, injected via constructor), never on the concrete implementation (`data/repositories/`), which makes it easier to swap the data source and write tests with mocks.

### State management

State management is handled using:

* **BLoC**
* **Cubit**

This choice separates state and events from the presentation layer, keeping widgets more focused on building the interface.

## 📂 Project structure

The project uses a **Feature-First** organization, separating the app's functionality into independent modules. Inside each feature, code is split into three layers: `presentation/`, `domain/`, and `data/`.

```text
lib/
├── app/                                       # 🧩 Application root
│   └── app.dart                               # App widget (MaterialApp, theme, initial page)
│
├── core/                                      # 🌐 Global, shared layer
│   ├── constants/
│   │   ├── app_colors.dart                    # Centralized color palette
│   │   ├── app_icons.dart                     # Icons the API can reference by name
│   │   ├── legal_links.dart                   # Privacy policy / account deletion pages, contact e-mail
│   │   └── web_view_constants.dart            # Hosts the webviews may open
│   │
│   ├── environment/
│   │   └── build_environment.dart             # Dev build detection (flavor / API_BASE_URL)
│   │
│   ├── network/
│   │   └── api_client.dart                    # rppay_api client (GET/POST, extra headers, API_BASE_URL)
│   │
│   ├── preview/
│   │   └── preview_mode.dart                  # ?preview=<token> of the admin simulator (draft menus)
│   │
│   ├── storage/
│   │   ├── local_cache.dart                   # Last API responses, to open offline
│   │   └── secure_storage.dart                # Secure storage (session token)
│   │
│   ├── theme/
│   │   └── app_theme.dart                     # ThemeData configuration (Material 3)
│   │
│   ├── utils/
│   │   ├── money.dart                         # Cents ↔ "R$ 1.234,56", currency mask, amount limits
│   │   ├── date_format.dart                   # "27/12/2026 às 14:05", "Hoje, 14:05"
│   │   ├── external_link.dart                 # Opens a link in the browser (message if it can't)
│   │   └── idempotency_key.dart               # UUID v4 for the Idempotency-Key header
│   │
│   └── widgets/
│       ├── amount_field.dart                  # Amount input with the currency mask
│       ├── custom_button.dart                 # Reusable button with loading state
│       ├── demo_notice.dart                   # "App de demonstração..." / "Pix (simulado)" notice
│       └── device_frame.dart                  # Phone frame on wide screens
│
├── features/                                  # 📦 Modules organized by feature
│   │
│   ├── splash/                                # 🚀 Splash Screen
│   │   └── presentation/
│   │       ├── cubits/
│   │       │   ├── splash_cubit.dart          # Startup flow management
│   │       │   └── splash_state.dart          # Splash states
│   │       │
│   │       └── views/
│   │           └── splash_view.dart           # SplashPage + Splash interface
│   │
│   ├── auth/                                  # 🔐 Login, registration and session
│   │   ├── presentation/
│   │   │   ├── cubits/
│   │   │   │   ├── auth_cubit.dart            # App-wide session (startup check, logout, account deleted)
│   │   │   │   ├── delete_account_cubit.dart  # Account deletion with the password
│   │   │   │   ├── login_cubit.dart           # Login form submission
│   │   │   │   └── register_cubit.dart        # Registration form submission + field errors
│   │   │   │
│   │   │   └── views/
│   │   │       ├── auth_gate.dart             # Login or main navigation, by session
│   │   │       ├── delete_account_view.dart   # DeleteAccountPage ("Excluir conta", from the drawer)
│   │   │       ├── login_view.dart            # LoginPage
│   │   │       ├── register_view.dart         # RegisterPage
│   │   │       └── widgets/auth_layout.dart   # Branded layout, password field, validators
│   │   ├── domain/
│   │   │   ├── entities/                      # AuthUserEntity, AuthSessionEntity, AuthFailure
│   │   │   └── repositories/
│   │   │       └── auth_repository.dart
│   │   └── data/
│   │       ├── datasources/
│   │       │   ├── auth_remote_data_source.dart # /auth/register, /login, /me, /logout, DELETE /me
│   │       │   └── auth_local_data_source.dart  # Session (token, expiresAt, user) on the device
│   │       ├── models/                        # AuthUserModel, AuthSessionModel (fromJson/toJson)
│   │       └── repositories/
│   │           └── auth_repository_impl.dart
│   │
│   ├── navigation/                            # 🧭 Main navigation
│   │   ├── presentation/
│   │   │   ├── cubits/
│   │   │   │   ├── navigation_cubit.dart      # Menu loading + active tab management
│   │   │   │   └── navigation_state.dart      # Navigation states
│   │   │   │
│   │   │   └── views/
│   │   │       ├── main_navigation_view.dart  # Main navigation (built from the menus)
│   │   │       └── navigation_registry.dart   # Native pages/icons the API can reference
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   │   └── navigation_menu_entity.dart
│   │   │   └── repositories/
│   │   │       └── navigation_repository.dart
│   │   └── data/
│   │       ├── models/
│   │       │   └── navigation_menu_model.dart # fromJson/toJson (invalid menus are ignored)
│   │       └── repositories/
│   │           └── navigation_repository_impl.dart # GET /menus from rppay_api
│   │
│   ├── drawer/                                # ☰ Side menu (Drawer)
│   │   ├── presentation/
│   │   │   ├── cubits/
│   │   │   │   ├── drawer_cubit.dart          # Drawer items loading
│   │   │   │   └── drawer_state.dart          # Drawer states
│   │   │   │
│   │   │   └── views/
│   │   │       ├── app_drawer.dart            # Side menu (user header, API items, fixed privacy/delete items)
│   │   │       └── widgets/
│   │   │           └── logout_dialog.dart     # "Sair da conta?" confirmation
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   │   └── drawer_item_entity.dart
│   │   │   └── repositories/
│   │   │       └── drawer_repository.dart
│   │   └── data/
│   │       ├── models/
│   │       │   └── drawer_item_model.dart     # fromJson (invalid items are ignored)
│   │       └── repositories/
│   │           └── drawer_repository_impl.dart # GET /drawer-items from rppay_api
│   │
│   ├── items_source/                          # 🎗️ Dev build only: DEV/PROD/DRAFT ribbon
│   │   ├── presentation/
│   │   │   ├── cubits/
│   │   │   │   ├── items_source_cubit.dart    # Chosen source + production admin session
│   │   │   │   ├── items_source_state.dart
│   │   │   │   ├── admin_login_cubit.dart     # Production admin login form
│   │   │   │   └── admin_login_state.dart
│   │   │   └── views/
│   │   │       ├── items_source_ribbon.dart   # Corner ribbon (opens the sheet)
│   │   │       ├── items_source_listener.dart # Reloads menus/drawer on change
│   │   │       └── widgets/
│   │   │           ├── items_source_sheet.dart # Dev / Produção (publicado) / (rascunho)
│   │   │           └── admin_login_form.dart  # Production admin username + password
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   │   ├── items_source.dart          # dev | prod | draft
│   │   │   │   └── items_source_failures.dart
│   │   │   └── repositories/
│   │   │       └── items_source_repository.dart
│   │   └── data/
│   │       └── repositories/
│   │           ├── items_source_repository_impl.dart # Source pref + admin/preview tokens
│   │           ├── items_source_resolver.dart # Runs a read against the chosen source
│   │           ├── items_source_navigation_repository.dart # Menus from the chosen source
│   │           └── items_source_drawer_repository.dart     # Drawer items from it
│   │
│   ├── user/                                  # 👤 Logged-in user (no screen of its own)
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   │   └── user_entity.dart           # User + {user.*} url placeholders
│   │   │   └── repositories/
│   │   │       └── user_repository.dart
│   │   └── data/
│   │       ├── models/
│   │       │   └── user_model.dart
│   │       └── repositories/
│   │           └── user_repository_impl.dart  # Logged-in account's name + simulated agency/account
│   │
│   ├── account/                               # 💰 Balance, statement, deposit and receipt
│   │   ├── domain/
│   │   │   ├── entities/                      # AccountTransactionEntity, TransactionPageEntity, PixKeyType, AccountFailure
│   │   │   └── repositories/
│   │   │       └── account_repository.dart    # Balance, statement, deposit and Pix (in cents)
│   │   ├── data/
│   │   │   ├── models/                        # AccountTransactionModel, TransactionPageModel (fromJson)
│   │   │   └── repositories/
│   │   │       └── account_repository_impl.dart # /account and /pix/payments with the session token
│   │   └── presentation/
│   │       ├── cubits/
│   │       │   ├── account_cubit.dart         # Balance + statement (load, silent refresh, "Ver mais")
│   │       │   └── deposit_cubit.dart         # Deposit submission (Idempotency-Key)
│   │       └── views/
│   │           ├── deposit_view.dart          # DepositPage ("Depositar")
│   │           └── receipt_view.dart          # ReceiptPage (comprovante)
│   │
│   ├── home/                                  # 🏠 Dashboard / Home (presentation only)
│   │   └── presentation/
│   │       └── views/
│   │           ├── home_view.dart             # Home interface (reads the AccountCubit)
│   │           └── widgets/                   # Home-specific widgets
│   │               ├── balance_card.dart      # Real balance, hidden by the eye toggle
│   │               ├── quick_actions.dart     # Pix and Depositar open the real flows
│   │               ├── credit_card_banner.dart
│   │               ├── investment_banner.dart
│   │               └── transaction_tile.dart  # Statement item (opens the receipt)
│   │
│   └── pix/                                   # ⚡ Pix area
│       ├── domain/
│       │   ├── entities/
│       │   │   ├── pix_action_entity.dart     # Pix action entity
│       │   │   └── pix_payment_draft_entity.dart # Pix filled in, waiting for the password
│       │   │
│       │   ├── validators/
│       │   │   └── pix_key_validator.dart     # CPF/CNPJ check digits, e-mail, +55 phone, UUID (same rules as the API)
│       │   │
│       │   └── repositories/
│       │       └── pix_repository.dart        # Repository contract (abstraction)
│       │
│       ├── data/
│       │   ├── models/
│       │   │   └── pix_action_model.dart      # Pix actions model (extends the entity)
│       │   │
│       │   └── repositories/
│       │       └── pix_repository_impl.dart   # Repository implementation
│       │
│       └── presentation/
│           ├── cubits/
│           │   ├── pix_cubit.dart             # Pix area state and rules
│           │   ├── pix_state.dart             # Pix states
│           │   └── pix_payment_cubit.dart     # Pix submission with the password (Idempotency-Key)
│           │
│           └── views/
│               ├── pix_view.dart              # Pix actions interface ("Transferir" opens the Pix)
│               ├── pix_transfer_view.dart     # Key type, key, amount and description
│               └── pix_confirm_view.dart      # Summary + account password
│
└── main.dart                                  # 🎬 Application entry point (runs App)

assets/
└── icon/                                      # 🎨 Launcher icon sources (see App icon)
```

### Layer organization

The structure follows a **Feature-First** approach, where each feature has its own components and rules, split into three layers:

| Folder          | Responsibility                                                  | Depends on |
| --------------- | --------------------------------------------------------------- | ---------- |
| `presentation/` | Show data and react to user interactions (`cubits/`, `views/`)  | `domain/`  |
| `domain/`       | Business rules and contracts (`entities/`, `repositories/` interfaces) | nothing (pure Dart) |
| `data/`         | How the data is obtained (`models/`, `repositories/` implementations) | `domain/`  |

* **`app/`** — holds the application root (`App`), which configures `MaterialApp`, the theme, and the initial page.
* **`core/`** — holds resources shared across different features, such as theme, constants, and reusable widgets.
* **`features/`** — groups the app's features, keeping each domain isolated and easier to evolve.
* **`presentation/cubits/`** — holds state management and presentation-related logic.
* **`presentation/views/`** — contains the interfaces responsible for presenting data and handling user interaction; `views/widgets/` holds widgets used only by that feature's view.
* **`domain/entities/`** — the business entities, free of Flutter or data-source details.
* **`domain/repositories/`** — the repository abstractions (contracts) that Cubits depend on.
* **`data/models/`** — the data models, which extend the domain entities and are where serialization (JSON, Firebase, etc.) will live.
* **`data/repositories/`** — the concrete repository implementations, allowing the data source to be swapped later without directly impacting the presentation layer.

Features without business rules or data access (`splash`, and `home`, which shows the `account` data) only have `presentation/`; features without a screen of their own (`user`) only have `domain/` and `data/`.

This organization aims to favor **separation of concerns, low coupling, and ease of maintenance**, applying **SOLID** principles whenever it makes sense for the application's context.

## 🛠️ Technologies

| Technology       | Usage                       |
| ---------------- | ---------------------------- |
| Flutter          | Main framework               |
| Dart             | Language                     |
| BLoC / Cubit     | State management             |
| [rppay_api](https://github.com/ronipaschoal/rppay_api) (PHP + MySQL) | Backend that serves the menus and drawer items |
| MVVM             | Architecture                 |
| SOLID            | Design principles            |
| Gemini 3.6 Flash | Development support with AI  |
| Claude Code      | Development support with AI  |
| Dart/Flutter MCP | Claude Code plugin (`dart-flutter`) providing analysis, hot reload/restart, LSP, and runtime error inspection tools |

**Flutter:** `3.44` · **Dart SDK:** `^3.12.0`

Dependencies (`pubspec.yaml`):

| Package | Usage |
| ------- | ----- |
| `flutter_bloc` | Cubits and `BlocProvider`/`BlocBuilder` |
| `equatable` | State and entity comparison |
| `http` | Calls to `rppay_api` |
| [`webview_page`](https://github.com/ronipaschoal/webview_page) (git, `v0.4.0`) | Webview tabs and pages |
| `pointer_interceptor` | Keeps the drawer clickable over webview iframes on web |
| `url_launcher` | Opens external links |
| `shared_preferences` | Offline cache of the menus (and the session on web) |
| `flutter_secure_storage` | Session token on Android/iOS (Keystore/Keychain) |
| `cupertino_icons` | iOS-style icons |
| `bloc_test` (dev) | Cubit tests |
| `flutter_lints` (dev) | Lint rules |

## 🤖 Artificial Intelligence

**Artificial Intelligence is part of this project's development process.**

**Gemini 3.6 Flash** and **Claude Code** were used as support tools during development, mainly as a study resource, for exploring alternatives, and assisting with implementation.

The goal is not just to use AI to generate code, but to explore how AI tools can be part of the software development process while maintaining technical ownership of the decisions and code produced.

> TODO: document examples of AI usage and decisions made during development.

## 🚀 Getting started

### Prerequisites

* Flutter installed
* Dart SDK compatible with the Flutter version used
* Android Studio or Xcode, if you want to run on mobile devices

### Running the project

Clone the repository:

```bash
git clone https://github.com/ronipaschoal/rppay.git
```

Go to the directory:

```bash
cd rppay
```

Install dependencies:

```bash
flutter pub get
```

Run the app (on Android, choose a flavor — see [Android flavors](#android-flavors)):

```bash
flutter run -d chrome           # web
flutter run --flavor prod       # Android
```

By default the app reads the deployed API (`https://api.rppay.ronipaschoal.com.br`). To point it at another one, for example a local [`rppay_api`](https://github.com/ronipaschoal/rppay_api), use `--dart-define=API_BASE_URL=...`:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

> ⚠️ `http://127.0.0.1:8000` works on web and desktop. On the Android emulator the host machine is `10.0.2.2`, not `127.0.0.1`. Android and iOS also block cleartext HTTP by default, so to use a local API run on web/desktop or serve it over https.

### Android flavors

Android has two product flavors (dimension `env`), so production and development can be installed side by side on the same phone:

| Flavor | Application id | Launcher name | Icon |
| ------ | -------------- | ------------- | ---- |
| `prod` | `br.com.ronipaschoal.rppay` | RP Pay | Regular icon |
| `dev` | `br.com.ronipaschoal.rppay.dev` | RP Pay Dev | Icon with an orange **DEV** badge |

On Android `--flavor` is **required** (without it the Gradle build produces one APK per flavor and `flutter` can't pick one). The flavor doesn't change the API: the dev build must also get the dev API through `--dart-define`:

```bash
# Production
flutter run --flavor prod
flutter build apk --release --flavor prod

# Development (dev API)
flutter run --flavor dev --dart-define=API_BASE_URL=https://dev.api.rppay.ronipaschoal.com.br
flutter build apk --release --flavor dev --dart-define=API_BASE_URL=https://dev.api.rppay.ronipaschoal.com.br
```

The APKs land in `build/app/outputs/flutter-apk/app-prod-release.apk` and `app-dev-release.apk`. The dev build shows the DEV/PROD/DRAFT ribbon (see [Items source ribbon](#items-source-ribbon-dev-build)). Each flavor is a separate app, so the login (`flutter_secure_storage`) and the cache are separate too.

> ℹ️ Flavors are **Android only**. iOS, macOS, web, Windows and Linux have no flavors and are built without `--flavor` (the web CI build is unchanged). `default-flavor: prod` in `pubspec.yaml` is deliberately not used: Flutter applies it to iOS/macOS too, which then look for a `prod` Xcode scheme and fail.

### Google Play release

The Play Store build is the `prod` flavor as an Android App Bundle: application id `br.com.ronipaschoal.rppay`, label "RP Pay", `versionName`/`versionCode` from `version:` in `pubspec.yaml` (`1.0.0+1` → `1.0.0` / `1`; **every upload needs a bigger build number**, e.g. `1.0.1+2`), `minSdk` 24 and `targetSdk` 36 (Flutter 3.44's defaults; Google Play requires API 36 for new apps and updates since 31 August 2026). The only permission is `INTERNET`.

`android/app/build.gradle.kts` signs release builds with the upload key from `android/key.properties` when the file exists, and falls back to the debug key otherwise (so local release builds and CI tests keep working, but **that AAB is rejected by the Play Store**). `key.properties`, `*.jks` and `*.keystore` are git-ignored: never commit them, and keep a backup of the keystore and passwords (losing the upload key requires a key reset in the Play Console).

1. Generate the upload keystore once (outside the repository or in `android/`, which ignores it):

   ```bash
   keytool -genkeypair -v -keystore ~/rppay-upload-keystore.jks \
     -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

2. Create `android/key.properties` (`storeFile` is relative to `android/app`, or absolute):

   ```properties
   storeFile=/Users/<you>/rppay-upload-keystore.jks
   storePassword=<keystore password>
   keyAlias=upload
   keyPassword=<key password>
   ```

3. Build locally: `flutter build appbundle --release --flavor prod` → `build/app/outputs/bundle/prodRelease/app-prod-release.aab` (check the signer with `keytool -printcert -jarfile <aab>`; it must not be `CN=Android Debug`).
4. Or let CI build it: create the repository secrets `ANDROID_KEYSTORE_BASE64` (`base64 -i ~/rppay-upload-keystore.jks | pbcopy`), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD`; the **Android AAB (prod)** job runs on every push to `main` (or manually) and attaches the AAB to the run.

Enroll in **Play App Signing** when creating the app: Google keeps the app signing key and this keystore is only the upload key. The store listing drafts (short/full description, Data safety answers, the manual Play Console checklist and screenshots) are in [`docs/play-store/`](docs/play-store/).

### Platform settings

* **Portrait only**: `main.dart` calls `lockPortrait()` (`lib/app/orientation.dart`, `SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp])`), and the native configuration declares portrait too: `android:screenOrientation="portrait"` in `android/app/src/main/AndroidManifest.xml`, and only `UIInterfaceOrientationPortrait` in `ios/Runner/Info.plist` (iPhone and iPad, with `UIRequiresFullScreen`). It has no effect on web.
* **iOS**: minimum deployment target **15.0** (`IPHONEOS_DEPLOYMENT_TARGET` in `ios/Runner.xcodeproj/project.pbxproj`).
* **Android webview text zoom**: webviews (bottom bar tabs and drawer pages) are opened with `androidTextZoom: WebViewConstants.androidTextZoom`, fixed at `100` (%). Without it, the Android WebView applied the system font size (e.g. 85%) to the page, and Flutter web pages inside it stopped drawing texts and icons (only the shapes appeared). The user's font size still applies to the native app.

### App icon

The launcher icon reproduces the splash logo (`lib/features/splash/presentation/views/splash_view.dart`): the blue `Icons.account_balance_wallet_rounded` glyph on a white rounded square over the `AppColors.primary` → `AppColors.primaryDark` gradient. The 1024×1024 source images live in `assets/icon/`:

| File | Usage |
| ---- | ----- |
| `icon.png` | Full icon (opaque): iOS, web, macOS, Windows and legacy Android |
| `icon_foreground.png` | Android adaptive icon foreground (transparent, inside the safe zone) |
| `icon_background.png` | Android adaptive icon background (the gradient) |
| `icon_monochrome.png` | Android 13+ themed icon (white glyph on transparent) |

The [`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons) configuration is in `pubspec.yaml`. After changing those images, regenerate the platform icons with:

```bash
dart run flutter_launcher_icons
```

The `dev` flavor icon (same art with an orange **DEV** badge) has its 1024×1024 sources in `assets/icon/dev/` (`icon.png`, `icon_foreground.png`, `icon_monochrome.png`; the badge sits inside the adaptive icon safe zone). They are not handled by `flutter_launcher_icons`: the Android PNGs in `android/app/src/dev/res/` (`mipmap-*/ic_launcher.png` 48–192 px, `drawable-*/ic_launcher_foreground.png` and `ic_launcher_monochrome.png` 108–432 px) are resized from them and override the `main` ones only in the `dev` flavor (the background and `mipmap-anydpi-v26/ic_launcher.xml` come from `main`). If the main icon changes, redo the dev sources and resize them again, e.g. `sips -z 192 192 assets/icon/dev/icon.png --out android/app/src/dev/res/mipmap-xxxhdpi/ic_launcher.png`.

> ⚠️ The generator rewrites `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS` in `ios/Runner.xcodeproj/project.pbxproj` to `AppIcon`; discard that change (`git checkout ios/Runner.xcodeproj/project.pbxproj`).

### Dart/Flutter MCP (optional, for Claude Code)

This project can be assisted by the Dart/Flutter MCP server via the `dart-flutter` Claude Code plugin, which provides tools for analysis, hot reload/restart, LSP, pub, and runtime error inspection. It is installed at the user scope (not committed to this repo). To install it:

```bash
claude plugin install dart-flutter@dart-flutter
```

Check it's connected with:

```bash
claude mcp list
```

## 🧪 Tests

```bash
flutter analyze
flutter test
```

There are 354 tests, in `test/`, mirroring the structure of `lib/` (e.g. `lib/features/account/presentation/cubits/account_cubit.dart` → `test/features/account/presentation/cubits/account_cubit_test.dart`):

* **Cubits** are tested with `bloc_test` against hand-written fake repositories that implement the feature's abstract repository.
* **API repositories** (`navigation`, `drawer`, `auth`, `account`) and `ApiClient` are tested with `MockClient` (including the draft preview: `?preview=` query, no cache, `401` → expired preview) from `package:http/testing.dart`, passed through `ApiClient(client: ...)`.
* **Models and entities** are tested directly (JSON parsing, `{user.*}` placeholders).
* **Account and Pix**: `AccountCubit`, `DepositCubit` and `PixPaymentCubit` use `FakeAccountRepository` from `test/helpers/fake_account.dart` (including the reuse of the `Idempotency-Key` after a network failure); the deposit, Pix form, password confirmation, receipt and home screens are widget tests, and `home_view_test.dart` runs the full flows (deposit, Pix with a wrong and then the right password, receipt, refreshed balance and statement, `401` → login) against `FakeAccountApi`, an in-memory API behind a `MockClient`. `PixKeyValidator` and `Money` are tested with the same cases as the API.
* **Auth**: cubits and the login/register/delete account screens use `FakeAuthRepository` (`deleteError`, `deleteCalls`) from `test/helpers/fake_auth.dart`; `withAuth(...)` wraps a page with the `AuthRepository` and a logged-in `AuthCubit`, as `App` provides them.
* **Widget tests** (`widget_test.dart`, `core/widgets/device_frame_test.dart`, `features/drawer/presentation/views/app_drawer_test.dart`, `features/navigation/presentation/views/`): `widget_test.dart` pumps `App(authRepository: FakeAuthRepository(...))` and checks the gate after `SplashPage` (stored session → `MainNavigationPage`; none, expired or rejected by `/auth/me` → `LoginPage`), login, registration, logout and account deletion from the drawer; the others cover the drawer rendering, every drawer action, the offline cache and the refresh on resume. Tests that build `MainNavigationPage` call `FakeWebViewPlatform.install()` (from `package:webview_page/testing.dart`), run inside `http.runWithClient(..., () => mockClient)` so the API calls hit a `MockClient`, and call `SharedPreferences.setMockInitialValues(...)` for the cache. External links use `FakeUrlLauncher` (`test/helpers/fake_url_launcher.dart`), a fake `UrlLauncherPlatform`.
* **Items source ribbon (dev build)**: `test/helpers/fake_items_source.dart` has `FakeItemsSourceRepository`; `features/items_source/` tests the repository against a `MockClient` (source persistence, admin login errors, preview token reuse/renewal, rejected admin), the DEV/PROD/DRAFT repositories (production API, separate cache, renewal on `401`), both cubits, and the ribbon in `App(devTools: true, ...)` (hidden with `devTools: false`, label per source, switching reloads menus and drawer, login form errors, login asked again when the admin token is rejected). `core/environment/build_environment_test.dart` covers the dev build rule.
* **Platform settings**: `app/orientation_test.dart` checks `lockPortrait()` and that the Android manifest and the iOS `Info.plist` only declare portrait; `core/constants/web_view_constants_test.dart` and `main_navigation_view_test.dart` check the fixed Android text zoom in the bottom bar and drawer webviews.

## 🔄 CI/CD

Branch flow: **feature → `dev` → `main`**. Feature branches open pull requests to `dev`; a release is a pull request from `dev` to `main`.

| Branch | GitHub environment | App | Admin | API |
| --- | --- | --- | --- | --- |
| `main` | `production` | https://rppay.ronipaschoal.com.br | https://admin.rppay.ronipaschoal.com.br | https://api.rppay.ronipaschoal.com.br |
| `dev` | `development` | https://dev.rppay.ronipaschoal.com.br | https://dev.admin.rppay.ronipaschoal.com.br | https://dev.api.rppay.ronipaschoal.com.br |

The `.github/workflows/main.yaml` workflow runs on push and pull request to `main` and `dev`, and can also be run manually:

1. **Test and Build** (every run): with Flutter 3.44.0, runs `flutter pub get`, `flutter test` and `flutter build web --release`.
2. **Deploy** (only on push or manual run on `main` or `dev`): uses the branch's GitHub environment (`main` → `production`, `dev` → `development`), builds again with `--dart-define=API_BASE_URL` from the environment, adjusts `build/web/.htaccess` for the environment (see below) and uploads `build/web` via FTP. Two deploys to the same environment never run at the same time. The static `privacy.html` and `delete-account.html` pages in `web/` go along with it.
3. **Android AAB (prod)** (push on `main` and manual runs, after the tests): writes `android/upload-keystore.jks` and `android/key.properties` from the `ANDROID_*` secrets, runs `flutter build appbundle --release --flavor prod`, fails if the AAB came out debug-signed, and uploads `app-prod-release.aab` as the `rppay-prod-release-aab` workflow artifact (30 days). Without the four secrets the job only logs a warning and skips the build (it doesn't fail). See [Google Play release](#google-play-release).

### `web/.htaccess`

`flutter build web` copies `web/.htaccess` into `build/web/`, so it is deployed with the app (Apache). It:

* redirects HTTP to HTTPS (except `/.well-known/`, used by the certificate validation);
* sends HSTS (`Strict-Transport-Security`, only on HTTPS responses) and the `X-Content-Type-Options` / `Referrer-Policy` security headers;
* sets `Content-Security-Policy: frame-ancestors 'self' https://admin.rppay.ronipaschoal.com.br https://dev.admin.rppay.ronipaschoal.com.br`, so only the app itself and the [`rppay_admin`](https://github.com/ronipaschoal/rppay_admin) panels, whose simulator embeds the app in an iframe, can frame it. Both panels are allowed in both environments, since each simulator switches between the production and the dev app. The two apps have separate accounts and sessions (separate APIs, and the browser keeps each origin's storage apart), so inside the simulator you log in separately in each one;
* sends `Cache-Control: no-cache` for the HTML (`/` and `index.html`, and any other `text/html` response) and for `flutter_bootstrap.js`, `flutter_service_worker.js`, `version.json` and `manifest.json`, so the browser always revalidates them (a 304 when unchanged) and never reuses a stale `index.html` with old headers (such as an old `frame-ancestors`); the other assets keep the default caching;
* disables directory listing and blocks downloading the FTP deploy state file.

There is no rewrite to `index.html` (the app has no URL routes), so `/privacy.html` and `/delete-account.html` are served as the static files they are, with the same headers (they are `text/html`, so they also get `no-cache`).

The file in the repository is the **production** version. Before the upload, the deploy job sets `frame-ancestors` to `'self'`, the production and dev admin origins and the origin of the environment's `ADMIN_URL` (without duplicates; with the expected values, the same line in both environments), and fails if the production text is not found (so a change to the file without updating the workflow is caught). On `development` it also adds `X-Robots-Tag: noindex, nofollow`.

### GitHub Actions secrets and variables

| Name | Kind | Where | Value |
| --- | --- | --- | --- |
| `FTP_SERVER` | secret | repository (shared) | FTP host |
| `FTP_USERNAME`, `FTP_PASSWORD` | secret | repository (production) and `development` environment | FTP account of each site's folder |
| `API_BASE_URL` | variable | `development` environment (optional in `production`) | API address |
| `ADMIN_URL` | variable | `development` environment (optional in `production`) | Admin address, allowed in `frame-ancestors` (besides the production and dev admins, always allowed) |
| `ANDROID_KEYSTORE_BASE64` | secret | repository | Upload keystore (`.jks`) in base64, for the signed AAB |
| `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | secret | repository | Keystore password, key alias and key password |

Secrets and variables set in the environment override the repository ones. Without the variables, the production addresses are used; a `development` deploy without them fails, so it never points at the production API.

## 🌐 API and data

The bottom navigation menus and the drawer items come from [`rppay_api`](https://github.com/ronipaschoal/rppay_api) (PHP + MySQL, at `https://api.rppay.ronipaschoal.com.br`) and are edited in the [`rppay_admin`](https://github.com/ronipaschoal/rppay_admin) web panel. To point the app at another API (e.g. a local one), run it with `--dart-define=API_BASE_URL=http://127.0.0.1:8000`. The user's name comes from the logged-in account (see [Authentication](#authentication)), and the balance, statement, deposit and Pix are real (see [Account, deposit and Pix](#account-deposit-and-pix)); agency/account, the card, the investments and the Pix area actions other than "Transferir" are still simulated locally.

`GET /menus`: each menu is a native page (`"type": "page"`, referenced by `route`), a webview (`"type": "webview"`, opened by [`webview_page`](https://github.com/ronipaschoal/webview_page) and restricted to `WebViewConstants.allowedHosts`) or the drawer (`"type": "drawer"`):

```json
[
  {"type": "page", "label": "Home", "icon": "home", "route": "home"},
  {"type": "webview", "label": "Card", "icon": "credit_card", "url": "https://webview.ronipaschoal.com.br/rppay/card?name={user.firstName}"},
  {"type": "drawer", "label": "Menu", "icon": "menu"}
]
```

`GET /drawer-items`: each item is a clickable `item` (with an optional `#RRGGBB` color and an action: `tab`, `webview`, `external_link`, `snackbar` or `logout`), a `section` title or a `divider`:

```json
[
  {"kind": "item", "label": "Área Pix", "icon": "pix", "action": "tab", "actionValue": "pix"},
  {"kind": "section", "label": "Conta"},
  {"kind": "divider"},
  {"kind": "item", "label": "Sair da conta", "icon": "logout", "color": "#D32F2F", "action": "logout"}
]
```

What each drawer action does:

* `tab`: if the page (`actionValue` is its route) is in the bottom bar, switches to that tab; if it is a registered native page that is not in the bar, opens it full screen on top of the navigation, with a back button.
* `webview`: opens the url full screen in an in-app webview.
* `external_link`: opens the url outside the app (browser), or shows a message if it can't.
* `snackbar`: shows `actionValue` as a message.
* `logout`: asks "Sair da conta?" (Cancelar / Sair); confirming ends the session (see [Authentication](#authentication)), goes back to the login screen and shows "Você saiu da conta".

Webview and external link urls may contain `{user.name}`, `{user.firstName}`, `{user.agency}` and `{user.account}` placeholders, which the app fills (url-encoded) with the logged-in user. A menu with an unknown placeholder is dropped. Items with an unknown `type`, `kind` or `action` are ignored, so the API can add new ones without breaking older app versions.

Current behavior for data the app doesn't know:

* A `page` menu whose `route` isn't registered in `navigationPages` is dropped.
* An unknown icon name falls back to a generic icon (`AppIcons.fallback`, `Icons.apps`).
* A drawer `tab` action whose route isn't registered in `navigationPages` is ignored (the drawer just closes).
* A drawer `webview` or `external_link` url with an unknown placeholder shows a message instead of opening.
* If fewer than 2 menus are left, or none of them is a page or webview, the app shows an error with a retry button.

### Authentication

Login is required to use the app. Accounts belong to `rppay_api` (separate from the admin panel users); the menus and drawer items stay public.

| Endpoint | Body | Success | Errors (`{"error": "...", "fields"?: {...}}`) |
| --- | --- | --- | --- |
| `POST /auth/register` | `name`, `email`, `password` | `201` session | `422` per-field errors, `409` e-mail taken, `429` |
| `POST /auth/login` | `email`, `password` | `200` session | `401` wrong credentials, `422`, `429` |
| `GET /auth/me` | – (`Authorization: Bearer <token>`) | `200 {"user": {...}}` | `401` invalid/expired token |
| `POST /auth/logout` | – (`Authorization: Bearer <token>`) | `204` | – |
| `DELETE /auth/me` | `password` (`Authorization: Bearer <token>`) | `204` | `403` wrong password, `422`, `429` too many wrong passwords (shared with the Pix), `401` |

A session is `{"token": "<64 hex>", "expiresAt": "...", "user": {"id", "name", "email"}}`; the token lasts 30 days and is not refreshed.

* **Screens**: `LoginPage` (e-mail, password with show/hide, link to registration) and `RegisterPage` (name, e-mail, password and confirmation). Both validate on the device with the API rules (valid e-mail, name of 2–100 characters, password of 10–72 characters) and show the API's field errors (`422`/`409`) under the right field; other errors (wrong credentials, too many attempts, no connection) appear above the form. Fields use `AutofillGroup` and autofill hints, so password managers work on web and mobile. Registering logs in directly.
* **Session storage**: token, expiry and user are kept by `SecureStorage` (`lib/core/storage/secure_storage.dart`): `flutter_secure_storage` on Android/iOS, `shared_preferences` on web (the browser has no real secure storage).
* **Startup** (`AuthCubit.checkSession`, right after the splash): no stored session → login. A stored session within its expiry → straight into the app with the stored user, then `GET /auth/me` in the background: `401` clears the session and goes to login with "Sessão expirada. Entre novamente."; no connection keeps the user in (offline-friendly, like the menus cache). An expired session goes to login with the same message.
* **Logout** (drawer `logout` action, after confirmation): `POST /auth/logout` (failures ignored), clears the session and shows the login with "Você saiu da conta".
* **Account deletion** (required by Google Play): the drawer always ends with two items of the app itself, not from the API, "Política de privacidade" (opens `LegalLinks.privacyPolicy` in the browser) and "Excluir conta", followed by the demo notice. "Excluir conta" opens `DeleteAccountPage`: it explains what is deleted (name, e-mail, password, balance, statement, sessions on every device; it can't be undone), asks for the password, asks "Excluir conta definitivamente?" and calls `AuthRepository.deleteAccount` → `DELETE /auth/me`. On `204` the session is cleared and `AuthCubit.accountDeleted()` shows the login with "Sua conta foi excluída". A wrong password shows "Senha incorreta" under the field (`AuthFailureType.wrongPassword`, `403`); 5 wrong passwords (deletion or Pix) block both for 15 minutes; `401` goes to the login as an expired session. The [`delete-account.html`](https://rppay.ronipaschoal.com.br/delete-account.html) page explains the same steps and offers deletion by e-mail.
* **Legal pages and demo notice**: `web/privacy.html` and `web/delete-account.html` are static pages (Portuguese, app colors, no JavaScript) deployed with the web build at `/privacy.html` and `/delete-account.html`; the login/registration layout shows `DemoNotice` and a "Política de privacidade" link under the form.
* `AuthGate` (shown after the splash) swaps between `LoginPage` and `MainNavigationPage`, closing anything pushed on top (registration, webviews, drawer pages) whenever the user logs in or out.

To try it against a local [`rppay_api`](https://github.com/ronipaschoal/rppay_api) (with the auth migration applied):

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

### Account, deposit and Pix

The balance and the statement belong to the logged-in account in `rppay_api` (stored in integer cents, never floats). All routes need the session token; a `401` clears the session and goes back to the login with "Sessão expirada. Entre novamente.".

| Endpoint | Body | Success | Errors |
| --- | --- | --- | --- |
| `GET /account` | – | `200 {"balanceCents": 12345}` | `401` |
| `GET /account/transactions?limit=&before=` | – | `200 {"items": [...], "nextBefore": 41}` (newest first) | `401`, `422` |
| `POST /account/deposits` | `amountCents` + `Idempotency-Key` header | `201` transaction | `401`, `422` (zero/negative, over R$ 10.000,00) |
| `POST /pix/payments` | `amountCents`, `key`, `keyType`, `description?`, `password` + `Idempotency-Key` header | `201` transaction | `401`, `403` wrong password, `422` invalid data or "Saldo insuficiente", `429` too many wrong passwords |

A transaction is `{"id", "type": "deposit" | "pix_out", "amountCents", "balanceAfterCents", "pixKey", "pixKeyType", "description", "createdAt"}`.

* **Home**: `AccountCubit` (created by `MainNavigationPage`, above the tabs, so the Home and the Pix tab share it) loads the balance and the first 20 transactions; pull to refresh, "Ver mais" loads the next page, and the balance is refreshed silently when the app comes back to the foreground. Each item opens its receipt.
* **Deposit** (quick action "Depositar"): amount with a currency mask (digits fill the cents), from R$ 0,01 to R$ 10.000,00 → the balance increases immediately → receipt.
* **Pix** (quick action "Pix", or "Transferir" in the Pix tab): key type (CPF, CNPJ, E-mail, Celular, Chave aleatória), key (validated on the device with the API rules: CPF/CNPJ check digits, e-mail up to 77 characters, Brazilian mobile with `+55`, UUID), amount (up to the balance and R$ 10.000,00) and an optional description → confirmation screen with the summary and the account password → receipt. A wrong password shows "Senha incorreta" under the field (the session stays open); after 5 wrong passwords in a row the API blocks the Pix for 15 minutes. The Pix is simulated: it only debits the sender.
* **Receipt** (`ReceiptPage`): amount, key and key type (Pix), description, date and time, balance after and the transaction id. After a deposit or Pix it replaces the form, and the balance and statement behind it are already refreshed.
* **Idempotency**: every attempt sends a new UUID in `Idempotency-Key`. If the request fails without an answer (no connection or server error) and the user tries again with the same data, the same key is reused, so the API returns the original result instead of applying it twice.

### Registering a new page or icon

The API references native pages and icons by name, so the app must know them:

1. **Page**: add it to `navigationPages` in `lib/features/navigation/presentation/views/navigation_registry.dart` (the key is the `route`).
2. **Icon**: add it to `AppIcons.byName` in `lib/core/constants/app_icons.dart`, as a (normal, selected) pair.
3. Mirror both in [`rppay_admin`](https://github.com/ronipaschoal/rppay_admin), in `lib/core/constants/app_routes.dart` and `app_icons.dart`, so the panel offers them.
4. **Webviews**: the host of every webview url must be in `WebViewConstants.allowedHosts` (`lib/core/constants/web_view_constants.dart`).

### Offline cache

The last successful `GET /menus` and `GET /drawer-items` responses are saved on the device (`LocalCache`, on top of `shared_preferences`; the raw JSON is stored, so a newer app version re-parses it with its own rules). On startup the app shows the cached menus and drawer items right away, if there are any, and then refreshes them from the API in the background; the "Sem conexão com o servidor" error screen only appears when there is no cache **and** the request fails. Whenever the app returns to the foreground, menus and drawer items are refreshed silently: if the API fails, what is on screen stays, and the selected tab is kept as long as it still exists. A successful response with fewer than 2 usable menus still shows the error above.

### Draft preview (admin simulator)

The menus and drawer items are edited as drafts in [`rppay_admin`](https://github.com/ronipaschoal/rppay_admin) and only reach `GET /menus` and `GET /drawer-items` once published. To show the draft, the admin simulator opens the web app with `?preview=<token>` in the url (a read-only token from `rppay_api`, valid for 1 hour):

* `PreviewMode.token` (`lib/core/preview/preview_mode.dart`) reads `preview` from `Uri.base` once, at startup, **on web only** (mobile builds never enter preview mode).
* With a token, `NavigationRepositoryImpl` and `DrawerRepositoryImpl` call `GET /menus?preview=<token>` and `GET /drawer-items?preview=<token>` and **don't read or write the offline cache**, so draft items never leak into the normal cache.
* If the API answers `401` (expired or invalid token) the app shows "Pré-visualização expirada — recarregue o simulador" (the API never falls back to the published version). The simulator gets a new token before the old one expires and reloads the app by itself.
* The draft only exists for the app of the **same environment** as the admin panel (the token belongs to that panel's API): the production admin previews the production app, the dev admin the dev app. With the other environment's app selected, the simulator shows its published version.
* Login is still required inside the simulator: it is the real app, and the account is an app account (not the admin's). On web the session is kept in the browser storage of the iframe, which browsers keep separate per embedding site, so logging in inside the simulator doesn't affect the app opened directly (and vice versa).

### Items source ribbon (dev build)

The dev build shows a ribbon in the top-right corner (like Flutter's debug banner) saying where the bottom-bar menus and the drawer items come from:

| Ribbon | Source | Cache |
| ------ | ------ | ----- |
| **DEV** (orange, default) | dev API (`API_BASE_URL`), as before | normal (`cache:menus`, `cache:drawer-items`) |
| **PROD** (green) | published items of the production API (`https://api.rppay.ronipaschoal.com.br`) | separate (`cache:prod:menus`, `cache:prod:drawer-items`) |
| **DRAFT** (purple) | production draft (`?preview=<token>`) | none |

Tap the ribbon to open a sheet with **Dev**, **Produção (publicado)** and **Produção (rascunho)**. The choice is saved on the device (`shared_preferences`, key `dev:items-source`) and the menus and drawer reload at once. Only those items change source: login, account, balance, Pix and everything else keep using the dev API. Webview urls keep their `{user.*}` placeholders and the `allowedHosts` check.

* **Draft** needs a **production admin** login (username and password of the production `rppay_admin`), asked in the sheet the first time. The app calls `POST /admin/login` on the production API and stores only the admin token (valid 12 h) in `SecureStorage` (never the password); then `POST /admin/preview-token` gives a 1-hour preview token, kept in memory and renewed when less than 5 minutes are left or when the API answers `401`. If the admin token itself is rejected (or has expired), the token is deleted and the login form opens again (cancelling it goes back to Dev). **Sair do admin de produção** in the sheet clears the admin token from `SecureStorage` (and switches to **Produção (publicado)** if the draft was selected; any other source stays as it is). Errors are shown as the API sends them (wrong credentials, 429 "Muitas tentativas…").
* **Which builds have it**: the Android `dev` flavor, or a build without flavor (web, iOS, desktop) whose `API_BASE_URL` is the dev API (`BuildEnvironment.isDevBuild`, a compile-time constant). The production build (flavor `prod` or the default production API) has no ribbon and none of this code runs. It is also hidden inside the admin simulator (`?preview=` in the url), which must show exactly the dev draft.
* **Web (dev.rppay…)**: **PROD** works (the public routes allow any origin), but **DRAFT** doesn't: the production API only allows its `ADMIN_ORIGINS` (the production admin panel) to call `/admin/*`, so the browser blocks the login and the app explains it. Use the Android dev build for the production draft, or add `https://dev.rppay.ronipaschoal.com.br` to the production API's `ADMIN_ORIGINS`.

## 💡 Technical decisions

> TODO: document the main architectural and technical decisions made during development.

Some points that may be documented in the future:

* Reasons for using MVVM
* Choice of BLoC/Cubit
* Feature organization
* Component reuse strategy
* Separation of concerns
* State handling
* Testing strategy

## 🗺️ Roadmap

* [x] Define and document folder structure
* [ ] Create requirements documentation
* [x] Implement the data layer
* [x] Define API
* [x] Implement local persistence (offline cache of menus and drawer items)
* [x] Add unit tests
* [x] Add widget tests
* [ ] Add integration tests
* [x] Set up CI/CD
* [ ] Document architectural decisions
* [ ] Add new features
* [ ] Improve test coverage
* [ ] Document AI usage

## 📚 Study goal

This project aims to explore, in practice:

* Application development with Flutter
* MVVM architecture
* State management with BLoC/Cubit
* SOLID principles
* Code organization and scalability
* Interface development for financial applications
* Use of Artificial Intelligence in software development
* Incremental evolution of a Flutter application

## 📌 Status

**In development 🚧**

This project is a personal lab and may undergo architecture, implementation, and feature changes as new concepts are studied and applied.

---

## 👨‍💻 Author

**Roni Paschoal**

Software Developer with experience building applications using Flutter and other software development technologies.

[GitHub](https://github.com/ronipaschoal)

[LinkedIn](https://www.linkedin.com/in/roni-paschoal/)
