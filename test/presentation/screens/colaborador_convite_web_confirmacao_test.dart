import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/presentation/components/user_profile_avatar_image.dart';
import 'package:sixpos/data/models/colaborador_usuario_model.dart';
import 'package:sixpos/data/services/colaborador_usuario/colaborador_usuario_api_client.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/domain/services/etiqueta/etiqueta_service.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/presentation/screens/colaborador_convite_web_body.dart';
import 'package:sixpos/presentation/screens/colaboradores_usuario_web_page.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

class _RegionalizacaoService extends Fake implements RegionalizacaoService {}

class _Etiquetas extends Fake implements EtiquetaService {
  @override
  Future<bool> buscarPermissaoColaborador(String id) async => false;
}

class _Directory extends Fake implements ColaboradorUsuarioApiClient {
  _Directory(this.status);
  final int status;
  bool excluido = false;

  @override
  Future<ColaboradorUsuarioDetalhe> buscarColaborador(String id) async =>
      ColaboradorUsuarioDetalhe.fromJson({
        'objPessoa': {'nome': 'Rui Silva'},
      });

  @override
  Future<void> excluirConvitePendente(String id) async {
    expect(id, 'convite-ana');
    excluido = true;
  }

  @override
  Future<List<ColaboradorUsuarioResumo>> listarColaboradores() async =>
      status == 200
          ? [
            ColaboradorUsuarioResumo.fromJson({
              'nome': 'Joana',
              'foto': 'https://example.com/profile.png',
            }),
            ColaboradorUsuarioResumo.fromJson({'nome': 'Rui Silva'}),
          ]
          : [];

  @override
  Future<List<ConviteColaboradorPendente>> listarConvitesPendentes() async {
    if (status == 403 || status == 500) {
      throw ColaboradorUsuarioApiException(statusCode: status, body: '');
    }
    return status == 200 && !excluido
        ? [
          const ConviteColaboradorPendente(
            id: 'convite-ana',
            nome: 'Ana',
            email: 'ana@example.com',
          ),
        ]
        : [];
  }
}

void main() {
  for (final status in [200, 204, 403, 500]) {
    testWidgets('seção de convites visível, cenário $status', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create:
              (_) => LocaleSettingsProvider(
                regionalizacaoService: _RegionalizacaoService(),
              ),
          child: MaterialApp(
            home: ColaboradoresUsuarioListPage(
              apiClient: _Directory(status),
              etiquetaService: _Etiquetas(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final ctx = tester.element(find.byType(ColaboradoresUsuarioListPage));
      if (status == 204) {
        expect(
          find.text(ctx.t('colaboradores.firstCollaboratorTitle')),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.search_rounded), findsNothing);
        return;
      }
      final tab = find.text(
        '${ctx.t('staff.directory.invites')} (${status == 200 ? '1' : '—'})',
      );
      expect(tab, findsOneWidget);
      expect(find.byIcon(Icons.search_rounded), findsNothing);
      if (status == 200) {
        expect(find.text(ctx.t('staff.directory.partial')), findsNWidgets(2));
        expect(find.text('ana@example.com'), findsNothing);
        expect(
          tester
              .widget<UserProfileAvatarImage>(
                find.byType(UserProfileAvatarImage),
              )
              .imageValue,
          'https://example.com/profile.png',
        );
        expect(find.text('RS'), findsOneWidget);
        await tester.tap(find.text('Rui Silva'));
        await tester.pumpAndSettle();
        final edit = find.widgetWithIcon(FilledButton, Icons.edit_outlined);
        expect(edit, findsOneWidget);
        await tester.tap(edit);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).first, 'Novo nome');
        await tester.tap(find.widgetWithIcon(OutlinedButton, Icons.close));
        await tester.pumpAndSettle();
        expect(
          find.text(ctx.t('staff.directory.discardTitle')),
          findsOneWidget,
        );
        await tester.tap(find.text(ctx.t('staff.directory.discard')));
        await tester.pumpAndSettle();
      }
      await tester.tap(tab);
      await tester.pumpAndSettle();
      expect(
        find.text(switch (status) {
          200 => 'ana@example.com',
          403 => ctx.t('colaborador.invite.pendingForbidden'),
          _ => ctx.t('colaborador.invite.pendingLoadError'),
        }),
        findsOneWidget,
      );
      if (status == 200) {
        await tester.tap(find.byIcon(Icons.delete_outline));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(FilledButton, ctx.t('colaborador.invite.delete')),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(ctx.t('colaborador.invite.nonePending')),
          findsOneWidget,
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });
  }
  for (final brightness in Brightness.values) {
    testWidgets('confirma o destinatário e fecha o cadastro ($brightness)', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create:
              (_) => LocaleSettingsProvider(
                regionalizacaoService: _RegionalizacaoService(),
              ),
          child: MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Scaffold(
              body: Builder(
                builder:
                    (context) => TextButton(
                      onPressed:
                          () =>
                              showNovoColaboradorWebDialog(context, 'Convite'),
                      child: const Text('Abrir cadastro'),
                    ),
              ),
            ),
          ),
        ),
      );

      final abrir = find.text('Abrir cadastro');
      final formulario = find.byType(ColaboradorConviteWebBody);
      await tester.tap(abrir);
      await tester.pumpAndSettle();
      Navigator.of(tester.element(formulario)).pop();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);

      await tester.tap(abrir);
      await tester.pumpAndSettle();
      const email = 'colaborador@example.com';
      Navigator.of(tester.element(formulario)).pop(email);
      await tester.pumpAndSettle();
      expect(formulario, findsNothing);
      expect(find.text(email), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(FilledButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(abrir.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
