import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/models/chat_suporte_models.dart';
import '../../l10n/six_i18n.dart';
import 'user_profile_avatar_image.dart';

class SupportAvatar extends StatelessWidget {
  const SupportAvatar(this.photo, this.name, {super.key});
  final String? photo;
  final String name;
  @override
  Widget build(BuildContext context) {
    if (photo == null || photo!.isEmpty) {
      return CircleAvatar(
        radius: 18,
        child: Text(
          name
              .trim()
              .split(RegExp(r'\s+'))
              .where((s) => s.isNotEmpty)
              .take(2)
              .map((s) => s.characters.first)
              .join()
              .toUpperCase(),
        ),
      );
    }
    return UserProfileAvatarImage(
      imageValue: photo!,
      fallbackIcon: Icons.person_outline,
      fallbackColor: Theme.of(context).colorScheme.primary,
      size: 36,
      fallbackIconSize: 22,
      circle: true,
    );
  }
}

class SupportPreview extends StatelessWidget {
  const SupportPreview(this.item, this.thresholds, {super.key});
  final ChatSuporteConversaModel item;
  final List<int> thresholds;
  @override
  Widget build(BuildContext context) {
    final mins = item.minutos(DateTime.now());
    final level =
        mins >= thresholds[3]
            ? 'urgent'
            : mins >= thresholds[2]
            ? 'priority'
            : mins >= thresholds[0]
            ? 'attention'
            : 'normal';
    final colors = Theme.of(context).colorScheme;
    final tags = [
      if (item.esperaDesde != null)
        '${context.t("supportDesk.$level")} · $mins min',
      item.contexto['idioma']?.toUpperCase(),
      item.contexto['pais'],
      item.nomeSuperResponsavel,
    ].whereType<String>().join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (tags.isNotEmpty)
          Text(
            tags,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color:
                  mins >= thresholds[2]
                      ? colors.error
                      : mins >= thresholds[0]
                      ? colors.tertiary
                      : colors.primary,
            ),
          ),
        if (item.previa != null)
          Text(
            item.previa!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
      ],
    );
  }
}

class SupportCopy extends StatelessWidget {
  const SupportCopy(this.text, {super.key});
  final String text;
  static Future<void> copy(BuildContext context, String text) async {
    bool ok = true;
    try {
      await Clipboard.setData(ClipboardData(text: text));
    } catch (_) {
      ok = false;
    }
    if (context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 1),
          content: Text(
            context.t(ok ? 'supportDesk.copied' : 'supportDesk.error'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.t('supportDesk.copy'),
    icon: const Icon(Icons.copy_rounded, size: 17),
    onPressed: () => copy(context, text),
  );
}
