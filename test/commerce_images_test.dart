import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/presentation/images/image_workspace.dart';
import 'package:sixpos/presentation/images/image_crop.dart';
import 'package:sixpos/presentation/images/image_center_web.dart';
import 'package:sixpos/presentation/images/image_center_mobile.dart';
import 'package:sixpos/l10n/commerce_images_texts.dart';
import 'package:sixpos/core/services/commerce_images_service.dart';
import 'package:sixpos/providers/empresa_provider.dart';

void main() {
  testWidgets("preview fits a tall crop and supports dragging", (tester) async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawColor(Colors.red, BlendMode.src);
    final source = recorder.endRecording().toImageSync(320, 180);
    addTearDown(source.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ImageCrop(
            source: source,
            slot: const {"width": 800, "height": 1000},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(Slider), findsOneWidget);
    await tester.drag(find.byType(Slider), const Offset(90, 0));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
  const web = 'PDV_FRENTE_WEB_NOVA_VENDA',
      mobile = 'PDV_FRENTE_MOBILE_NOVA_VENDA';
  ImageWorkspace model() => ImageWorkspace('pt')
    ..data = {
      'slots': <RowData>[
        for (final id in [web, mobile])
          {
            'id': id,
            'area': id.contains('WEB') ? 'PDV_FRENTE_WEB' : 'PDV_FRENTE_MOBILE',
            'width': 1600,
            'height': 600,
            'label': 'images.test',
            'name': 'Nova venda',
            'platform': id.contains('WEB') ? 'WEB' : 'MOBILE',
          },
      ],
      'state': <String, dynamic>{},
    };
  test('cover crop stays inside the original in both orientations', () {
    for (final target in [const Size(1600, 600), const Size(800, 1000)]) {
      for (final zoom in [1.0, 2.0, 4.0]) {
        final region = imageRegion(
          const Size(1920, 1080),
          target,
          zoom,
          const Offset(1, 0),
        );
        expect(region.size.aspectRatio, closeTo(target.aspectRatio, 1e-6));
        expect(region.right, lessThanOrEqualTo(1920));
        expect(region.top, 0);
      }
    }
  });
  test('independent drafts, module scope and company invalidation', () {
    final w = model();
    expect(w.pair(w.slots.first)?['id'], mobile);
    w.state['active'] = <String, dynamic>{
      mobile: {'image': 'mobile'},
      web: {'image': 'old'},
    };
    w.state['drafts'] = <String, dynamic>{
      web: {'image': 'draft'},
    };
    expect(w.url(web), endsWith('/draft'));
    expect(w.url(mobile), endsWith('/mobile'));
    w.area = 'PDV_FRENTE_WEB';
    expect(w.resets.single['id'], web);
    w.drafts[web] = {'image': null};
    expect(w.url(web), isNull);
    EmpresaProvider().clear();
    expect(w.data, isEmpty);
    expect(w.invalid, isTrue);
    w.dispose();
  });
  test('mobile reset draft preserves the web image until discarded', () {
    final w = model();
    addTearDown(w.dispose);
    w.state['active'] = <String, dynamic>{
      mobile: {'image': 'mobile-original'},
      web: {'image': 'web-original'},
    };
    w.state['drafts'] = <String, dynamic>{
      mobile: {'image': null},
    };
    expect(w.url(mobile), isNull);
    expect(w.url(web), endsWith('/web-original'));
    w.drafts.remove(mobile);
    expect(w.url(mobile), endsWith('/mobile-original'));
    expect(w.url(web), endsWith('/web-original'));
  });
  test('all editor strings have three translations', () {
    for (final entry in imageWords.values) {
      expect(entry.length, 3);
      expect(entry.every((s) => s.isNotEmpty), isTrue);
    }
  });
  for (final dark in [false, true]) {
    for (final mobileLayout in [false, true]) {
      testWidgets('Image center mobile=$mobileLayout dark=$dark', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize =
            mobileLayout ? const Size(390, 844) : const Size(1280, 860);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? ThemeData.dark() : ThemeData.light(),
            home: ChangeNotifierProvider(
              create: (_) => model(),
              child:
                  mobileLayout
                      ? const MobileImageCenter(null)
                      : const WebImageCenter(null),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Web · New sale'), findsWidgets);
        expect(find.byIcon(Icons.photo_camera_outlined), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
