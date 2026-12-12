import 'package:flutter/material.dart';
import '../../core/services/customer_review_service.dart';
import '../../data/models/cliente_usuario_model.dart';
import '../../design_system/themes/six_mobile_color_scheme.dart';
import '../../l10n/customer_invite.dart';
import '../../l10n/customer_review.dart';
import '../components/customer_invite_qr.dart';
import '../components/customer_review_fields.dart';

class CustomerReviewMobile extends StatefulWidget {
  const CustomerReviewMobile(this.customer, {super.key});
  final ClienteUsuario customer;
  @override
  State<CustomerReviewMobile> createState() => _CustomerReviewMobileState();
}

class _CustomerReviewMobileState extends State<CustomerReviewMobile> {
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
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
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
    final colors = context.sixMobileColors;
    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(title: Text(context.review('title'))),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: review,
          builder: (ctx, _) {
            final data = review.data;
            return IgnorePointer(
              ignoring: review.busy,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    widget.customer.nome,
                    style: TextStyle(
                      color: colors.titleText,
                      fontWeight: FontWeight.bold,
                      fontSize: 21,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (review.busy) const LinearProgressIndicator(),
                  if (review.error != null) ...[
                    Text(
                      context.review(review.error!),
                      style: TextStyle(color: colors.error),
                    ),
                    TextButton(
                      onPressed: () => review.run('SHOW'),
                      child: Text(context.review('refresh')),
                    ),
                  ] else if (data.isNotEmpty) ...[
                    Material(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (review.pending) ...[
                              Text(
                                context.review('pending'),
                                style: TextStyle(
                                  color: colors.accent,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (review.canApprove) ...[
                                if (review.changes.isEmpty)
                                  Text(context.review('noChange'))
                                else ...[
                                  const SizedBox(height: 16),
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
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed:
                                      review.canDecide
                                          ? () => confirm('APPROVE', 'approve')
                                          : null,
                                  child: Text(context.review('approve')),
                                ),
                                TextButton(
                                  onPressed:
                                      review.canDecide
                                          ? () => confirm('REJECT', 'reject')
                                          : null,
                                  child: Text(
                                    context.review('reject'),
                                    style: TextStyle(color: colors.error),
                                  ),
                                ),
                              ],
                            ] else if (review.mode != null) ...[
                              Text(
                                context.review(review.mode!),
                                style: TextStyle(
                                  color: colors.titleText,
                                  fontWeight: FontWeight.bold,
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
                                const SizedBox(height: 10),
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
                                  for (final key in [
                                    'whatsapp',
                                    'copy',
                                    'more',
                                  ])
                                    ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: Icon(
                                        inviteIcons[key],
                                        color: colors.accent,
                                      ),
                                      title: Text(context.invite(key)),
                                      onTap:
                                          () => review.share(
                                            key,
                                            context.review('share'),
                                            inviteOrigin(ctx),
                                          ),
                                    ),
                                ],
                                if (review.feedback != null)
                                  Text(context.invite(review.feedback!)),
                                TextButton(
                                  onPressed: () => confirm('REVOKE', 'revoke'),
                                  child: Text(
                                    context.review('revoke'),
                                    style: TextStyle(color: colors.error),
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
                              ),
                              const SizedBox(height: 14),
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
                            ] else
                              Text(context.review('history')),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Material(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Column(
                          children: [
                            for (final key in [
                              'created',
                              'updated',
                              'confirmed',
                            ])
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                title: Text(context.review(key)),
                                subtitle: Text(reviewDate(context, data[key])),
                              ),
                            ExpansionTile(
                              tilePadding: EdgeInsets.zero,
                              title: Text(context.review('history')),
                              children: [
                                for (final entry in review.history)
                                  ReviewEvent(entry),
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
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
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
