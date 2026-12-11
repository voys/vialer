import 'package:chopper/chopper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:vialer/data/models/voipgrid/voipgrid_api_resource_collector.dart';

Response<dynamic> _response(
  Object? body, {
  int statusCode = 200,
  Map<String, String> headers = const {},
}) => Response<dynamic>(http.Response('', statusCode, headers: headers), body);

Map<String, dynamic> _item(int id) => {'id': id};

int _deserialize(Map<String, dynamic> json) => json['id'] as int;

void main() {
  late List<int> requestedPages;

  Future<List<int>> collect(
    Response<dynamic> Function(int page) respond, {
    bool safe = true,
  }) => VoipgridApiResourceCollector(safe: safe).collect(
    requester: (page) async {
      requestedPages.add(page);
      return respond(page);
    },
    deserializer: _deserialize,
  );

  setUp(() => requestedPages = []);

  group('paginated responses', () {
    test('follows next until it is null', () async {
      final items = await collect(
        (page) => _response({
          'next': page < 3 ? 'https://example.com/?page=${page + 1}' : null,
          'items': [_item(page * 10), _item(page * 10 + 1)],
        }),
      );

      expect(items, [10, 11, 20, 21, 30, 31]);
      expect(requestedPages, [1, 2, 3]);
    });

    test('collects a single page', () async {
      final items = await collect(
        (_) => _response({
          'next': null,
          'items': [_item(1)],
        }),
      );

      expect(items, [1]);
      expect(requestedPages, [1]);
    });
  });

  group('link header responses', () {
    test('continues while the link header has a next link', () async {
      final items = await collect(
        (page) => _response(
          [_item(page)],
          headers: {
            'link': page < 2
                ? '<https://example.com/?page=2>; rel="next"'
                : '<https://example.com/?page=1>; rel="prev"',
          },
        ),
      );

      expect(items, [1, 2]);
      expect(requestedPages, [1, 2]);
    });
  });

  group('ambiguous responses', () {
    test('keeps requesting until a page is not found', () async {
      final items = await collect(
        (page) => page < 3
            ? _response([_item(page)])
            : _response(null, statusCode: 404),
      );

      expect(items, [1, 2]);
      expect(requestedPages, [1, 2, 3]);
    });
  });

  group('failures', () {
    test('returns nothing when the first page is not found', () async {
      expect(await collect((_) => _response(null, statusCode: 404)), isEmpty);
    });

    test('returns nothing when the first request fails', () async {
      expect(await collect((_) => _response(null, statusCode: 500)), isEmpty);
    });

    test('keeps the items collected before a request fails', () async {
      final items = await collect(
        (page) => page == 1
            ? _response({
                'next': '',
                'items': [_item(1)],
              })
            : _response(null, statusCode: 500),
      );

      expect(items, [1]);
    });
  });

  group('safe', () {
    test('stops after 20 pages', () async {
      final items = await collect((page) => _response([_item(page)]));

      expect(items, List.generate(20, (i) => i + 1));
      expect(requestedPages.last, 20);
    });

    test('fetches beyond 20 pages when not safe', () async {
      final items = await collect(
        (page) => page <= 25
            ? _response([_item(page)])
            : _response(null, statusCode: 404),
        safe: false,
      );

      expect(items, hasLength(25));
    });

    test('the safe constructor is safe', () {
      expect(VoipgridApiResourceCollector.safe().safe, isTrue);
    });
  });
}
