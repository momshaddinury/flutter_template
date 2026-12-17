// Makes a copy of the template yours: renames the Dart package, the
// Android application id, the iOS bundle id and the name shown under the
// app icon. It reads the current values from the project, so it can be
// run again later with new ones.
//
//   dart run tool/setup.dart --name shop_app --org com.example
//   dart run tool/setup.dart --name shop_app --org com.example \
//       --display-name "Shop"
import 'dart:io';

const _usage = '''
Usage: dart run tool/setup.dart --name <package_name> --org <org.id>
                                [--display-name "<App Name>"]

  --name          Dart package name: lowercase letters, digits and
                  underscores, starting with a letter. Example: shop_app
  --org           Reverse domain of the owner. Example: com.example
  --display-name  Name shown under the app icon. Defaults to the package
                  name in title case: shop_app becomes "Shop App".
''';

Future<void> main(List<String> arguments) async {
  try {
    final names = AppNames.parse(arguments);
    final changed = renameApp(Directory.current, names);
    stdout.writeln('Changed ${changed.length} files:');
    for (final path in changed) {
      stdout.writeln('  $path');
    }
    stdout.writeln('''

Next:
  flutter pub get
  dart run tool/check.dart

Still yours to change by hand: the description in pubspec.yaml, the app
title in the other languages (lib/src/core/localization), the README and
the LICENSE.''');
  } on SetupException catch (e) {
    stderr.writeln('${e.message}\n\n$_usage');
    exit(64);
  }
}

/// A problem with the arguments or the project that the user can fix.
final class SetupException implements Exception {
  const SetupException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The names an app goes by, all derived from three inputs.
final class AppNames {
  const AppNames({
    required this.packageName,
    required this.org,
    required this.displayName,
  });

  /// Reads `--name`, `--org` and `--display-name`, as `--key value` or
  /// `--key=value`.
  factory AppNames.parse(List<String> arguments) {
    final values = <String, String>{};
    for (var i = 0; i < arguments.length; i++) {
      final argument = arguments[i];
      if (!argument.startsWith('--')) {
        throw SetupException('Unexpected argument "$argument".');
      }
      final equals = argument.indexOf('=');
      if (equals != -1) {
        values[argument.substring(2, equals)] = argument.substring(equals + 1);
      } else if (i + 1 < arguments.length) {
        values[argument.substring(2)] = arguments[++i];
      } else {
        throw SetupException('Missing a value for "$argument".');
      }
    }

    const known = {'name', 'org', 'display-name'};
    final unknown = values.keys.where((key) => !known.contains(key));
    if (unknown.isNotEmpty) {
      throw SetupException('Unknown option "--${unknown.first}".');
    }

    final packageName = values['name'];
    final org = values['org'];
    if (packageName == null || org == null) {
      throw const SetupException('Both --name and --org are required.');
    }
    if (!_packageNamePattern.hasMatch(packageName)) {
      throw SetupException(
        '"$packageName" is not a valid package name. Use lowercase '
        'letters, digits and underscores, starting with a letter.',
      );
    }
    if (!_orgPattern.hasMatch(org)) {
      throw SetupException(
        '"$org" is not a valid org. Use a reverse domain such as '
        'com.example.',
      );
    }

    return AppNames(
      packageName: packageName,
      org: org,
      displayName: values['display-name'] ?? _titleCase(packageName),
    );
  }

  static final _packageNamePattern = RegExp(r'^[a-z][a-z0-9_]*$');
  static final _orgPattern = RegExp(r'^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$');

  final String packageName;
  final String org;
  final String displayName;

  /// Android keeps the underscores: `com.example.shop_app`.
  String get androidId => '$org.$packageName';

  /// A bundle id may not hold an underscore, so iOS takes camel case:
  /// `com.example.shopApp`.
  String get iosId => '$org.${_camelCase(packageName)}';

