import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/business_insights/feature_announcements/feature_announcements_repository.dart';

import '../../../../mocks.dart';
import '../../chopper_responses.dart';

void main() {
  late MockFeatureAnnouncementsService service;
  late FeatureAnnouncementsRepository repository;

  setUp(() {
    provideDummyResponses();
    service = MockFeatureAnnouncementsService();
    repository = FeatureAnnouncementsRepository(service);
  });

  void stubHeaders(Map<String, String> headers) =>
      when(service.getUnreadAnnouncements()).thenAnswer(
        (_) async => successResponse<void>(null, headers: headers),
      );

  test('is true when there are unread announcements', () async {
    stubHeaders({'x-unread-announcements': '3'});

    expect(await repository.hasUnreadFeatureAnnouncements(), isTrue);
  });

  test('is false when there are no unread announcements', () async {
    stubHeaders({'x-unread-announcements': '0'});

    expect(await repository.hasUnreadFeatureAnnouncements(), isFalse);
  });

  test('is false without the header', () async {
    stubHeaders({});

    expect(await repository.hasUnreadFeatureAnnouncements(), isFalse);
  });

  test('is false for a header that is not a number', () async {
    stubHeaders({'x-unread-announcements': 'many'});

    expect(await repository.hasUnreadFeatureAnnouncements(), isFalse);
  });

  test('is false when the request fails', () async {
    when(
      service.getUnreadAnnouncements(),
    ).thenAnswer((_) async => errorResponse(500));

    expect(await repository.hasUnreadFeatureAnnouncements(), isFalse);
  });
}
