// Runs the checks CI runs, in the same order, and stops at the first
// failure. CI calls this file, so the two cannot drift apart.
//
//   dart run tool/check.dart
import 'dart:io';

/// One check: a label for the log and the command behind it.
typedef Step = ({String label, String executable, List<String> arguments});

// WHY: `dart analyze`, not `flutter analyze`. On Flutter 3.47 only
// `dart analyze` reports diagnostics from native analyzer plugins, so it
// is the command that runs the flutter_guardian rules.
const List<Step> steps = [
  (
    label: 'Check formatting',
    executable: 'dart',
    arguments: ['format', '--output=none', '--set-exit-if-changed', '.'],
  ),
  (
    label: 'Generate code',
    executable: 'dart',
    arguments: ['run', 'build_runner', 'build', '--delete-conflicting-outputs'],
  ),
  (
    label: 'Analyze (includes flutter_guardian rules)',
    executable: 'dart',
    arguments: ['analyze', '--fatal-infos'],
  ),
  (label: 'Test', executable: 'flutter', arguments: ['test']),
];

Future<void> main() async {
  for (final step in steps) {
    stdout.writeln('\n== ${step.label} ==');
    final process = await Process.start(
      step.executable,
      step.arguments,
      mode: ProcessStartMode.inheritStdio,
      // WHY: on Windows `dart` and `flutter` are .bat files, which only
      // a shell can start.
      runInShell: Platform.isWindows,
    );
    final code = await process.exitCode;
    if (code != 0) {
      stderr.writeln('\nFailed: ${step.label}');
      exit(code);
    }
  }
  stdout.writeln('\nAll checks passed.');
}
