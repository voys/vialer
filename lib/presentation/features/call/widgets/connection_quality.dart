import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_phone_lib/flutter_phone_lib.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/resources/localizations.dart';
import 'package:vialer/presentation/resources/theme.dart';

import '../../../shared/controllers/caller/cubit.dart';
import 'call_process_state_builder.dart';

class ConnectionWarningPill extends StatelessWidget {
  const ConnectionWarningPill({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = context.brandTheme.colors.onPrimaryGradient;

    return Material(
      color: context.brandTheme.colors.primaryGradientStart,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FaIcon(
                FontAwesomeIcons.triangleExclamation,
                size: 14,
                color: color,
              ),
              const Gap(6),
              Flexible(
                child: Text(
                  context.msg.main.call.ongoing.connectionWarning.title,
                  style: TextStyle(
                    color: color,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showConnectionQualitySheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.brandTheme.colors.grey7,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.of(context).size.height * 0.8,
    ),
    builder: (_) => const SafeArea(
      top: false,
      child: _ConnectionQualitySheet(),
    ),
  );
}

const _sheetPadding = 16.0;

class _ConnectionQualitySheet extends StatelessWidget {
  const _ConnectionQualitySheet();

  @override
  Widget build(BuildContext context) {
    return BlocListener<CallerCubit, CallerState>(
      listenWhen: (previous, current) =>
          previous is! FinishedCalling && current is FinishedCalling,
      listener: (context, _) => Navigator.of(context).maybePop(),
      // Rebuilds on every update, as the audio stats aren't part of what
      // CallProcessStateBuilder otherwise compares.
      child: CallProcessStateBuilder(
        includeCallDurationChanges: true,
        builder: (context, state) => SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: _Content(state: state),
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.state});

  final CallProcessState state;

  @override
  Widget build(BuildContext context) {
    final call = state.voipCall!;
    final textTheme = Theme.of(context).textTheme;
    final strings = context.msg.main.call.ongoing.connectionWarning;

    final labels = strings.stats;
    final audioStats = call.audioStats;
    final roundTripDelay = audioStats?.roundTripDelay;
    final stats = <String, String>{
      labels.averageMos: _format(call.mos),
      labels.currentMos: _format(call.currentMos),
      labels.incomingLossRate: _format(audioStats?.incomingLossRate, unit: '%'),
      labels.incomingLateRate: _format(audioStats?.incomingLateRate, unit: '%'),
      labels.outgoingLossRate: _format(audioStats?.outgoingLossRate, unit: '%'),
      labels.roundTripDelay: _format(
        roundTripDelay == null ? null : roundTripDelay * 1000,
        unit: 'ms',
        decimals: 0,
      ),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.isInBadQualityCall)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              _sheetPadding,
              0,
              _sheetPadding,
              16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.title,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Gap(4),
                Text(strings.description, style: textTheme.bodyMedium),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _sheetPadding),
          child: Column(
            children: [
              _Qualities(call: call),
              const Gap(16),
              _StatsCard(stats: stats),
            ],
          ),
        ),
      ],
    );
  }

  static String _format(double? value, {String? unit, int decimals = 2}) {
    if (value == null) return '-';

    final number = value.toStringAsFixed(decimals);
    return unit == null ? number : '$number $unit';
  }
}

class _Qualities extends StatelessWidget {
  const _Qualities({required this.call});

  final Call call;

  @override
  Widget build(BuildContext context) {
    final labels = context.msg.main.call.ongoing.connectionWarning.stats;

    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: _QualityCard(
            icon: FontAwesomeIcons.phone,
            label: labels.connectionQuality,
            quality: call.connectionQuality,
          ),
        ),
        Expanded(
          child: _QualityCard(
            icon: FontAwesomeIcons.phoneArrowDownLeft,
            label: labels.incomingConnectionQuality,
            quality: call.incomingConnectionQuality,
          ),
        ),
        Expanded(
          child: _QualityCard(
            icon: FontAwesomeIcons.phoneArrowUpRight,
            label: labels.outgoingConnectionQuality,
            quality: call.outgoingConnectionQuality,
          ),
        ),
      ],
    );
  }
}

class _QualityCard extends StatelessWidget {
  const _QualityCard({
    required this.icon,
    required this.label,
    required this.quality,
  });

  final FaIconData icon;

  /// Only read out by screen readers, the [icon] stands in for it.
  final String label;
  final ConnectionQuality quality;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: _cardDecoration(context),
        child: Row(
          children: [
            FaIcon(
              icon,
              size: 16,
              color: context.brandTheme.colors.infoText,
              semanticLabel: label,
            ),
            const Gap(8),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    spacing: 4,
                    children: [
                      _QualityIcon(quality: quality),
                      _QualityName(quality: quality),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QualityName extends StatelessWidget {
  const _QualityName({required this.quality});

  final ConnectionQuality quality;

  @override
  Widget build(BuildContext context) {
    return Text(
      quality.name,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        color: quality.color(context),
        fontSize: 13,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

class _QualityIcon extends StatelessWidget {
  const _QualityIcon({required this.quality});

  static const _size = 16.0;

  final ConnectionQuality quality;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // The missing bars, as a weak signal is only a dot without.
        if (quality != ConnectionQuality.unknown)
          FaIcon(
            FontAwesomeIcons.signalBars,
            size: _size,
            color: context.brandTheme.colors.grey2,
          ),
        FaIcon(quality.icon, size: _size, color: quality.color(context)),
      ],
    );
  }
}

extension on ConnectionQuality {
  FaIconData get icon => switch (this) {
    ConnectionQuality.excellent => FontAwesomeIcons.signalBars,
    ConnectionQuality.good => FontAwesomeIcons.signalBarsGood,
    ConnectionQuality.fair => FontAwesomeIcons.signalBarsFair,
    ConnectionQuality.poor => FontAwesomeIcons.signalBarsWeak,
    ConnectionQuality.unknown => FontAwesomeIcons.signalBarsSlash,
  };

  Color color(BuildContext context) {
    final colors = context.brandTheme.colors;

    return switch (this) {
      ConnectionQuality.excellent || ConnectionQuality.good => colors.available,
      ConnectionQuality.fair => colors.dnd,
      ConnectionQuality.poor => colors.notAvailable,
      ConnectionQuality.unknown => colors.grey6,
    };
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.stats});

  final Map<String, String> stats;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: _cardDecoration(context),
      child: Column(
        children: [
          for (final (index, MapEntry(:key, :value))
              in stats.entries.indexed) ...[
            if (index > 0)
              Divider(height: 1, color: context.brandTheme.colors.grey3),
            _StatRow(label: key, value: value),
          ],
        ],
      ),
    );
  }
}

BoxDecoration _cardDecoration(BuildContext context) => BoxDecoration(
  color: context.brandTheme.colors.background,
  borderRadius: BorderRadius.circular(12),
);

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.brandTheme.colors;
    final style = Theme.of(context).textTheme.bodyMedium;

    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: style?.copyWith(color: colors.infoText),
              ),
            ),
            const Gap(12),
            Text(
              value,
              style: style?.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