  static String _titleCase(String packageName) {
    return packageName
        .split('_')
        .where((word) => word.isNotEmpty)
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  static String _camelCase(String packageName) {
    final title = _titleCase(packageName).replaceAll(' ', '');

    return title[0].toLowerCase() + title.substring(1);
  }
}

/// Renames the app under [root] to [names] and returns the paths of the
/// files it changed, relative to [root].
///
/// Throws a [SetupException] when [root] does not look like this
/// template, before anything is written.
List<String> renameApp(Directory root, AppNames names) {
  File file(String path) => File('${root.path}/$path');

  final pubspec = file('pubspec.yaml');
  final gradle = file('android/app/build.gradle.kts');
  final xcodeProject = file('ios/Runner.xcodeproj/project.pbxproj');
  for (final required in [pubspec, gradle, xcodeProject]) {
    if (!required.existsSync()) {
      throw SetupException(
        'Cannot find ${required.path}. Run this from the project root.',
      );
    }
  }

  final oldPackageName = _find(
    pubspec,
    RegExp(r'^name: (\S+)', multiLine: true),
  );
  final oldAndroidId = _find(gradle, RegExp(r'applicationId = "([^"]+)"'));
  final oldIosId = _find(
    xcodeProject,
    RegExp(r'PRODUCT_BUNDLE_IDENTIFIER = ([\w.]+?)(?:\.RunnerTests)?;'),
  );

  final changed = <String>[];
  void rewrite(String path, String Function(String content) change) {
    final target = file(path);
    if (!target.existsSync()) return;
    final before = target.readAsStringSync();
    final after = change(before);
    if (after == before) return;
    target.writeAsStringSync(after);
    changed.add(path);
  }

  rewrite('pubspec.yaml', (content) {
    return content.replaceFirst(
      RegExp(r'^name: \S+', multiLine: true),
      'name: ${names.packageName}',
    );
  });

  for (final folder in ['lib', 'test', 'tool']) {
    final directory = Directory('${root.path}/$folder');
    if (!directory.existsSync()) continue;
    final dartFiles = directory
        .listSync(recursive: true)
        .whereType<File>()
        .where((entry) => entry.path.endsWith('.dart'));
    for (final dartFile in dartFiles) {
      rewrite(dartFile.path.substring(root.path.length + 1), (content) {
        return content.replaceAll(
          'package:$oldPackageName/',
          'package:${names.packageName}/',
        );
      });
    }
  }

  rewrite('android/app/build.gradle.kts', (content) {
    return content.replaceAll('"$oldAndroidId"', '"${names.androidId}"');
  });
  rewrite('android/app/src/main/AndroidManifest.xml', (content) {
    return content.replaceFirst(
      RegExp('android:label="[^"]*"'),
      'android:label="${_xml(names.displayName)}"',
    );
  });
  changed.addAll(_moveKotlinSources(root, oldAndroidId, names.androidId));

  rewrite('ios/Runner.xcodeproj/project.pbxproj', (content) {
    return content.replaceAllMapped(
      RegExp('PRODUCT_BUNDLE_IDENTIFIER = ${RegExp.escape(oldIosId)}\\b'),
      (_) => 'PRODUCT_BUNDLE_IDENTIFIER = ${names.iosId}',
    );
  });
  rewrite('ios/Runner/Info.plist', (content) {
    return content
        .replaceFirstMapped(
          RegExp(r'(<key>CFBundleDisplayName</key>\s*<string>)[^<]*'),
          (match) => '${match[1]}${_xml(names.displayName)}',
        )
        .replaceFirstMapped(
          RegExp(r'(<key>CFBundleName</key>\s*<string>)[^<]*'),
          (match) => '${match[1]}${names.packageName}',
        );
  });

  rewrite('lib/src/core/localization/intl_en.arb', (content) {
    return content.replaceFirstMapped(
      RegExp(r'("appTitle": ")[^"]*'),
      (match) => '${match[1]}${names.displayName.replaceAll('"', r'\"')}',
    );
  });

  return changed;
}

String _find(File file, RegExp pattern) {
  final match = pattern.firstMatch(file.readAsStringSync());
  if (match == null) {
    throw SetupException(
      'Cannot read the current name from ${file.path}. '
      'It does not look like this template.',
    );
  }

  return match[1]!;
}

String _xml(String text) {
  return text
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('"', '&quot;');
}

/// Kotlin sources live in a folder named after their package, so a new
/// application id moves them. Returns the new paths, relative to [root].
List<String> _moveKotlinSources(Directory root, String oldId, String newId) {
  if (oldId == newId) return const [];

  const sourceRoot = 'android/app/src/main/kotlin';
  final oldFolder = Directory(
    '${root.path}/$sourceRoot/${oldId.replaceAll('.', '/')}',
  );
  if (!oldFolder.existsSync()) return const [];

  final newPath = '$sourceRoot/${newId.replaceAll('.', '/')}';
  final newFolder = Directory('${root.path}/$newPath')
    ..createSync(recursive: true);
  final moved = <String>[];
  for (final source in oldFolder.listSync().whereType<File>()) {
    final name = source.uri.pathSegments.last;
    final content = source.readAsStringSync().replaceFirst(
      'package $oldId',
      'package $newId',
    );
    File('${newFolder.path}/$name').writeAsStringSync(content);
    source.deleteSync();
    moved.add('$newPath/$name');
  }

  // Remove the folders the move left empty, up to the source root.
  var folder = oldFolder;
  while (folder.path != '${root.path}/$sourceRoot' &&
      folder.existsSync() &&
      folder.listSync().isEmpty) {
    folder.deleteSync();
    folder = folder.parent;
  }

  return moved;
}
