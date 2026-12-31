import 'package:material_ui/material_ui.dart';
import 'package:flutter_template/src/domain/entities/profile_entity.dart';
import 'package:flutter_template/src/presentation/core/theme/theme.dart';
import 'package:flutter_template/src/presentation/features/profile/widgets/profile_summary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const profile = ProfileEntity(
    username: 'emilys',
    email: 'emily.johnson@example.com',
    firstName: 'Emily',
    lastName: 'Johnson',
    imageUrl: 'https://example.com/emily.png',
  );

  Future<void> pumpSummary(WidgetTester tester, {required Size screen}) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // The test binding answers every image request with HTTP 400. The
    // avatar's failed load is expected here and is not what is under test,
    // so only that error is let through; a layout overflow still fails.
    final reportError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exception is NetworkImageLoadException) return;
      reportError?.call(details);
    };
    addTearDown(() => FlutterError.onError = reportError);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Theme(
            data: context.lightTheme,
            child: const Scaffold(body: ProfileSummary(profile: profile)),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  group('ProfileSummary', () {
    testWidgets('shows the name, username and email', (tester) async {
      await pumpSummary(tester, screen: const Size(400, 800));

      expect(find.text('Emily Johnson'), findsOneWidget);
      expect(find.text('emilys'), findsOneWidget);
      expect(find.text('emily.johnson@example.com'), findsOneWidget);
    });

    testWidgets('scrolls instead of overflowing on a short screen', (
      tester,
    ) async {
      await pumpSummary(tester, screen: const Size(400, 120));

      expect(tester.takeException(), isNull);

      await tester.drag(find.byType(ProfileSummary), const Offset(0, -300));
      await tester.pump();

      expect(find.text('emily.johnson@example.com').hitTestable(), findsOne);
    });
  });
}
