import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/core/services/visual_asset_sync_service.dart';

void main() {
  test(
    'sincronização compartilha só a restauração em andamento e mantém a versão',
    () async {
      SharedPreferences.setMockInitialValues({
        'six_visual_assets_last_environment': 'DEV',
        'six_visual_assets_version_DEV': 'v1',
      });
      final sync = VisualAssetSyncService.instance;
      final first = sync.restoreLocalState();
      expect(sync.restoreLocalState(), same(first));
      await first;
      expect(sync.environment, 'DEV');
      expect(sync.version, 'v1');

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('six_visual_assets_version_DEV', 'v2');
      final next = sync.restoreLocalState();
      expect(next, isNot(same(first)));
      await next;
      expect(sync.version, 'v1');
    },
  );
}
