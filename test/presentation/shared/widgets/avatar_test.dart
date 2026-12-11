import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/widgets/avatar.dart';

import '../../../utils/widget_test_wrapper.dart';

void main() {
  group('initials', () {
    for (final (name, initials) in [
      ('Jan Jansen', 'JJ'),
      ('jan jansen', 'JJ'),
      ('Jan van der Berg', 'JB'),
      ('Jan', 'J'),
      ('Jan  Jansen', 'JJ'),
      ('Élodie Ödegaard', 'ÉÖ'),
    ]) {
      testWidgets('shows $initials for $name', (tester) async {
        await tester.pumpLocalizedWidget(Avatar(name: name));

        expect(find.text(initials), findsOneWidget);
      });
    }

    testWidgets('shows nothing for an empty name', (tester) async {
      await tester.pumpLocalizedWidget(const Avatar(name: ''));

      expect(find.text(''), findsOneWidget);
    });
  });

  group('fallback', () {
    testWidgets('is shown without a name or image', (tester) async {
      await tester.pumpLocalizedWidget(const Avatar(fallback: Text('#')));

      expect(find.text('#'), findsOneWidget);
    });

    testWidgets('is not shown when there is a name', (tester) async {
      await tester.pumpLocalizedWidget(
        const Avatar(name: 'Jan Jansen', fallback: Text('#')),
      );

      expect(find.text('#'), findsNothing);
      expect(find.text('JJ'), findsOneWidget);
    });

    testWidgets('can be forced even with a name', (tester) async {
      await tester.pumpLocalizedWidget(
        const Avatar(
          name: 'Jan Jansen',
          showFallback: true,
          fallback: Text('#'),
        ),
      );

      expect(find.text('#'), findsOneWidget);
      expect(find.text('JJ'), findsNothing);
    });

    testWidgets('can be hidden without a name', (tester) async {
      await tester.pumpLocalizedWidget(
        const Avatar(showFallback: false, fallback: Text('#')),
      );

      expect(find.text('#'), findsNothing);
    });

    testWidgets('scales with the avatar size', (tester) async {
      await tester.pumpLocalizedWidget(
        const Avatar(size: Avatar.defaultSize * 2, fallback: Text('#')),
      );

      final style = tester
          .widget<DefaultTextStyle>(
            find
                .ancestor(
                  of: find.text('#'),
                  matching: find.byType(DefaultTextStyle),
                )
                .first,
          )
          .style;
      expect(style.fontSize, 40);
    });
  });

  group('image', () {
    late Directory directory;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('avatar_test');
    });

    tearDown(() => directory.delete(recursive: true));

    testWidgets('shows an existing image instead of the initials', (
      tester,
    ) async {
      final image = File('${directory.path}/avatar.png');
      await tester.runAsync(() => image.writeAsBytes([0]));

      await tester.pumpLocalizedWidget(
        Avatar(name: 'Jan Jansen', image: image),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      await tester.pump();

      final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
      expect(avatar.backgroundImage, FileImage(image));
      expect(find.text('JJ'), findsNothing);
    });

    testWidgets('shows the initials when the image does not exist', (
      tester,
    ) async {
      final image = File('${directory.path}/missing.png');

      await tester.pumpLocalizedWidget(
        Avatar(name: 'Jan Jansen', image: image),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      await tester.pump();

      final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
      expect(avatar.backgroundImage, isNull);
      expect(find.text('JJ'), findsOneWidget);
    });
  });

  testWidgets('has the given size', (tester) async {
    await tester.pumpLocalizedWidget(
      const Center(child: Avatar(name: 'Jan', size: 50)),
    );

    expect(tester.getSize(find.byType(CircleAvatar)), const Size(50, 50));
  });
}
