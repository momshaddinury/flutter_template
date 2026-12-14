// Checks the engineering guide in docs/guide/ and the agent-file footprint.
//
// Usage:
//   dart run tool/guide_lint.dart         report problems, exit 1 if any
//   dart run tool/guide_lint.dart --fix   also rewrite the generated summary
//
// The rules this enforces are described in docs/guide/README.md.

import 'dart:io';

Future<void> main(List<String> args) async {
  final fix = args.contains('--fix');
  final root = Directory.current;
  final tracked = await _gitTrackedFiles();
  if (tracked == null) {
    stdout.writeln(
      'guide_lint: FAIL (git ls-files failed; run from a checkout)',
    );
    exitCode = 1;
    return;
  }
  final linter = GuideLinter(root, trackedFiles: tracked);
  final problems = linter.run(fix: fix);
  for (final problem in problems) {
    stdout.writeln('guide_lint: $problem');
  }
  if (problems.isEmpty) {
    stdout.writeln('guide_lint: OK (${linter.guidelines.length} guidelines)');
  } else {
    stdout.writeln('guide_lint: FAIL (${problems.length} problems)');
    exitCode = 1;
  }
}

/// Committed paths, or null when git cannot list them.
///
/// `-z` keeps paths verbatim; without it git quotes unusual names.
Future<List<String>?> _gitTrackedFiles() async {
  final result = await Process.run('git', ['ls-files', '-z']);
  if (result.exitCode != 0) return null;
  return (result.stdout as String)
      .split('\x00')
      .where((path) => path.isNotEmpty)
      .toList();
}

/// The keywords a guideline heading may start with, as in Effective Dart.
const guidelineKeywords = ['DO', "DON'T", 'PREFER', 'AVOID', 'CONSIDER'];

/// The statuses a guideline may have.
const guidelineStatuses = ['proposed', 'adopted', 'enforced', 'retired'];

/// Agent instruction files that must not be committed, by file name.
const forbiddenAgentFileNames = {
  'CLAUDE.md',
  'CLAUDE.local.md',
  'GEMINI.md',
  '.cursorrules',
  '.windsurfrules',
  '.clinerules',
};

/// Agent paths that must not be committed, by path prefix from the root.
const forbiddenAgentPathPrefixes = [
  '.cursor/',
  '.windsurf/',
  '.clinerules/',
  '.github/copilot-instructions.md',
];

/// The only path under `.claude/` that may be committed.
const allowedClaudePath = '.claude/skills';

const _summaryStart = '<!-- guide-summary:start -->';
const _summaryEnd = '<!-- guide-summary:end -->';

/// A guideline parsed from an area file.
class Guideline {
  const Guideline({
    required this.file,
    required this.line,
    required this.keyword,
    required this.title,
    required this.id,
    required this.status,
    required this.enforcedBy,
  });

  /// The area file's name, for example `riverpod.md`.
  final String file;
  final int line;
  final String keyword;

  /// The heading text after the keyword, without the id.
  final String title;
  final String id;
  final String status;
  final List<String> enforcedBy;
}

/// Checks docs/guide/ under [root] and the agent files in [trackedFiles].
class GuideLinter {
  GuideLinter(this.root, {required this.trackedFiles});

  final Directory root;

  /// Repository-relative paths of committed files, as `git ls-files` prints.
  final List<String> trackedFiles;

  /// The guidelines found by the last [run].
  final List<Guideline> guidelines = [];

  final List<String> _problems = [];

