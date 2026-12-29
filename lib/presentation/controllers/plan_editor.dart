import 'package:provider/provider.dart';
import '../../providers/locale_settings_provider.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../../l10n/commerce_images_texts.dart';
import '../../l10n/plan_texts.dart';
import '../../core/services/admin_planos_service.dart';
import '../images/image_plan_fields.dart';

abstract class PlanEditor extends StatefulWidget {
  const PlanEditor({
    super.key,
    required this.plano,
    required this.texts,
    required this.images,
  });
  final ImagePlanDraft images;
  final AdminPlanoPublico? plano;
  final PlanTexts texts;
}

abstract class PlanEditorState<T extends PlanEditor> extends State<T>
    with SingleTickerProviderStateMixin {
  final List<String> locales = <String>['pt-BR', 'en-US', 'es-ES'];
  final List<String> status = <String>['RASCUNHO', 'PUBLICADO', 'ARQUIVADO'];
  final List<String> periodicities = <String>[
    'GRATUITO',
    'MENSAL',
    'ANUAL',
    'UNICO',
  ];

  late final TextEditingController code;
  late final TextEditingController order;
  late final TextEditingController trialDays;
  late final TextEditingController userLimit;
  late final TextEditingController loyaltyMonths;
  late final Map<String, TranslationDraft> translations;
  late List<PriceDraft> prices;
  late String selectedStatus;
  late bool featured;
  late bool cancelAnytime;
  String? error;
  late final TabController tabs;
  late String language;
  late final String _initial;
  bool _asking = false;
  bool get dirty => widget.images.changed || snapshot() != _initial;
  String snapshot() => jsonEncode([
    code.text,
    order.text,
    trialDays.text,
    userLimit.text,
    loyaltyMonths.text,
    selectedStatus,
    featured,
    cancelAnytime,
    for (final p in prices) [p.currency.text, p.amount.text, p.periodicity],
    for (final t in translations.values)
      [t.name.text, t.description.text, t.cta.text, t.features.text],
  ]);
  void changed() {
    if (mounted) setState(() => error = null);
  }

  void invalid(int index, String message, {String? locale}) {
    FocusScope.of(context).unfocus();
    setState(() {
      if (locale != null) language = locale;
      error = message;
      tabs.animateTo(index);
    });
  }

  Future<bool?> confirmDiscard();
  Future<void> closeEditor() async {
    if (_asking) return;
    _asking = true;
    try {
      if (dirty && await confirmDiscard() != true) return;
      if (mounted) Navigator.of(context).pop();
    } finally {
      _asking = false;
    }
  }

  late final String separator;

  String priceText(double value) {
    final fixed = value.toStringAsFixed(2);
    // Keep all supplied decimal places for currencies with higher precision.
    final raw = double.tryParse(fixed) == value ? fixed : value.toString();
    return raw.replaceAll('.', separator);
  }

  void watchPrice(PriceDraft p) {
    p.amount.addListener(changed);
    p.currency.addListener(changed);
  }

  String languageName(String value) => switch (value) {
    'pt-BR' => 'Português',
    'es-ES' => 'Español',
    _ => 'English',
  };
  String get planTitle {
    final name = translations[language]!.name.text.trim();
    return name.isNotEmpty ? name : code.text.trim();
  }

  @override
  void initState() {
    super.initState();
    tabs = TabController(length: 5, vsync: this);
    language = locales.firstWhere(
      (l) => l.startsWith(widget.texts.language),
      orElse: () => locales.first,
    );
    final AdminPlanoPublico? plan = widget.plano;
    code = TextEditingController(text: plan?.codigo ?? '');
    order = TextEditingController(text: '${plan?.ordemExibicao ?? 0}');
    trialDays = TextEditingController(
      text: '${plan?.condicoes.diasTeste ?? 0}',
    );
    userLimit = TextEditingController(
      text: plan?.condicoes.limiteUsuarios?.toString() ?? '',
    );
    loyaltyMonths = TextEditingController(
      text: '${plan?.condicoes.mesesFidelidade ?? 0}',
    );
    selectedStatus = plan?.status ?? 'RASCUNHO';
    featured = plan?.destaque ?? false;
    cancelAnytime = plan?.condicoes.cancelamentoLivre ?? false;
    separator =
        context.read<LocaleSettingsProvider?>()?.decimalSeparator ??
        (widget.texts.en ? '.' : ',');
    prices =
        (plan?.precos.isNotEmpty ?? false)
            ? plan!.precos
                .map((p) => PriceDraft.fromModel(p, priceText(p.valor)))
                .toList(growable: true)
            : <PriceDraft>[PriceDraft.empty(priceText(0))];
    translations = <String, TranslationDraft>{
      for (final String locale in locales)
        locale: TranslationDraft.fromModel(plan?.traducoes[locale]),
    };
    _initial = snapshot();
    for (final c in [
      code,
      order,
      trialDays,
      userLimit,
      loyaltyMonths,
      for (final t in translations.values) ...[
        t.name,
        t.description,
        t.cta,
        t.features,
      ],
    ]) {
      c.addListener(changed);
    }
    for (final p in prices) {
      watchPrice(p);
    }
  }

  @override
  void dispose() {
    tabs.dispose();
    code.dispose();
    order.dispose();
    trialDays.dispose();
    userLimit.dispose();
    loyaltyMonths.dispose();
    for (final PriceDraft price in prices) {
      price.dispose();
    }
    for (final TranslationDraft translation in translations.values) {
      translation.dispose();
    }
    super.dispose();
  }

  void addPrice() {
    final p = PriceDraft.empty(priceText(0));
    watchPrice(p);
    prices.add(p);
    changed();
  }

  void removePrice(int index) {
    if (prices.length == 1) return;
    final PriceDraft removed = prices.removeAt(index);
    removed.dispose();
    changed();
  }

  void submit() {
    final String code = this.code.text.trim().toUpperCase();
    final int? order = int.tryParse(this.order.text.trim());
    if (!RegExp(r'^[A-Z0-9_]{2,40}$').hasMatch(code)) {
      invalid(0, widget.texts.invalidCode);
      return;
    }
    if (order == null || order < 0) {
      invalid(0, widget.texts.invalidOrder);
      return;
    }

    final List<AdminPlanoPreco> prices = <AdminPlanoPreco>[];
    final priceKeys = <String>{};
    for (final PriceDraft draft in this.prices) {
      final String currency = draft.currency.text.trim().toUpperCase();
      final double? amount = double.tryParse(
        draft.amount.text.trim().replaceAll(',', '.'),
      );
      if (!RegExp(r'^[A-Z]{3}$').hasMatch(currency) ||
          amount == null ||
          amount < 0 ||
          !amount.isFinite ||
          !priceKeys.add('$currency:${draft.periodicity}')) {
        invalid(1, widget.texts.invalidPrice);
        return;
      }
      prices.add(
        AdminPlanoPreco(
          currencyCode: currency,
          valor: amount,
          periodicidade: draft.periodicity,
        ),
      );
    }

    final Map<String, AdminPlanoTraducao> translations =
        <String, AdminPlanoTraducao>{};
    for (final String locale in locales) {
      final TranslationDraft draft = this.translations[locale]!;
      if (draft.name.text.trim().isEmpty || draft.cta.text.trim().isEmpty) {
        invalid(4, widget.texts.incompleteTranslation(locale), locale: locale);
        return;
      }
      translations[locale] = AdminPlanoTraducao(
        nome: draft.name.text,
        descricao: draft.description.text,
        chamadaAcao: draft.cta.text,
        beneficios: draft.features.text
            .split('\n')
            .map((String value) => value.trim())
            .where((String value) => value.isNotEmpty)
            .toList(growable: false),
      );
    }

    final int? limit =
        userLimit.text.trim().isEmpty
            ? null
            : int.tryParse(userLimit.text.trim());
    final int? trial = int.tryParse(trialDays.text.trim());
    final int? loyalty = int.tryParse(loyaltyMonths.text.trim());
    if ((userLimit.text.trim().isNotEmpty && limit == null) ||
        (limit != null && limit < 1) ||
        trial == null ||
        trial < 0 ||
        loyalty == null ||
        loyalty < 0) {
      invalid(3, widget.texts.invalidConditions);
      return;
    }

    if (widget.images.changed && !widget.images.valid) {
      invalid(2, imageWord(context, 'planInvalid'));
      return;
    }
    Navigator.of(context).pop(
      AdminPlanoSalvarInput(
        codigo: code,
        status: selectedStatus,
        destaque: featured,
        ordemExibicao: order,
        precos: prices,
        condicoes: AdminPlanoCondicoes(
          diasTeste: trial,
          limiteUsuarios: limit,
          mesesFidelidade: loyalty,
          cancelamentoLivre: cancelAnytime,
        ),
        traducoes: translations,
      ),
    );
  }
}

