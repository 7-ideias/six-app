import 'package:flutter/material.dart';
import '../../core/services/customer_invite.dart';
import '../../design_system/themes/six_mobile_color_scheme.dart';
import '../../l10n/customer_invite.dart';
import '../components/customer_invite_qr.dart';

class CustomerInviteMobile extends StatefulWidget {
  const CustomerInviteMobile({super.key});
  @override
  State<CustomerInviteMobile> createState() => _CustomerInviteMobileState();
}

class _CustomerInviteMobileState extends State<CustomerInviteMobile> {
  final session = CustomerInvite();
  @override
  void dispose() {
    session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sixMobileColors;
    final nav = Navigator.of(context);
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final done = session.customer != null;
        return Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Row(
                    children: [
                      if (session.qr && !done)
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: session.back,
                          tooltip: context.invite('back'),
                        ),
                      Expanded(
                        child: Text(
                          context.invite(done ? 'done' : 'auto'),
                          style: TextStyle(
                            color: colors.titleText,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: colors.titleText),
                        onPressed: () => nav.pop(),
                      ),
                    ],
                  ),
                  if (done) ...[
                    Icon(
                      Icons.check_circle_rounded,
                      size: 52,
                      color: colors.accent,
                    ),
                    Text(
                      context.invite('notice'),
                      style: TextStyle(color: colors.titleText),
                    ),
                    FilledButton(
                      onPressed: () => nav.pop(session.customer),
                      child: Text(context.invite('view')),
                    ),
                    TextButton(
                      onPressed: () => nav.pop(),
                      child: Text(context.invite('close')),
                    ),
                  ] else ...[
                    Text(
                      context.invite('how'),
                      style: TextStyle(color: colors.mutedText),
                    ),
                    const SizedBox(height: 16),
                    if (session.qr)
                      CustomPaint(
                        size: const Size.square(260),
                        painter: CustomerInviteQr(session.link),
                      )
                    else
                      for (final action in inviteActions)
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: colors.surfaceElevated,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Material(
                            type: MaterialType.transparency,
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              leading: Icon(
                                inviteIcons[action],
                                color: colors.accent,
                              ),
                              title: Text(
                                context.invite(action),
                                style: TextStyle(
                                  color: colors.titleText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              trailing: Icon(
                                Icons.chevron_right,
                                color: colors.mutedText,
                              ),
                              onTap:
                                  session.busy
                                      ? null
                                      : () => session.run(
                                        action,
                                        context.invite('share'),
                                        inviteOrigin(context),
                                      ),
                            ),
                          ),
                        ),
                    if (session.busy)
                      const LinearProgressIndicator()
                    else if (session.feedback != null ||
                        session.link.isNotEmpty)
                      Text(
                        context.invite(session.feedback ?? 'wait'),
                        style: TextStyle(color: colors.titleText),
                      ),
                    const SizedBox(height: 10),
                    Text(
                      context.invite('valid'),
                      style: TextStyle(color: colors.mutedText),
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
