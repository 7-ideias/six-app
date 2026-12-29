import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/commerce_images_texts.dart';
import '../../design_system/themes/six_mobile_color_scheme.dart';
import '../components/mobile/six_mobile_page_shell.dart';
import 'image_center.dart';
import 'image_workspace.dart';

class MobileImageCenter extends StatefulWidget {
  const MobileImageCenter(this.id, {super.key});
  final String? id;
  @override
  State<MobileImageCenter> createState() => _MobileState();
}

class _MobileState extends State<MobileImageCenter> {
  @override
  Widget build(BuildContext context) {
    final w = context.watch<ImageWorkspace>();
    final colors = context.sixMobileColors;
    final slots = visibleImages(context, w, widget.id);
    return SixMobilePageShell(
      title: imageWord(context, 'title'),
      leading: const BackButton(),
      backgroundColor: colors.background,
      primaryColor: colors.primary,
      secondaryColor: colors.secondary,
      accentColor: colors.accent,
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: const PublicationBar(),
        ),
      ),
      bodyBuilder:
          (c, controller, top) => SafeArea(
            top: false,
            child: ListView.builder(
              controller: controller,
              padding: EdgeInsets.fromLTRB(12, top, 12, 20),
              itemCount: slots.length + 1,
              itemBuilder: (_, i) {
                if (i > 0) {
                  return SizedBox(height: 340, child: ImageTile(slots[i - 1]));
                }
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        const ImageStatus(),
                        if (w.superUser) const SuperRules(),
                        if (widget.id == null && w.data.isNotEmpty)
                          ImageFilters(setState),
                        if (slots.isEmpty && w.data.isNotEmpty)
                          Text(imageWord(c, 'empty')),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
    );
  }
}
