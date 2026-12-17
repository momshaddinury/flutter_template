import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/setup.dart';

void main() {
  late Directory root;

  void write(String path, String content) {
    File('${root.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
  }

  String read(String path) => File('${root.path}/$path').readAsStringSync();

  setUp(() {
    root = Directory.systemTemp.createTempSync('setup_test');
    write('pubspec.yaml', 'name: old_app\ndescription: "An app."\n');
    write('lib/main.dart', "import 'src/app.dart';\n");
    write(
      'test/app_test.dart',
      "import 'package:old_app/src/app.dart';\n"
          "import 'package:flutter_test/flutter_test.dart';\n",
    );
    write(
      'android/app/build.gradle.kts',
      'namespace = "com.old.old_app"\napplicationId = "com.old.old_app"\n',
    );
    write(
      'android/app/src/main/AndroidManifest.xml',
      '<application android:label="old_app" android:name="x">',
    );
    write(
      'android/app/src/main/kotlin/com/old/old_app/MainActivity.kt',
      'package com.old.old_app\n\nclass MainActivity\n',
    );
    write(
      'ios/Runner.xcodeproj/project.pbxproj',
      'PRODUCT_BUNDLE_IDENTIFIER = com.old.oldApp;\n'
          'PRODUCT_BUNDLE_IDENTIFIER = com.old.oldApp.RunnerTests;\n',
    );
    write(
      'ios/Runner/Info.plist',
      '<key>CFBundleDisplayName</key>\n<string>Old App</string>\n'
          '<key>CFBundleName</key>\n<string>old_app</string>\n',
    );
    write(
      'lib/src/core/localization/intl_en.arb',
      '{\n    "appTitle": "Old App",\n    "home": "Home"\n}\n',
    );
  });

  tearDown(() => root.deleteSync(recursive: true));

  group('AppNames.parse', () {
    test('derives the ids and the display name', () {
      final names = AppNames.parse(['--name', 'shop_app', '--org=com.example']);

      expect(names.androidId, 'com.example.shop_app');
      expect(names.iosId, 'com.example.shopApp');
      expect(names.displayName, 'Shop App');
    });

    test('refuses a name that is not a Dart package name', () {
      expect(
        () => AppNames.parse(['--name', 'Shop-App', '--org', 'com.example']),
        throwsA(isA<SetupException>()),
      );
    });

    test('refuses an org with one part, and a missing option', () {
      expect(
        () => AppNames.parse(['--name', 'shop_app', '--org', 'example']),
        throwsA(isA<SetupException>()),
      );
      expect(
        () => AppNames.parse(['--name', 'shop_app']),
        throwsA(isA<SetupException>()),
      );
    });
  });

  group('renameApp', () {
    const names = AppNames(
      packageName: 'shop_app',
      org: 'com.example',
      displayName: 'Shop & Go',
    );

    test('renames the Dart package and its imports', () {
      renameApp(root, names);

      expect(read('pubspec.yaml'), startsWith('name: shop_app\n'));
      expect(
        read('test/app_test.dart'),
        contains("import 'package:shop_app/src/app.dart';"),
      );
      expect(read('test/app_test.dart'), contains('package:flutter_test/'));
    });

    test('renames the Android id and moves the Kotlin sources', () {
      renameApp(root, names);

      expect(read('android/app/build.gradle.kts'), isNot(contains('com.old')));
      expect(
        read('android/app/build.gradle.kts'),
        contains('applicationId = "com.example.shop_app"'),
      );
      expect(
        read(
          'android/app/src/main/kotlin/com/example/shop_app/MainActivity.kt',
        ),
        startsWith('package com.example.shop_app\n'),
      );
      expect(
        Directory('${root.path}/android/app/src/main/kotlin/com/old')
            .existsSync(),
        isFalse,
      );
      expect(
        read('android/app/src/main/AndroidManifest.xml'),
        contains('android:label="Shop &amp; Go" android:name="x"'),
      );
    });

    test('renames the iOS bundle ids and keeps the test target suffix', () {
      renameApp(root, names);

      expect(
        read('ios/Runner.xcodeproj/project.pbxproj'),
        'PRODUCT_BUNDLE_IDENTIFIER = com.example.shopApp;\n'
        'PRODUCT_BUNDLE_IDENTIFIER = com.example.shopApp.RunnerTests;\n',
      );
      expect(
        read('ios/Runner/Info.plist'),
        '<key>CFBundleDisplayName</key>\n<string>Shop &amp; Go</string>\n'
        '<key>CFBundleName</key>\n<string>shop_app</string>\n',
      );
    });

    test('sets the English app title and leaves other strings', () {
      renameApp(root, names);

      expect(
        read('lib/src/core/localization/intl_en.arb'),
        '{\n    "appTitle": "Shop & Go",\n    "home": "Home"\n}\n',
      );
    });

    test('can run again with new names, and reports what it changed', () {
      renameApp(root, names);

      final changed = renameApp(
        root,
        const AppNames(
          packageName: 'store',
          org: 'dev.acme',
          displayName: 'Store',
        ),
      );

      expect(read('pubspec.yaml'), startsWith('name: store\n'));
      expect(
        read('ios/Runner.xcodeproj/project.pbxproj'),
        contains('= dev.acme.store.RunnerTests;'),
      );
      expect(
        changed,
        contains('android/app/src/main/kotlin/dev/acme/store/MainActivity.kt'),
      );
      expect(changed, isNot(contains('lib/main.dart')));
    });

    test('changes nothing when the project is not this template', () {
      File('${root.path}/android/app/build.gradle.kts').deleteSync();

      expect(() => renameApp(root, names), throwsA(isA<SetupException>()));
      expect(read('pubspec.yaml'), startsWith('name: old_app\n'));
    });
  });
}
