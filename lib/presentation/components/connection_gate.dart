import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/services/connection_monitor.dart';
import '../../core/services/connection_client.dart';
import '../../l10n/six_i18n.dart';
import 'mobile/mobile_connection_panel.dart';
import 'web/web_connection_panel.dart';

class ConnectionGate extends StatefulWidget {
  const ConnectionGate({super.key, required this.child, this.monitor});
  final Widget child;
  final ConnectionMonitor? monitor;
  static bool get locked =>
      ConnectionMonitor.instance.blocked ||
      OperationCheck.queue.value.isNotEmpty;

  @override
  State<ConnectionGate> createState() => _ConnectionGateState();
}

class _ConnectionGateState extends State<ConnectionGate>
    with WidgetsBindingObserver {
  late final monitor = widget.monitor ?? ConnectionMonitor.instance;
  Timer? _notice;
  bool _restored = false;
  bool _hadOutage = false;
  OperationCheck? _active;
  bool? _acknowledged;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    monitor.addListener(_update);
    OperationCheck.queue.addListener(_update);
    monitor.start();
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      monitor.start();
      monitor.check();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      monitor.stop();
    }
  }

  void _update() {
    if (!mounted) return;
    if (monitor.blocked) _hadOutage = true;
    if (!monitor.paused && _hadOutage) {
      _hadOutage = false;
      _restored = true;
      _notice?.cancel();
      _notice = Timer(
        const Duration(seconds: 3),
        () => setState(() => _restored = false),
      );
    }
    final first = OperationCheck.queue.value.firstOrNull;
    if (first != _active && !monitor.paused) {
      _active = first;
      _acknowledged = null;
      first?.verify().then((ok) {
        if (mounted && _active == first) setState(() => _acknowledged = ok);
      });
    }
    setState(() {});
  }

  @override
  void dispose() {
    _notice?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    OperationCheck.queue.removeListener(_update);
    monitor.removeListener(_update);
    monitor.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ConnectionClient.failure = context.t('link.failure');
    ConnectionClient.pending = context.t('link.wait');
    final locked = monitor.blocked || OperationCheck.queue.value.isNotEmpty;
    final notice = switch (monitor.state) {
      LinkState.checking => 'link.checking',
      LinkState.limited => 'link.limited',
      _ => _restored ? 'link.restored' : null,
    };
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          excluding: locked,
          child: ExcludeFocus(
            excluding: locked,
            child: IgnorePointer(ignoring: locked, child: widget.child),
          ),
        ),
        if (locked) ...[
          const ModalBarrier(
            key: ValueKey("connection-block"),
            dismissible: false,
            color: Colors.transparent,
          ),
          Semantics(
            scopesRoute: true,
            explicitChildNodes: true,
            liveRegion: true,
            child: _panel(context),
          ),
        ] else if (notice != null)
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: IgnorePointer(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(12, kIsWeb ? 64 : 8, 12, 0),
                  child: Material(
                    color: Theme.of(context).colorScheme.inverseSurface,
                    borderRadius: BorderRadius.circular(16),
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          context.t(notice),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color:
                                Theme.of(context).colorScheme.onInverseSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _panel(BuildContext context) {
    final server = monitor.state == LinkState.unavailable;
    final review = !monitor.paused && _active != null;
    final busy = review ? _acknowledged == null : monitor.checking;
    final title = context.t(
      review
          ? busy
              ? 'link.verify'
              : 'link.review'
          : server
          ? 'link.unavailable'
          : 'link.lost',
    );
    final message = context.t(
      review
          ? busy
              ? 'link.wait'
              : _acknowledged!
              ? 'link.ack'
              : 'link.unknown'
          : server
          ? 'link.server'
          : 'link.body',
    );
    final icon =
        review
            ? Icons.receipt_long_rounded
            : server
            ? Icons.dns_outlined
            : Icons.cloud_off_rounded;
    final action = context.t(review ? 'link.ok' : 'link.retry');
    final time = monitor.lastContact;
    final last =
        review || time == null
            ? null
            : context
                .t('link.last')
                .replaceAll(
                  '{time}',
                  TimeOfDay.fromDateTime(time).format(context),
                );
    void act() {
      if (review) {
        _active?.dismiss();
      } else {
        monitor.check();
      }
    }

    if (kIsWeb) {
      return WebConnectionPanel(
        title: title,
        message: message,
        icon: icon,
        busy: busy,
        action: action,
        onAction: act,
        last: last,
      );
    }
    return MobileConnectionPanel(
      title: title,
      message: message,
      icon: icon,
      busy: busy,
      action: action,
      onAction: act,
      last: last,
    );
  }
}
