import 'package:flutter/material.dart';
import '../../core/services/customer_invite.dart';
import '../../l10n/customer_invite.dart';
import '../components/customer_invite_qr.dart';
import '../components/web/six_web_animated_dialog.dart';
import '../theme/web_theme_tokens.dart';

Future<String?> showCustomerJourney(BuildContext context) =>
    showSixWebAnimatedDialog<String>(
      context: context,
      builder: (_) => const _CustomerJourney(),
    );

class _CustomerJourney extends StatefulWidget {
  const _CustomerJourney();
  @override
  State<_CustomerJourney> createState() => _CustomerJourneyState();
}

class _CustomerJourneyState extends State<_CustomerJourney> {
  final session = CustomerInvite();
  bool sharing = false;
  @override
  void dispose() {
    session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = WebThemeTokens.of(context);
    final nav = Navigator.of(context);
    Widget option(
      String title,
      String subtitle,
      IconData icon,
      VoidCallback tap,
    ) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        color: tokens.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: tokens.cardBorder),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.all(14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          onTap: tap,
          leading: CircleAvatar(
            backgroundColor: tokens.selectedBackground,
            child: Icon(icon, color: tokens.info),
          ),
          title: Text(
            context.invite(title),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: tokens.primaryText,
            ),
          ),
          subtitle: Text(
            context.invite(subtitle),
            style: TextStyle(color: tokens.secondaryText),
          ),
          trailing: Icon(Icons.chevron_right, color: tokens.secondaryText),
        ),
      ),
    );
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final done = session.customer != null;
        return Material(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      if (sharing && !done)
                        IconButton(
                          tooltip: context.invite('back'),
                          onPressed:
                              session.busy
                                  ? null
                                  : () {
                                    if (session.qr) {
                                      session.back();
                                    } else {
                                      setState(() => sharing = false);
                                    }
                                  },
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      Expanded(
                        child: Text(
                          context.invite(
                            done
                                ? 'done'
                                : sharing
                                ? 'auto'
                                : 'new',
                          ),
                          style: TextStyle(
                            color: tokens.primaryText,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => nav.pop(),
                        icon: Icon(Icons.close, color: tokens.secondaryText),
                        tooltip:
                            MaterialLocalizations.of(
                              context,
                            ).closeButtonTooltip,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (!sharing) ...[
                    option(
                      'manual',
                      'here',
                      Icons.person_add_alt_1_rounded,
                      () => nav.pop('manual'),
                    ),
                    option(
                      'auto',
                      'how',
                      Icons.link,
                      () => setState(() => sharing = true),
                    ),
                  ] else if (done) ...[
                    Icon(
                      Icons.check_circle_rounded,
                      size: 52,
                      color: tokens.success,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      context.invite('notice'),
                      style: TextStyle(color: tokens.primaryText),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 12,
                      children: [
                        TextButton(
                          onPressed: () => nav.pop(),
                          child: Text(context.invite('close')),
                        ),
                        FilledButton(
                          onPressed: () => nav.pop(session.customer),
                          child: Text(context.invite('view')),
                        ),
                      ],
                    ),
                  ] else ...[
                    Text(
                      context.invite('how'),
                      style: TextStyle(color: tokens.secondaryText),
                    ),
                    const SizedBox(height: 18),
                    if (session.qr)
                      AspectRatio(
                        aspectRatio: 1,
                        child: Center(
                          child: CustomPaint(
                            size: const Size.square(300),
                            painter: CustomerInviteQr(session.link),
                          ),
                        ),
                      )
                    else
                      LayoutBuilder(
                        builder:
                            (context, c) => Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                for (final action in inviteActions)
                                  SizedBox(
                                    width:
                                        c.maxWidth < 380
                                            ? c.maxWidth
                                            : (c.maxWidth - 12) / 2,
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 60),
                                        foregroundColor: tokens.primaryText,
                                        side: BorderSide(
                                          color: tokens.cardBorder,
                                        ),
                                      ),
                                      onPressed:
                                          session.busy
                                              ? null
                                              : () => session.run(
                                                action,
                                                context.invite('share'),
                                                inviteOrigin(context),
                                              ),
                                      icon: Icon(
                                        inviteIcons[action],
                                        color: tokens.info,
                                      ),
                                      label: Text(context.invite(action)),
                                    ),
                                  ),
                              ],
                            ),
                      ),
                    const SizedBox(height: 18),
                    if (session.busy)
                      const LinearProgressIndicator()
                    else if (session.feedback != null ||
                        session.link.isNotEmpty)
                      Text(
                        context.invite(session.feedback ?? 'wait'),
                        style: TextStyle(color: tokens.primaryText),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      context.invite('valid'),
                      style: TextStyle(color: tokens.secondaryText),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
