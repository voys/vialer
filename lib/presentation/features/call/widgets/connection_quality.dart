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
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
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
      labels.connectionQuality: call.connectionQuality.name,
      labels.incomingConnectionQuality: call.incomingConnectionQuality.name,
      labels.outgoingConnectionQuality: call.outgoingConnectionQuality.name,
      labels.sustainedIncomingConnectionQuality:
          call.sustainedIncomingConnectionQuality.name,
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
        if (state.isInBadQualityCall) ...[
          Text(
            strings.title,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const Gap(4),
          Text(strings.description, style: textTheme.bodyMedium),
          const Gap(16),
        ],
        for (final MapEntry(:key, :value) in stats.entries)
          _StatRow(label: key, value: value),
      ],
    );
  }

  static String _format(double? value, {String? unit, int decimals = 2}) {
    if (value == null) return '-';

    final number = value.toStringAsFixed(decimals);
    return unit == null ? number : '$number $unit';
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
