# Engineering guide

The rules for this template live in the
[Flutter Engineering Guide](https://github.com/momshaddinury/flutter-engineering-guide),
a separate repository. This template is the guide's reference app: it aims to
follow the rules, and the guide's own lints,
[flutter_guardian](https://github.com/momshaddinury/flutter-engineering-guide/tree/main/packages/flutter_guardian),
check some of them. `analysis_options.yaml` loads those lints from the guide's
repository at a pinned version. Many rules link back to the code here that shows them.

This template follows guide version **v0.4.0**. Read that version's rules:
[the guide at v0.4.0](https://github.com/momshaddinury/flutter-engineering-guide/tree/v0.4.0/skills/flutter-engineering-guide/references).
A rule change lands in the guide first. Then a pull request here brings the
code in line and moves the version above.

## Use the guide with a coding agent

Install it as a skill, so an agent can look up a rule by its id:

```sh
npx skills add momshaddinury/flutter-engineering-guide@v0.4.0
```

The [guide's README](https://github.com/momshaddinury/flutter-engineering-guide#add-it-to-your-project)
has the other ways to add it, including the short rules as an `AGENTS.md`.

## When you disagree with a rule, or find a new one

- To question, propose or fix a rule, open an issue in the
  [guide repository](https://github.com/momshaddinury/flutter-engineering-guide/issues/new/choose).
- A mistake in this repository that a rule could have prevented goes in
  [lessons.md](lessons.md) first. A lesson seen twice becomes a proposed rule
  in the guide.
- If the code here breaks an adopted rule, that is a bug in the template. Open
  an issue or a pull request here.

## Agent files

Only files a person also reads, or real code, are committed. One instruction
file serves every coding agent: `AGENTS.md`. Skills, when we add them, live in
`.agents/skills/`, with `.claude/skills` as a symlink to it.

These are never committed: `CLAUDE.md`, `CLAUDE.local.md`, `GEMINI.md`,
`.cursorrules`, `.cursor/`, `.windsurfrules`, `.windsurf/`, `.clinerules`,
`.github/copilot-instructions.md`, anything else under `.claude/`, and agent
plans, handoffs or memory. Point your own tool at `AGENTS.md` instead.
