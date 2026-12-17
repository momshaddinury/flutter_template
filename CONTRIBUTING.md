# Contributing to flutter_template

Thanks for helping. This template is opinionated on purpose: every rule exists so that apps built from it stay consistent as they grow. Contributions that keep it that way are very welcome.

Everyone taking part is expected to follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## Before you start

- **Small fixes** (typos, broken docs, obvious bugs): open a PR directly.
- **Anything else** (new features, new dependencies, changes to layers or conventions): open an issue first and wait for a maintainer to agree on the approach. This saves you from building something that can't be merged.
- Look for issues labelled `good first issue` if you're new.

### What belongs in the template

The template holds what almost every production app needs: architecture, DI, networking, auth, routing, theming, localization, error handling, and the lint rules that protect them.

App-specific screens and demo features don't belong in the template. A screen is added only together with the provider, use case and repository behind it, and their tests, so that every screen here is a complete example to copy. Login and profile are the two reference features: keep them complete, and change their tests with them. If you're unsure, ask in the issue.

## Setup

Prerequisites are listed in the [README](README.md#prerequisites).

[Fork the repository](https://github.com/momshaddinury/flutter_template/fork) on GitHub, then clone your fork:

```sh
git clone https://github.com/<your-username>/flutter_template.git
cd flutter_template
git remote add upstream https://github.com/momshaddinury/flutter_template.git
flutter pub get
dart run build_runner build --delete-conflicting-outputs
```

## Read these first

| Doc | Covers |
|-----|--------|
| [docs/architecture.md](docs/architecture.md) | Layers, folder structure, what goes where |
| [docs/dependency_injection.md](docs/dependency_injection.md) | Provider registration and lifetimes |
| [docs/network.md](docs/network.md) | Repositories, services, interceptors, failures |
| [docs/router.md](docs/router.md) | Routes and the gate model |
| [docs/adr/](docs/adr/) | Why the big decisions were made |
| [docs/guide/](docs/guide/README.md) | The rules this template follows, from the [Flutter Engineering Guide](https://github.com/momshaddinury/flutter-engineering-guide), and how to change them |

If your change contradicts one of these docs, either change your approach or propose changing the doc in the same PR. Decisions that change a convention get a new ADR.

## Workflow

### 1. Branch from the template branch

The default branch is `template/layered-clean-architecture`. `main` is not used for development.

```sh
git fetch upstream
git checkout -b <type>/<issue-number>-<short-description> upstream/template/layered-clean-architecture
```

Examples: `feat/42-biometric-login`, `fix/61-failure-message-callsite`, `docs/router-gate-examples`.

### 2. Commit with Conventional Commits

```
<type>(<scope>): <summary>
```

- **type**: `feat`, `fix`, `refactor`, `perf`, `test`, `docs`, `build`, `ci`, `chore`
- **scope**: the area touched, e.g. `auth`, `router`, `network`, `di`, `theme`, `guardian`
- **summary**: imperative, lowercase, no full stop, 72 characters max
- No space between type and scope: `fix(router):`, not `fix (router):`

Explain *why* in the commit body when it isn't obvious. Don't commit generated files (`*.g.dart`, `*.mapper.dart`, `*.freezed.dart`, `*.gen.dart`). They're gitignored and rebuilt with `dart run build_runner build --delete-conflicting-outputs`.

### 3. Keep it green

Before pushing:

```sh
dart format .
dart run tool/check.dart
```

`tool/check.dart` runs what CI runs: the format check, code generation, `dart analyze` and the tests. Use `dart analyze` when you run the analyzer on its own. `flutter analyze` does not report the `flutter_guardian` rules.

Don't silence a `flutter_guardian` rule to make it pass. If a rule is wrong for your case, say so in the PR and we'll discuss the rule. The lints live in the [Flutter Engineering Guide](https://github.com/momshaddinury/flutter-engineering-guide/tree/main/packages/flutter_guardian), so a change to a lint is a pull request there.

### 4. Stay up to date by rebasing

```sh
git fetch upstream
git rebase upstream/template/layered-clean-architecture
git push --force-with-lease
```

The `--force-with-lease` push is for a branch you have already pushed. The first push is covered in step 5.

Please don't merge the upstream branch into yours.

### 5. Open the pull request

Push your branch to your fork. The first time, set your fork as its upstream:

```sh
git push -u origin HEAD
```

- Target `template/layered-clean-architecture`.
- Title in commit format; it becomes the squash commit message.
- Link the issue (`Closes #42`).
- Keep it to one concern. Large changes are easier to review as a short series of PRs.
- Add or update tests for behaviour changes.
- Update the relevant doc in `docs/` and the README if usage changes.
- Add screenshots for any UI change.
- Open as a draft if it's not ready for review.

## Review and merge

- A maintainer aims to give a first response within a week.
- Expect questions about where code lives and why. Layer boundaries are the most common review topic.
- PRs are squash-merged. Your branch is deleted after merge.
- If a PR goes quiet for 30 days after review comments, it may be closed. You're welcome to reopen it.

## Reporting bugs

Open an issue with:

- Output of `flutter --version`
- Platform (Android / iOS / web) and device or emulator
- Steps to reproduce, what you expected, and what happened
- Logs or a stack trace if there is one

Found a security issue? Don't open an issue. Follow [SECURITY.md](SECURITY.md) to report it privately.

## AI-assisted contributions

Using AI tools is fine. You are responsible for every line you submit: you should understand it, be able to explain it in review, and have run it. PRs that look generated and unchecked will be closed.

## License

By contributing, you agree that your contributions are licensed under the [MIT License](LICENSE).
