import 'package:chopper/chopper.dart' hide JsonConverter;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/authentication/unauthorized_api_response.dart';
import 'package:vialer/data/API/util.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/voipgrid/rate_limit_reached_event.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';

import '../../mocks.dart';
import '../../test_factory.dart';
import '../../utils/dependency_locator.dart';

void main() {
  final baseUri = Uri.parse('https://api.example.com');

  late List<http.Request> sent;

  ChopperClient createClient(
    List<Interceptor> interceptors, {
    int statusCode = 200,
    String body = '{}',
    Converter? converter,
  }) => ChopperClient(
    baseUrl: baseUri,
    client: MockClient((request) async {
      sent.add(request);
      return http.Response(body, statusCode, request: request);
    }),
    interceptors: interceptors,
    converter: converter,
  );

  Future<Response<dynamic>> send(
    ChopperClient client,
    String path, {
    Map<String, String> headers = const {},
    Map<String, dynamic>? parameters,
    Uri? base,
  }) => client.send<dynamic, dynamic>(
    Request(
      'GET',
      Uri.parse(path),
      base ?? baseUri,
      headers: headers,
      parameters: parameters,
    ),
  );

  setUp(() => sent = []);

  group(AuthorizationInterceptor, () {
    final user = TestFactory.user(email: 'user@example.com', token: 'abc');

    String? authorizationOf(http.Request request) =>
        request.headers['Authorization'];

    test('uses legacy auth for paths without a v2 segment', () async {
      await send(
        createClient([AuthorizationInterceptor(user: user)]),
        '/api/permission/systemuser/profile',
      );

      expect(authorizationOf(sent.single), 'Token user@example.com:abc');
    });

    test('uses bearer auth for paths with a v2 segment', () async {
      await send(
        createClient([AuthorizationInterceptor(user: user)]),
        '/api/v2/call/personalized',
      );

      expect(authorizationOf(sent.single), 'Bearer abc');
    });

    test('only treats an exact v2 segment as modern', () async {
      await send(
        createClient([AuthorizationInterceptor(user: user)]),
        '/api/v20/something/v2x',
      );

      expect(authorizationOf(sent.single), 'Token user@example.com:abc');
    });

    test('uses legacy auth for forced legacy paths', () async {
      await send(
        createClient([
          AuthorizationInterceptor(
            user: user,
            forcedLegacyAuthPaths: const ['v2/password'],
          ),
        ]),
        '/api/v2/password',
      );

      expect(authorizationOf(sent.single), 'Token user@example.com:abc');
    });

    test('always uses bearer auth when only modern auth is allowed', () async {
      await send(
        createClient([
          AuthorizationInterceptor(
            user: user,
            onlyModernAuth: true,
            forcedLegacyAuthPaths: const ['legacy'],
          ),
        ]),
        '/legacy/clients',
      );

      expect(authorizationOf(sent.single), 'Bearer abc');
    });

    test('keeps an existing authorization header', () async {
      await send(
        createClient([AuthorizationInterceptor(user: user)]),
        '/api/v2/call/personalized',
        headers: {'Authorization': 'Token other@example.com:xyz'},
      );

      expect(authorizationOf(sent.single), 'Token other@example.com:xyz');
    });

    test('keeps other headers', () async {
      await send(
        createClient([AuthorizationInterceptor(user: user)]),
        '/api/v2/call/personalized',
        headers: {'Accept': 'application/json;version=2'},
      );

      expect(sent.single.headers['Accept'], 'application/json;version=2');
      expect(authorizationOf(sent.single), 'Bearer abc');
    });

    test('uses the stored user when none is passed', () async {
      final storage = registerMock<StorageRepository>(MockStorageRepository());
      when(storage.user).thenReturn(user);

      await send(
        createClient([const AuthorizationInterceptor()]),
        '/api/v2/user/details',
      );

      expect(authorizationOf(sent.single), 'Bearer abc');
    });

    test('adds no authorization when no user is stored', () async {
      registerMock<StorageRepository>(MockStorageRepository());

      await send(
        createClient([const AuthorizationInterceptor()]),
        '/api/v2/user/details',
      );

      expect(sent.single.headers.containsKey('Authorization'), isFalse);
    });
  });

  group(TrailingSlashRequestInterceptor, () {
    for (final path in [
      '/api/permission/apitoken',
      '/api/permission/mobile_number',
      '/api/permission/password_reset',
      '/api/mobile/profile',
    ]) {
      test('appends a trailing slash to $path', () async {
        await send(createClient([TrailingSlashRequestInterceptor()]), path);

        expect(sent.single.url.path, '$path/');
      });
    }

    test('appends a trailing slash to selected user destinations', () async {
      await send(
        createClient([TrailingSlashRequestInterceptor()]),
        '/api/selecteduserdestination/123',
      );

      expect(sent.single.url.path, '/api/selecteduserdestination/123/');
    });

    test('leaves other urls untouched', () async {
      await send(
        createClient([TrailingSlashRequestInterceptor()]),
        '/api/v2/password',
      );

      expect(sent.single.url.path, '/api/v2/password');
    });

    test('only matches full legacy paths, not prefixes', () async {
      await send(
        createClient([TrailingSlashRequestInterceptor()]),
        '/api/mobile/profile/extra',
      );

      expect(sent.single.url.path, '/api/mobile/profile/extra');
    });

    test('keeps query parameters', () async {
      await send(
        createClient([TrailingSlashRequestInterceptor()]),
        '/api/mobile/profile',
        parameters: {'a': 'b'},
      );

      expect(sent.single.url.path, '/api/mobile/profile/');
      expect(sent.single.url.queryParameters, {'a': 'b'});
    });
  });

  group(PreventAppendingTrailingSlashInterceptor, () {
    test('removes the slash appended for an empty path', () async {
      await send(
        createClient([PreventAppendingTrailingSlashInterceptor()]),
        '',
        base: Uri.parse('https://api.example.com/contacts'),
      );

      expect(sent.single.url.toString(), 'https://api.example.com/contacts');
    });

    test('removes the slash before query parameters', () async {
      await send(
        createClient([PreventAppendingTrailingSlashInterceptor()]),
        '',
        base: Uri.parse('https://api.example.com/contacts'),
        parameters: {'page': 2},
      );

      expect(
        sent.single.url.toString(),
        'https://api.example.com/contacts?page=2',
      );
    });

    test('leaves paths without a trailing slash untouched', () async {
      await send(
        createClient([PreventAppendingTrailingSlashInterceptor()]),
        '/contacts/123',
      );

      expect(
        sent.single.url.toString(),
        'https://api.example.com/contacts/123',
      );
    });
  });

  group(UnauthorizedResponseInterceptor, () {
    late List<EventBusEvent> events;

    setUp(() {
      events = [];
      registerEventBus().stream.listen(events.add);
    });

    test('broadcasts an event for a 401 response', () async {
      final response = await send(
        createClient([UnauthorizedResponseInterceptor()], statusCode: 401),
        '/api/v2/user/details',
      );
      await pumpEventQueue();

      expect(response.statusCode, 401);
      expect(events, [
        const UnauthorizedApiResponseEvent(
          url: 'https://api.example.com/api/v2/user/details',
          statusCode: 401,
        ),
      ]);
    });

    for (final statusCode in [200, 403, 404, 500]) {
      test('does not broadcast for a $statusCode response', () async {
        await send(
          createClient(
            [UnauthorizedResponseInterceptor()],
            statusCode: statusCode,
          ),
          '/api/v2/user/details',
        );
        await pumpEventQueue();

        expect(events, isEmpty);
      });
    }

    test('broadcasts for custom unauthorized status codes', () async {
      await send(
        createClient(
          [
            UnauthorizedResponseInterceptor(
              unauthorizedStatusCodes: const [401, 403],
            ),
          ],
          statusCode: 403,
        ),
        '/status',
      );
      await pumpEventQueue();

      expect(events.single, isA<UnauthorizedApiResponseEvent>());
    });
  });

  group(RateLimitReachedInterceptor, () {
    late List<EventBusEvent> events;

    setUp(() {
      events = [];
      registerEventBus().stream.listen(events.add);
    });

    test('broadcasts an event for a 429 response', () async {
      final before = DateTime.now();

      await send(
        createClient([RateLimitReachedInterceptor()], statusCode: 429),
        '/api/v2/call/personalized',
      );
      await pumpEventQueue();

      final event = events.single as RateLimitReachedEvent;
      expect(event.url, 'https://api.example.com/api/v2/call/personalized');
      expect(event.hitLimitAt.isBefore(before), isFalse);
    });

    for (final statusCode in [200, 401, 503]) {
      test('does not broadcast for a $statusCode response', () async {
        await send(
          createClient([RateLimitReachedInterceptor()], statusCode: statusCode),
          '/api/v2/call/personalized',
        );
        await pumpEventQueue();

        expect(events, isEmpty);
      });
    }
  });

  group(JsonConverter, () {
    Future<Response<Map<String, dynamic>>> sendJson(String body) =>
        createClient(
          const [],
          body: body,
          converter: JsonConverter(),
        ).send<Map<String, dynamic>, Map<String, dynamic>>(
          Request('GET', Uri.parse('/json'), baseUri),
        );

    test('decodes a json body', () async {
      final response = await sendJson('{"id": 1, "items": ["a"]}');

      expect(response.body, {
        'id': 1,
        'items': ['a'],
      });
    });

    test('turns an empty body into an empty map', () async {
      final response = await sendJson('');

      expect(response.body, <String, dynamic>{});
    });
  });
}
