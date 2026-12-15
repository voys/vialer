import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/features/dialer/controllers/t9/riverpod.dart';
import 'package:vialer/presentation/features/dialer/controllers/t9/state.dart';
import 'package:vialer/presentation/util/contact.dart';

import '../../../../../../data/models/colltacts/colltact.dart';
import '../../../../../../data/models/colltacts/t9_colltact.dart';
import '../../../../../../domain/usecases/metrics/track_t9_usage.dart';
import '../../../colltacts/widgets/colltact_list/avatar.dart';

class T9ColltactsListView extends StatelessWidget {
  const T9ColltactsListView({
    required this.controller,
    super.key,
  });

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return _T9ColltactsList(controller: controller);
  }
}

class _T9ColltactsList extends ConsumerStatefulWidget {
  const _T9ColltactsList({required this.controller});

  final TextEditingController controller;

  @override
  _T9ColltactsListState createState() => _T9ColltactsListState();
}

class _T9ColltactsListState extends ConsumerState<_T9ColltactsList> {
  final _listKey = GlobalKey();

  final _scrollController = ScrollController();

  double? _height;
  bool _notifiedScrollbar = false;

  @override
  void initState() {
    super.initState();

    // The list can be rebuilt with digits already typed, for example when
    // the dialer gets tall enough to show it again, and loading clears the
    // matches.
    unawaited(
      ref.read(t9ColltactsProvider.notifier).loadColltactsIfAllowed().then((_) {
        if (mounted) _onInputChanged();
      }),
    );

    widget.controller.addListener(_onInputChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The measuring item is only built when there are no results yet. The
      // provider is kept alive, so earlier results can already be shown.
      final renderBox =
          _listKey.currentContext?.findRenderObject() as RenderBox?;
      if (!mounted || renderBox == null) return;

      setState(() {
        // Height of the list will be 2 items.
        _height = renderBox.size.height * 2;
      });
    });
  }

  void _onStateChanged(BuildContext context, T9ColltactsState state) {
    // Due to a possible bug in the Scrollbar widget, it does not show the
    // scrollbar when the amount of items goes from zero to non-zero.
    // Below is a workaround, inspired by the Flutter source code: they make
    // the scrollbar appear by sending an empty scroll notification. So that's
    // what we do when there are enough items. After the scrollbar is
    // triggered it's not a problem  anymore, so we do it only once
    // (there's no harm in doing it multiple times, just unnecessary).
    if (!_notifiedScrollbar &&
        state is ColltactsLoaded &&
        state.filteredColltacts.length >= 2) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // The empty scroll notification.
        _scrollController.position.didUpdateScrollPositionBy(0);
        _notifiedScrollbar = true;
      });
    }
  }

  void _onInputChanged() =>
      ref.read(t9ColltactsProvider.notifier).filter(widget.controller.text);

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(t9ColltactsProvider);

    _onStateChanged(context, state);

    final contacts = state is ColltactsLoaded
        ? state.filteredColltacts
        : <T9Colltact>[];

    return SizedBox(
      // If the height has not been calculated yet (first frame), use the
      // default two-line ListTile height, extracted from Flutter
      // source code.
      height: _height ?? (76.0 * 2),
      child: Scrollbar(
        controller: _scrollController,
        thumbVisibility: true,
        child: ListView.builder(
          controller: _scrollController,
          padding: EdgeInsets.zero,
          // In the first frame we put 1 dummy ListTile in the list, to
          // get the size we need for the list itself.
          itemCount: _height == null
              ? max(contacts.length, 1)
              : contacts.length,
          itemBuilder: (context, index) {
            final t9Colltact = contacts.length > index ? contacts[index] : null;

            // This happens on the first frame,
            // to calculate the size of the list.
            if (t9Colltact == null) {
              return Visibility(
                visible: false,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: ListTile(
                  // We only want the GlobalKey to be used once in the tree.
                  // Even without the check it should be used only once,
                  // but better to be safe than sorry.
                  key: index == 0 ? _listKey : null,
                  leading: const SizedBox(
                    height: ColltactAvatar.defaultSize,
                  ),
                  title: const Text(''),
                  subtitle: const Text(''),
                ),
              );
            }

            return ListTile(
              leading: ColltactAvatar(t9Colltact.colltact),
              title: Text(
                t9Colltact.colltact.when(
                  colleague: (colleague) => colleague.name,
                  contact: (contact) => contact.displayName,
                  sharedContact: (sharedContact) => sharedContact.displayName,
                ),
              ),
              subtitle: Text(t9Colltact.relevantPhoneNumber.value),
              onTap: () {
                unawaited(TrackT9Usage()(t9Colltact.colltact));
                widget.controller.text = t9Colltact.relevantPhoneNumber.value;
              },
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onInputChanged);
    _scrollController.dispose();

    super.dispose();
  }
}
