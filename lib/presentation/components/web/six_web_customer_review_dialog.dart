import 'package:flutter/material.dart';
import '../../../core/services/customer_review_service.dart';
import '../../../data/models/cliente_usuario_model.dart';
import '../../../l10n/customer_invite.dart';
import '../../../l10n/customer_review.dart';
import '../../theme/web_theme_tokens.dart';
import '../customer_invite_qr.dart';
import '../customer_review_fields.dart';
import 'six_web_animated_dialog.dart';

Future<void> showWebCustomerReview(
  BuildContext context,
  ClienteUsuario customer,
) => showSixWebAnimatedDialog<void>(
  context: context,
  builder: (_) => _ReviewDialog(customer),
);

class _ReviewDialog extends StatefulWidget {
  const _ReviewDialog(this.customer);
  final ClienteUsuario customer;
  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  late final review = ReviewSession(
    widget.customer.idUnicoDaEmpresa,
    widget.customer.id,
  );
  bool showQr = false;
  @override
  void dispose() {
    review.dispose();
    super.dispose();
  }

  Future<void> confirm(String action, String label) async {
    final version = review.data['revision'];
    final ok = await showSixWebAnimatedDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: WebThemeTokens.of(ctx).surfaceElevated,
            title: Text(ctx.review(label)),
            content: Text(
              action == 'QR' ? ctx.review('qrHint') : widget.customer.nome,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(ctx.review('cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(ctx.review('confirm')),
              ),
            ],
          ),
    );
    if (!mounted || ok != true || review.data['revision'] != version) return;
    if (action == 'QR') showQr = true;
    await review.run(action);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = WebThemeTokens.of(context);
    return ListenableBuilder(
      listenable: review,
      builder: (ctx, _) {
        final data = review.data;
        return Material(
          color: tokens.surfaceElevated,
          borderRadius: BorderRadius.circular(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: tokens.selectedBackground,
                        child: Icon(
                          Icons.manage_accounts_outlined,
                          color: tokens.info,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.review('title'),
                              style: TextStyle(
                                color: tokens.primaryText,
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              widget.customer.nome,
                              style: TextStyle(color: tokens.secondaryText),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: context.review('close'),
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (review.busy) const LinearProgressIndicator(),
                  if (review.error != null) ...[
                    Text(
                      context.review(review.error!),
                      style: TextStyle(color: tokens.danger),
                    ),
                    TextButton(
                      onPressed: () => review.run('SHOW'),
                      child: Text(context.review('refresh')),
                    ),
                  ] else if (data.isNotEmpty)
                    IgnorePointer(
                      ignoring: review.busy,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 24,
                            runSpacing: 8,
                            children: [
                              for (final key in [
                                'created',
                                'updated',
                                'confirmed',
                              ])
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.review(key),
                                      style: TextStyle(
                                        color: tokens.secondaryText,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      reviewDate(context, data[key]),
                                      style: TextStyle(
                                        color: tokens.primaryText,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                          const Divider(height: 32),
                          if (review.pending) ...[
                            Text(
                              context.review('pending'),
                              style: TextStyle(
                                color: tokens.warning,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (review.canApprove) ...[
                              if (review.changes.isEmpty)
                                Text(context.review('noChange'))
                              else ...[
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(context.review('before')),
                                    ),
                                    Expanded(
                                      child: Text(context.review('after')),
                                    ),
                                  ],
                                ),
                                Text(context.review('selectionHint')),
                                for (final item in review.changes.entries)
                                  CheckboxListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: ReviewChange(item.key, item.value),
                                    value: review.selected.contains(item.key),
                                    onChanged:
                                        (value) => review.toggle(
                                          item.key,
                                          value == true,
                                        ),
                                  ),
                              ],
                              const SizedBox(height: 16),
                              Wrap(
                                alignment: WrapAlignment.end,
                                spacing: 10,
                                runSpacing: 8,
                                children: [
                                  OutlinedButton(
                                    onPressed:
                                        review.canDecide
                                            ? () => confirm('REJECT', 'reject')
                                            : null,
                                    child: Text(context.review('reject')),
                                  ),
                                  FilledButton(
                                    onPressed:
                                        review.canDecide
                                            ? () =>
                                                confirm('APPROVE', 'approve')
                                            : null,
                                    child: Text(context.review('approve')),
                                  ),
                                ],
                              ),
                            ],
                          ] else if (review.mode != null) ...[
                            Text(
                              [
                                context.review('active'),
                                context.review(review.mode!),
                              ].join(' · '),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: tokens.info,
                              ),
                            ),
                            if (data['issuer'] != '')
                              Text(
                                "${context.review('issuer')} ${data['issuer']}",
                              ),
                            Text(
                              "${context.review('expires')} ${reviewDate(context, data['expires'])}",
                            ),
                            if (review.canRequest) ...[
                              const SizedBox(height: 12),
                              if (review.mode == 'QR')
                                if (showQr)
                                  Center(
                                    child: CustomPaint(
                                      size: const Size.square(260),
                                      painter: CustomerInviteQr(review.link),
                                    ),
                                  )
                                else
                                  OutlinedButton(
                                    onPressed: () => confirm('QR', 'qr'),
                                    child: Text(context.invite('qr')),
                                  )
                              else ...[
                                Text(context.review('again')),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    for (final key in [
                                      'whatsapp',
                                      'copy',
                                      'more',
                                    ])
                                      OutlinedButton.icon(
                                        icon: Icon(inviteIcons[key]),
                                        label: Text(context.invite(key)),
                                        onPressed:
                                            () => review.share(
                                              key,
                                              context.review('share'),
                                              inviteOrigin(ctx),
                                            ),
                                      ),
                                  ],
                                ),
                              ],
                              if (review.feedback != null)
                                Text(context.invite(review.feedback!)),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () => confirm('REVOKE', 'revoke'),
                                  child: Text(
                                    context.review('revoke'),
                                    style: TextStyle(color: tokens.danger),
                                  ),
                                ),
                              ),
                            ],
                          ] else if (review.canRequest) ...[
                            Text(
                              context.review(
                                data['email'] == true
                                    ? 'emailHint'
                                    : 'blindHint',
                              ),
                              style: TextStyle(color: tokens.secondaryText),
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                FilledButton.icon(
                                  onPressed: () => review.run('REMOTE'),
                                  icon: const Icon(Icons.link),
                                  label: Text(context.review('remote')),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => confirm('QR', 'qr'),
                                  icon: const Icon(Icons.qr_code),
                                  label: Text(context.review('qr')),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 14),
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            title: Text(context.review('history')),
                            children: [
                              for (final entry in review.history)
                                ReviewEvent(entry),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.person_add_alt),
                                title: Text(context.review('created')),
                                subtitle: Text(
                                  reviewDate(context, data['created']),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
