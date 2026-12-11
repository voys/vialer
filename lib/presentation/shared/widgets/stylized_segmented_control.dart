import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vialer/presentation/resources/theme.dart';

/// A choice between a few options that are all shown at once, filling the
/// width it's given.
class StylizedSegmentedControl<T extends Object> extends StatelessWidget {
  const StylizedSegmentedControl({
    required this.value,
    required this.segments,
    required this.onChanged,
    super.key,
  });

  final T value;

  /// Each option and its label, in the order they are shown.
  final Map<T, String> segments;

  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    if (context.isIOS) {
      return CupertinoSlidingSegmentedControl<T>(
        groupValue: value,
        children: {
          for (final MapEntry(key: option, value: label) in segments.entries)
            option: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(label, textAlign: TextAlign.center),
            ),
        },
        onValueChanged: (option) {
          if (option != null) onChanged(option);
        },
      );
    }

    final colors = context.brandTheme.colors;

    return SegmentedButton<T>(
      segments: [
        for (final MapEntry(key: option, value: label) in segments.entries)
          ButtonSegment(
            value: option,
            // Long labels wrap at large font sizes.
            label: Text(label, textAlign: TextAlign.center),
          ),
      ],
      selected: {value},
      showSelectedIcon: false,
      expandedInsets: EdgeInsets.zero,
      onSelectionChanged: (selection) => onChanged(selection.single),
      // The same colours as the app's solid buttons, which the theme's
      // colour scheme doesn't know about.
      style: SegmentedButton.styleFrom(
        foregroundColor: colors.textPrimary,
        selectedForegroundColor: colors.raisedColoredButtonText,
        selectedBackgroundColor: colors.buttonBackground,
        side: BorderSide(color: colors.grey3),
      ),
    );
  }
}
