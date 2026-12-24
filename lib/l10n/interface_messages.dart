// Local fallback for offline sessions. Server catalogs take priority.
const interfaceMessages = <String, Map<String, String>>{
  'en': {
    'settingsDirectory.defaultsRestoredFor': 'Defaults restored for "{section}".',
    'agenda.actionUnavailable': 'This action is not available yet.',
    'purchases.noSupplier': "Draft without supplier",
    'purchases.created': "Purchase confirmed and payables created.",
    'purchases.pendingSync': "Purchase confirmed. Financial sync pending.",
    'purchases.scheduled': "Installments added to the financial schedule.",
    'purchases.retry': "Financial sync pending. Automatic retry enabled.",
    'purchases.required': "Required",
    'purchases.saving': "Saving...",
    'purchases.confirmPurchase': "Confirm purchase",
    'purchases.receiveError': "Could not open receiving",
    'purchases.confirmError': "Could not confirm",
    'purchases.syncError': "Financial sync failed",
    'purchases.status': "Status",
    'purchases.inventory': "Inventory",
    'purchases.finance': "Finances",
    'purchases.doc': "Document",
    'purchases.rascunho': "Draft",
    'purchases.confirmada': "Confirmed",
    'purchases.cancelada': "Canceled",
    'purchases.pendente': "Pending",
    'purchases.parcial': "Partial",
    'purchases.recebida': "Received",
    'purchases.total': "Full",
    'purchases.concluida': "Completed",
    'purchases.nao_aplicavel': "Not applicable",
    'purchases.erro': "Error",
    'purchases.compra_legada': "Legacy purchase",
    'purchases.catalogRequirement': 'Add new products to the catalog before adding them to a purchase.',
    'purchases.supplierScope': 'This supplier will be saved for the authorized businesses on this account.',
    'purchases.paymentNotice': 'Record payments in the financial schedule after confirmation.',
    'purchases.payableNotice': 'Confirmation creates payables in the financial schedule.',
    'purchases.sync': 'Sync financial records',
    'purchases.purchaseNotice': 'Confirmation creates payables. Receiving goods updates stock.',
    'compras.field.documentNumber': 'Document number',
    'compras.field.notes': 'Notes',
    'compras.field.freight': 'Freight',
    'compras.field.generalDiscount': 'Overall discount',
    'compras.field.otherAdditions': 'Other charges',
    'compras.field.installments': 'Installments',
    'compras.field.firstDueDate': 'First due date',
    'purchases.rate': 'Exchange rate',
    'purchases.purchase': 'Purchase',
    'purchases.conversion': 'Amount in the accounting currency for one unit of the original currency.',
    'purchases.payments': 'Confirm to create payables. Record payments in the financial schedule.',
    'purchases.confirm': 'Confirmation creates payables. Stock changes only when goods are received.',
    'report.netRevenue': 'Net revenue',
    'report.margin': 'Operating margin',
    'report.average': 'Average ticket',
    'report.serviceNps': 'Service NPS',
    'report.revenueTarget': 'Sales vs. target (thousands)',
    "configuracoes.accentColor": "Accent",
    "configuracoes.accessAndSession": "Access and session",
    "configuracoes.accessAndSessionSubtitle":
        "Prepare protection policies for authentication and account usage.",
    "configuracoes.activeLanguage": "Active language",
    "configuracoes.addProducts": "Add Products",
    "configuracoes.addReports": "Add Reports",
    "configuracoes.address": "Address",
    "configuracoes.alertColor": "Alert",
    "configuracoes.allowCustomWebCover": "Allow custom web cover",
    "configuracoes.allowCustomWebCoverSubtitle":
        "Prepares the platform for a future institutional image on the web login screen.",
    "configuracoes.allowEditAfterClosing": "Allow editing after closing",
    "configuracoes.allowEditAfterClosingSubtitle":
        "Controls changes after cash or operation closing.",
    "configuracoes.allowManualDiscount": "Manual discount allowed",
    "configuracoes.allowManualDiscountSubtitle":
        "Allows counter discount according to the configured limit.",
    "configuracoes.allowManualSending": "Allow manual sending",
    "configuracoes.allowManualSendingSubtitle":
        "Allows operators to resend messages when needed.",
    "configuracoes.allowMultipleCurrencies": "Allow multiple currencies",
    "configuracoes.allowMultipleCurrenciesSubtitle":
        "Keeps the base ready for international scenarios and future conversion.",
    "configuracoes.allowMultipleLogin": "Allow multiple login",
    "configuracoes.allowMultipleLoginSubtitle":
        "Allows simultaneous use on more than one device.",
    "configuracoes.allowSaleWithoutStock": "Allow sale without stock",
    "configuracoes.allowSaleWithoutStockSubtitle":
        "Allows sales even when the product balance is zero.",
    "configuracoes.appearanceTitle": "Appearance and visual customization",
    "configuracoes.applyFinancialRounding": "Apply financial rounding",
    "configuracoes.applyFinancialRoundingSubtitle":
        "Standardizes calculations and prevents cent differences in documents and totals.",
    "configuracoes.automaticMessages": "Automatic messages",
    "configuracoes.automaticMessagesSubtitle":
        "Configure messages used in store journeys.",
    "configuracoes.automaticStatusSending": "Automatic status sending",
    "configuracoes.automaticStatusSendingSubtitle":
        "Sends messages when the work order step changes.",
    "configuracoes.back": "Back",
    "configuracoes.brandColors": "Brand colors",
    "configuracoes.brandColorsSubtitle":
        "Adjust the main palette used in screens, cards and highlights.",
    "configuracoes.businessHoursApplyWeekdays": "Apply Monday to Friday",
    "configuracoes.businessHoursClosed": "Closed",
    "configuracoes.businessHoursClosedDescription": "No service on this day.",
    "configuracoes.businessHoursCopyMonday": "Copy Monday to weekdays",
    "configuracoes.businessHoursEnd": "End",
    "configuracoes.businessHoursHelper":
        "Use closed for days without service. Hours are saved by weekday and can be shown on the public service link.",
    "configuracoes.businessHoursInvalid":
        "Review business hours before saving.",
    "configuracoes.businessHoursOpen": "Open",
    "configuracoes.businessHoursStart": "Start",
    "configuracoes.businessHoursStartBeforeEnd":
        "The start time must be before the end time.",
    "configuracoes.businessHoursSubtitle":
        "Set when the business serves customers and show this information on the public service tracking page.",
    "configuracoes.businessHoursTitle": "Business hours",
    "configuracoes.businessHoursTo": "to",
    "configuracoes.businessIdentity": "Business identity",
    "configuracoes.businessIdentitySubtitle":
        "Information used in document headers, reports, work orders and store communication.",
    "configuracoes.cashOpening": "Cash opening",
    "configuracoes.closeInactiveSessions": "Close inactive sessions",
    "configuracoes.closeInactiveSessionsSubtitle":
        "Reduces the risk of unauthorized access on shared computers.",
    "configuracoes.communicationTitle": "Communication and notifications",
    "configuracoes.companyLanguage": "Business language",
    "configuracoes.companyName": "Company name",
    "configuracoes.configs": "Configs",
    "configuracoes.contextualTips": "Show contextual tips",
    "configuracoes.contextualTipsSubtitle":
        "Helps new operators during the adoption curve.",
    "configuracoes.controlStock": "Control stock",
    "configuracoes.controlStockSubtitle":
        "Updates product balance and enables operational reports.",
    "configuracoes.countryPoland": "Poland",
    "configuracoes.countryRegion": "Country / region",
    "configuracoes.currency": "Currency",
    "configuracoes.currencyAndFinancialStandard":
        "Currency and financial standardization",
    "configuracoes.currencyAndFinancialStandardSubtitle":
        "These settings impact dashboards, sales, work orders, quotes and documents.",
    "configuracoes.currencyPln": "Polish złoty",
    "configuracoes.dateFormat": "Date format",
    "configuracoes.decimalComma": "Comma",
    "configuracoes.decimalDot": "Period",
    "configuracoes.decimalPlaces": "Decimal places",
    "configuracoes.decimalSeparator": "Decimal separator",
    "configuracoes.defaultDocumentFooter":
        "Thank you for your preference. This document was generated automatically by Six.",
    "configuracoes.defaultFooter": "Default footer",
    "configuracoes.defaultOrderCreated":
        "Your work order has been created successfully.",
    "configuracoes.defaultReadyPickup": "Your device is ready for pickup.",
    "configuracoes.defaultSignature":
        "The Six team thanks you for contacting us. If you have any questions, we are available.",
    "configuracoes.defaultTerms":
        "After quote approval, additional parts may be required according to the technical analysis.",
    "configuracoes.descAppearance":
        "Theme, visual density, system branding and Six visual customization.",
    "configuracoes.descCommunication":
        "Automatic messages, notification channels and customer contact preferences.",
    "configuracoes.descDocuments":
        "Templates, footers, terms and visual components for PDFs and receipts.",
    "configuracoes.descGeneral":
        "Company details, business identity and core information for documents and communication.",
    "configuracoes.descOperation":
        "Sales rules, technical service rules, operational control and flow behavior.",
    "configuracoes.descRegionalization":
        "Language, country, currency, time zone, date formats and financial standards.",
    "configuracoes.descSecurity":
        "Session, authentication, access, protection policies and account security management.",
    "configuracoes.descUser":
        "Personal operator settings to improve productivity and day-to-day experience.",
    "configuracoes.desktopNotifications": "Desktop notifications",
    "configuracoes.desktopNotificationsSubtitle":
        "Keeps alerts visible while using the system on the web.",
    "configuracoes.disabled": "Disabled",
    "configuracoes.discountAndServiceStatus": "Discounts and service statuses",
    "configuracoes.discountAndServiceStatusSubtitle":
        "Configure commercial limits and technical service operational steps.",
    "configuracoes.documentCurrency": "Document currency",
    "configuracoes.documentLanguage": "Document language",
    "configuracoes.documentTemplates": "Document templates",
    "configuracoes.documentTemplatesSubtitle":
        "Set the visual pattern for quotes, work orders, receipts and vouchers.",
    "configuracoes.documentsTitle": "Documents and receipts",
    "configuracoes.enableMfa": "Enable MFA",
    "configuracoes.enableMfaSubtitle": "Adds an extra security layer to login.",
    "configuracoes.enabled": "Enabled",
    "configuracoes.favoriteShortcuts": "Favorite shortcuts",
    "configuracoes.favoriteShortcutsSubtitle":
        "Keep quick access to the most used operation flows.",
    "configuracoes.firstDayOfWeek": "First day of week",
    "configuracoes.generalTitle": "Institutional settings",
    "configuracoes.generateCommission": "Generate employee commission",
    "configuracoes.generateCommissionSubtitle":
        "Enables future commission calculation per sale or service.",
    "configuracoes.hidePanel": "Hide panel",
    "configuracoes.homePage": "Home page",
    "configuracoes.institutionalBranding": "Institutional branding",
    "configuracoes.institutionalBrandingSubtitle":
        "Structure how the brand appears on the web, PDFs and future system communication.",
    "configuracoes.language": "Language",
    "configuracoes.languageAndConventions": "Language and regional conventions",
    "configuracoes.languageAndConventionsSubtitle":
        "Set the company local experience, including language, time zone and display patterns.",
    "configuracoes.loadingLanguageMessage":
        "Downloading the translation package and preparing the screen texts...",
    "configuracoes.loadingLanguageTitle": "Updating language",
    "configuracoes.mainCurrency": "Main currency",
    "configuracoes.mainCurrencyField": "Main currency",
    "configuracoes.mainEmail": "Main email",
    "configuracoes.mandatoryCashOpening": "Mandatory cash opening",
    "configuracoes.mandatoryCashOpeningSubtitle":
        "Prevents operations before the formal cash opening.",
    "configuracoes.messageSignature": "Message signature",
    "configuracoes.mfa": "MFA",
    "configuracoes.notificationChannels": "Notification channels",
    "configuracoes.notificationChannelsSubtitle":
        "Choose how customers and users are notified about important events.",
    "configuracoes.notificationSound": "Notification sound",
    "configuracoes.notificationSoundSubtitle":
        "Emits sound feedback for important events.",
    "configuracoes.notifyByEmail": "Notify by email",
    "configuracoes.notifyByEmailSubtitle":
        "Sends formal messages and receipts to the customer email.",
    "configuracoes.notifyByTelegram": "Notify by Telegram",
    "configuracoes.notifyByTelegramSubtitle":
        "Keeps the channel ready for future integrations.",
    "configuracoes.notifyByWhatsapp": "Notify by WhatsApp",
    "configuracoes.notifyByWhatsappSubtitle":
        "Makes it easier to communicate technical service steps quickly.",
    "configuracoes.numberFormat": "Number format",
    "configuracoes.numericExample": "Number example",
    "configuracoes.operationTitle": "Business operation rules",
    "configuracoes.optional": "Optional",
    "configuracoes.options.12 horas": "12 hours",
    "configuracoes.options.24 horas": "24 hours",
    "configuracoes.options.Agenda financeira": "Financial agenda",
    "configuracoes.options.Antes do valor": "Before amount",
    "configuracoes.options.Automático": "Automatic",
    "configuracoes.options.Brasil": "Brazil",
    "configuracoes.options.Caixa": "Cash register",
    "configuracoes.options.Claro": "Light",
    "configuracoes.options.Clientes": "Customers",
    "configuracoes.options.Compacta": "Compact",
    "configuracoes.options.Confortável": "Comfortable",
    "configuracoes.options.Depois do valor": "After amount",
    "configuracoes.options.Domingo": "Sunday",
    "configuracoes.options.Email": "Email",
    "configuracoes.options.English (US)": "English (US)",
    "configuracoes.options.Escuro": "Dark",
    "configuracoes.options.Espanha": "Spain",
    "configuracoes.options.Espaço": "Space",
    "configuracoes.options.Español": "Spanish",
    "configuracoes.options.Estados Unidos": "United States",
    "configuracoes.options.Expandida": "Expanded",
    "configuracoes.options.Mesma moeda da empresa": "Same as company currency",
    "configuracoes.options.Mesmo idioma do sistema": "Same as system language",
    "configuracoes.options.Nova ordem de serviço": "New work order",
    "configuracoes.options.Nova venda": "New sale",
    "configuracoes.options.Ordem de serviço": "Work order",
    "configuracoes.options.Painel administrativo": "Admin dashboard",
    "configuracoes.options.Ponto": "Dot",
    "configuracoes.options.Português (Brasil)": "Portuguese (Brazil)",
    "configuracoes.options.Produtos": "Products",
    "configuracoes.options.Relatórios": "Reports",
    "configuracoes.options.Segunda-feira": "Monday",
    "configuracoes.options.Telegram": "Telegram",
    "configuracoes.options.Vendas": "Sales",
    "configuracoes.options.Vírgula": "Comma",
    "configuracoes.options.WhatsApp": "WhatsApp",
    "configuracoes.options.en-US": "English (US)",
    "configuracoes.options.es-ES": "Spanish",
    "configuracoes.options.pt-BR": "Portuguese (Brazil)",
    "configuracoes.orderCreatedMessage": "Order created message",
    "configuracoes.osModel": "WO model",
    "configuracoes.pageSubtitle":
        "Centralize language, region, appearance, documents, operation and account preferences.",
    "configuracoes.pageTitle": "Six Settings",
    "configuracoes.paperSize": "Paper size",
    "configuracoes.pdfVisualComposition": "PDF visual composition",
    "configuracoes.pdfVisualCompositionSubtitle":
        "Settings that affect sharing by email, WhatsApp and the final document presentation.",
    "configuracoes.personalUsageExperience": "Personal usage experience",
    "configuracoes.personalUsageExperienceSubtitle":
        "These options help the operator work better without mixing with global settings.",
    "configuracoes.phone": "Phone",
    "configuracoes.preferTradeName": "Show trade name as primary",
    "configuracoes.preferTradeNameSubtitle":
        "When enabled, Six prioritizes the trade name in documents and headers.",
    "configuracoes.preferredChannel": "Preferred channel",
    "configuracoes.preferredCustomerChannel": "Preferred customer channel",
    "configuracoes.primaryColor": "Primary",
    "configuracoes.quoteModel": "Quote model",
    "configuracoes.readyPickupMessage": "Ready for pickup message",
    "configuracoes.receiptModel": "Receipt model",
    "configuracoes.regionalizationTitle": "Language, region and currency",
    "configuracoes.requireCustomerSale": "Require customer on sale",
    "configuracoes.requireCustomerSaleSubtitle":
        "Ensures purchase traceability and customer history.",
    "configuracoes.requirePeriodicPasswordChange":
        "Require periodic password change",
    "configuracoes.requirePeriodicPasswordChangeSubtitle":
        "Prepares the product for stricter corporate policies.",
    "configuracoes.requireSerialImei": "Require serial / IMEI",
    "configuracoes.requireSerialImeiSubtitle":
        "Helps repair shops track received devices.",
    "configuracoes.requireTechnician": "Require responsible technician",
    "configuracoes.requireTechnicianSubtitle":
        "Keeps responsibility clear in every work order.",
    "configuracoes.required": "Required",
    "configuracoes.restoreDefault": "Restore default",
    "configuracoes.salesStockCash": "Sales, stock and cash register",
    "configuracoes.salesStockCashSubtitle":
        "Set Six default operational behavior at the counter and in cash register routines.",
    "configuracoes.save": "Save",
    "configuracoes.savedState": "All saved",
    "configuracoes.secondaryColor": "Secondary",
    "configuracoes.sectionAppearance": "Appearance",
    "configuracoes.sectionCommunication": "Communication",
    "configuracoes.sectionDefaultsRestored":
        "The default values for the section were restored",
    "configuracoes.sectionDocuments": "Documents",
    "configuracoes.sectionGeneral": "General",
    "configuracoes.sectionOperation": "Operation",
    "configuracoes.sectionRegionalization": "Regionalization",
    "configuracoes.sectionSecurity": "Security",
    "configuracoes.sectionUser": "User",
    "configuracoes.sections": "Sections",
    "configuracoes.securityTitle": "Security and access",
    "configuracoes.sessionTime": "Session time",
    "configuracoes.settingsSaveError": "Error saving settings",
    "configuracoes.settingsSaved": "Settings saved successfully.",
    "configuracoes.showCustomerSignature": "Show customer signature",
    "configuracoes.showCustomerSignatureSubtitle":
        "Keeps the screen ready for future signature flows.",
    "configuracoes.showLogoPdf": "Show logo in PDF",
    "configuracoes.showLogoPdfSubtitle":
        "Includes the company identity in the header.",
    "configuracoes.showPanel": "Show panel",
    "configuracoes.showQrCode": "Show QR Code",
    "configuracoes.showQrCodeSubtitle":
        "Can be used for validation, lookup or a temporary link in the future.",
    "configuracoes.smartPanel": "Smart panel",
    "configuracoes.smartPanelDescription":
        "Quickly review the main operation and branding parameters before saving.",
    "configuracoes.summary": "Summary",
    "configuracoes.symbolAfter": "After the amount",
    "configuracoes.symbolBefore": "Before the amount",
    "configuracoes.symbolPosition": "Symbol position",
    "configuracoes.systemLanguage": "System language",
    "configuracoes.taxDocument": "Tax document",
    "configuracoes.technicalServiceStatuses": "Technical service statuses",
    "configuracoes.termsAndConditions": "Terms and conditions",
    "configuracoes.theme": "Theme",
    "configuracoes.themeAndDensity": "Theme and density",
    "configuracoes.themeAndDensitySubtitle":
        "Control how Six is presented to company users.",
    "configuracoes.thousandSeparator": "Thousand separator",
    "configuracoes.thousandSpace": "Space",
    "configuracoes.timeFormat": "Time format",
    "configuracoes.timeFormat12h": "12 hours",
    "configuracoes.timeFormat24h": "24 hours",
    "configuracoes.timeZoneWarsaw": "Warsaw",
    "configuracoes.timezone": "Time zone",
    "configuracoes.tradeName": "Trade name",
    "configuracoes.unsavedChanges": "Unsaved changes",
    "configuracoes.userPreferencesTitle": "User preferences",
    "configuracoes.visualDensity": "Visual density",
    "configuracoes.visualPreview": "Visual preview",
    "configuracoes.visualTheme": "Visual theme",
    "configuracoes.website": "Website",
    "configuracoes.whatsapp": "WhatsApp",
    "configuracoes.workOrderModel": "Work order model",
    "configuracoes.yourBrandHere": "Your brand here",
    "interface.aAssinaturaSalvaSeraInseridaNosDocumentosGeradosPelo":
        "Your saved signature will appear on documents generated by the app.",
    "interface.aDataFinalNaoPodeSerMenorQueA":
        "End date cannot precede start date.",
    "interface.aImagemSeraUsadaComoPreviewLocalEEnviada":
        "The image will be previewed locally and uploaded when saved.",
    "interface.aVendaFicaraEmAbertoParaLiquidacaoNoCaixa":
        "The sale will remain open for payment at the register.",
    "interface.aVendaFicaraEmAbertoParaLiquidacaoPosteriorNo":
        "The sale will remain open for payment at the register.",
    "interface.abrirCaixa": "Open register",
    "interface.aceitaParcelamento": "Allows installments",
    "interface.acessoPublicoLiberadoParaConferenciaEAssinaturaDigital":
        "Public access for review and digital signature.",
    "interface.acoes": "Actions",
    "interface.adicionar": "Add",
    "interface.adicionarItem": "Add item",
    "interface.adicionarProduto": "Add product",
    "interface.adicionarProdutos": "Add products",
    "interface.adicionarRelatorios": "Add reports",
    "interface.adicionarServico": "Add service",
    "interface.agendaAtualizadaMasOsValoresConfirmadosNaoPuderamSer":
        "Schedule updated, but confirmed amounts could not be loaded.",
    "interface.agendaIndisponivel": "Schedule unavailable",
    "interface.ajusteABuscaOuAtualizeALista":
        "Adjust your search or refresh the list.",
    "interface.ajusteABuscaOuAtualizeAListagem":
        "Adjust your search or refresh the list.",
    "interface.alteracaoPendenteDeConfirmacao": "Change awaiting confirmation",
    "interface.alternarOrdenacaoPorDataDeVencimento": "Toggle due date order",
    "interface.antesDeLancarOperacoesFacaAAberturaDoCaixa":
        "Open the register before recording transactions.",
    "interface.aoConfirmarContasAPagarNaAgendaEstoqueSomente":
        "Confirmation creates payables. Stock changes upon receipt.",
    "interface.aoCriarUmPedidoVoceSempreSelecionaraDoSeu":
        "Select items from your catalog when creating an order.",
    "interface.aplicar": "Apply",
    "interface.aprovacaoDeServico": "Service approval",
    "interface.assinatura": "Signature",
    "interface.assinaturaConcluida": "Signature completed",
    "interface.assinaturaDigitalDoCliente": "Customer digital signature",
    "interface.assinaturaRegistradaComSucessoNestaSessaoPublica":
        "Signature recorded in this public session.",
    "interface.assineComSeuDedoNoEspacoAbaixo": "Sign below with your finger",
    "interface.assineNoCampoAbaixo": "Sign below",
    "interface.atencao": "Attention",
    "interface.atencaoNecessaria": "Needs attention",
    "interface.atendimentoAtualizado": "Service updated.",
    "interface.ativo": "ACTIVE",
    "interface.ativoAlternativo": "Active",
    "interface.atributosAutorizadosParaGrade": "Allowed variant attributes",
    "interface.atualizar": "Refresh",
    "interface.atualizarCompras": "Refresh purchases",
    "interface.atualizarLista": "Refresh list",
    "interface.atualizarNomes": "Update names",
    "interface.aumentarQuantidade": "Increase quantity",
    "interface.autoCadastroDeCliente": "Customer self-registration",
    "interface.autorizaContatoAutomatico": "Allows automated contact",
    "interface.autorizarContatoAutomatico": "Allow automated contact",
    "interface.avancar": "Next",
    "interface.buscandoSugestoesDeImagem": "Looking for images...",
    "interface.buscar": "Search...",
    "interface.buscarAlternativo": "Search",
    "interface.buscarCategoria": "Search categories",
    "interface.buscarCliente": "Search customers...",
    "interface.buscarClienteAlternativo": "Search customers",
    "interface.buscarResponsavel": "Search staff",
    "interface.buscarStatus": "Search statuses",
    "interface.buscarTecnico": "Search technicians",
    "interface.busqueEToqueParaVincularAoAtendimento":
        "Search and tap to assign to the service order.",
    "interface.cadastrarCentroDeCustos": "Add cost center",
    "interface.cadastrarPrimeiroCaixa": "Set up first register",
    "interface.cadastrarServico": "Add service",
    "interface.cadastreClientesParaVenderAtenderEControlarFiado":
        "Add customers to sell, provide services and track credit.",
    "interface.cadastreUmaPrevisaoAPagarOuReceberNaAgenda":
        "Schedule a payment or collection.",
    "interface.cadastroCompletoDoClienteComDadosDeCredito":
        "Complete customer registration with credit details.",
    "interface.cadastroCompletoParaVendasCrediario":
        "Full registration for sales and store credit.",
    "interface.cadastroDeCliente": "Register customer",
    "interface.cadastroDeClienteAlternativo": "Register customer",
    "interface.cadastroDeColaborador": "Register employee",
    "interface.cadastroDeProdutoDisponivelApenasNaVersaoWeb":
        "Product registration is available on the web only.",
    "interface.caixaAbertoComSucesso": "Register opened successfully.",
    "interface.camposEspecificos": "Custom fields",
    "interface.camposPrincipaisDosPedidos": "Main order fields",
    "interface.canaisDeAprovacaoEComunicacao":
        "Approval and communication channels",
    "interface.cancelar": "Cancel",
    "interface.cancelarCompra": "Cancel purchase",
    "interface.cancelarFechamento": "Cancel closing",
    "interface.cancelarOrcamento": "Cancel quote",
    "interface.carregandoAtendimentosTecnicos": "Loading service orders...",
    "interface.carregandoClientesEResponsaveis":
        "Loading customers and staff...",
    "interface.catalogoDeWidgets": "Widget catalog",
    "interface.catalogos": "Catalogs",
    "interface.categoriaAtiva": "Active category",
    "interface.categoriaExcluidaComSucesso": "Category deleted.",
    "interface.categorias": "Categories",
    "interface.categoriasEncontradas": "Categories found",
    "interface.categoriasInativasPodemContinuarVisiveisParaHistorico":
        "Inactive categories may remain visible in existing records.",
    "interface.centralExecutivaWebComFiltrosDePeriodoProdutoCliente":
        "Filter by period, product, customer and salesperson.",
    "interface.centroDeCustos": "Cost center",
    "interface.checklistDeEntrada": "Intake checklist",
    "interface.cidade": "City",
    "interface.clienteCadastrado": "Customer registered",
    "interface.clienteCadastradoComSucesso": "Customer registered!",
    "interface.clienteSalvoComSucesso": "Customer saved.",
    "interface.clientesEncontrados": "Customers found",
    "interface.cockpitDoGestor": "Management dashboard",
    "interface.cockpitEstrategico": "Strategy dashboard",
    "interface.coloqueSuaAssinaturaAqui": "Sign here",
    "interface.comecar": "Start",
    "interface.compras": "Purchases",
    "interface.comprasDesteComercio": "Purchases for this business",
    "interface.comprovante": "Receipt",
    "interface.comprovanteGeradoMasONavegadorBloqueouODownload":
        "Receipt generated, but your browser blocked the download.",
    "interface.comprovanteIndisponivelParaEstaVenda":
        "Receipt unavailable for this sale.",
    "interface.concluirAssinatura": "Complete signature",
    "interface.concluirFechamento": "Finish closing",
    "interface.condicaoDoProduto": "Product condition",
    "interface.conectadoComSegurancaAoSixoappParaCadastrarTecnicosE":
        "Securely connected to SixoApp to register technicians and staff.",
    "interface.conferenciaRapidaAntesDeSalvar": "Quick review before saving.",
    "interface.configuracoes": "Settings",
    "interface.configureOsTiposExibidosNoPdvAgendaFinanceiraE":
        "Configure methods shown at checkout, in the financial schedule and in collections.",
    "interface.confirmarRascunho": "Confirm draft",
    "interface.confirmarSenha": "Confirm password",
    "interface.confirme": "Confirm.",
    "interface.confirmeAAutorizacaoParaConcluirAAssinatura":
        "Confirm authorization to complete the signature.",
    "interface.confirmeIsso": "Confirm this",
    "interface.confirmeOsTermosParaConcluirOAutoCadastro":
        "Accept the terms to finish registration.",
    "interface.confirmeSuaNovaSenha": "Confirm your new password",
    "interface.confirmoQueLiOResumoEAutorizoORegistro":
        "I have read the summary and authorize recording this digital signature.",
    "interface.confirmoQueOsDadosInformadosSaoVerdadeiros":
        "I confirm the information provided is accurate.",
    "interface.contasAPagarNaConfirmacaoEntradaDeEstoqueNo":
        "Confirmation creates payables. Receiving goods updates stock.",
    "interface.continuarEditando": "Continue editing",
    "interface.controleDeEstoque": "Inventory control",
    "interface.cor": "Color",
    "interface.corHex": "HEX color",
    "interface.coresEFontes": "Colors and fonts",
    "interface.custoUnitario": "Unit cost",
    "interface.dadosDeAcessoContatoELocalizacaoDoUsuario":
        "Account, contact and location information.",
    "interface.dadosDemonstrativosParaValidarAExperienciaDoCockpitGestor":
        "Sample data for the management dashboard.",
    "interface.dadosDoAtendimento": "Service details",
    "interface.dadosEnviadosComSucesso": "Details submitted",
    "interface.definaSuaNovaSenhaParaNacessarSuaConta":
        "Set a new password to access your account",
    "interface.descrevaQuandoEstaCategoriaDeveSerUsada":
        "Describe when to use this category.",
    "interface.descricao": "Description",
    "interface.descricaoDeExibicao": "Display description",
    "interface.descricaoDoProduto": "Product description",
    "interface.desejaRealmenteSairDoFluxoDeOrcamentoEVoltar":
        "Leave the quote and return to the previous screen?",
    "interface.desempenho": "Performance",
    "interface.desempenhoDoColaborador": "Employee performance",
    "interface.detalhes": "Details",
    "interface.detalhesInformadosAoCliente": "Details shared with the customer",
    "interface.digiteSuaNovaSenha": "Enter your new password",
    "interface.diminuirQuantidade": "Decrease quantity",
    "interface.documentoDoAssinante": "Signer ID",
    "interface.dorCobertaQuedaDeRecompraPorAtendimentoLentoOu":
        "Repeat purchases lost to slow service.",
    "interface.editar": "Edit",
    "interface.editarCaixa": "Edit register",
    "interface.editarCliente": "Edit customer",
    "interface.editarFormaDeRecebimento": "Edit payment method",
    "interface.editarLancamento": "Edit entry",
    "interface.editarSegmentos": "Edit segments",
    "interface.endereco": "Address",
    "interface.entrada": "Stock in",
    "interface.enviando": "Sending...",
    "interface.equipamentoReserva": "Loaner equipment",
    "interface.erroAoCadastrar": "Registration failed",
    "interface.erroAoRecarregarItensVejaOsLogs":
        "Could not reload items. Check the logs.",
    "interface.escolhaUmaOpcaoAbaixoParaComecar":
        "Choose an option to get started.",
    "interface.escolhaUmaOpcaoAbaixoParaContinuar":
        "Choose an option below to continue.",
    "interface.estaAcaoRestauraOsTiposDeRecebimentoParaA":
        "This restores the default payment methods for this business.",
    "interface.estaCompraNaoPossuiProdutosEstocaveis":
        "No stock items in this purchase.",
    "interface.estaVendaNaoPossuiItensDisponiveisParaDevolucao":
        "No items available to return for this sale.",
    "interface.estado": "State",
    "interface.estasSaoMedidasExtremasEIrreversiveis":
        "These actions are irreversible.",
    "interface.esteEOsProximos": "This and future entries",
    "interface.estoqueDePecas": "Parts inventory",
    "interface.evolucaoNoPeriodo": "Progress over time",
    "interface.exPecasAssistenciaAcessorios":
        "E.g. parts, repairs, accessories...",
    "interface.exPecasDeReposicao": "E.g. spare parts",
    "interface.excluir": "Delete",
    "interface.excluirApagar": "Delete",
    "interface.excluirCategoria": "Delete category",
    "interface.excluirLancamento": "Delete entry?",
    "interface.exemploCaixaPrincipal": "Example: Main register",
    "interface.exigeCliente": "Customer required",
    "interface.experienciaPessoalDeUso": "Personal preferences",
    "interface.facaAAssinaturaNaAreaIndicada": "Sign in the indicated area.",
    "interface.fechar": "Close",
    "interface.feitoPara": "MADE FOR",
    "interface.filtrarPorData": "Filter by date",
    "interface.filtrePelosResponsaveisDosAtendimentos":
        "Filter by assigned staff.",
    "interface.fim": "End",
    "interface.finalizarVenda": "Complete sale",
    "interface.fluxoComClienteEquipamentoDiagnosticoItensEVencimentoFinanceiro":
        "Customer, equipment, diagnosis, items and payment due date.",
    "interface.fluxoDeOrcamento": "Quote workflow",
    "interface.fluxoDeStatusDaAssistencia": "Service status workflow",
    "interface.fluxoMobileEmEvolucao": "Mobile workflow in development.",
    "interface.fluxoPrevisto": "Projected cash flow",
    "interface.formaDePagamentoOuReembolso": "Payment or refund method",
    "interface.formaDeRecebimento": "Payment method",
    "interface.formasDeRecebimento": "Payment methods",
    "interface.fornecedor": "Supplier",
    "interface.gerarPdfCompartilhar": "Generate or share PDF",
    "interface.gerarSugestoes": "Generate suggestions",
    "interface.identidadeDocumentosEDadosDoComercioEmUmSo":
        "Business identity, documents and details in one place.",
    "interface.ilustracaoDeCompra": "Purchase illustration",
    "interface.imagensSugeridasPorIa": "AI image suggestions",
    "interface.imprimirA4": "Print A4",
    "interface.imprimirCupom": "Print receipt",
    "interface.incluaPeloMenosUmItemParaFinalizar":
        "Add at least one item to finish.",
    "interface.indicador": "Metric",
    "interface.indicadoresDeEstoqueOcultosPeloSeuAcesso":
        "Your permissions hide stock indicators.",
    "interface.informeAQuantidadeEfetivamenteRecebida":
        "Enter the actual quantity received.",
    "interface.informeUmDetalheUtilParaOHistoricoSeNecessario":
        "Add a detail to the history if needed.",
    "interface.informeUmValorMaiorQueZero": "Enter a value greater than zero.",
    "interface.informeUmaUrlParaFotoDoColaborador":
        "Enter the employee photo URL",
    "interface.inicio": "Start",
    "interface.issoEIrreversivel": "This cannot be undone",
    "interface.istoECrucialPraOrganizarSeuNegocio":
        "Keep your business organized.",
    "interface.itemAvulso": "One-off item",
    "interface.itens": "Items",
    "interface.itensDaVenda": "Sale items",
    "interface.lancamentoAindaNaoPossuiIdentificadorParaExclusao":
        "This entry has no ID for deletion.",
    "interface.lancamentoExcluidoDefinitivamente": "Entry permanently deleted.",
    "interface.lerCodigo": "Scan code",
    "interface.limpar": "Clear",
    "interface.limparAssinatura": "Clear signature",
    "interface.limparBusca": "Clear search",
    "interface.limparFiltros": "Clear filters",
    "interface.linkCopiadoParaAAreaDeTransferencia":
        "Link copied to clipboard.",
    "interface.linkDeAssinatura": "Signature link",
    "interface.listaCompleta": "Full list",
    "interface.logotipoDaEmpresa": "Company logo",
    "interface.maisEscolhido": "MOST POPULAR",
    "interface.mantemOOrcamentoProntoParaFuturaAutomacaoMulticanal":
        "Prepare the quote for multichannel automation.",
    "interface.materiais": "Materials",
    "interface.materiaisProdutosOuPecas": "Materials, products or parts",
    "interface.menu": "Menu",
    "interface.metasResultadoEEvolucaoPorPeriodo":
        "Goals, results and progress by period.",
    "interface.meuPerfil": "My profile",
    "interface.moedaDaCompra": "Purchase currency",
    "interface.motivoDaDevolucao": "Return reason",
    "interface.motivoObrigatorio": "Reason required",
    "interface.motivoOpcional": "Reason (optional)",
    "interface.mudarStatus": "Change status",
    "interface.naoFoiPossivelAbrirOLink": "Could not open the link",
    "interface.naoFoiPossivelBuscarOProdutoPeloCodigo":
        "Could not look up the product by code.",
    "interface.naoFoiPossivelCancelarAOcorrencia":
        "Could not cancel this occurrence.",
    "interface.naoFoiPossivelCarregarODesempenho":
        "Could not load performance data.",
    "interface.naoFoiPossivelCarregarOEstoque": "Could not load stock.",
    "interface.naoFoiPossivelCarregarOResumoDeServicos":
        "Could not load the service summary.",
    "interface.naoFoiPossivelCarregarOsAtendimentos":
        "Could not load service orders.",
    "interface.naoFoiPossivelCarregarOsDados": "Could not load data",
    "interface.naoFoiPossivelCarregarOsStatus": "Could not load statuses.",
    "interface.naoFoiPossivelCarregarSuasPreferencias":
        "Could not load preferences.",
    "interface.naoFoiPossivelCompartilharOComprovanteDaVenda":
        "Could not share the sales receipt.",
    "interface.naoFoiPossivelConsultarAAgendaFinanceira":
        "Could not load the financial schedule.",
    "interface.naoFoiPossivelConsultarOComprovanteDaVenda":
        "Could not load the sales receipt.",
    "interface.naoFoiPossivelExcluirOLancamentoAgora":
        "Could not delete this entry now.",
    "interface.naoFoiPossivelExecutarAAcao": "Could not complete the action.",
    "interface.naoFoiPossivelGerarOComprovanteTenteNovamente":
        "Could not generate the receipt. Try again.",
    "interface.naoFoiPossivelIdentificarAParcialParaExclusao":
        "Could not identify the partial payment to delete.",
    "interface.naoFoiPossivelSalvarAPreferenciaDeVisualizacao":
        "Could not save the display preference.",
    "interface.naoFoiPossivelSalvarOCliente": "Could not save the customer.",
    "interface.naoImprimir": "Do not print",
    "interface.nenhumAtendimentoEncontrado": "No service orders found.",
    "interface.nenhumClienteEncontrado": "No customers found",
    "interface.nenhumColaboradorAtivoNesteComercio":
        "No active employees at this business.",
    "interface.nenhumItemInformado": "No items provided.",
    "interface.nenhumItemVinculado": "No linked items.",
    "interface.nenhumLancamentoEncontrado": "No entries found.",
    "interface.nenhumLancamentoEncontradoNoCalendario":
        "No entries found on the calendar.",
    "interface.nenhumProdutoOuServicoVinculadoAdicioneItensParaCompor":
        "No products or services linked. Add items to continue.",
    "interface.nenhumProdutoOuServicoVinculadoVocePodeIniciarCom":
        "No products or services linked. You can add them later.",
    "interface.nenhumRecebimentoLancado": "No payments recorded.",
    "interface.nenhumResponsavelEncontrado": "No staff found.",
    "interface.nenhumServicoCadastradoAinda": "No services registered yet.",
    "interface.nenhumStatusEncontradoParaConfiguracao":
        "No statuses to configure.",
    "interface.nenhumValorConfirmadoNoPeriodo":
        "No confirmed amounts in this period.",
    "interface.nenhumaAuditoriaRegistrada": "No audit records.",
    "interface.nenhumaCompraCadastrada": "No purchases recorded.",
    "interface.nenhumaDevolucaoOuTrocaConcluidaRecentemente":
        "No recent returns or exchanges.",
    "interface.nenhumaMudancaRegistrada": "No changes recorded.",
    "interface.nomeCompleto": "Full name",
    "interface.nomeDaCategoria": "Category name",
    "interface.nomeDoAssinante": "Signer name",
    "interface.nomeDoCaixaGuiche": "Register or counter name",
    "interface.nomeEmEspanhol": "Name in Spanish",
    "interface.nomeEmIngles": "Name in English",
    "interface.nomeEmPortugues": "Name in Portuguese",
    "interface.nomesDosStatus": "Status names",
    "interface.nomesDosStatusSalvosComSucesso": "Status names saved.",
    "interface.nossosPlanos": "Our plans",
    "interface.novaCompra": "New purchase",
    "interface.novaMeta": "New goal",
    "interface.novaSenha": "New password",
    "interface.novoCaixa": "New register",
    "interface.novoCliente": "New customer",
    "interface.novoColaborador": "New employee",
    "interface.novoLancamento": "New entry",
    "interface.novoLancamentoFinanceiro": "New financial entry",
    "interface.oIntervaloDeveSerValidoETerNoMaximo":
        "Choose a valid period of up to one year.",
    "interface.oQueDesejaFazer": "What would you like to do?",
    "interface.observacaoCurta": "Short note",
    "interface.observacaoDaMudanca": "Change note",
    "interface.observacaoOpcional": "Optional note",
    "interface.observacoesDestaEntrega": "Delivery notes",
    "interface.observacoesInternasOpcional": "Internal notes (optional)",
    "interface.operacaoAtual": "Current operation",
    "interface.operacaoConcluida": "Operation completed",
    "interface.ordem": "Order",
    "interface.origem": "Source",
    "interface.padrao": "Default",
    "interface.paraConfirmarInformeFornecedorDocumentoEItens":
        "Enter a supplier, document and items to confirm.",
    "interface.pecas": "Parts",
    "interface.perfilDoNegocio": "Business profile",
    "interface.permissoes": "Permissions",
    "interface.permissoesDeCompras": "Purchase permissions",
    "interface.permissoesDeFornecedores": "Supplier permissions",
    "interface.personalizacaoVisualParaDocumentosEComprovantes":
        "Customize documents and receipts.",
    "interface.personalizarPedidosECatalogos": "Customize orders and catalogs",
    "interface.peso": "Weight",
    "interface.pfOuPj": "Individual or company",
    "interface.podeFecharEstaGuiaDoNavegador": "You can close this tab.",
    "interface.porQueEsteVencimentoFoiCancelado":
        "Why was this due date canceled?",
    "interface.precos": "Prices",
    "interface.preenchaAoMenosTituloETipoParaGerarSugestoes":
        "Enter a title and type for suggestions.",
    "interface.preenchaTituloETipoParaGerarSugestoes":
        "Enter a title and type to generate suggestions.",
    "interface.preferencias": "Preferences",
    "interface.prepararConversaoEmOs": "Prepare conversion to service order",
    "interface.prepararFuturasAutomacoesPorWhatsappEMailETelegram":
        "Prepare automated WhatsApp, email and Telegram messages.",
    "interface.previsaoDeContasAPagar": "Projected payables",
    "interface.prioridade": "Priority",
    "interface.produto": "Product",
    "interface.produtoCadastradoOpcional": "Registered product (optional)",
    "interface.produtoDeTroca": "Replacement product",
    "interface.produtoNaoEncontradoParaOCodigoCode":
        "No product found for code {code}.",
    "interface.produtos": "PRODUCTS",
    "interface.produtosAlternativo": "Products",
    "interface.produtosEServicos": "Products and services",
    "interface.protecaoDeDados": "Data protection",
    "interface.proximos7Dias": "Next 7 days",
    "interface.qtd": "Qty.",
    "interface.quaisLancamentosSeraoAfetados":
        "Which entries will be affected?",
    "interface.qualPalavraDescreveMelhorOQueVoceVendeOu":
        "Which term best describes what you sell or use?",
    "interface.qualidadeDoAtendimento": "Service quality",
    "interface.quantidade": "Quantity",
    "interface.quantidadeRecebidaAgora": "Quantity received now",
    "interface.recarregar": "Reload",
    "interface.receberMercadorias": "Receive goods",
    "interface.receberVenda": "Collect payment",
    "interface.redefinirSenha": "Reset password",
    "interface.registreAProximaEtapaDoAtendimentoTecnico":
        "Record the next step of the service order.",
    "interface.regrasOperacionaisSugeridas": "Suggested operating rules",
    "interface.remover": "Remove",
    "interface.removerItem": "Remove item",
    "interface.reprocessarFinanceiro": "Retry financial processing",
    "interface.reservaDaPecaEInicioDoServicoAposPagamento":
        "Reserve the part and start work after partial payment.",
    "interface.responsavelTecnico": "Assigned technician",
    "interface.restaurarNomePadrao": "Restore default name",
    "interface.restaurarPadrao": "Restore default",
    "interface.restaurarPadroes": "Restore defaults",
    "interface.resumoDaOrdemDeServico": "Service order summary",
    "interface.resumoDoCadastro": "Registration summary",
    "interface.resumoDoOrcamento": "Quote summary",
    "interface.resumoPublicoDaOrdemDeServico": "Public service order summary",
    "interface.retornarQuantidadeAoEstoque": "Return quantity to stock",
    "interface.reviseOsDadosAntesDeSalvar": "Review details before saving.",
    "interface.reviseOsDadosAtuaisEAjusteOQueFor":
        "Review and update your details as needed.",
    "interface.reviseOsDadosEConcluaOCadastroDoColaborador":
        "Review the details and finish registering the employee.",
    "interface.reviseOsItensAntesDeReceber":
        "Review items before collecting payment.",
    "interface.saida": "Stock out",
    "interface.sairSemSalvar": "Leave without saving?",
    "interface.sairSemSalvarAlternativo": "Leave without saving",
    "interface.saldoEsperado": "Expected balance",
    "interface.salvando": "Saving...",
    "interface.salvar": "Save",
    "interface.salvarCadastro": "Save registration",
    "interface.salvarMeuPerfil": "Save my profile",
    "interface.salvarRascunho": "Save draft",
    "interface.segmentosSelecionados": "Selected segments",
    "interface.seguimento": "Segment",
    "interface.selecionado": "Selected",
    "interface.selecionarCliente": "Select customer",
    "interface.selecionarClienteCadastrado": "Select existing customer",
    "interface.selecionarParticipante": "Select participant",
    "interface.selecionarResponsavelComercial": "Select sales representative",
    "interface.selecionarSegmentos": "Select segments",
    "interface.selecionePeloMenosUmItem": "Select at least one item.",
    "interface.selecioneUmCaixaGuiche": "Select a register or counter.",
    "interface.selecioneUmTecnicoAutorizadoParaAssistencia":
        "Choose a technician authorized for service orders.",
    "interface.semCentroDeCustos": "No cost center",
    "interface.semLogin": "No sign-in required",
    "interface.sempreSelecionarPecasDoCatalogo":
        "Always select parts from the catalog",
    "interface.sempreSelecionarServicosDoCatalogo":
        "Always select services from the catalog",
    "interface.separarUnidadeReservaEnquantoAAnaliseEstiverEmAndamento":
        "Reserve a loaner during the assessment.",
    "interface.servico": "Service",
    "interface.servicos": "SERVICES",
    "interface.servicosAlternativo": "Services",
    "interface.seuCaixaEstaPronto": "Your register is ready.",
    "interface.situacaoDoPedido": "Order status",
    "interface.solicitarSinal": "Request deposit",
    "interface.somenteAtivas": "Active only",
    "interface.somenteDevolucao": "Return only",
    "interface.somenteEste": "Only this one",
    "interface.statusDoAtendimentoTecnico": "Service order status",
    "interface.statusDoOrcamento": "Quote status",
    "interface.sucesso": "Success",
    "interface.sugestaoInicialDeAtributosQuePodemFormarVariacoesDe":
        "Suggested attributes for product variants.",
    "interface.tecnicoResponsavel": "Assigned technician",
    "interface.telefone": "Phone",
    "interface.tentarNovamente": "Try again",
    "interface.tenteBuscarPorNomeTelefoneEMailOuDocumento":
        "Search by name, phone, email or ID.",
    "interface.todas": "All",
    "interface.toqueEmUmaOpcaoParaAplicar": "Tap an option to apply it.",
    "interface.total": "Total",
    "interface.totalDaVenda": "Sale total",
    "interface.trocarPorOutrosProdutos": "Exchange for other products",
    "interface.usada": "Used",
    "interface.useADataDeAtualizacaoDoAtendimento":
        "Use the service order update date.",
    "interface.useOBotaoDeUploadOuEscolhaUmaSugestao":
        "Upload an image or choose an AI suggestion.",
    "interface.usoDaCategoria": "Category usage",
    "interface.validandoLinkDeAutoCadastro": "Validating registration link...",
    "interface.validar": "Validate",
    "interface.validarRascunho": "Validate draft",
    "interface.valorAlvo": "Target value",
    "interface.valorEmAberto": "Amount due",
    "interface.valorRecebido": "Amount received",
    "interface.vamosLa": "Get started",
    "interface.vendasPorCanalUltimos30Dias": "Sales by channel (last 30 days)",
    "interface.verificar": "Check",
    "interface.verificarCodigo": "Check code",
    "interface.voceJaAtingiuOLimiteDe5ImagensRemova":
        "The limit is 5 images. Remove one to add another.",
    "interface.vocePodeEscolherCamposEspecificosProSeuNegocio":
        "Choose fields that fit your business.",
    "interface.voltar": "Back",
    "interface.voltarAlternativo": "BACK",
    "regionalizacao.erroAoSalvarRegionalizacao":
        "Não foi possível salvar a regionalização.",
    "regionalizacao.idiomaDoSistema": "Idioma do sistema",
    "regionalizacao.regionalizacao": "Regionalização BR",
    "regionalizacao.regionalizacaoSalva": "Regionalização salva com sucesso.",
    "regionalizacao.regionalizacaoSubPagina":
        "Idioma, moeda, fuso horário e formatos locais da empresa.",
    "regionalizacao.salvarRegionalizacao": "Salvar regionalização",
  },
  'es': {
    'settingsDirectory.defaultsRestoredFor': 'Se restauraron los valores predeterminados de "{section}".',
    'agenda.actionUnavailable': 'Esta acción aún no está disponible.',
    'purchases.noSupplier': "Borrador sin proveedor",
    'purchases.created': "Compra confirmada y cuentas por pagar generadas.",
    'purchases.pendingSync': "Compra confirmada. Sincronización financiera pendiente.",
    'purchases.scheduled': "Cuotas creadas en la agenda financiera.",
    'purchases.retry': "Sincronización pendiente. Reintento automático activo.",
    'purchases.required': "Obligatorio",
    'purchases.saving': "Guardando...",
    'purchases.confirmPurchase': "Confirmar compra",
    'purchases.receiveError': "No se pudo abrir la recepción",
    'purchases.confirmError': "No se pudo confirmar",
    'purchases.syncError': "Error al sincronizar las finanzas",
    'purchases.status': "Estado",
    'purchases.inventory': "Inventario",
    'purchases.finance': "Finanzas",
    'purchases.doc': "Documento",
    'purchases.rascunho': "Borrador",
    'purchases.confirmada': "Confirmada",
    'purchases.cancelada': "Cancelada",
    'purchases.pendente': "Pendiente",
    'purchases.parcial': "Parcial",
    'purchases.recebida': "Recibida",
    'purchases.total': "Total",
    'purchases.concluida': "Completada",
    'purchases.nao_aplicavel': "No aplicable",
    'purchases.erro': "Error",
    'purchases.compra_legada': "Compra anterior",
    'purchases.catalogRequirement': 'Registra los productos en el catálogo antes de añadirlos a la compra.',
    'purchases.supplierScope': 'Se guardará el proveedor para los comercios autorizados de esta cuenta.',
    'purchases.paymentNotice': 'Registra los pagos en la agenda financiera tras confirmar.',
    'purchases.payableNotice': 'Al confirmar se crean cuentas por pagar en la agenda financiera.',
    'purchases.sync': 'Sincronizar movimientos financieros',
    'purchases.purchaseNotice': 'Al confirmar se generan cuentas por pagar. Al recibir se actualiza el inventario.',
    'compras.field.documentNumber': 'Número del documento',
    'compras.field.notes': 'Observaciones',
    'compras.field.freight': 'Flete',
    'compras.field.generalDiscount': 'Descuento general',
    'compras.field.otherAdditions': 'Otros recargos',
    'compras.field.installments': 'Cuotas',
    'compras.field.firstDueDate': 'Primer vencimiento',
    'purchases.rate': 'Tipo de cambio',
    'purchases.purchase': 'Compra',
    'purchases.conversion': 'Importe en moneda contable por una unidad de la moneda original.',
    'purchases.payments': 'Confirma para crear cuentas por pagar. Registra los pagos en la agenda financiera.',
    'purchases.confirm': 'Al confirmar se crean cuentas por pagar. El inventario solo cambia al recibir los productos.',
    'report.netRevenue': 'Ingresos netos',
    'report.margin': 'Margen operativo',
    'report.average': 'Ticket promedio',
    'report.serviceNps': 'NPS de atención',
    'report.revenueTarget': 'Ventas frente a meta (miles)',
    "configuracoes.accentColor": "Destacado",
    "configuracoes.accessAndSession": "Acceso y sesión",
    "configuracoes.accessAndSessionSubtitle":
        "Prepare políticas de protección para autenticación y uso de la cuenta.",
    "configuracoes.activeLanguage": "Idioma activo",
    "configuracoes.addProducts": "Agregar Productos",
    "configuracoes.addReports": "Agregar Informes",
    "configuracoes.address": "Dirección",
    "configuracoes.alertColor": "Alerta",
    "configuracoes.allowCustomWebCover":
        "Permitir portada personalizada en la web",
    "configuracoes.allowCustomWebCoverSubtitle":
        "Prepara la plataforma para una futura imagen institucional en la pantalla de login web.",
    "configuracoes.allowEditAfterClosing":
        "Permitir edición después del cierre",
    "configuracoes.allowEditAfterClosingSubtitle":
        "Controla cambios después del cierre de caja u operación.",
    "configuracoes.allowManualDiscount": "Descuento manual permitido",
    "configuracoes.allowManualDiscountSubtitle":
        "Permite descuento en mostrador conforme al límite configurado.",
    "configuracoes.allowManualSending": "Permitir envío manual",
    "configuracoes.allowManualSendingSubtitle":
        "Permite que operadores reenvíen mensajes cuando sea necesario.",
    "configuracoes.allowMultipleCurrencies": "Permitir múltiples monedas",
    "configuracoes.allowMultipleCurrenciesSubtitle":
        "Mantiene la base preparada para escenarios internacionales y conversión futura.",
    "configuracoes.allowMultipleLogin": "Permitir login múltiple",
    "configuracoes.allowMultipleLoginSubtitle":
        "Permite uso simultáneo en más de un dispositivo.",
    "configuracoes.allowSaleWithoutStock": "Permitir venta sin stock",
    "configuracoes.allowSaleWithoutStockSubtitle":
        "Libera venta aunque el saldo del producto esté en cero.",
    "configuracoes.appearanceTitle": "Apariencia y personalización visual",
    "configuracoes.applyFinancialRounding": "Aplicar redondeo financiero",
    "configuracoes.applyFinancialRoundingSubtitle":
        "Estandariza cálculos y evita diferencias de centavos en documentos y totales.",
    "configuracoes.automaticMessages": "Mensajes automáticos",
    "configuracoes.automaticMessagesSubtitle":
        "Configure mensajes usados en las jornadas de la tienda.",
    "configuracoes.automaticStatusSending": "Envío automático de estado",
    "configuracoes.automaticStatusSendingSubtitle":
        "Envía mensajes cuando cambia la etapa de la orden de servicio.",
    "configuracoes.back": "Volver",
    "configuracoes.brandColors": "Colores de la marca",
    "configuracoes.brandColorsSubtitle":
        "Ajuste la paleta principal usada en pantallas, tarjetas y destaques.",
    "configuracoes.businessHoursApplyWeekdays": "Aplicar de lunes a viernes",
    "configuracoes.businessHoursClosed": "Cerrado",
    "configuracoes.businessHoursClosedDescription": "Sin atención este día.",
    "configuracoes.businessHoursCopyMonday": "Copiar lunes a días hábiles",
    "configuracoes.businessHoursEnd": "Fin",
    "configuracoes.businessHoursHelper":
        "Usa cerrado para días sin atención. Los horarios se guardan por día de la semana y pueden mostrarse en el link público de la atención.",
    "configuracoes.businessHoursInvalid":
        "Revisa los horarios de atención antes de guardar.",
    "configuracoes.businessHoursOpen": "Abierto",
    "configuracoes.businessHoursStart": "Inicio",
    "configuracoes.businessHoursStartBeforeEnd":
        "El horario inicial debe ser anterior al horario final.",
    "configuracoes.businessHoursSubtitle":
        "Define cuándo el comercio atiende clientes y muestra esta información en el seguimiento público del servicio.",
    "configuracoes.businessHoursTitle": "Horario de atención",
    "configuracoes.businessHoursTo": "a",
    "configuracoes.businessIdentity": "Identidad del comercio",
    "configuracoes.businessIdentitySubtitle":
        "Información usada en encabezados de documentos, informes, órdenes de servicio y comunicaciones de la tienda.",
    "configuracoes.cashOpening": "Apertura de caja",
    "configuracoes.closeInactiveSessions": "Cerrar sesiones inactivas",
    "configuracoes.closeInactiveSessionsSubtitle":
        "Reduce el riesgo de acceso indebido en computadoras compartidas.",
    "configuracoes.communicationTitle": "Comunicación y notificaciones",
    "configuracoes.companyLanguage": "Idioma de la empresa",
    "configuracoes.companyName": "Nombre de la empresa",
    "configuracoes.configs": "Configs",
    "configuracoes.contextualTips": "Mostrar consejos contextuales",
    "configuracoes.contextualTipsSubtitle":
        "Ayuda a nuevos operadores durante la curva de adopción.",
    "configuracoes.controlStock": "Controlar stock",
    "configuracoes.controlStockSubtitle":
        "Actualiza saldo de productos y permite informes operativos.",
    "configuracoes.countryPoland": "Polonia",
    "configuracoes.countryRegion": "País / región",
    "configuracoes.currency": "Moneda",
    "configuracoes.currencyAndFinancialStandard":
        "Moneda y estandarización financiera",
    "configuracoes.currencyAndFinancialStandardSubtitle":
        "Estas definiciones influyen en dashboards, ventas, órdenes de servicio, presupuestos y documentos.",
    "configuracoes.currencyPln": "Esloti polaco",
    "configuracoes.dateFormat": "Formato de fecha",
    "configuracoes.decimalComma": "Coma",
    "configuracoes.decimalDot": "Punto",
    "configuracoes.decimalPlaces": "Decimales",
    "configuracoes.decimalSeparator": "Separador decimal",
    "configuracoes.defaultDocumentFooter":
        "Gracias por su preferencia. Este documento fue generado automáticamente por Six.",
    "configuracoes.defaultFooter": "Pie de página estándar",
    "configuracoes.defaultOrderCreated":
        "Su orden de servicio fue creada con éxito.",
    "configuracoes.defaultReadyPickup": "Su equipo está listo para retirada.",
    "configuracoes.defaultSignature":
        "El equipo Six agradece su contacto. Cualquier duda, estamos a disposición.",
    "configuracoes.defaultTerms":
        "Después de la aprobación del presupuesto, puede ser necesario agregar piezas adicionales según el análisis técnico.",
    "configuracoes.descAppearance":
        "Tema, densidad visual, branding del sistema y personalización visual de Six.",
    "configuracoes.descCommunication":
        "Mensajes automáticos, canales de notificación y preferencias de contacto con clientes.",
    "configuracoes.descDocuments":
        "Plantillas, pies de página, términos y componentes visuales de PDFs y comprobantes.",
    "configuracoes.descGeneral":
        "Datos institucionales, identidad del comercio e información principal para documentos y comunicación.",
    "configuracoes.descOperation":
        "Reglas de venta, asistencia técnica, control operativo y comportamiento del flujo.",
    "configuracoes.descRegionalization":
        "Idioma, país, moneda, zona horaria, formatos de fecha y estandarización financiera de la empresa.",
    "configuracoes.descSecurity":
        "Sesión, autenticación, acceso, políticas de protección y gestión de seguridad de la cuenta.",
    "configuracoes.descUser":
        "Ajustes personales del operador para mejorar productividad y experiencia diaria.",
    "configuracoes.desktopNotifications": "Notificaciones desktop",
    "configuracoes.desktopNotificationsSubtitle":
        "Mantiene alertas visibles durante el uso del sistema en la web.",
    "configuracoes.disabled": "Deshabilitado",
    "configuracoes.discountAndServiceStatus":
        "Descuentos y estados de asistencia",
    "configuracoes.discountAndServiceStatusSubtitle":
        "Configure límites comerciales y etapas operativas de la asistencia técnica.",
    "configuracoes.documentCurrency": "Moneda del documento",
    "configuracoes.documentLanguage": "Idioma del documento",
    "configuracoes.documentTemplates": "Modelos de documentos",
    "configuracoes.documentTemplatesSubtitle":
        "Defina el estándar visual de presupuestos, órdenes de servicio, recibos y comprobantes.",
    "configuracoes.documentsTitle": "Documentos y comprobantes",
    "configuracoes.enableMfa": "Habilitar MFA",
    "configuracoes.enableMfaSubtitle":
        "Añade una capa extra de seguridad en el login.",
    "configuracoes.enabled": "Habilitado",
    "configuracoes.favoriteShortcuts": "Atajos favoritos",
    "configuracoes.favoriteShortcutsSubtitle":
        "Mantenga accesos rápidos a los flujos más usados en la operación.",
    "configuracoes.firstDayOfWeek": "Primer día de la semana",
    "configuracoes.generalTitle": "Configuración institucional",
    "configuracoes.generateCommission": "Generar comisión de colaborador",
    "configuracoes.generateCommissionSubtitle":
        "Permite cálculo futuro de comisiones por venta o servicio.",
    "configuracoes.hidePanel": "Ocultar panel",
    "configuracoes.homePage": "Página inicial",
    "configuracoes.institutionalBranding": "Branding institucional",
    "configuracoes.institutionalBrandingSubtitle":
        "Estructure la presentación de la marca para la web, PDFs y futuras comunicaciones del sistema.",
    "configuracoes.language": "Idioma",
    "configuracoes.languageAndConventions": "Idioma y convenciones regionales",
    "configuracoes.languageAndConventionsSubtitle":
        "Defina la experiencia local de la empresa, incluyendo idioma, zona horaria y patrones de visualización.",
    "configuracoes.loadingLanguageMessage":
        "Descargando el paquete de traducción y preparando los textos de la pantalla...",
    "configuracoes.loadingLanguageTitle": "Actualizando idioma",
    "configuracoes.mainCurrency": "Moneda principal",
    "configuracoes.mainCurrencyField": "Moneda principal",
    "configuracoes.mainEmail": "Email principal",
    "configuracoes.mandatoryCashOpening": "Apertura de caja obligatoria",
    "configuracoes.mandatoryCashOpeningSubtitle":
        "Impide operaciones antes de la apertura formal de caja.",
    "configuracoes.messageSignature": "Firma del mensaje",
    "configuracoes.mfa": "MFA",
    "configuracoes.notificationChannels": "Canales de notificación",
    "configuracoes.notificationChannelsSubtitle":
        "Elija cómo clientes y usuarios serán avisados sobre eventos importantes.",
    "configuracoes.notificationSound": "Sonido de notificación",
    "configuracoes.notificationSoundSubtitle":
        "Emite feedback sonoro para eventos importantes.",
    "configuracoes.notifyByEmail": "Notificar por email",
    "configuracoes.notifyByEmailSubtitle":
        "Envía mensajes formales y comprobantes al email del cliente.",
    "configuracoes.notifyByTelegram": "Notificar por Telegram",
    "configuracoes.notifyByTelegramSubtitle":
        "Mantiene el canal preparado para integraciones futuras.",
    "configuracoes.notifyByWhatsapp": "Notificar por WhatsApp",
    "configuracoes.notifyByWhatsappSubtitle":
        "Facilita la comunicación rápida sobre etapas de la asistencia técnica.",
    "configuracoes.numberFormat": "Formato numérico",
    "configuracoes.numericExample": "Ejemplo numérico",
    "configuracoes.operationTitle": "Reglas operativas del comercio",
    "configuracoes.optional": "Opcional",
    "configuracoes.options.12 horas": "12 horas",
    "configuracoes.options.24 horas": "24 horas",
    "configuracoes.options.Agenda financeira": "Agenda financiera",
    "configuracoes.options.Antes do valor": "Antes del valor",
    "configuracoes.options.Automático": "Automático",
    "configuracoes.options.Brasil": "Brasil",
    "configuracoes.options.Caixa": "Caja",
    "configuracoes.options.Claro": "Claro",
    "configuracoes.options.Clientes": "Clientes",
    "configuracoes.options.Compacta": "Compacta",
    "configuracoes.options.Confortável": "Cómoda",
    "configuracoes.options.Depois do valor": "Después del valor",
    "configuracoes.options.Domingo": "Domingo",
    "configuracoes.options.Email": "Email",
    "configuracoes.options.English (US)": "Inglés (US)",
    "configuracoes.options.Escuro": "Oscuro",
    "configuracoes.options.Espanha": "España",
    "configuracoes.options.Espaço": "Espacio",
    "configuracoes.options.Español": "Español",
    "configuracoes.options.Estados Unidos": "Estados Unidos",
    "configuracoes.options.Expandida": "Expandida",
    "configuracoes.options.Mesma moeda da empresa":
        "Misma moneda de la empresa",
    "configuracoes.options.Mesmo idioma do sistema": "Mismo idioma del sistema",
    "configuracoes.options.Nova ordem de serviço": "Nueva orden de servicio",
    "configuracoes.options.Nova venda": "Nueva venta",
    "configuracoes.options.Ordem de serviço": "Orden de servicio",
    "configuracoes.options.Painel administrativo": "Panel administrativo",
    "configuracoes.options.Ponto": "Punto",
    "configuracoes.options.Português (Brasil)": "Portugués (Brasil)",
    "configuracoes.options.Produtos": "Productos",
    "configuracoes.options.Relatórios": "Informes",
    "configuracoes.options.Segunda-feira": "Lunes",
    "configuracoes.options.Telegram": "Telegram",
    "configuracoes.options.Vendas": "Ventas",
    "configuracoes.options.Vírgula": "Coma",
    "configuracoes.options.WhatsApp": "WhatsApp",
    "configuracoes.options.en-US": "Inglés (US)",
    "configuracoes.options.es-ES": "Español",
    "configuracoes.options.pt-BR": "Portugués (Brasil)",
    "configuracoes.orderCreatedMessage": "Mensaje de orden creada",
    "configuracoes.osModel": "Modelo OS",
    "configuracoes.pageSubtitle":
        "Centralice idioma, región, apariencia, documentos, operación y preferencias de la cuenta.",
    "configuracoes.pageTitle": "Configuración Six",
    "configuracoes.paperSize": "Tamaño del papel",
    "configuracoes.pdfVisualComposition": "Composición visual del PDF",
    "configuracoes.pdfVisualCompositionSubtitle":
        "Ajustes que impactan el envío por email, WhatsApp y la presentación final del documento.",
    "configuracoes.personalUsageExperience": "Experiencia personal de uso",
    "configuracoes.personalUsageExperienceSubtitle":
        "Estas opciones ayudan al operador a trabajar mejor sin mezclar con configuraciones globales.",
    "configuracoes.phone": "Teléfono",
    "configuracoes.preferTradeName": "Mostrar nombre comercial como principal",
    "configuracoes.preferTradeNameSubtitle":
        "Cuando está activo, Six prioriza el nombre comercial en documentos y encabezados.",
    "configuracoes.preferredChannel": "Canal preferido",
    "configuracoes.preferredCustomerChannel": "Canal preferido del cliente",
    "configuracoes.primaryColor": "Primario",
    "configuracoes.quoteModel": "Modelo de presupuesto",
    "configuracoes.readyPickupMessage": "Mensaje de listo para retirada",
    "configuracoes.receiptModel": "Modelo de recibo",
    "configuracoes.regionalizationTitle": "Idioma, región y moneda",
    "configuracoes.requireCustomerSale": "Exigir cliente en la venta",
    "configuracoes.requireCustomerSaleSubtitle":
        "Garantiza trazabilidad de compras e historial por persona.",
    "configuracoes.requirePeriodicPasswordChange":
        "Exigir cambio periódico de contraseña",
    "configuracoes.requirePeriodicPasswordChangeSubtitle":
        "Prepara el producto para políticas corporativas más rígidas.",
    "configuracoes.requireSerialImei": "Exigir serial / IMEI",
    "configuracoes.requireSerialImeiSubtitle":
        "Ayuda a las asistencias técnicas a rastrear equipos recibidos.",
    "configuracoes.requireTechnician": "Exigir técnico responsable",
    "configuracoes.requireTechnicianSubtitle":
        "Mantiene claridad de responsabilidad en cada orden de servicio.",
    "configuracoes.required": "Obligatorio",
    "configuracoes.restoreDefault": "Restaurar estándar",
    "configuracoes.salesStockCash": "Venta, stock y caja",
    "configuracoes.salesStockCashSubtitle":
        "Defina el comportamiento operativo estándar de Six en el mostrador y la rutina de caja.",
    "configuracoes.save": "Guardar",
    "configuracoes.savedState": "Todo guardado",
    "configuracoes.secondaryColor": "Secundario",
    "configuracoes.sectionAppearance": "Apariencia",
    "configuracoes.sectionCommunication": "Comunicación",
    "configuracoes.sectionDefaultsRestored":
        "Los valores predeterminados de la sección fueron restaurados",
    "configuracoes.sectionDocuments": "Documentos",
    "configuracoes.sectionGeneral": "General",
    "configuracoes.sectionOperation": "Operación",
    "configuracoes.sectionRegionalization": "Regionalización",
    "configuracoes.sectionSecurity": "Seguridad",
    "configuracoes.sectionUser": "Usuario",
    "configuracoes.sections": "Secciones",
    "configuracoes.securityTitle": "Seguridad y acceso",
    "configuracoes.sessionTime": "Tiempo de sesión",
    "configuracoes.settingsSaveError": "Error al guardar configuración",
    "configuracoes.settingsSaved": "Configuración guardada con éxito.",
    "configuracoes.showCustomerSignature": "Mostrar firma del cliente",
    "configuracoes.showCustomerSignatureSubtitle":
        "Mantiene la pantalla lista para futuros flujos de firma.",
    "configuracoes.showLogoPdf": "Mostrar logo en el PDF",
    "configuracoes.showLogoPdfSubtitle":
        "Incluye la identidad de la empresa en el encabezado.",
    "configuracoes.showPanel": "Mostrar panel",
    "configuracoes.showQrCode": "Mostrar QR Code",
    "configuracoes.showQrCodeSubtitle":
        "Puede usarse para validación, consulta o enlace temporal en el futuro.",
    "configuracoes.smartPanel": "Panel inteligente",
    "configuracoes.smartPanelDescription":
        "Vea rápidamente los principales parámetros operativos y de marca antes de guardar.",
    "configuracoes.summary": "Resumen",
    "configuracoes.symbolAfter": "Después del importe",
    "configuracoes.symbolBefore": "Antes del importe",
    "configuracoes.symbolPosition": "Posición del símbolo",
    "configuracoes.systemLanguage": "Idioma del sistema",
    "configuracoes.taxDocument": "Documento fiscal",
    "configuracoes.technicalServiceStatuses": "Estados de asistencia técnica",
    "configuracoes.termsAndConditions": "Términos y condiciones",
    "configuracoes.theme": "Tema",
    "configuracoes.themeAndDensity": "Tema y densidad",
    "configuracoes.themeAndDensitySubtitle":
        "Controle cómo Six se presenta a los usuarios de la empresa.",
    "configuracoes.thousandSeparator": "Separador de miles",
    "configuracoes.thousandSpace": "Espacio",
    "configuracoes.timeFormat": "Formato de hora",
    "configuracoes.timeFormat12h": "12 horas",
    "configuracoes.timeFormat24h": "24 horas",
    "configuracoes.timeZoneWarsaw": "Varsovia",
    "configuracoes.timezone": "Zona horaria",
    "configuracoes.tradeName": "Nombre comercial",
    "configuracoes.unsavedChanges": "Cambios no guardados",
    "configuracoes.userPreferencesTitle": "Preferencias del usuario",
    "configuracoes.visualDensity": "Densidad visual",
    "configuracoes.visualPreview": "Vista previa visual",
    "configuracoes.visualTheme": "Tema visual",
    "configuracoes.website": "Sitio web",
    "configuracoes.whatsapp": "WhatsApp",
    "configuracoes.workOrderModel": "Modelo de orden de servicio",
    "configuracoes.yourBrandHere": "Su marca aquí",
    "interface.aAssinaturaSalvaSeraInseridaNosDocumentosGeradosPelo":
        "La firma guardada aparecerá en los documentos generados por la aplicación.",
    "interface.aDataFinalNaoPodeSerMenorQueA":
        "La fecha final no puede ser anterior a la inicial.",
    "interface.aImagemSeraUsadaComoPreviewLocalEEnviada":
        "Verás la imagen antes de enviarla al guardar.",
    "interface.aVendaFicaraEmAbertoParaLiquidacaoNoCaixa":
        "La venta quedará abierta para cobrarla en caja.",
    "interface.aVendaFicaraEmAbertoParaLiquidacaoPosteriorNo":
        "La venta quedará abierta para cobrarla en caja.",
    "interface.abrirCaixa": "Abrir caja",
    "interface.aceitaParcelamento": "Acepta cuotas",
    "interface.acessoPublicoLiberadoParaConferenciaEAssinaturaDigital":
        "Acceso público para revisión y firma digital.",
    "interface.acoes": "Acciones",
    "interface.adicionar": "Añadir",
    "interface.adicionarItem": "Añadir artículo",
    "interface.adicionarProduto": "Añadir producto",
    "interface.adicionarProdutos": "Añadir productos",
    "interface.adicionarRelatorios": "Añadir informes",
    "interface.adicionarServico": "Añadir servicio",
    "interface.agendaAtualizadaMasOsValoresConfirmadosNaoPuderamSer":
        "Agenda actualizada, pero no se pudieron cargar los importes confirmados.",
    "interface.agendaIndisponivel": "Agenda no disponible",
    "interface.ajusteABuscaOuAtualizeALista":
        "Ajusta la búsqueda o actualiza la lista.",
    "interface.ajusteABuscaOuAtualizeAListagem":
        "Ajusta la búsqueda o actualiza la lista.",
    "interface.alteracaoPendenteDeConfirmacao":
        "Cambio pendiente de confirmación",
    "interface.alternarOrdenacaoPorDataDeVencimento":
        "Cambiar el orden por vencimiento",
    "interface.antesDeLancarOperacoesFacaAAberturaDoCaixa":
        "Abre la caja antes de registrar operaciones.",
    "interface.aoConfirmarContasAPagarNaAgendaEstoqueSomente":
        "Al confirmar se generan cuentas por pagar. El inventario cambia al recibir.",
    "interface.aoCriarUmPedidoVoceSempreSelecionaraDoSeu":
        "Selecciona artículos del catálogo al crear un pedido.",
    "interface.aplicar": "Aplicar",
    "interface.aprovacaoDeServico": "Aprobación del servicio",
    "interface.assinatura": "Firma",
    "interface.assinaturaConcluida": "Firma completada",
    "interface.assinaturaDigitalDoCliente": "Firma digital del cliente",
    "interface.assinaturaRegistradaComSucessoNestaSessaoPublica":
        "Firma registrada en esta sesión pública.",
    "interface.assineComSeuDedoNoEspacoAbaixo":
        "Firma con el dedo en el espacio de abajo",
    "interface.assineNoCampoAbaixo": "Firma en el campo de abajo",
    "interface.atencao": "Atención",
    "interface.atencaoNecessaria": "Requiere atención",
    "interface.atendimentoAtualizado": "Servicio actualizado.",
    "interface.ativo": "ACTIVO",
    "interface.ativoAlternativo": "Activo",
    "interface.atributosAutorizadosParaGrade":
        "Atributos permitidos para variantes",
    "interface.atualizar": "Actualizar",
    "interface.atualizarCompras": "Actualizar compras",
    "interface.atualizarLista": "Actualizar lista",
    "interface.atualizarNomes": "Actualizar nombres",
    "interface.aumentarQuantidade": "Aumentar cantidad",
    "interface.autoCadastroDeCliente": "Autorregistro de cliente",
    "interface.autorizaContatoAutomatico": "Autoriza contacto automático",
    "interface.autorizarContatoAutomatico": "Autorizar contacto automático",
    "interface.avancar": "Siguiente",
    "interface.buscandoSugestoesDeImagem": "Buscando imágenes...",
    "interface.buscar": "Buscar...",
    "interface.buscarAlternativo": "Buscar",
    "interface.buscarCategoria": "Buscar categoría",
    "interface.buscarCliente": "Buscar cliente...",
    "interface.buscarClienteAlternativo": "Buscar cliente",
    "interface.buscarResponsavel": "Buscar responsable",
    "interface.buscarStatus": "Buscar estado",
    "interface.buscarTecnico": "Buscar técnico",
    "interface.busqueEToqueParaVincularAoAtendimento":
        "Busca y toca para vincular al servicio.",
    "interface.cadastrarCentroDeCustos": "Registrar centro de costos",
    "interface.cadastrarPrimeiroCaixa": "Registrar primera caja",
    "interface.cadastrarServico": "Registrar servicio",
    "interface.cadastreClientesParaVenderAtenderEControlarFiado":
        "Registra clientes para vender, atender y controlar el crédito.",
    "interface.cadastreUmaPrevisaoAPagarOuReceberNaAgenda":
        "Programa un pago o cobro.",
    "interface.cadastroCompletoDoClienteComDadosDeCredito":
        "Registro completo del cliente con datos de crédito.",
    "interface.cadastroCompletoParaVendasCrediario":
        "Registro completo para ventas y crédito.",
    "interface.cadastroDeCliente": "Registrar cliente",
    "interface.cadastroDeClienteAlternativo": "Registrar cliente",
    "interface.cadastroDeColaborador": "Registrar colaborador",
    "interface.cadastroDeProdutoDisponivelApenasNaVersaoWeb":
        "El registro de productos solo está disponible en la web.",
    "interface.caixaAbertoComSucesso": "Caja abierta correctamente.",
    "interface.camposEspecificos": "Campos específicos",
    "interface.camposPrincipaisDosPedidos": "Campos principales de pedidos",
    "interface.canaisDeAprovacaoEComunicacao":
        "Canales de aprobación y comunicación",
    "interface.cancelar": "Cancelar",
    "interface.cancelarCompra": "Cancelar compra",
    "interface.cancelarFechamento": "Cancelar cierre",
    "interface.cancelarOrcamento": "Cancelar presupuesto",
    "interface.carregandoAtendimentosTecnicos":
        "Cargando servicios técnicos...",
    "interface.carregandoClientesEResponsaveis":
        "Cargando clientes y responsables...",
    "interface.catalogoDeWidgets": "Catálogo de widgets",
    "interface.catalogos": "Catálogos",
    "interface.categoriaAtiva": "Categoría activa",
    "interface.categoriaExcluidaComSucesso": "Categoría eliminada.",
    "interface.categorias": "Categorías",
    "interface.categoriasEncontradas": "Categorías encontradas",
    "interface.categoriasInativasPodemContinuarVisiveisParaHistorico":
        "Las categorías inactivas pueden seguir visibles en registros existentes.",
    "interface.centralExecutivaWebComFiltrosDePeriodoProdutoCliente":
        "Filtra por período, producto, cliente y vendedor.",
    "interface.centroDeCustos": "Centro de costos",
    "interface.checklistDeEntrada": "Lista de entrada",
    "interface.cidade": "Ciudad",
    "interface.clienteCadastrado": "Cliente registrado",
    "interface.clienteCadastradoComSucesso": "¡Cliente registrado!",
    "interface.clienteSalvoComSucesso": "Cliente guardado.",
    "interface.clientesEncontrados": "Clientes encontrados",
    "interface.cockpitDoGestor": "Panel de gestión",
    "interface.cockpitEstrategico": "Panel estratégico",
    "interface.coloqueSuaAssinaturaAqui": "Firma aquí",
    "interface.comecar": "Empezar",
    "interface.compras": "Compras",
    "interface.comprasDesteComercio": "Compras de este comercio",
    "interface.comprovante": "Comprobante",
    "interface.comprovanteGeradoMasONavegadorBloqueouODownload":
        "Comprobante generado, pero el navegador bloqueó la descarga.",
    "interface.comprovanteIndisponivelParaEstaVenda":
        "Comprobante no disponible para esta venta.",
    "interface.concluirAssinatura": "Completar firma",
    "interface.concluirFechamento": "Concluir cierre",
    "interface.condicaoDoProduto": "Estado del producto",
    "interface.conectadoComSegurancaAoSixoappParaCadastrarTecnicosE":
        "Conexión segura a SixoApp para registrar técnicos y personal.",
    "interface.conferenciaRapidaAntesDeSalvar":
        "Revisión rápida antes de guardar.",
    "interface.configuracoes": "Configuración",
    "interface.configureOsTiposExibidosNoPdvAgendaFinanceiraE":
        "Configura los métodos del punto de venta, la agenda y los cobros.",
    "interface.confirmarRascunho": "Confirmar borrador",
    "interface.confirmarSenha": "Confirmar contraseña",
    "interface.confirme": "Confirma.",
    "interface.confirmeAAutorizacaoParaConcluirAAssinatura":
        "Confirma la autorización para completar la firma.",
    "interface.confirmeIsso": "Confirma esto",
    "interface.confirmeOsTermosParaConcluirOAutoCadastro":
        "Acepta los términos para completar el registro.",
    "interface.confirmeSuaNovaSenha": "Confirma tu nueva contraseña",
    "interface.confirmoQueLiOResumoEAutorizoORegistro":
        "Confirmo que leí el resumen y autorizo el registro de esta firma digital.",
    "interface.confirmoQueOsDadosInformadosSaoVerdadeiros":
        "Confirmo que los datos proporcionados son verdaderos.",
    "interface.contasAPagarNaConfirmacaoEntradaDeEstoqueNo":
        "Al confirmar se crean cuentas por pagar. Al recibir se actualiza el inventario.",
    "interface.continuarEditando": "Seguir editando",
    "interface.controleDeEstoque": "Control de inventario",
    "interface.cor": "Color",
    "interface.corHex": "Color HEX",
    "interface.coresEFontes": "Colores y fuentes",
    "interface.custoUnitario": "Costo unitario",
    "interface.dadosDeAcessoContatoELocalizacaoDoUsuario":
        "Datos de acceso, contacto y ubicación.",
    "interface.dadosDemonstrativosParaValidarAExperienciaDoCockpitGestor":
        "Datos de ejemplo para el panel de gestión.",
    "interface.dadosDoAtendimento": "Datos del servicio",
    "interface.dadosEnviadosComSucesso": "Datos enviados",
    "interface.definaSuaNovaSenhaParaNacessarSuaConta":
        "Define una nueva contraseña para acceder a tu cuenta",
    "interface.descrevaQuandoEstaCategoriaDeveSerUsada":
        "Describe cuándo usar esta categoría.",
    "interface.descricao": "Descripción",
    "interface.descricaoDeExibicao": "Descripción visible",
    "interface.descricaoDoProduto": "Descripción del producto",
    "interface.desejaRealmenteSairDoFluxoDeOrcamentoEVoltar":
        "¿Salir del presupuesto y volver a la pantalla anterior?",
    "interface.desempenho": "Rendimiento",
    "interface.desempenhoDoColaborador": "Rendimiento del colaborador",
    "interface.detalhes": "Detalles",
    "interface.detalhesInformadosAoCliente": "Detalles informados al cliente",
    "interface.digiteSuaNovaSenha": "Ingresa tu nueva contraseña",
    "interface.diminuirQuantidade": "Disminuir cantidad",
    "interface.documentoDoAssinante": "Documento del firmante",
    "interface.dorCobertaQuedaDeRecompraPorAtendimentoLentoOu":
        "Pérdida de compras recurrentes por atención lenta.",
    "interface.editar": "Editar",
    "interface.editarCaixa": "Editar caja",
    "interface.editarCliente": "Editar cliente",
    "interface.editarFormaDeRecebimento": "Editar forma de cobro",
    "interface.editarLancamento": "Editar movimiento",
    "interface.editarSegmentos": "Editar segmentos",
    "interface.endereco": "Dirección",
    "interface.entrada": "Entrada",
    "interface.enviando": "Enviando...",
    "interface.equipamentoReserva": "Equipo de reserva",
    "interface.erroAoCadastrar": "Error de registro",
    "interface.erroAoRecarregarItensVejaOsLogs":
        "No se pudieron recargar los artículos. Revisa los registros.",
    "interface.escolhaUmaOpcaoAbaixoParaComecar":
        "Elige una opción para empezar.",
    "interface.escolhaUmaOpcaoAbaixoParaContinuar":
        "Elige una opción para continuar.",
    "interface.estaAcaoRestauraOsTiposDeRecebimentoParaA":
        "Esta acción restaura las formas de cobro predeterminadas de la empresa.",
    "interface.estaCompraNaoPossuiProdutosEstocaveis":
        "Esta compra no tiene artículos de inventario.",
    "interface.estaVendaNaoPossuiItensDisponiveisParaDevolucao":
        "Esta venta no tiene artículos disponibles para devolución.",
    "interface.estado": "Estado",
    "interface.estasSaoMedidasExtremasEIrreversiveis":
        "Estas medidas son irreversibles.",
    "interface.esteEOsProximos": "Este y los siguientes",
    "interface.estoqueDePecas": "Inventario de piezas",
    "interface.evolucaoNoPeriodo": "Evolución en el período",
    "interface.exPecasAssistenciaAcessorios":
        "Ej. piezas, reparaciones, accesorios...",
    "interface.exPecasDeReposicao": "Ej. piezas de repuesto",
    "interface.excluir": "Eliminar",
    "interface.excluirApagar": "Eliminar",
    "interface.excluirCategoria": "Eliminar categoría",
    "interface.excluirLancamento": "¿Eliminar movimiento?",
    "interface.exemploCaixaPrincipal": "Ejemplo: Caja principal",
    "interface.exigeCliente": "Requiere cliente",
    "interface.experienciaPessoalDeUso": "Preferencias personales",
    "interface.facaAAssinaturaNaAreaIndicada": "Firma en el área indicada.",
    "interface.fechar": "Cerrar",
    "interface.feitoPara": "HECHO PARA",
    "interface.filtrarPorData": "Filtrar por fecha",
    "interface.filtrePelosResponsaveisDosAtendimentos":
        "Filtra por responsables del servicio.",
    "interface.fim": "Fin",
    "interface.finalizarVenda": "Finalizar venta",
    "interface.fluxoComClienteEquipamentoDiagnosticoItensEVencimentoFinanceiro":
        "Cliente, equipo, diagnóstico, artículos y fecha de vencimiento.",
    "interface.fluxoDeOrcamento": "Flujo de presupuesto",
    "interface.fluxoDeStatusDaAssistencia":
        "Flujo de estados del servicio técnico",
    "interface.fluxoMobileEmEvolucao": "Flujo móvil en desarrollo.",
    "interface.fluxoPrevisto": "Flujo previsto",
    "interface.formaDePagamentoOuReembolso": "Forma de pago o reembolso",
    "interface.formaDeRecebimento": "Forma de cobro",
    "interface.formasDeRecebimento": "Formas de cobro",
    "interface.fornecedor": "Proveedor",
    "interface.gerarPdfCompartilhar": "Generar o compartir PDF",
    "interface.gerarSugestoes": "Generar sugerencias",
    "interface.identidadeDocumentosEDadosDoComercioEmUmSo":
        "Identidad, documentos y datos del negocio en un solo lugar.",
    "interface.ilustracaoDeCompra": "Ilustración de compra",
    "interface.imagensSugeridasPorIa": "Imágenes sugeridas por IA",
    "interface.imprimirA4": "Imprimir A4",
    "interface.imprimirCupom": "Imprimir recibo",
    "interface.incluaPeloMenosUmItemParaFinalizar":
        "Añade al menos un artículo para finalizar.",
    "interface.indicador": "Indicador",
    "interface.indicadoresDeEstoqueOcultosPeloSeuAcesso":
        "Tus permisos ocultan los indicadores de inventario.",
    "interface.informeAQuantidadeEfetivamenteRecebida":
        "Indica la cantidad recibida.",
    "interface.informeUmDetalheUtilParaOHistoricoSeNecessario":
        "Añade un detalle al historial si es necesario.",
    "interface.informeUmValorMaiorQueZero": "Ingresa un valor mayor que cero.",
    "interface.informeUmaUrlParaFotoDoColaborador":
        "Indica la URL de la foto del colaborador",
    "interface.inicio": "Inicio",
    "interface.issoEIrreversivel": "Esta acción es irreversible",
    "interface.istoECrucialPraOrganizarSeuNegocio":
        "Mantén tu negocio organizado.",
    "interface.itemAvulso": "Artículo suelto",
    "interface.itens": "Artículos",
    "interface.itensDaVenda": "Artículos de la venta",
    "interface.lancamentoAindaNaoPossuiIdentificadorParaExclusao":
        "Este movimiento aún no tiene identificador para eliminarlo.",
    "interface.lancamentoExcluidoDefinitivamente":
        "Movimiento eliminado de forma permanente.",
    "interface.lerCodigo": "Leer código",
    "interface.limpar": "Limpiar",
    "interface.limparAssinatura": "Borrar firma",
    "interface.limparBusca": "Limpiar búsqueda",
    "interface.limparFiltros": "Limpiar filtros",
    "interface.linkCopiadoParaAAreaDeTransferencia":
        "Enlace copiado al portapapeles.",
    "interface.linkDeAssinatura": "Enlace de firma",
    "interface.listaCompleta": "Lista completa",
    "interface.logotipoDaEmpresa": "Logotipo de la empresa",
    "interface.maisEscolhido": "MÁS POPULAR",
    "interface.mantemOOrcamentoProntoParaFuturaAutomacaoMulticanal":
        "Preparar el presupuesto para automatización multicanal.",
    "interface.materiais": "Materiales",
    "interface.materiaisProdutosOuPecas": "Materiales, productos o piezas",
    "interface.menu": "Menú",
    "interface.metasResultadoEEvolucaoPorPeriodo":
        "Metas, resultados y evolución por período.",
    "interface.meuPerfil": "Mi perfil",
    "interface.moedaDaCompra": "Moneda de compra",
    "interface.motivoDaDevolucao": "Motivo de la devolución",
    "interface.motivoObrigatorio": "Motivo obligatorio",
    "interface.motivoOpcional": "Motivo (opcional)",
    "interface.mudarStatus": "Cambiar estado",
    "interface.naoFoiPossivelAbrirOLink": "No se pudo abrir el enlace",
    "interface.naoFoiPossivelBuscarOProdutoPeloCodigo":
        "No se pudo buscar el producto por código.",
    "interface.naoFoiPossivelCancelarAOcorrencia":
        "No se pudo cancelar esta ocurrencia.",
    "interface.naoFoiPossivelCarregarODesempenho":
        "No se pudo cargar el rendimiento.",
    "interface.naoFoiPossivelCarregarOEstoque":
        "No se pudo cargar el inventario.",
    "interface.naoFoiPossivelCarregarOResumoDeServicos":
        "No se pudo cargar el resumen de servicios.",
    "interface.naoFoiPossivelCarregarOsAtendimentos":
        "No se pudieron cargar las órdenes de servicio.",
    "interface.naoFoiPossivelCarregarOsDados":
        "No se pudieron cargar los datos",
    "interface.naoFoiPossivelCarregarOsStatus":
        "No se pudieron cargar los estados.",
    "interface.naoFoiPossivelCarregarSuasPreferencias":
        "No se pudieron cargar las preferencias.",
    "interface.naoFoiPossivelCompartilharOComprovanteDaVenda":
        "No se pudo compartir el comprobante de venta.",
    "interface.naoFoiPossivelConsultarAAgendaFinanceira":
        "No se pudo consultar la agenda financiera.",
    "interface.naoFoiPossivelConsultarOComprovanteDaVenda":
        "No se pudo consultar el comprobante de venta.",
    "interface.naoFoiPossivelExcluirOLancamentoAgora":
        "No se pudo eliminar el movimiento ahora.",
    "interface.naoFoiPossivelExecutarAAcao": "No se pudo realizar la acción.",
    "interface.naoFoiPossivelGerarOComprovanteTenteNovamente":
        "No se pudo generar el comprobante. Inténtalo de nuevo.",
    "interface.naoFoiPossivelIdentificarAParcialParaExclusao":
        "No se pudo identificar el pago parcial que se eliminará.",
    "interface.naoFoiPossivelSalvarAPreferenciaDeVisualizacao":
        "No se pudo guardar la preferencia de visualización.",
    "interface.naoFoiPossivelSalvarOCliente": "No se pudo guardar el cliente.",
    "interface.naoImprimir": "No imprimir",
    "interface.nenhumAtendimentoEncontrado":
        "No se encontraron órdenes de servicio.",
    "interface.nenhumClienteEncontrado": "No se encontraron clientes",
    "interface.nenhumColaboradorAtivoNesteComercio":
        "No hay colaboradores activos en este comercio.",
    "interface.nenhumItemInformado": "No se indicaron artículos.",
    "interface.nenhumItemVinculado": "Sin artículos vinculados.",
    "interface.nenhumLancamentoEncontrado": "No se encontraron movimientos.",
    "interface.nenhumLancamentoEncontradoNoCalendario":
        "No se encontraron movimientos en el calendario.",
    "interface.nenhumProdutoOuServicoVinculadoAdicioneItensParaCompor":
        "Sin productos ni servicios vinculados. Añade artículos para continuar.",
    "interface.nenhumProdutoOuServicoVinculadoVocePodeIniciarCom":
        "Sin productos ni servicios vinculados. Puedes añadirlos después.",
    "interface.nenhumRecebimentoLancado": "Sin cobros registrados.",
    "interface.nenhumResponsavelEncontrado": "No se encontraron responsables.",
    "interface.nenhumServicoCadastradoAinda":
        "Aún no hay servicios registrados.",
    "interface.nenhumStatusEncontradoParaConfiguracao":
        "No hay estados para configurar.",
    "interface.nenhumValorConfirmadoNoPeriodo":
        "Sin importes confirmados en el período.",
    "interface.nenhumaAuditoriaRegistrada": "Sin registros de auditoría.",
    "interface.nenhumaCompraCadastrada": "No hay compras registradas.",
    "interface.nenhumaDevolucaoOuTrocaConcluidaRecentemente":
        "Sin devoluciones ni cambios recientes.",
    "interface.nenhumaMudancaRegistrada": "Sin cambios registrados.",
    "interface.nomeCompleto": "Nombre completo",
    "interface.nomeDaCategoria": "Nombre de la categoría",
    "interface.nomeDoAssinante": "Nombre del firmante",
    "interface.nomeDoCaixaGuiche": "Nombre de la caja o ventanilla",
    "interface.nomeEmEspanhol": "Nombre en español",
    "interface.nomeEmIngles": "Nombre en inglés",
    "interface.nomeEmPortugues": "Nombre en portugués",
    "interface.nomesDosStatus": "Nombres de estados",
    "interface.nomesDosStatusSalvosComSucesso": "Nombres de estados guardados.",
    "interface.nossosPlanos": "Nuestros planes",
    "interface.novaCompra": "Nueva compra",
    "interface.novaMeta": "Nueva meta",
    "interface.novaSenha": "Nueva contraseña",
    "interface.novoCaixa": "Nueva caja",
    "interface.novoCliente": "Nuevo cliente",
    "interface.novoColaborador": "Nuevo colaborador",
    "interface.novoLancamento": "Nuevo movimiento",
    "interface.novoLancamentoFinanceiro": "Nuevo movimiento financiero",
    "interface.oIntervaloDeveSerValidoETerNoMaximo":
        "Elige un período válido de un año como máximo.",
    "interface.oQueDesejaFazer": "¿Qué deseas hacer?",
    "interface.observacaoCurta": "Nota breve",
    "interface.observacaoDaMudanca": "Nota del cambio",
    "interface.observacaoOpcional": "Nota opcional",
    "interface.observacoesDestaEntrega": "Notas de esta entrega",
    "interface.observacoesInternasOpcional": "Notas internas (opcional)",
    "interface.operacaoAtual": "Operación actual",
    "interface.operacaoConcluida": "Operación completada",
    "interface.ordem": "Orden",
    "interface.origem": "Origen",
    "interface.padrao": "Predeterminado",
    "interface.paraConfirmarInformeFornecedorDocumentoEItens":
        "Indica proveedor, documento y artículos para confirmar.",
    "interface.pecas": "Piezas",
    "interface.perfilDoNegocio": "Perfil del negocio",
    "interface.permissoes": "Permisos",
    "interface.permissoesDeCompras": "Permisos de compras",
    "interface.permissoesDeFornecedores": "Permisos de proveedores",
    "interface.personalizacaoVisualParaDocumentosEComprovantes":
        "Personaliza documentos y comprobantes.",
    "interface.personalizarPedidosECatalogos":
        "Personalizar pedidos y catálogos",
    "interface.peso": "Peso",
    "interface.pfOuPj": "Persona física o jurídica",
    "interface.podeFecharEstaGuiaDoNavegador": "Puedes cerrar esta pestaña.",
    "interface.porQueEsteVencimentoFoiCancelado":
        "¿Por qué se canceló este vencimiento?",
    "interface.precos": "Precios",
    "interface.preenchaAoMenosTituloETipoParaGerarSugestoes":
        "Indica el título y el tipo para obtener sugerencias.",
    "interface.preenchaTituloETipoParaGerarSugestoes":
        "Indica título y tipo para generar sugerencias.",
    "interface.preferencias": "Preferencias",
    "interface.prepararConversaoEmOs":
        "Preparar conversión a orden de servicio",
    "interface.prepararFuturasAutomacoesPorWhatsappEMailETelegram":
        "Preparar automatizaciones para WhatsApp, correo y Telegram.",
    "interface.previsaoDeContasAPagar": "Previsión de cuentas por pagar",
    "interface.prioridade": "Prioridad",
    "interface.produto": "Producto",
    "interface.produtoCadastradoOpcional": "Producto registrado (opcional)",
    "interface.produtoDeTroca": "Producto de cambio",
    "interface.produtoNaoEncontradoParaOCodigoCode":
        "No se encontró un producto con el código {code}.",
    "interface.produtos": "PRODUCTOS",
    "interface.produtosAlternativo": "Productos",
    "interface.produtosEServicos": "Productos y servicios",
    "interface.protecaoDeDados": "Protección de datos",
    "interface.proximos7Dias": "Próximos 7 días",
    "interface.qtd": "Cant.",
    "interface.quaisLancamentosSeraoAfetados":
        "¿Qué movimientos se verán afectados?",
    "interface.qualPalavraDescreveMelhorOQueVoceVendeOu":
        "¿Qué palabra describe mejor lo que vendes o usas?",
    "interface.qualidadeDoAtendimento": "Calidad del servicio",
    "interface.quantidade": "Cantidad",
    "interface.quantidadeRecebidaAgora": "Cantidad recibida ahora",
    "interface.recarregar": "Recargar",
    "interface.receberMercadorias": "Recibir mercancía",
    "interface.receberVenda": "Cobrar venta",
    "interface.redefinirSenha": "Restablecer contraseña",
    "interface.registreAProximaEtapaDoAtendimentoTecnico":
        "Registra el siguiente paso del servicio técnico.",
    "interface.regrasOperacionaisSugeridas": "Reglas operativas sugeridas",
    "interface.remover": "Quitar",
    "interface.removerItem": "Quitar artículo",
    "interface.reprocessarFinanceiro": "Reprocesar movimientos financieros",
    "interface.reservaDaPecaEInicioDoServicoAposPagamento":
        "Reservar la pieza e iniciar el servicio tras el pago parcial.",
    "interface.responsavelTecnico": "Responsable técnico",
    "interface.restaurarNomePadrao": "Restaurar nombre predeterminado",
    "interface.restaurarPadrao": "Restaurar valor predeterminado",
    "interface.restaurarPadroes": "Restaurar valores predeterminados",
    "interface.resumoDaOrdemDeServico": "Resumen de la orden de servicio",
    "interface.resumoDoCadastro": "Resumen del registro",
    "interface.resumoDoOrcamento": "Resumen del presupuesto",
    "interface.resumoPublicoDaOrdemDeServico":
        "Resumen público de la orden de servicio",
    "interface.retornarQuantidadeAoEstoque":
        "Reintegrar cantidad al inventario",
    "interface.reviseOsDadosAntesDeSalvar":
        "Revisa los datos antes de guardar.",
    "interface.reviseOsDadosAtuaisEAjusteOQueFor":
        "Revisa y actualiza tus datos según sea necesario.",
    "interface.reviseOsDadosEConcluaOCadastroDoColaborador":
        "Revisa los datos y completa el registro del colaborador.",
    "interface.reviseOsItensAntesDeReceber":
        "Revisa los artículos antes de cobrar.",
    "interface.saida": "Salida",
    "interface.sairSemSalvar": "¿Salir sin guardar?",
    "interface.sairSemSalvarAlternativo": "Salir sin guardar",
    "interface.saldoEsperado": "Saldo esperado",
    "interface.salvando": "Guardando...",
    "interface.salvar": "Guardar",
    "interface.salvarCadastro": "Guardar registro",
    "interface.salvarMeuPerfil": "Guardar mi perfil",
    "interface.salvarRascunho": "Guardar borrador",
    "interface.segmentosSelecionados": "Segmentos seleccionados",
    "interface.seguimento": "Segmento",
    "interface.selecionado": "Seleccionado",
    "interface.selecionarCliente": "Seleccionar cliente",
    "interface.selecionarClienteCadastrado": "Seleccionar cliente registrado",
    "interface.selecionarParticipante": "Seleccionar participante",
    "interface.selecionarResponsavelComercial":
        "Seleccionar responsable comercial",
    "interface.selecionarSegmentos": "Seleccionar segmentos",
    "interface.selecionePeloMenosUmItem": "Selecciona al menos un artículo.",
    "interface.selecioneUmCaixaGuiche": "Selecciona una caja o ventanilla.",
    "interface.selecioneUmTecnicoAutorizadoParaAssistencia":
        "Selecciona un técnico autorizado para asistencia técnica.",
    "interface.semCentroDeCustos": "Sin centro de costos",
    "interface.semLogin": "Sin iniciar sesión",
    "interface.sempreSelecionarPecasDoCatalogo":
        "Seleccionar siempre piezas del catálogo",
    "interface.sempreSelecionarServicosDoCatalogo":
        "Seleccionar siempre servicios del catálogo",
    "interface.separarUnidadeReservaEnquantoAAnaliseEstiverEmAndamento":
        "Apartar una unidad de reserva durante el análisis.",
    "interface.servico": "Servicio",
    "interface.servicos": "SERVICIOS",
    "interface.servicosAlternativo": "Servicios",
    "interface.seuCaixaEstaPronto": "Tu caja está lista.",
    "interface.situacaoDoPedido": "Estado del pedido",
    "interface.solicitarSinal": "Solicitar anticipo",
    "interface.somenteAtivas": "Solo activas",
    "interface.somenteDevolucao": "Solo devolución",
    "interface.somenteEste": "Solo este",
    "interface.statusDoAtendimentoTecnico": "Estado del servicio técnico",
    "interface.statusDoOrcamento": "Estado del presupuesto",
    "interface.sucesso": "Éxito",
    "interface.sugestaoInicialDeAtributosQuePodemFormarVariacoesDe":
        "Atributos sugeridos para variantes de producto.",
    "interface.tecnicoResponsavel": "Técnico responsable",
    "interface.telefone": "Teléfono",
    "interface.tentarNovamente": "Intentar de nuevo",
    "interface.tenteBuscarPorNomeTelefoneEMailOuDocumento":
        "Busca por nombre, teléfono, correo o documento.",
    "interface.todas": "Todas",
    "interface.toqueEmUmaOpcaoParaAplicar": "Toca una opción para aplicarla.",
    "interface.total": "Total",
    "interface.totalDaVenda": "Total de la venta",
    "interface.trocarPorOutrosProdutos": "Cambiar por otros productos",
    "interface.usada": "Usada",
    "interface.useADataDeAtualizacaoDoAtendimento":
        "Usa la fecha de actualización del servicio.",
    "interface.useOBotaoDeUploadOuEscolhaUmaSugestao":
        "Sube una imagen o elige una sugerencia de IA.",
    "interface.usoDaCategoria": "Uso de la categoría",
    "interface.validandoLinkDeAutoCadastro": "Validando enlace de registro...",
    "interface.validar": "Validar",
    "interface.validarRascunho": "Validar borrador",
    "interface.valorAlvo": "Valor objetivo",
    "interface.valorEmAberto": "Importe pendiente",
    "interface.valorRecebido": "Importe recibido",
    "interface.vamosLa": "Empezar",
    "interface.vendasPorCanalUltimos30Dias":
        "Ventas por canal (últimos 30 días)",
    "interface.verificar": "Verificar",
    "interface.verificarCodigo": "Verificar código",
    "interface.voceJaAtingiuOLimiteDe5ImagensRemova":
        "El límite es de 5 imágenes. Quita una para añadir otra.",
    "interface.vocePodeEscolherCamposEspecificosProSeuNegocio":
        "Elige campos específicos para tu negocio.",
    "interface.voltar": "Volver",
    "interface.voltarAlternativo": "VOLVER",
    "regionalizacao.erroAoSalvarRegionalizacao":
        "Não foi possível salvar a regionalização.",
    "regionalizacao.idiomaDoSistema": "Idioma do sistema",
    "regionalizacao.regionalizacao": "Regionalizione ES",
    "regionalizacao.regionalizacaoSalva": "Regionalização salva com sucesso.",
    "regionalizacao.regionalizacaoSubPagina":
        "Idioma, moeda, fuso horário e formatos locais da empresa.",
    "regionalizacao.salvarRegionalizacao": "Salvar regionalização",
  },
};