  static final _headingPattern = RegExp(r'^### (.*)$');
  static final _guidelinePattern = RegExp(
    r"^(DO|DON'T|PREFER|AVOID|CONSIDER) (.+)$",
  );
  static final _anchorPattern = RegExp(r'^<a id="([^"]*)"></a>$');
  static final _idPattern = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)+$');
  static final _metaPattern = RegExp(
    r'^Status: (\S+) · Enforced by: (.+?) · Source: (.+)$',
  );
  static final _linkPattern = RegExp(
    r'\]\(\s*<?([^)\s>]+)>?(\s+"[^"]*")?\s*\)',
  );
  static final _referencePattern = RegExp(
    r'^\s{0,3}\[[^\]]+\]:\s*<?(\S+?)>?(\s|$)',
  );
  static final _lintCodePattern = RegExp(r"LintCode\(\s*'([a-z0-9_]+)'");

  Directory get _guideDir => Directory(_join(root.path, 'docs/guide'));

  /// Runs every check and returns the problems found, one line each.
  ///
  /// With [fix], a stale summary in the guide's README is rewritten
  /// instead of reported.
  List<String> run({bool fix = false}) {
    guidelines.clear();
    _problems.clear();
    if (!_guideDir.existsSync()) {
      _problems.add('docs/guide/ is missing');
      return List.of(_problems);
    }
    final files = _guideFiles();
    for (final file in files) {
      final name = _basename(file.path);
      if (name == 'README.md' || name == 'lessons.md') continue;
      _parseArea(name, file.readAsLinesSync());
    }
    _checkIds();
    _checkEnforcement();
    for (final file in files) {
      _checkLinks(file);
    }
    _checkSummary(fix: fix);
    _checkAgentFiles();
    return List.of(_problems);
  }

  List<File> _guideFiles() {
    final files = _guideDir
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.md'))
        .toList();
    files.sort((a, b) => a.path.compareTo(b.path));
    return files;
  }

  void _parseArea(String file, List<String> lines) {
    final fence = _Fence();
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (fence.skip(line)) continue;
      final heading = _headingPattern.firstMatch(line);
      if (heading == null) continue;
      final where = 'docs/guide/$file:${i + 1}';
      final match = _guidelinePattern.firstMatch(heading.group(1)!.trim());
      if (match == null) {
        _problems.add(
          '$where: a ### heading must be a guideline: '
          '"### <${guidelineKeywords.join('|')}> <rule>."',
        );
        continue;
      }
      final anchor = i == 0 ? null : _anchorPattern.firstMatch(lines[i - 1]);
      if (anchor == null) {
        _problems.add(
          '$where: the line before a guideline heading must be its id: '
          '<a id="area-rule-name"></a>',
        );
        continue;
      }
      final meta = _metaLine(lines, i + 1);
      final metaMatch = meta == null ? null : _metaPattern.firstMatch(meta);
      if (metaMatch == null) {
        _problems.add(
          '$where: the first line after a guideline heading must be '
          '"Status: <status> · Enforced by: <checks> · Source: <source>"',
        );
        continue;
      }
      guidelines.add(
        Guideline(
          file: file,
          line: i + 1,
          keyword: match.group(1)!,
          title: match.group(2)!,
          id: anchor.group(1)!,
          status: metaMatch.group(1)!,
          enforcedBy: metaMatch
              .group(2)!
              .split(',')
              .map((check) => check.trim())
              .where((check) => check.isNotEmpty)
              .toList(),
        ),
      );
    }
  }

  String? _metaLine(List<String> lines, int from) {
    for (var i = from; i < lines.length; i++) {
      if (lines[i].trim().isNotEmpty) return lines[i].trim();
    }
    return null;
  }

  void _checkIds() {
    final seen = <String, Guideline>{};
    for (final guideline in guidelines) {
      final where = 'docs/guide/${guideline.file}:${guideline.line}';
      if (!_idPattern.hasMatch(guideline.id)) {
        _problems.add(
          '$where: id "${guideline.id}" must be lowercase words joined by '
          '"-", starting with an area prefix, for example "arch-layer-imports"',
        );
      }
      final first = seen[guideline.id];
      if (first != null) {
        _problems.add(
          '$where: id "${guideline.id}" is already used at '
          'docs/guide/${first.file}:${first.line}',
        );
      } else {
        seen[guideline.id] = guideline;
      }
    }
  }

  void _checkEnforcement() {
    final guardianRules = _guardianRuleNames();
    for (final guideline in guidelines) {
      final where = 'docs/guide/${guideline.file}:${guideline.line}';
      if (!guidelineStatuses.contains(guideline.status)) {
        _problems.add(
          '$where: status "${guideline.status}" must be one of '
          '${guidelineStatuses.join(', ')}',
        );
      }
      if (guideline.enforcedBy.isEmpty) {
        _problems.add('$where: "Enforced by" names no check');
        continue;
      }
      for (final check in guideline.enforcedBy) {
        final problem = _checkProblem(check, guardianRules);
        if (problem != null) _problems.add('$where: $problem');
      }
      final machineChecked = guideline.enforcedBy.any(
        (check) => check != 'review',
      );
      if (guideline.status == 'enforced' && !machineChecked) {
        _problems.add(
          '$where: an enforced guideline must name a check other than review',
        );
      }
    }
  }

  String? _checkProblem(String check, Set<String> guardianRules) {
    if (check == 'review') return null;
    if (check == 'tool/check') {
      return File(_join(root.path, 'tool/check.dart')).existsSync()
          ? null
          : 'tool/check.dart does not exist';
    }
    if (check.startsWith('flutter_guardian/')) {
      final rule = check.substring('flutter_guardian/'.length);
      return guardianRules.contains(rule)
          ? null
          : 'flutter_guardian has no rule named "$rule"';
    }
    if (check.startsWith('dart/')) {
      final lint = check.substring('dart/'.length);
      return _enabledDartLints().contains(lint)
          ? null
          : 'Dart lint "$lint" is not listed under linter: rules: in '
                'analysis_options.yaml';
    }
    if (check.startsWith('test/')) {
      return File(_join(root.path, check)).existsSync()
          ? null
          : 'test file "$check" does not exist';
    }
    return '"$check" must be review, tool/check, flutter_guardian/<rule>, '
        'dart/<lint> or test/<path>';
  }

  /// Lints listed under `linter: rules:` in analysis_options.yaml.
  ///
  /// Only explicitly listed lints count, because a lint that is only
  /// inherited from an included set can be turned off without a trace.
  Set<String> _enabledDartLints() {
    final file = File(_join(root.path, 'analysis_options.yaml'));
    if (!file.existsSync()) return const {};
    final lints = <String>{};
    var inLinter = false;
    var inRules = false;
    for (final line in file.readAsLinesSync()) {
      if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
      final indent = line.length - line.trimLeft().length;
      if (indent == 0) {
        inLinter = line.startsWith('linter:');
        inRules = false;
        continue;
      }
      if (!inLinter) continue;
      final trimmed = line.trim();
      if (trimmed == 'rules:') {
        inRules = true;
        continue;
      }
      if (!inRules) continue;
      final item = RegExp(r'^-\s*([a-z0-9_]+)').firstMatch(trimmed);
      final entry = RegExp(r'^([a-z0-9_]+):\s*true').firstMatch(trimmed);
      final name = (item ?? entry)?.group(1);
      if (name != null) lints.add(name);
    }
    return lints;
  }

  Set<String> _guardianRuleNames() {
    final dir = Directory(_join(root.path, 'packages/flutter_guardian/lib'));
    if (!dir.existsSync()) return const {};
    final names = <String>{};
    for (final file in dir.listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      for (final match in _lintCodePattern.allMatches(
        file.readAsStringSync(),
      )) {
        names.add(match.group(1)!);
      }
    }
    return names;
  }

  void _checkLinks(File file) {
    final name = _basename(file.path);
    final lines = file.readAsLinesSync();
    final fence = _Fence();
    for (var i = 0; i < lines.length; i++) {
      if (fence.skip(lines[i])) continue;
      final targets = [
        for (final match in _linkPattern.allMatches(lines[i])) match.group(1)!,
        ?_referencePattern.firstMatch(lines[i])?.group(1),
      ];
      for (final target in targets) {
        final problem = _linkProblem(file, target);
        if (problem != null) {
          _problems.add('docs/guide/$name:${i + 1}: $problem');
        }
      }
    }
  }

  String? _linkProblem(File from, String target) {
    if (target.contains('://') || target.startsWith('mailto:')) return null;
    final hash = target.indexOf('#');
    final path = hash == -1 ? target : target.substring(0, hash);
    final anchor = hash == -1 ? null : target.substring(hash + 1);
    final decoded = _decode(path);
    final targetFile = decoded.isEmpty
        ? from
        : decoded.startsWith('/')
        ? File(_join(root.path, decoded.substring(1)))
        : File(_join(from.parent.path, decoded));
    if (!targetFile.existsSync() && !Directory(targetFile.path).existsSync()) {
      return 'link target "$path" does not exist';
    }
    if (anchor == null || !targetFile.path.endsWith('.md')) return null;
    if (!targetFile.existsSync()) return null;
    if (_anchors(targetFile).contains(_decode(anchor))) {
      return null;
    }
    return 'link anchor "#$anchor" does not exist in '
        '${_basename(targetFile.path)}';
  }

  /// The fragments a link into [file] may use: explicit `<a id>` anchors
  /// and the anchors GitHub generates for headings, with its `-1`, `-2`
  /// suffixes for repeated headings.
  Set<String> _anchors(File file) {
    final anchors = <String>{};
    final slugCounts = <String, int>{};
    final fence = _Fence();
    for (final line in file.readAsLinesSync()) {
      if (fence.skip(line)) continue;
      final explicit = _anchorPattern.firstMatch(line.trim());
      if (explicit != null) anchors.add(explicit.group(1)!);
      final heading = RegExp(r'^ {0,3}#{1,6}\s+(.*?)\s*#*\s*$')
          .firstMatch(line);
      if (heading == null) continue;
      final slug = _slug(heading.group(1)!);
      final count = slugCounts[slug] ?? 0;
      slugCounts[slug] = count + 1;
      anchors.add(count == 0 ? slug : '$slug-$count');
    }
    return anchors;
  }

  void _checkSummary({required bool fix}) {
    final readme = File(_join(_guideDir.path, 'README.md'));
    if (!readme.existsSync()) {
      _problems.add('docs/guide/README.md is missing');
      return;
    }
    final text = readme.readAsStringSync();
    final start = text.indexOf(_summaryStart);
    final end = text.indexOf(_summaryEnd);
    if (start == -1 || end == -1 || end < start) {
      _problems.add(
        'docs/guide/README.md must contain the $_summaryStart and '
        '$_summaryEnd markers',
      );
      return;
    }
    final expected = '$_summaryStart\n${summaryTable()}$_summaryEnd';
    final actual = text.substring(start, end + _summaryEnd.length);
    if (actual == expected) return;
    if (fix) {
      readme.writeAsStringSync(
        text.replaceRange(start, end + _summaryEnd.length, expected),
      );
    } else {
      _problems.add(
        'docs/guide/README.md: the summary is out of date; run '
        'dart run tool/guide_lint.dart --fix',
      );
    }
  }

  /// The generated summary of [guidelines], one row each, retired last.
  String summaryTable() {
    if (guidelines.isEmpty) return '_No guidelines yet._\n';
    final rows = List.of(guidelines)
      ..sort((a, b) {
        final retired = (a.status == 'retired' ? 1 : 0).compareTo(
          b.status == 'retired' ? 1 : 0,
        );
        if (retired != 0) return retired;
        final file = a.file.compareTo(b.file);
        return file != 0 ? file : a.line.compareTo(b.line);
      });
    final buffer = StringBuffer()
      ..writeln('| Guideline | Area | Status | Enforced by |')
      ..writeln('| --- | --- | --- | --- |');
    for (final guideline in rows) {
      final area = guideline.file.replaceFirst(RegExp(r'\.md$'), '');
      final title = '${guideline.keyword} ${guideline.title}'.replaceAll(
        '|',
        r'\|',
      );
      buffer.writeln(
        '| [$title](${guideline.file}#${guideline.id}) | $area | '
        '${guideline.status} | ${guideline.enforcedBy.join(', ')} |',
      );
    }
    return buffer.toString();
  }

  void _checkAgentFiles() {
    for (final path in trackedFiles) {
      final name = _basename(path);
      final forbidden =
          forbiddenAgentFileNames.contains(name) ||
          forbiddenAgentPathPrefixes.any(path.startsWith) ||
          (path.startsWith('.claude/') && path != allowedClaudePath);
      if (forbidden) {
        _problems.add(
          '$path: agent files other than AGENTS.md and skills are not '
          'committed; see docs/guide/README.md#agent-files',
        );
      }
    }
  }
}

