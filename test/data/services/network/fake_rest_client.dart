import 'package:dio/dio.dart';
import 'package:flutter_template/src/data/services/network/rest_client.dart';
import 'package:retrofit/retrofit.dart';

/// A [RestClient] that answers from memory. Each endpoint returns its
/// `...Body` field, or throws its `...Throws` field when that is set.
class FakeRestClient implements RestClient {
  Object? loginBody;
  Object? loginThrows;
  Object? currentUserBody;
  Object? currentUserThrows;

  /// The body of every login request, in order.
  final List<Map<String, dynamic>> loginRequests = [];

  @override
  Future<HttpResponse> login(Map<String, dynamic> request) async {
    loginRequests.add(request);
    if (loginThrows != null) throw loginThrows!;

    return _response(loginBody);
  }

  @override
  Future<HttpResponse> currentUser() async {
    if (currentUserThrows != null) throw currentUserThrows!;

    return _response(currentUserBody);
  }

  HttpResponse _response(Object? body) {
    return HttpResponse(body, Response(requestOptions: RequestOptions()));
  }
}

/// The error Dio raises when the server cannot be reached.
DioException connectionError() {
  return DioException(
    requestOptions: RequestOptions(),
    type: DioExceptionType.connectionError,
  );
}
