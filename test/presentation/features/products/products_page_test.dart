import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_template/src/core/base/result.dart';
import 'package:flutter_template/src/core/di/dependency_injection.dart';
import 'package:flutter_template/src/core/gen/l10n/app_localizations.dart';
import 'package:flutter_template/src/domain/entities/paged.dart';
import 'package:flutter_template/src/domain/entities/product_entity.dart';
import 'package:flutter_template/src/domain/failures/business_failure.dart';
import 'package:flutter_template/src/domain/repositories/product_repository.dart';
import 'package:flutter_template/src/presentation/core/theme/theme.dart';
import 'package:flutter_template/src/presentation/features/products/view/products_page.dart';
import 'package:flutter_test/flutter_test.dart';

/// Serves 20-item pages of a 60-item catalogue; [failNext] makes the next
/// request fail once.
class _FakeProductRepository implements ProductRepository {
  final List<int?> offsets = [];
  bool failNext = false;

  @override
  LoadPage<ProductEntity> searchProducts(String search) => _page(null);

  LoadPage<ProductEntity> _page(int? offset) => () async {
    offsets.add(offset);
    if (failNext) {
      failNext = false;
      return const Error(BusinessFailure.unreachable());
    }
    final start = offset ?? 0;
    final next = start + 20;

    return Success(
      Paged(
        items: [
          for (var id = start; id < next; id++)
            ProductEntity(
              id: id,
              title: 'Product $id',
              category: 'misc',
              price: 1,
              thumbnail: '',
            ),
        ],
        next: next < 60 ? _page(next) : null,
      ),
    );
  };
}

void main() {
  late _FakeProductRepository repository;

  Future<void> pumpPage(WidgetTester tester) async {
    repository = _FakeProductRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [productRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) =>
                Theme(data: context.lightTheme, child: const ProductsPage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // The search field has a Scrollable of its own.
  final list = find.descendant(
    of: find.byType(ListView),
    matching: find.byType(Scrollable),
  );

  Future<void> scrollUntilVisible(WidgetTester tester, String text) =>
      tester.scrollUntilVisible(find.text(text), 500, scrollable: list);

  Future<void> scrollToEnd(WidgetTester tester) async {
    await tester.fling(find.byType(ListView), const Offset(0, -3000), 3000);
    await tester.pump();
    await tester.pump();
  }

  testWidgets('scrolling loads each page once, then the end marker', (
    tester,
  ) async {
    await pumpPage(tester);
    expect(find.text('Product 0'), findsOneWidget);

    await scrollUntilVisible(tester, "You've seen every product.");

    expect(repository.offsets, [null, 20, 40]);
    expect(find.text('Product 59'), findsOneWidget);
  });

  testWidgets('a failed page offers a retry for the same offset', (
    tester,
  ) async {
    await pumpPage(tester);
    repository.failNext = true;

    await scrollToEnd(tester);
    await tester.pumpAndSettle();
    await scrollUntilVisible(tester, 'Try again');

    // Further scrolling does not re-fire the failed request.
    await scrollToEnd(tester);
    expect(repository.offsets, [null, 20]);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(repository.offsets, [null, 20, 20]);
    expect(find.text('Try again'), findsNothing);
  });
}
