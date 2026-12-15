import 'package:dio/dio.dart';
import 'package:flutter_template/src/core/base/result.dart';
import 'package:flutter_template/src/data/repositories/product_repository_impl.dart';
import 'package:flutter_template/src/data/services/network/rest_client.dart';
import 'package:flutter_template/src/domain/entities/paged.dart';
import 'package:flutter_template/src/domain/entities/product_entity.dart';
import 'package:flutter_template/src/domain/failures/business_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:retrofit/retrofit.dart';

import '../../core/base/fake_crash_reporter.dart';

class _FakeRestClient implements RestClient {
  Object? response;
  final List<({String query, int limit, int skip})> calls = [];

  @override
  Future<HttpResponse> searchProducts(
    String query,
    int limit,
    int skip,
    String select,
  ) async {
    calls.add((query: query, limit: limit, skip: skip));
    final body = response;
    if (body is Exception) throw body;
    final options = RequestOptions(path: '/products/search');

    return HttpResponse(
      body,
      Response(requestOptions: options, data: body, statusCode: 200),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, dynamic> _body({required int count, int skip = 0, int total = 50}) {
  return {
    'products': [
      for (var i = 0; i < count; i++)
        {
          'id': skip + i,
          'title': 'Product ${skip + i}',
          'category': 'misc',
          'price': 10,
          'thumbnail': 'https://example.com/$i.png',
        },
    ],
    'total': total,
    'skip': skip,
    'limit': ProductRepositoryImpl.pageSize,
  };
}

Paged<ProductEntity> _data(Result<Paged<ProductEntity>, BusinessFailure> r) =>
    (r as Success<Paged<ProductEntity>, BusinessFailure>).data;

final _offline = DioException.connectionError(
  requestOptions: RequestOptions(path: '/products/search'),
  reason: 'offline',
);

void main() {
  late _FakeRestClient remote;
  late ProductRepositoryImpl repository;

  setUp(() {
    remote = _FakeRestClient();
    repository = ProductRepositoryImpl(
      remote: remote,
      crashReporter: FakeCrashReporter(),
    );
  });

  test('the first page asks for offset 0, its next for offset 20', () async {
    remote.response = _body(count: 20);

    final first = _data(await repository.searchProducts('phone')());
    expect(first.items, hasLength(20));
    expect(first.items.first.price, 10.0);

    remote.response = _body(count: 20, skip: 20);
    final second = _data(await first.next!());

    expect(second.items.first.id, 20);
    expect(remote.calls, [
      (query: 'phone', limit: ProductRepositoryImpl.pageSize, skip: 0),
      (query: 'phone', limit: ProductRepositoryImpl.pageSize, skip: 20),
    ]);
  });

  test('the page reaching the total ends the list', () async {
    remote.response = _body(count: 10, total: 10);

    final page = _data(await repository.searchProducts('')());

    expect(page.next, isNull);
  });

  test('an empty page ends the list even if the total says more', () async {
    remote.response = _body(count: 0, total: 999);

    final page = _data(await repository.searchProducts('')());

    expect(page.next, isNull);
  });

  test('a network failure is a business failure', () async {
    remote.response = _offline;

    final result = await repository.searchProducts('')();

    expect((result as Error).error, isA<Unreachable>());
  });

  test('calling a failed page again retries the same offset', () async {
    remote.response = _body(count: 20);
    final next = _data(await repository.searchProducts('')()).next!;

    remote.response = _offline;
    expect(await next(), isA<Error>());
    remote.response = _body(count: 20, skip: 20);
    expect(await next(), isA<Success>());

    expect(remote.calls.map((call) => call.skip), [0, 20, 20]);
  });
}
