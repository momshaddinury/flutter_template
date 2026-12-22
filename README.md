# Flutter Template

**A production-ready Flutter application template built with Clean Architecture principles**

[![CI](https://github.com/momshaddinury/flutter_template/actions/workflows/ci.yml/badge.svg)](https://github.com/momshaddinury/flutter_template/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/github/license/momshaddinury/flutter_template)](LICENSE)
[![GitHub stars](https://img.shields.io/github/stars/momshaddinury/flutter_template?style=flat)](https://github.com/momshaddinury/flutter_template/stargazers)
![Flutter](https://img.shields.io/badge/Flutter->=3.47.0-blue.svg)
![Dart](https://img.shields.io/badge/Dart->=3.13.0-blue.svg)
![CodeRabbit Pull Request Reviews](https://img.shields.io/coderabbit/prs/github/momshaddinury/flutter_template?utm_source=oss&utm_medium=github&utm_campaign=momshaddinury%2Fflutter_template&labelColor=171717&color=FF570A&link=https%3A%2F%2Fcoderabbit.ai&label=CodeRabbit+Reviews)

A comprehensive, scalable foundation for building maintainable Flutter applications. This template provides a well-structured codebase with session handling, navigation, state management, and modern development practices out of the box.

**New here to learn the architecture?** Start with the [layer diagram](#architecture-at-a-glance), then read [docs/architecture.md](docs/architecture.md) and follow the login flow from `login_page.dart` down to `AuthenticationRepositoryImpl`.

**The rules behind the code** are in the [Flutter Engineering Guide](https://github.com/momshaddinury/flutter-engineering-guide): rules with reasons and samples, for people and coding agents. This template is its reference app. See [docs/guide/](docs/guide/README.md) for the version it follows.

## Key Features

- **Clean Architecture**: Layered architecture with clear separation of concerns
- **Session Handling**: Login, remember me, logout, secure token storage and automatic token refresh
- **Modern Navigation**: Declarative routing with go_router and deep linking support
- **Comprehensive Theming**: Light/dark mode with extensible theme system
- **State Management**: Riverpod 3 with dependency injection and code generation
- **Robust Network Layer**: Retrofit + Dio with interceptors and error handling
- **Production Ready**: Optimized for scalability and maintainability

## Branches

- `template/layered-clean-architecture` is the default branch and the only maintained template.
- `template/modular-layered-clean-architecture` is a package-per-layer variant. It is frozen as of April 2025 and is not maintained, so it lags behind the default branch.
- `example/*` branches show worked examples built on the template.

## Quick Start

### Prerequisites

- **Flutter SDK**: >=3.47.0
- **Dart SDK**: >=3.13.0
- **iOS**: deployment target 15.0 or later
- **Android Studio** or **VS Code** with Flutter extensions
- **Git** for version control

### Use this template

1. On GitHub, click **[Use this template](https://github.com/new?template_name=flutter_template&template_owner=momshaddinury)** → **Create a new repository**. This gives you a fresh repository without this project's commit history.
2. **Clone your new repository**
   ```bash
   git clone https://github.com/<your-username>/<your-repo>.git
   cd <your-repo>
   ```
3. **Install dependencies**
   ```bash
   flutter pub get
   ```
4. **Generate code** (Riverpod providers, Retrofit clients, mappers, assets)
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```
5. **Run the application**
   ```bash
   flutter run
   ```
6. **Make it yours**: rename the Dart package, the Android application id, the iOS bundle id and the name under the app icon in one step.
   ```bash
   dart run tool/setup.dart --name shop_app --org com.example --display-name "Shop"
   flutter pub get
   ```
   Then change `description` in `pubspec.yaml`, the README and the LICENSE by hand.
7. **Check everything still passes**. This runs what CI runs: the format check, code generation, `dart analyze` and the tests.
   ```bash
   dart run tool/check.dart
   ```

If you only want to explore the code, a plain `git clone https://github.com/momshaddinury/flutter_template.git` works too.

### Development Setup

For continuous code generation during development:
```bash
dart run build_runner watch --delete-conflicting-outputs
```

## Architecture Overview

This template implements **Clean Architecture** principles with a layered approach that promotes separation of concerns, testability, and maintainability.

### Architecture at a glance

Dependencies point inward, toward the domain. The domain layer has no Flutter, network or storage imports. The data layer implements the domain's repository interfaces, and the dependency injection in `core/di` wires each implementation to its interface.

```mermaid
flowchart TB
    subgraph P["Presentation · lib/src/presentation"]
        W["Pages & widgets"] --> N["Riverpod notifiers"]
    end
    subgraph D["Domain · lib/src/domain"]
        U["Use cases"] --> R["Repository interfaces"]
        E["Entities"]
    end
    subgraph DA["Data · lib/src/data"]
        RI["Repository implementations"] --> S["Services: Retrofit/Dio, SharedPreferences, secure storage"]
        M["Models (DTOs)"]
    end
    C["Core · lib/src/core<br/>DI, base classes, logging, localization"]

    N --> U
    RI -. implements .-> R
    C -. wires .-> RI
    C -. provides .-> N
```

A request flows like this, using login as the example:

```
LoginPage ──▶ Login notifier ──▶ LoginUseCase ──▶ AuthenticationRepository (interface)
                                                        ▲
                                                        │ implemented by
                                         AuthenticationRepositoryImpl ──▶ RestClient / CacheService / TokenManager
```

Each step has one job: the page renders state, the notifier holds UI state, the use case holds the business rule, the repository hides where data comes from, and services talk to the outside world.

### Architecture Layers

```
lib/src/
├── core/           # Core utilities and dependency injection
├── domain/         # Business logic and entities
├── data/           # Data sources and repository implementations  
└── presentation/   # UI components and state management
```

#### Core Layer
- **Dependency Injection**: Riverpod-based modular DI system
- **Base Classes**: Common interfaces and abstract classes
- **Extensions**: Utility extensions for enhanced functionality
- **Logging**: Centralized logging configuration
- **Localization**:
   * Multi-language support (English, Bangla, Arabic)
   * Runtime language switching with persisted preferences
   * Localized validation and error messages
- **Validation Contracts**: Centralized validators for form fields (email, password, required fields, length constraints) — fully localized

#### Domain Layer
- **Entities**: Core business objects
- **Repositories**: Abstract interfaces for data operations
- **Use Cases**: One class per request (Login, Logout, RestoreSession)

#### Data Layer
- **Models**: Data transfer objects with serialization
- **Repositories**: Repository interface implementations
- **Services**: Network (REST API) and local storage services
- **Interceptors**: Token management and exception handling

#### Presentation Layer
- **Features**: Feature-based UI organization
- **Routing**: go_router configuration with nested routes
- **State Management**: Riverpod providers and notifiers
- **Theming**: Comprehensive theme system with extensions
- **Color System**:
   - base color values are private to `colors.dart`, so widgets can only reach the semantic tokens
   - integrates Figma semantic tokens into `ThemeExtension`


#### Development Tooling
*  Custom Linter — [flutter_guardian](https://github.com/momshaddinury/flutter-engineering-guide/tree/main/packages/flutter_guardian)
*  The lints that check the Flutter Engineering Guide's rules: layer imports, feature and service isolation, provider lifetimes, routes, design tokens and naming
*  Loaded from the guide's repository at a pinned version in `analysis_options.yaml`, so there is no copy to keep in step

## Project Structure

```
flutter_template/
├── android/                 # Android-specific configuration
├── ios/                     # iOS-specific configuration
├── assets/                  # Images, icons, and other assets
├── docs/                    # Project documentation
│   ├── architecture.md         # Architecture documentation
│   ├── dependency_injection.md # DI system documentation
│   ├── guide/                  # Link to the engineering guide, lessons
│   ├── network.md              # Network layer guide
│   └── router.md               # Routing and gate model guide
├── lib/
│   ├── src/
│   │   ├── core/               # Core utilities
│   │   │   ├── base/           # Base classes and interfaces
│   │   │   ├── di/             # Dependency injection
│   │   │   ├── extensions/     # Extension methods
│   │   │   └── logger/         # Logging configuration
│   │   ├── domain/             # Business logic layer
│   │   │   ├── entities/       # Business entities
│   │   │   ├── repositories/   # Repository interfaces
│   │   │   └── use_cases/      # Business use cases
│   │   ├── data/               # Data layer
│   │   │   ├── models/         # Data models
│   │   │   ├── repositories/   # Repository implementations
│   │   │   └── services/       # External services
│   │   └── presentation/       # UI layer
│   │       ├── core/           # Core UI components
│   │       │   ├── router/     # Navigation configuration
│   │       │   ├── theme/      # Theme system
│   │       │   └── widgets/    # Reusable widgets
│   │       └── features/       # Feature-specific UI
│   │           ├── authentication/ # Login (reference write)
│   │           ├── home/       # Home screen
│   │           ├── profile/    # User profile (reference read)
│   │           └── onboarding/ # App onboarding
│   └── main.dart               # Application entry point
├── test/                    # Test files
├── tool/                    # setup.dart (rename the app), check.dart (run CI's checks)
├── pubspec.yaml             # Dependencies and configuration
└── README.md                # This file
```

## Technology Stack

### Core Technologies

| Technology | Version  | Purpose |
|------------|----------|---------|
| **Flutter** | >=3.47.0 | UI framework |
| **Dart** | >=3.13.0 | Programming language |
| **Riverpod** | ^3.3.2   | State management & DI |
| **go_router** | ^17.4.0  | Navigation and routing |

### Network & Data

| Technology | Version | Purpose |
|------------|---------|---------|
| **Dio** | ^5.11.0 | HTTP client |
| **Retrofit** | ^4.9.2 | REST API client generator |
| **SharedPreferences** | ^2.5.5 | Local storage |
| **flutter_secure_storage** | ^11.0.0 | Token storage |
| **dart_mappable** | ^4.8.0 | JSON serialization |

### Development Tools

| Technology | Version | Purpose |
|------------|---------|---------|
| **build_runner** | ^2.15.1 | Code generation |
| **flutter_lints** | ^6.0.0 | Code analysis |
| **logger** | ^2.7.0 | Logging |
| **pretty_dio_logger** | ^1.4.0 | Network logging (debug builds) |

## Features Implementation

### Authentication System
- **Login**: Works against the [DummyJSON](https://dummyjson.com/docs/auth) demo backend
- **Remember Me**: Opting in keeps the stored tokens across restarts; opting out clears them on the next launch
- **Logout**: Secure session termination
- **Token Management**: Automatic token refresh and storage

### Profile
- **Protected read**: Loads the signed-in user from `/auth/me`, with loading, failure and retry states

### Navigation & Routing
- **Declarative Routing**: Type-safe navigation with go_router
- **Nested Routes**: Complex navigation hierarchies
- **Route Guards**: A single derived gate covering startup, onboarding, and authentication
- **Deep Linking**: URL-based navigation support
- **Shell Routes**: Persistent navigation elements

### State Management
- **Riverpod Providers**: Dependency injection and state management
- **Code Generation**: Automated provider generation
- **Notifiers**: `Notifier` and `AsyncNotifier` classes for complex state
- **Auto Dispose**: Automatic resource cleanup

### UI/UX Features
- **Responsive Design**: Adaptive layouts for different screen sizes
- **Theme System**: Comprehensive theming with light/dark modes
- **Custom Widgets**: Reusable UI components
- **Loading States**: Consistent loading indicators
- **Error Handling**: User-friendly error messages

## Development Guidelines

### Code Generation

Run code generation after making changes to annotated files:
```bash
# One-time generation
dart run build_runner build --delete-conflicting-outputs

# Watch mode for development
dart run build_runner watch --delete-conflicting-outputs
```

### Adding New Features

The template keeps two complete features to copy from, both covered by tests:

| Kind | Feature | Start reading at |
|------|---------|------------------|
| A read from a protected endpoint | Profile | `presentation/features/profile/riverpod/profile_provider.dart` |
| A write that changes app state | Login | `presentation/features/authentication/login/riverpod/login_provider.dart` |

Follow either one down through its use case, repository and service, then build yours the same way:

1. **Create Domain Layer**
   ```dart
   // 1. Define entity in domain/entities/
   // 2. Create repository interface in domain/repositories/
   // 3. Implement use cases in domain/use_cases/
   ```

2. **Implement Data Layer**
   ```dart
   // 1. Create model in data/models/
   // 2. Implement repository in data/repositories/
   // 3. Add service methods if needed
   ```

3. **Build Presentation Layer**
   ```dart
   // 1. Create feature directory in presentation/features/
   // 2. Implement providers for state management
   // 3. Build UI components and pages
   ```

4. **Register Dependencies**
   ```dart
   // Add providers in core/di/parts/
   ```

### State Management Best Practices

The template uses Riverpod 3 with code generation. Functional providers take a plain `Ref`, and stateful providers are `Notifier` classes generated from `@riverpod`. The full rules are in [ADR 0001](docs/adr/0001-riverpod-provider-usage.md).

```dart
// Functional provider: a dependency, wired in core/di/parts/
@Riverpod(keepAlive: true)
UserRepository userRepository(Ref ref) {
  return UserRepositoryImpl(
    remote: ref.watch(restClientServiceProvider),
  );
}

// Notifier provider: state plus the methods that change it
@riverpod
class UserState extends _$UserState {
  @override
  User? build() => null;

  void setUser(User user) => state = user;
}
```

- Use `ref.watch` in `build` methods, and `ref.read` only inside callbacks.
- After an `await` in a notifier method, check `ref.mounted` before setting `state`.

### Adding New Routes

Add a member to the `Routes` enum, register it in the matching `parts/<feature>_routes.dart` file, and decide how the gate treats it. The full recipe, the gate model, and the navigation rules are in [docs/router.md](docs/router.md).

## Configuration

### Environment Setup

1. **Flutter Doctor**: Ensure Flutter is properly installed
   ```bash
   flutter doctor
   ```

2. **IDE Setup**: Configure your IDE with Flutter extensions
   - **VS Code**: Flutter and Dart extensions
   - **Android Studio**: Flutter plugin

3. **Platform Setup**: Configure platform-specific settings
   - **Android**: Update `android/app/build.gradle`
   - **iOS**: Update `ios/Runner/Info.plist`

### Build Configuration

```yaml
# pubspec.yaml - Key configuration sections
name: flutter_template
version: 1.0.0+1

environment:
  sdk: ^3.13.0

# Code generation configuration
flutter_gen:
  output: lib/src/presentation/core/gen
  line_length: 80
  integrations:
    flutter_svg: true
```

### Adding Dependencies

1. **Add to pubspec.yaml**
   ```yaml
   dependencies:
     new_package: ^1.0.0
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Register in DI system** (if needed)
   ```dart
   // lib/src/core/di/parts/services.dart
   @Riverpod(keepAlive: true)
   NewService newService(Ref ref) {
     return NewServiceImpl();
   }
   ```

## Documentation

### Available Documentation
- **[Architecture](docs/architecture.md)**: Layers, responsibilities and how they interact
- **[Dependency Injection](docs/dependency_injection.md)**: DI system documentation
- **[Network](docs/network.md)**: Network layer, interceptors and error handling
- **[Router](docs/router.md)**: Routes and the redirect gate model
- **[ADR 0001: Riverpod provider usage](docs/adr/0001-riverpod-provider-usage.md)**: Rules for declaring and reading providers

### Code Documentation
- **Inline Comments**: Comprehensive code documentation
- **API Documentation**: Generated from code comments
- **Architecture Decision Records**: Major architectural decisions

## Testing

### Test Structure

`test/` mirrors `lib/src`:

```
test/
├── core/
│   └── di/                  # Dependency-injection defaults
├── data/
│   ├── failures/            # Exception classifier
│   ├── mappers/             # Model to entity mapping
│   ├── repositories/        # Mapping and failures, against fake services
│   └── services/            # Transport, auth, interceptors (+ shared fakes)
├── domain/
│   └── entities/            # Rules that belong to one entity
├── presentation/
│   ├── core/                # Failure UI mapping, router gate, shared widgets
│   └── features/            # Provider states: loading, data and error
├── tool/                    # The setup script, on a scratch project
└── integration/             # Live smoke runs, excluded from normal runs
```

### Running Tests
```bash
# Run all tests
flutter test

# Run specific test file
flutter test test/data/services/network/auth/token_manager_test.dart

# Run the live smoke tests against the demo API (manual)
flutter test test/integration/dummyjson_smoke.dart

# Run with coverage
flutter test --coverage
```

### Testing Best Practices
- **Mock Dependencies**: Use Riverpod's override for testing
- **Widget Testing**: Test UI components in isolation
- **Integration Testing**: Test complete user flows

## Advanced Topics

### Custom Dependency Injection

```dart
// Create custom providers
@riverpod
class AppState extends _$AppState {
  @override
  AppStateData build() => AppStateData.initial();

  void update(AppStateData newState) {
    state = newState;
  }
}

// Override for testing
final container = ProviderContainer.test(
  overrides: [
    appStateProvider.overrideWith(FakeAppState.new),
    authenticationRepositoryProvider.overrideWithValue(FakeAuthRepository()),
  ],
);
```

### Custom Theming

```dart
// Extend theme system
extension CustomTheme on BuildContext {
  MyCustomExtension get customTheme => 
    Theme.of(this).extension<MyCustomExtension>()!;
}
```

### Performance Optimization

- **AutoDispose**: Use for providers that should be disposed
- **KeepAlive**: Use for providers that should persist
- **Selectors**: Use `select` for optimized rebuilds
- **Lazy Loading**: Implement lazy loading for large datasets

## Contributing

Contributions are welcome! Read [CONTRIBUTING.md](CONTRIBUTING.md) for the branch and commit conventions, the checks to run before you open a pull request, and how reviews work.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- **Flutter Team**: For the incredible framework
- **Riverpod Contributors**: For excellent state management
- **Community**: For packages and inspiration

## Support

- **Documentation**: Check the [docs](docs/) folder for detailed guides
- **Issues**: Report bugs and request features via GitHub Issues
- **Discussions**: Join GitHub Discussions for questions and community

## Roadmap

- [ ] **Enhanced Testing**: More comprehensive test coverage
- [ ] **CI/CD Pipeline**: GitHub Actions for automated testing and deployment

---

**Happy coding!** 🎉 If you found this template helpful, please consider giving it a star ⭐️ 
