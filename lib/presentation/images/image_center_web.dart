import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/commerce_images_texts.dart';
import '../theme/web_theme_tokens.dart';
import 'image_center.dart';
import 'image_workspace.dart';

class WebImageCenter extends StatefulWidget {
  const WebImageCenter(this.id, {super.key});
  final String? id;
  @override
  State<WebImageCenter> createState() => _WebState();
}

class _WebState extends State<WebImageCenter> {
  @override
  Widget build(BuildContext context) {
    final w = context.watch<ImageWorkspace>();
    final tokens = WebThemeTokens.of(context);
    final slots = visibleImages(context, w, widget.id);
    return Scaffold(
      backgroundColor: tokens.workspaceBackground,
      appBar: AppBar(
        backgroundColor: tokens.surface,
        foregroundColor: tokens.primaryText,
        title: Text(imageWord(context, 'title')),
      ),
      body: Column(
        children: [
          const ImageStatus(),
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.all(24),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (w.superUser) const SuperRules(),
                        if (widget.id == null && w.data.isNotEmpty)
                          ImageFilters(setState),
                        if (slots.isEmpty && w.data.isNotEmpty)
                          Text(imageWord(context, 'empty')),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: widget.id == null ? 470 : 980,
                      mainAxisExtent: widget.id == null ? 300 : 480,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: slots.length,
                    itemBuilder: (_, i) => ImageTile(slots[i]),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            color: tokens.surface,
            child: const PublicationBar(),
          ),
        ],
      ),
    );
  }
}
