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

abstract class PlanEditorState<T extends PlanEditor> extends State<T> {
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

  @override
  void initState() {
    super.initState();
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
    prices =
        (plan?.precos.isNotEmpty ?? false)
            ? plan!.precos.map(PriceDraft.fromModel).toList(growable: true)
            : <PriceDraft>[PriceDraft.empty()];
    translations = <String, TranslationDraft>{
      for (final String locale in locales)
        locale: TranslationDraft.fromModel(plan?.traducoes[locale]),
    };
  }

  @override
  void dispose() {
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
    setState(() => prices.add(PriceDraft.empty()));
  }

  void removePrice(int index) {
    if (prices.length == 1) return;
    final PriceDraft removed = prices.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  void submit() {
    final String code = this.code.text.trim().toUpperCase();
    final int? order = int.tryParse(this.order.text.trim());
    if (!RegExp(r'^[A-Z0-9_]{2,40}$').hasMatch(code)) {
      setState(() => error = widget.texts.invalidCode);
      return;
    }
    if (order == null || order < 0) {
      setState(() => error = widget.texts.invalidOrder);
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
        setState(() => error = widget.texts.invalidPrice);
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
        setState(() => error = widget.texts.incompleteTranslation(locale));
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
    if ((limit != null && limit < 1) ||
        trial == null ||
        trial < 0 ||
        loyalty == null ||
        loyalty < 0) {
      setState(() => error = widget.texts.invalidConditions);
      return;
    }

    if (widget.images.changed && !widget.images.valid) {
      setState(() => error = imageWord(context, 'planInvalid'));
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

  factory PriceDraft.empty() => PriceDraft(
    currency: TextEditingController(text: 'BRL'),
    amount: TextEditingController(text: '0'),
    periodicity: 'MENSAL',
  );

  factory PriceDraft.fromModel(AdminPlanoPreco price) => PriceDraft(
    currency: TextEditingController(text: price.currencyCode),
    amount: TextEditingController(text: price.valor.toString()),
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
