import '../../../core/utils/onboarding_input.dart';
import '../../../core/utils/limite_entrada.dart';
import '../../../core/utils/entrada_pessoa.dart';
import 'package:flutter/material.dart';

import '../../../l10n/perfil_negocio_texts.dart';
import 'package:provider/provider.dart';
import '../../../providers/locale_settings_provider.dart';
import '../../../providers/perfil_negocio_editor_controller.dart';
import '../../theme/web_theme_tokens.dart';
import '../perfil_negocio_icons.dart';
import '../six_backend_loading.dart';

class PerfilNegocioWebForm extends StatelessWidget {
  const PerfilNegocioWebForm({
    super.key,
    required this.controller,
    required this.etapa,
  });

  final PerfilNegocioEditorController controller;
  final int etapa;

  @override
  Widget build(BuildContext context) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    if (controller.carregando) {
      return SixBackendLoading(
        title: perfilNegocioText(context, 'loading'),
        subtitle: perfilNegocioText(context, 'description'),
        backgroundColor: tokens.surfaceElevated,
        borderColor: tokens.cardBorder,
      );
    }

    if (controller.catalogo == null) {
      final String errorKey = controller.erro ?? 'loadError';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _Message(text: perfilNegocioText(context, errorKey), error: true),
          if (errorKey != 'forbidden') ...<Widget>[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: controller.carregar,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(perfilNegocioText(context, 'retry')),
            ),
          ],
        ],
      );
    }

    if (controller.erro == 'forbidden') {
      return _Message(
        text: perfilNegocioText(context, 'forbidden'),
        error: true,
      );
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (BuildContext context, Widget? child) {
        final String title = perfilNegocioText(
          context,
          etapa == 0
              ? 'segmentTitle'
              : etapa == 1
              ? 'activityTitle'
              : 'goalTitle',
        );
        final String subtitle = perfilNegocioText(
          context,
          etapa == 0
              ? (controller.multiSegmentos
                  ? 'multiSegmentSubtitle'
                  : 'segmentSubtitle')
              : etapa == 1
              ? 'activitySubtitle'
              : 'goalSubtitle',
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: TextStyle(
                color: tokens.primaryText,
                fontSize: 25,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              subtitle,
              style: TextStyle(color: tokens.secondaryText, height: 1.45),
            ),
            const SizedBox(height: 22),
            if (etapa == 0 &&
                controller.permitirMultiplo &&
                !controller.multiSegmentos)
              OutlinedButton.icon(
                onPressed: controller.ativarSelecaoMultipla,
                icon: const Icon(Icons.add),
                label: Text(perfilNegocioText(context, 'enableMultiSegments')),
              ),
            if (etapa == 0) _segmentos(context, tokens),
            if (etapa == 1) _atividades(context, tokens),
            if (etapa == 2) _objetivos(context, tokens),
            if (controller.erro != null &&
                controller.erro != 'forbidden') ...<Widget>[
              const SizedBox(height: 14),
              _Message(
                text: perfilNegocioText(context, controller.erro!),
                error: true,
              ),
            ],
            if (etapa == 2) ...<Widget>[
              const SizedBox(height: 16),
              _Message(text: perfilNegocioText(context, 'notice')),
            ],
          ],
        );
      },
    );
  }

  Widget _multiplos(BuildContext context, WebThemeTokens tokens) {
    final lang =
        context.read<LocaleSettingsProvider>().currentLocale.languageCode;
    final items =
        controller.catalogo!.segmentos
            .where((s) => s.ativo || controller.selecoes.containsKey(s.codigo))
            .toList();
    String nome(String codigo) {
      final match = items.where((s) => s.codigo == codigo).firstOrNull;
      return match?.traducoes[lang] ??
          perfilNegocioText(context, 'segment.$codigo');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children:
              items
                  .map(
                    (item) => SizedBox(
                      width: 240,
                      child: _Tile(
                        title: nome(item.codigo),
                        icon: perfilNegocioIcon(item.codigo),
                        selected: controller.selecoes.containsKey(item.codigo),
                        tokens: tokens,
                        onTap: () => controller.alternarSegmento(item.codigo),
                        trailing: Icon(
                          controller.selecoes.containsKey(item.codigo)
                              ? Icons.check_box
                              : Icons.check_box_outline_blank,
                        ),
                      ),
                    ),
                  )
                  .toList(),
        ),
        const SizedBox(height: 10),
        if (controller.selecoes.isNotEmpty) ...[
          Text(perfilNegocioText(context, 'primarySegment')),
          Wrap(
            spacing: 8,
            children:
                controller.selecoes.keys
                    .map(
                      (v) => ChoiceChip(
                        label: Text(nome(v)),
                        selected: controller.segmento == v,
                        onSelected: (_) => controller.definirPrincipal(v),
                      ),
                    )
                    .toList(),
          ),
        ],
        for (final item in items.where(
          (s) => controller.selecoes.containsKey(s.codigo),
        )) ...[
          const SizedBox(height: 12),
          Text(
            '${nome(item.codigo)} · ${perfilNegocioText(context, "subsegment")}',
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                item.subsegmentos
                    .map(
                      (v) => _Chip(
                        text:
                            item.traducoesEspecialidades[v]?[lang] ??
                            perfilNegocioText(context, "sub.$v"),
                        selected: controller.selecoes[item.codigo]!.contains(v),
                        tokens: tokens,
                        onTap:
                            () => controller.alternarEspecialidade(
                              item.codigo,
                              v,
                            ),
                      ),
                    )
                    .toList(),
          ),
          Wrap(
            spacing: 8,
            children:
                (controller.personalizadas[item.codigo] ?? {})
                    .map(
                      (v) => InputChip(
                        label: Text(v),
                        onDeleted:
                            () =>
                                controller.removerEspecialidade(item.codigo, v),
                      ),
                    )
                    .toList(),
          ),
          TextFormField(
            key: ValueKey('especialidade-${item.codigo}'),
            maxLength: OnboardingInput.especialidade,
            maxLengthEnforcement: LimiteEntrada.controlePorFormatador,
            inputFormatters: [
              OnboardingInput.formatter(OnboardingInput.especialidade),
            ],
            buildCounter: EntradaPessoa.contador,
            decoration: InputDecoration(
              labelText: perfilNegocioText(context, 'addSpecialty'),
            ),
            textInputAction: TextInputAction.done,
            onFieldSubmitted:
                (v) => controller.adicionarEspecialidade(item.codigo, v),
          ),
        ],
      ],
    );
  }

  Widget _segmentos(BuildContext context, WebThemeTokens tokens) {
    if (controller.multiSegmentos) return _multiplos(context, tokens);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width =
                constraints.maxWidth >= 760
                    ? (constraints.maxWidth - 24) / 3
                    : constraints.maxWidth >= 500
                    ? (constraints.maxWidth - 12) / 2
                    : constraints.maxWidth;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: controller.catalogo!.segmentos
                  .map((item) {
                    final bool selected = controller.segmento == item.codigo;
                    return SizedBox(
                      width: width,
                      child: _Tile(
                        title: perfilNegocioText(
                          context,
                          'segment.${item.codigo}',
                        ),
                        icon: perfilNegocioIcon(item.codigo),
                        selected: selected,
                        tokens: tokens,
                        onTap: () => controller.selecionarSegmento(item.codigo),
                      ),
                    );
                  })
                  .toList(growable: false),
            );
          },
        ),
        if (controller.segmento != null &&
            controller.subsegmentos.isNotEmpty) ...<Widget>[
          const SizedBox(height: 20),
          Text(
            perfilNegocioText(context, 'subsegment'),
            style: TextStyle(
              color: tokens.primaryText,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _Chip(
                text: perfilNegocioText(context, 'noSpecialty'),
                selected: controller.subsegmento == null,
                tokens: tokens,
                onTap: () => controller.selecionarSubsegmento(null),
              ),
              ...controller.subsegmentos.map(
                (String value) => _Chip(
                  text: perfilNegocioText(context, 'sub.$value'),
                  selected: controller.subsegmento == value,
                  tokens: tokens,
                  onTap: () => controller.selecionarSubsegmento(value),
                ),
              ),
            ],
          ),
        ],
        if (controller.segmento == 'OUTRO') ...<Widget>[
          const SizedBox(height: 18),
          TextFormField(
            key: const ValueKey<String>('perfil-negocio-outro-web'),
            initialValue: controller.descricaoOutro,
            maxLength: OnboardingInput.especialidade,
            maxLengthEnforcement: LimiteEntrada.controlePorFormatador,
            inputFormatters: [
              OnboardingInput.formatter(OnboardingInput.especialidade),
            ],
            buildCounter: EntradaPessoa.contador,
            onChanged: controller.atualizarDescricaoOutro,
            style: TextStyle(color: tokens.primaryText),
            decoration: InputDecoration(
              labelText: perfilNegocioText(context, 'otherDescription'),
              filled: true,
              fillColor: tokens.inputBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _atividades(BuildContext context, WebThemeTokens tokens) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width =
            constraints.maxWidth >= 680
                ? (constraints.maxWidth - 12) / 2
                : constraints.maxWidth;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: controller.catalogo!.atividades
              .map((String codigo) {
                final bool selected = controller.atividades.contains(codigo);
                return SizedBox(
                  width: width,
                  child: _Tile(
                    title: perfilNegocioText(context, 'activity.$codigo'),
                    icon: perfilNegocioIcon(codigo),
                    selected: selected,
                    tokens: tokens,
                    onTap: () => controller.alternarAtividade(codigo),
                    trailing: Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      color: selected ? tokens.info : tokens.mutedText,
                    ),
                  ),
                );
              })
              .toList(growable: false),
        );
      },
    );
  }

  Widget _objetivos(BuildContext context, WebThemeTokens tokens) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width =
            constraints.maxWidth >= 680
                ? (constraints.maxWidth - 12) / 2
                : constraints.maxWidth;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: controller.catalogo!.objetivos
              .map((String codigo) {
                final bool selected = controller.objetivo == codigo;
                return SizedBox(
                  width: width,
                  child: _Tile(
                    title: perfilNegocioText(context, 'goal.$codigo'),
                    icon: perfilNegocioIcon(codigo),
                    selected: selected,
                    tokens: tokens,
                    onTap: () => controller.selecionarObjetivo(codigo),
                    trailing: Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: selected ? tokens.info : tokens.mutedText,
                    ),
                  ),
                );
              })
              .toList(growable: false),
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.title,
    required this.icon,
    required this.selected,
    required this.tokens,
    required this.onTap,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final bool selected;
  final WebThemeTokens tokens;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? tokens.selectedBackground : tokens.inputBackground,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? tokens.selectedBorder : tokens.cardBorder,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color:
                      selected
                          ? tokens.selectedBackground
                          : tokens.surfaceMuted,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  icon,
                  size: 19,
                  color: selected ? tokens.info : tokens.secondaryText,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: tokens.primaryText,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              trailing ??
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: selected ? tokens.info : tokens.mutedText,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.text,
    required this.selected,
    required this.tokens,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final WebThemeTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? tokens.selectedBackground : tokens.inputBackground,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? tokens.selectedBorder : tokens.cardBorder,
            ),
          ),
          child: Text(
            text,
            style: TextStyle(
              color: selected ? tokens.info : tokens.primaryText,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.error = false});
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final Color color = error ? tokens.danger : tokens.secondaryText;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color:
            error ? tokens.danger.withValues(alpha: 0.08) : tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color:
              error ? tokens.danger.withValues(alpha: 0.28) : tokens.cardBorder,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          height: 1.4,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