/// Tracks fenced code blocks, so their contents are not read as Markdown.
///
/// A fence closes only on a line of the same character, at least as long
/// as the line that opened it, so a ```` block can hold ``` examples.
class _Fence {
  String? _open;

  /// Whether [line] is a fence line or inside a fenced block.
  bool skip(String line) {
    final match = RegExp(r'^ {0,3}(`{3,}|~{3,})(.*)$').firstMatch(line);
    final open = _open;
    if (open == null) {
      if (match == null) return false;
      _open = match.group(1);
      return true;
    }
    if (match != null &&
        match.group(1)![0] == open[0] &&
        match.group(1)!.length >= open.length &&
        match.group(2)!.trim().isEmpty) {
      _open = null;
    }
    return true;
  }
}

String _basename(String path) => path.replaceAll(r'\', '/').split('/').last;

String _join(String a, String b) => a.endsWith('/') ? '$a$b' : '$a/$b';

/// Decodes %-escapes in a link, leaving text that has none as it is.
String _decode(String text) {
  if (!text.contains('%')) return text;
  try {
    return Uri.decodeComponent(text);
  } on ArgumentError {
    return text;
  }
}

/// The anchor GitHub generates for a Markdown heading.
String _slug(String heading) => heading
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}\p{M} _-]', unicode: true), '')
    .replaceAll(' ', '-');
