# RP Pay

Fictional payments app built as a **personal study of Flutter and Artificial Intelligence**, focused on applying development best practices, code organization, and building an experience close to a real financial app.

> 🚧 **Project in development**
>
> This project is being used as a lab for studying Flutter, architecture, state management, and the use of AI throughout the development process.

## 📱 About the project

The app simulates the experience of a payments app, presenting financial information and features common to this type of product.

Currently, the project includes:

* Splash Screen
* Home
* Available balance view
* Quick actions
* Card information
* Current invoice amount
* Transaction history
* Pix area
* Side menu (Drawer)

New features and improvements will be added as the study evolves.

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
* **O — Open/Closed**: states (`HomeState`, `PixState`, etc.) are closed for contract changes but open for extension via subclasses. New features can be added without modifying the existing ones (e.g. `home/` or `pix/`) — the exception is the navigation module (`main_navigation_view.dart` and `custom_drawer.dart`), which, being the app's composition point, requires a small, targeted change to register the new feature.
* **L — Liskov Substitution**: any repository implementation (e.g. `HomeRepositoryImpl` or a future `HomeMockRepository`) can substitute the abstraction without breaking the corresponding `Cubit`.
* **I — Interface Segregation**: repositories are segregated per feature (`HomeRepository.fetchItems()`, `PixRepository.getPixActions()`), avoiding a monolithic repository with methods a feature doesn't use.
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
│   │   └── app_colors.dart                    # Centralized color palette
│   │
│   ├── theme/
│   │   └── app_theme.dart                     # ThemeData configuration (Material 3)
│   │
│   └── widgets/
│       ├── custom_button.dart                 # Reusable button with loading state
│       └── custom_drawer.dart                 # Navigable side menu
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
│   │           └── splash_view.dart           # Splash interface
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
│   │           └── navigation_repository_impl.dart # Simulated menus API
│   │
│   ├── home/                                  # 🏠 Dashboard / Home
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   │   └── home_data_entity.dart      # Home business entity
│   │   │   │
│   │   │   └── repositories/
│   │   │       └── home_repository.dart       # Repository contract (abstraction)
│   │   │
│   │   ├── data/
│   │   │   ├── models/
│   │   │   │   └── home_data_model.dart       # Home data model (extends the entity)
│   │   │   │
│   │   │   └── repositories/
│   │   │       └── home_repository_impl.dart  # Repository implementation
│   │   │
│   │   └── presentation/
│   │       ├── cubits/
│   │       │   ├── home_cubit.dart            # Home state and rules
│   │       │   └── home_state.dart            # Home states
│   │       │
│   │       └── views/
│   │           ├── home_view.dart             # Home interface
│   │           └── widgets/                   # Home-specific widgets
│   │               ├── balance_card.dart
│   │               ├── quick_actions.dart
│   │               ├── credit_card_banner.dart
│   │               ├── investment_banner.dart
│   │               └── transaction_tile.dart
│   │
│   └── pix/                                   # ⚡ Pix area
│       ├── domain/
│       │   ├── entities/
│       │   │   └── pix_action_entity.dart     # Pix action entity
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
│           │   └── pix_state.dart             # Pix states
│           │
│           └── views/
│               └── pix_view.dart              # Pix actions interface
│
└── main.dart                                  # 🎬 Application entry point (runs App)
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

Features without business rules or data access (`splash`) only have `presentation/`; features without a screen of their own (`user`) only have `domain/` and `data/`.

This organization aims to favor **separation of concerns, low coupling, and ease of maintenance**, applying **SOLID** principles whenever it makes sense for the application's context.

## 🛠️ Technologies

| Technology       | Usage                       |
| ---------------- | ---------------------------- |
| Flutter          | Main framework               |
| Dart             | Language                     |
| BLoC / Cubit     | State management             |
| MVVM             | Architecture                 |
| SOLID            | Design principles            |
| Gemini 3.6 Flash | Development support with AI  |
| Claude Code      | Development support with AI  |
| Dart/Flutter MCP | Claude Code plugin (`dart-flutter`) providing analysis, hot reload/restart, LSP, and runtime error inspection tools |

**Flutter:** `3.44`

> TODO: add other libraries and dependencies used in the project.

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

Run the app:

```bash
flutter run
```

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

> TODO: add unit tests, widget tests, and/or integration tests.

## 🔄 CI/CD

> TODO: set up and document the CI/CD pipeline.

## 🌐 API and data

The bottom navigation menus and the drawer items come from [`rppay_api`](https://github.com/ronipaschoal/rppay_api) (PHP + MySQL, at `https://api.rppay.ronipaschoal.com.br`) and are edited in the [`rppay_admin`](https://github.com/ronipaschoal/rppay_admin) web panel. To point the app at another API (e.g. a local one), run it with `--dart-define=API_BASE_URL=http://127.0.0.1:8000`. The user (`UserRepository`) and the home/pix data are still simulated locally.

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

Webview and external link urls may contain `{user.name}`, `{user.firstName}`, `{user.agency}` and `{user.account}` placeholders, which the app fills (url-encoded) with the logged-in user. A menu with an unknown placeholder is dropped. Items with an unknown `type`, `kind` or `action` are ignored, so the API can add new ones without breaking older app versions.

> TODO: define a local persistence/cache strategy.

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
* [ ] Implement the data layer
* [ ] Define API
* [ ] Implement local persistence
* [ ] Add unit tests
* [ ] Add widget tests
* [ ] Add integration tests
* [ ] Set up CI/CD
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
