import 'package:chopper/chopper.dart';
import 'package:http/http.dart' as http;
import 'package:mockito/mockito.dart';

/// A successful chopper [Response] as a service would return it after
/// conversion.
Response<T> successResponse<T>(
  T body, {
  int statusCode = 200,
  Map<String, String> headers = const {},
}) => Response(http.Response('', statusCode, headers: headers), body);

/// A failed chopper [Response], chopper puts the raw body in `error` when no
/// error converter is configured.
Response<T> errorResponse<T>(int statusCode, {String error = ''}) =>
    Response(http.Response(error, statusCode), null, error: error);

/// Mockito needs a dummy of every response type to stub service methods.
/// Mockito state is reset after each test, so call this in `setUp`.
void provideDummyResponses() {
  provideDummy<Response<Map<String, dynamic>>>(errorResponse(500));
  provideDummy<Response<List<dynamic>>>(errorResponse(500));
  provideDummy<Response<void>>(errorResponse(500));
  provideDummy<Response<dynamic>>(errorResponse(500));
}
