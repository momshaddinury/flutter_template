# Engineering guide

This guide is the code standard for the template. People and coding agents
read the same text. Every guideline says how strictly it applies and what
enforces it, so you can tell which rules a machine checks and which need
judgment.

The format follows [Effective Dart](https://dart.dev/effective-dart). This
guide adds what Effective Dart already covers only where the template needs a
stricter or more specific rule.

## How to read a guideline

Each guideline starts with one of five keywords. The meanings are Effective
Dart's; the last column says how this repository aims to enforce each kind.

| Keyword | Meaning | Enforcement we aim for |
| --- | --- | --- |
| DO | Always follow it. There is almost never a valid reason not to. | A lint or test. Until one exists, review. |
| DON'T | Almost never a good idea. | A lint or test. Until one exists, review. |
| PREFER | Follow it unless you understand a good reason not to. | An info-level lint where cheap, otherwise review. |
| AVOID | Don't do it unless you understand a good reason to. | An info-level lint where cheap, otherwise review. |
| CONSIDER | Follow it or not, depending on the case and precedent. | Review only. Never a lint. |

## Guideline format

Guidelines live in one file per area, for example `architecture.md` or
`riverpod.md`. Within an area file, `##` headings group guidelines and every
`###` heading is a guideline, with its id on the line above it:

````markdown
<a id="arch-no-cross-feature"></a>
### DON'T import another feature's presentation code.

Status: enforced · Enforced by: flutter_guardian/cross_feature_import · Source: #68

One or two sentences on why the rule exists.

```dart
// good
```

```dart
// bad
```

Exceptions: when the rule does not apply, if ever.
````

- **Id:** the line above the heading, `<a id="..."></a>`, gives the guideline
  a stable link target. The id is lowercase words joined by `-` and starts with
  a short area prefix. It never changes once merged, because lint messages and
  reviews cite it, even when the heading's wording changes.
- **Heading:** the keyword, then the rule in one sentence.
- **Status:** `proposed` (open for discussion), `adopted` (follow it; checked
  in review), `enforced` (a machine checks it) or `retired` (kept for history;
  ignore it).
- **Enforced by:** one or more of the following, separated by commas.
  - `review`: a person or review agent checks it.
  - `flutter_guardian/<rule>`: a rule in `packages/flutter_guardian`.
  - `dart/<lint>`: a Dart analyzer lint, enabled under `linter: rules:` in
    `analysis_options.yaml`.
  - `test/<path>`: a test file that fails when the rule is broken.
  - `tool/check`: the repository gate.

  An `enforced` guideline must name at least one check other than `review`.
- **Source:** where the rule came from: an issue or PR (`#68`), an ADR, or an
  external guide.

## How rules grow

1. **Lesson.** A review comment, a repeated check failure or a shipped bug is
   recorded in [lessons.md](lessons.md).
2. **Guideline.** A lesson seen twice, or once if it caused a shipped bug,
   becomes a guideline through a normal pull request.
3. **Check.** A DO or DON'T guideline that a machine can verify becomes a
   `flutter_guardian` rule. Its correction message names the guideline id.
4. **Retirement.** A guideline whose code is gone, or a check that misfires
   more than it helps, is retired or demoted in a pull request that says why.

## Agent files

Only files a person also reads, or real code, are committed. One instruction
file serves every coding agent: `AGENTS.md`, which Codex, Cursor, Copilot and
Claude Code all read. Skills, when we add them, live in `.agents/skills/`, with
`.claude/skills` as a symlink to it.

These are never committed: `CLAUDE.md`, `CLAUDE.local.md`, `GEMINI.md`,
`.cursorrules`, `.cursor/`, `.windsurfrules`, `.windsurf/`, `.clinerules`,
`.github/copilot-instructions.md`, anything else under `.claude/`, and agent
plans, handoffs or memory. Point your own tool at `AGENTS.md` instead, for
example Gemini CLI's `context.fileName` setting or Aider's `read:` option.

## Checking the guide

```sh
dart run tool/guide_lint.dart        # check the guide and agent files
dart run tool/guide_lint.dart --fix  # also rewrite the summary below
```

It fails on a malformed guideline, a duplicate id, a broken relative link, an
`Enforced by` that names a check that does not exist, a stale summary, or a
committed agent file from the list above.

For `dart/<lint>` it only checks that the lint is enabled. Whether the name is
a real lint is the analyzer's job: `dart analyze --fatal-warnings` reports an
unknown name as `undefined_lint`. Run both until the repository gate runs them
together.

## Summary of all guidelines

<!-- guide-summary:start -->
_No guidelines yet._
<!-- guide-summary:end -->
