import 'package:flutter/widgets.dart';

/// Keep descendant scroll offsets separate from the parent scroll view or
/// ExpansionTile, whose PageStorage entry may contain a boolean.
class SettingsPageStorage extends StatefulWidget {
  const SettingsPageStorage({super.key, required this.child});

  final Widget child;

  @override
  State<SettingsPageStorage> createState() => _SettingsPageStorageState();
}

class _SettingsPageStorageState extends State<SettingsPageStorage> {
  final _bucket = PageStorageBucket();

  @override
  Widget build(BuildContext context) => PageStorage(
    bucket: _bucket,
    child: widget.child,
  );
}
