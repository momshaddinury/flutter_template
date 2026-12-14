import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/guide_lint.dart';

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('guide_lint_test');
    _write(root, 'docs/guide/README.md', _readme(''));
    _write(root, 'docs/guide/lessons.md', '# Lessons\n');
    _write(
      root,
      'packages/flutter_guardian/lib/rules/layer_rule.dart',
      "const code = LintCode(\n  'invalid_layer_import',\n  'message',\n);\n",
    );
  });

  tearDown(() => root.deleteSync(recursive: true));

  List<String> lint({List<String> tracked = const [], bool fix = false}) =>
      GuideLinter(root, trackedFiles: tracked).run(fix: fix);

  test('passes an empty guide', () {
    expect(lint(), isEmpty);
  });

  test('passes a well-formed guideline once the summary is generated', () {
    _write(root, 'docs/guide/architecture.md', _guideline());

    expect(lint(), [contains('summary is out of date')]);
    expect(lint(fix: true), isEmpty);
    expect(lint(), isEmpty);
    expect(
      File('${root.path}/docs/guide/README.md').readAsStringSync(),
      contains(
        "| [DON'T import across layers.](architecture.md#arch-layer-imports) "
        '| architecture | enforced | flutter_guardian/invalid_layer_import |',
      ),
    );
  });

  test('rejects a ### heading that is not a guideline', () {
    _write(root, 'docs/guide/architecture.md', '### Layers\n\nText.\n');

    expect(lint(), [contains('a ### heading must be a guideline')]);
  });

  test('rejects a guideline without its status line', () {
    _write(
      root,
      'docs/guide/architecture.md',
      '<a id="arch-layers"></a>\n### DO keep layers apart.\n\nWhy it matters.\n',
    );

    expect(lint(), [contains('"Status: <status>')]);
  });

  test('ignores headings inside fenced code', () {
    _write(
      root,
      'docs/guide/architecture.md',
      '## Examples\n\n````markdown\n### Not a guideline\n```dart\n'
          '// code\n```\n### Still inside\n````\n',
    );

    expect(lint(), isEmpty);
  });

  test('rejects duplicate and malformed ids', () {
    _write(
      root,
      'docs/guide/architecture.md',
      _guideline(id: 'arch-layer-imports') + _guideline(id: 'Bad_Id'),
    );
    _write(root, 'docs/guide/data.md', _guideline(id: 'arch-layer-imports'));

    final problems = lint(fix: true);

    expect(problems, contains(contains('id "Bad_Id" must be lowercase')));
    expect(
      problems,
      contains(contains('id "arch-layer-imports" is already used')),
    );
  });

  test('rejects an unknown status and an unknown guardian rule', () {
    _write(
      root,
      'docs/guide/architecture.md',
      _guideline(status: 'done', enforcedBy: 'flutter_guardian/no_such_rule'),
    );

    final problems = lint(fix: true);

    expect(problems, contains(contains('status "done" must be one of')));
    expect(
      problems,
      contains(contains('flutter_guardian has no rule named "no_such_rule"')),
    );
  });

  test('rejects an enforced guideline checked only in review', () {
    _write(
      root,
      'docs/guide/architecture.md',
      _guideline(status: 'enforced', enforcedBy: 'review'),
    );

    expect(lint(fix: true), [contains('must name a check other than review')]);
  });

  test('accepts review for an adopted guideline and existing tests', () {
    _write(root, 'test/layers_test.dart', '');
    _write(
      root,
      'docs/guide/architecture.md',
      _guideline(
        status: 'adopted',
        enforcedBy: 'review, test/layers_test.dart',
      ),
    );

    expect(lint(fix: true), isEmpty);
  });

  test('rejects broken links and anchors, ignoring external ones', () {
    _write(
      root,
      'docs/guide/architecture.md',
      '## Links\n\n[ok](lessons.md) [ok](#links) [ok](https://dart.dev) '
          '[missing](nowhere.md) [anchor](lessons.md#nope)\n',
    );

    final problems = lint();

    expect(problems, hasLength(2));
    expect(problems, contains(contains('"nowhere.md" does not exist')));
    expect(problems, contains(contains('"#nope" does not exist')));
  });

  test('rejects a guideline heading without its id line', () {
    _write(
      root,
      'docs/guide/architecture.md',
      '### DO keep layers apart.\n\n'
          'Status: adopted · Enforced by: review · Source: #68\n',
    );

    expect(lint(), [contains('the line before a guideline heading')]);
  });

  test('requires tool/check.dart for tool/check', () {
    _write(
      root,
      'docs/guide/architecture.md',
      _guideline(enforcedBy: 'tool/check'),
    );

    expect(lint(fix: true), [contains('tool/check.dart does not exist')]);

    _write(root, 'tool/check.dart', '');
    expect(lint(), isEmpty);
  });

  test('accepts only Dart lints listed in analysis_options.yaml', () {
    _write(
      root,
      'analysis_options.yaml',
      'include: package:flutter_lints/flutter.yaml\n\nlinter:\n  rules:\n'
          '    - prefer_single_quotes\n    avoid_print: true\n',
    );
    _write(
      root,
      'docs/guide/architecture.md',
      _guideline(id: 'arch-a', enforcedBy: 'dart/prefer_single_quotes') +
          _guideline(id: 'arch-b', enforcedBy: 'dart/avoid_print') +
          _guideline(id: 'arch-c', enforcedBy: 'dart/no_such_lint'),
    );

    expect(lint(fix: true), [contains('Dart lint "no_such_lint" is not')]);
  });

  test('checks titled, reference and root-relative links', () {
    _write(root, 'README.md', '# Root\n');
    _write(
      root,
      'docs/guide/architecture.md',
      '## Links\n\n[a](/README.md) [b](lessons.md "Lessons") '
          '[c](gone.md "Gone")\n\n[d]: missing.md\n',
    );

    final problems = lint();

    expect(problems, hasLength(2));
    expect(problems, contains(contains('"gone.md" does not exist')));
    expect(problems, contains(contains('"missing.md" does not exist')));
  });

  test('matches GitHub heading anchors and guideline ids', () {
    _write(
      root,
      'docs/guide/architecture.md',
      '## Examples\n\n## Examples\n\n## Café\n\n'
          '[a](#examples-1) [b](#café) [c](#arch-layer-imports) '
          '[d](#examples-2)\n\n${_guideline()}',
    );

    expect(lint(fix: true), [contains('"#examples-2" does not exist')]);
  });

  test('treats a fence indented four spaces as code, not a fence', () {
    _write(
      root,
      'docs/guide/architecture.md',
      '## Code\n\n    ```\n\n${_guideline()}',
    );

    lint(fix: true);
    final linter = GuideLinter(root, trackedFiles: const [])..run();

    expect(linter.guidelines, hasLength(1));
  });

  test('rejects committed agent files other than AGENTS.md and skills', () {
    final problems = lint(
      tracked: [
        'AGENTS.md',
        '.agents/skills/review/SKILL.md',
        '.claude/skills',
        'CLAUDE.md',
        'lib/CLAUDE.md',
        'GEMINI.md',
        '.cursor/rules/agent.mdc',
        '.claude/settings.json',
        '.github/copilot-instructions.md',
      ],
    );

    expect(problems, hasLength(6));
    expect(problems.first, startsWith('CLAUDE.md: agent files'));
  });
}

void _write(Directory root, String path, String content) {
  File('${root.path}/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(content);
}

String _readme(String summary) =>
    '# Guide\n\n<!-- guide-summary:start -->\n'
    '${summary.isEmpty ? '_No guidelines yet._\n' : summary}'
    '<!-- guide-summary:end -->\n';

String _guideline({
  String id = 'arch-layer-imports',
  String status = 'enforced',
  String enforcedBy = 'flutter_guardian/invalid_layer_import',
}) =>
    '<a id="$id"></a>\n'
    "### DON'T import across layers.\n\n"
    'Status: $status · Enforced by: $enforcedBy · Source: #68\n\n'
    'Why.\n\n';
