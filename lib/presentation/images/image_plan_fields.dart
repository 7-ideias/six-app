import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/services/commerce_images_service.dart';
import '../../l10n/commerce_images_texts.dart';

class ImagePlanDraft {
  bool enabled = false, changed = false, loaded = false;
  (bool, int?, int?) _initial = (false, 10, 90);
  int? history = 10, days = 90;
  bool get valid =>
      history != null &&
      history! >= 1 &&
      history! <= 50 &&
      days != null &&
      days! >= 1 &&
      days! <= 365;

  void load(RowData row) {
    enabled = row['enabled'] == true;
    history = row['history'] as int?;
    days = row['days'] as int?;
    _initial = (enabled, history, days);
    loaded = true;
    changed = false;
  }

  void trackChanges() {
    changed = _initial != (enabled, history, days);
  }

  RowData payload(String id) {
    if (!valid || id.isEmpty) throw const ImageFailure(400);
    return {'id': id, 'enabled': enabled, 'history': history, 'days': days};
  }

  Future<void> save(String id, String language) async {
    if (!changed) return;
    await CommerceImagesService(
      '',
      language,
      superUser: true,
    ).request('PUT', body: payload(id));
    _initial = (enabled, history, days);
    changed = false;
  }
}

class ImagePlanFields extends StatefulWidget {
  const ImagePlanFields({
    super.key,
    required this.planId,
    this.draft,
    this.onChanged,
  });
  final VoidCallback? onChanged;
  final String? planId;
  final ImagePlanDraft? draft;
  @override
  State<ImagePlanFields> createState() => _ImagePlanFieldsState();
}

class _ImagePlanFieldsState extends State<ImagePlanFields> {
  late final rule = widget.draft ?? ImagePlanDraft();
  bool busy = false, failed = false;
  String? message;
  String get language => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    if (widget.planId != null && !rule.loaded && !rule.changed) load();
  }

  Future<void> load() async {
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final bytes = await CommerceImagesService(
        '',
        'en',
        superUser: true,
      ).request('GET', path: '/plans/${Uri.encodeComponent(widget.planId!)}');
      if (mounted) rule.load(jsonDecode(utf8.decode(bytes)) as RowData);
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void update(VoidCallback change) => setState(() {
    change();
    rule.trackChanges();
    widget.onChanged?.call();
    message = null;
  });

  Future<void> save() async {
    if (busy || !rule.valid) return;
    setState(() => busy = true);
    try {
      await rule.save(widget.planId!, language);
      message = 'planSaved';
    } catch (_) {
      message = 'error';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return ListTile(
        title: Text(imageWord(context, 'title')),
        subtitle: Text(imageWord(context, 'error')),
        trailing: IconButton(onPressed: load, icon: const Icon(Icons.refresh)),
      );
    }
    if (busy) return const LinearProgressIndicator();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(imageWord(context, 'title')),
              subtitle: Text(imageWord(context, 'paidHint')),
              value: rule.enabled,
              onChanged: (v) => update(() => rule.enabled = v),
            ),
            if (rule.enabled || !rule.valid)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: LayoutBuilder(
                  builder: (c, b) {
                    Widget number(bool history) => TextFormField(
                      key: ValueKey('plan-image-$history'),
                      initialValue:
                          (history ? rule.history : rule.days)?.toString() ??
                          '',
                      maxLength: 3,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        counterText: '',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        labelText: imageWord(
                          context,
                          history ? 'versions' : 'days',
                        ),
                      ),
                      onChanged:
                          (value) => update(() {
                            if (history) {
                              rule.history = int.tryParse(value);
                            } else {
                              rule.days = int.tryParse(value);
                            }
                          }),
                    );
                    return b.maxWidth >= 480
                        ? Row(
                          children: [
                            Expanded(child: number(true)),
                            const SizedBox(width: 12),
                            Expanded(child: number(false)),
                          ],
                        )
                        : Column(
                          children: [
                            number(true),
                            const SizedBox(height: 14),
                            number(false),
                          ],
                        );
                  },
                ),
              ),
            if (!rule.valid)
              Text(
                imageWord(context, 'planInvalid'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (widget.draft == null && widget.planId != null)
              OutlinedButton.icon(
                icon: const Icon(Icons.save_outlined),
                label: Text(imageWord(context, 'saveRule')),
                onPressed: rule.changed && rule.valid ? save : null,
              ),
            if (message != null)
              Semantics(
                liveRegion: true,
                child: Text(imageWord(context, message!)),
              ),
          ],
        ),
      ),
    );
  }
}