class PriceDraft {
  PriceDraft({
    required this.currency,
    required this.amount,
    required this.periodicity,
  });

  factory PriceDraft.empty(String initial) => PriceDraft(
    currency: TextEditingController(text: 'BRL'),
    amount: TextEditingController(text: initial),
    periodicity: 'MENSAL',
  );

  factory PriceDraft.fromModel(AdminPlanoPreco price, String initial) =>
      PriceDraft(
        currency: TextEditingController(text: price.currencyCode),
        amount: TextEditingController(text: initial),
        periodicity: price.periodicidade,
      );

  final TextEditingController currency;
  final TextEditingController amount;
  String periodicity;

  void dispose() {
    currency.dispose();
    amount.dispose();
  }
}

class TranslationDraft {
  TranslationDraft({
    required this.name,
    required this.description,
    required this.cta,
    required this.features,
  });

  factory TranslationDraft.fromModel(AdminPlanoTraducao? translation) {
    return TranslationDraft(
      name: TextEditingController(text: translation?.nome ?? ''),
      description: TextEditingController(text: translation?.descricao ?? ''),
      cta: TextEditingController(text: translation?.chamadaAcao ?? ''),
      features: TextEditingController(
        text: translation?.beneficios.join('\n') ?? '',
      ),
    );
  }

  final TextEditingController name;
  final TextEditingController description;
  final TextEditingController cta;
  final TextEditingController features;

  void dispose() {
    name.dispose();
    description.dispose();
    cta.dispose();
    features.dispose();
  }
}
