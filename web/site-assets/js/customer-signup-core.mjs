import { normalizeApiBaseUrl, resolvePublicApiConfig } from './login-core.mjs';

export const CUSTOMER_SIGNUP_TIMEOUT_MS = 15000;

const PT = {
  'review.identity': 'Confirme sua identidade',
  'review.instructions': 'Enviaremos um código ao e-mail do cadastro. Ele vale por 10 minutos.',
  'review.send': 'Enviar código',
  'review.code': 'Código de seis dígitos',
  'review.verify': 'Verificar código',
  'review.sent': 'Código enviado. Aguarde um minuto para solicitar outro.',
  'review.invalid': 'Código inválido ou expirado.',
  'review.title': 'Revise seu cadastro',
  'review.check': 'Confira seus dados e atualize o que for necessário.',
  'review.blind': 'Informe apenas os dados que deseja atualizar. A empresa vai revisar sua solicitação.',
  'review.confirm': 'Confirmar meus dados',
  'review.save': 'Salvar alterações',
  'review.propose': 'Enviar para aprovação',
  'review.pending': 'Alterações enviadas para aprovação',
  'review.done': 'Revisão concluída',
  'review.close': 'Obrigado! Você já pode fechar esta página.',
  'review.consent': 'Confirmo que as informações enviadas estão corretas.',
  'review.required': 'Confirme as informações antes de enviar. Para propor uma atualização, informe ao menos um dado.',
  'review.limit': 'Limite de tentativas atingido. Aguarde ou solicite outro convite à empresa.',
  'review.address': 'Endereço',
  'signup.heading': 'Faça seu cadastro',
  'signup.address': 'Adicionar endereço (opcional)',
  'signup.trade': 'Nome fantasia',
  'signup.name': 'Nome completo',
  'signup.business': 'Razão social',
  'signup.doc': 'Documento fiscal',
  'signup.region': 'Estado ou região',
  'signup.done': 'Cadastro realizado com sucesso!',
  'signup.footer': 'Tecnologia SIXOAPP',
  'signup.thanks': 'Obrigado, {name}! Seus dados foram enviados para {company}. Você já pode fechar esta página.',
  'error.contact': 'Confira o formato do telefone e do documento, se informado.',
  title: 'Cadastro de cliente', description: 'Complete seu cadastro de cliente por um link seguro.',
  'access.skip': 'Ir para o cadastro', 'brand.aria': 'Cadastro de cliente', 'nav.aria': 'Navegação do cadastro', 'language.aria': 'Selecionar idioma',
  'topbar.eyebrow': 'Cadastro público',
  'company.eyebrow': 'Atendimento da empresa',
  'company.contact': 'Contato',
  'company.security': 'Link seguro e temporário',
  'company.description': 'Confira os dados da empresa e finalize seu cadastro com segurança.',
  'context.eyebrow': 'Cadastro seguro de cliente', 'context.title': 'Revise seus dados com tranquilidade.', 'context.body': 'Preencha o essencial para liberar o atendimento. Se quiser, complete o endereço e deixe mais contexto para a empresa.', 'context.security': 'O link é validado antes do envio e pode ser usado apenas uma vez.',
  'context.trust.company': 'Os dados enviados ficam vinculados ao comércio que compartilhou este link.',
  'context.trust.quality': 'O indicador mostra quando o cadastro já está suficiente para atendimento.',
  'context.trust.complete': 'Você pode concluir no modo simples ou seguir para o cadastro completo.',
  'loading.message': 'Validando link...', 'error.eyebrow': 'Link indisponível', 'error.title': 'Não foi possível abrir o cadastro', 'error.retry': 'Tentar novamente', 'error.home': 'Voltar para a página inicial',
  'form.eyebrow': 'Auto cadastro', 'form.title': 'Conte um pouco sobre você', 'form.subtitle': 'Os dados essenciais identificam seu cadastro. Os demais ajudam a empresa a atender melhor.',
  'journey.legend': 'Como deseja preencher?', 'journey.simple.title': 'Cadastro simples', 'journey.simple.body': 'Somente os dados essenciais.', 'journey.complete.title': 'Cadastro completo', 'journey.complete.body': 'Inclui endereço e mais contexto.',
  'quality.title': 'Qualidade do cadastro', 'quality.initial': 'Começando agora', 'quality.essential': 'Base essencial pronta', 'quality.detailed': 'Cadastro bem detalhado', 'quality.excellent': 'Cadastro excelente', 'quality.complete': 'Cadastro excelente. Tudo pronto para enviar.',
  'quality.name': 'Preencha seu nome para começar.', 'quality.document': 'Informe seu documento para identificar o cadastro.', 'quality.phone': 'Adicione um telefone para facilitar o contato.', 'quality.email': 'Adicione um e-mail válido.', 'quality.zip': 'Informe o CEP ou código postal.', 'quality.address': 'Complete o endereço para agilizar entregas.', 'quality.notes': 'Inclua uma observação que ajude no atendimento.',
  'step.essential.simple': 'Etapa 1 de 1 · Essenciais', 'step.essential.complete': 'Etapa 1 de 2 · Essenciais', 'step.details': 'Etapa 2 de 2 · Endereço e contexto',
  'form.personType': 'Tipo de pessoa', 'form.person.pf': 'Pessoa física', 'form.person.pj': 'Pessoa jurídica', 'form.name': 'Nome completo / Razão social', 'form.document': 'CPF/CNPJ', 'form.phone': 'Telefone', 'form.email': 'E-mail', 'form.consent': 'Confirmo que os dados são meus e autorizo seu uso para atendimento e relacionamento com esta empresa.',
  'form.zip': 'CEP / Código postal', 'form.street': 'Logradouro', 'form.number': 'Número', 'form.complement': 'Complemento', 'form.neighborhood': 'Bairro', 'form.city': 'Cidade', 'form.state': 'UF', 'form.notes': 'Observações para atendimento', 'form.continue': 'Continuar', 'form.back': 'Voltar', 'form.submit': 'Concluir cadastro', 'form.loading': 'Enviando...',
  'success.eyebrow': 'Cadastro concluído', 'success.title': 'Seus dados foram enviados', 'success.body': 'A empresa recebeu seu cadastro. Este link não precisa mais ser utilizado.', 'success.home': 'Ir para a página inicial', 'noscript.message': 'Ative o JavaScript para validar e enviar este cadastro.',
  'error.invalidLink': 'Este link de cadastro é inválido. Solicite um novo link à empresa.', 'error.required': 'Preencha nome e telefone e confirme a autorização.', 'error.emailInvalid': 'Informe um e-mail válido.', 'error.expired': 'Este link expirou. Solicite um novo link à empresa.', 'error.used': 'Este convite não está mais disponível. Solicite um novo link à empresa.', 'error.notFound': 'Este link não foi encontrado. Confira o endereço recebido.', 'error.duplicate': 'Não foi possível concluir o cadastro. Entre em contato com o estabelecimento para confirmar ou atualizar seus dados.', 'error.rateLimit': 'Muitas tentativas em sequência. Aguarde alguns minutos e tente novamente.', 'error.config': 'Não foi possível preparar o cadastro seguro.', 'error.unavailable': 'O serviço está temporariamente indisponível. Tente novamente em instantes.', 'error.timeout': 'A conexão demorou mais do que o esperado. Tente novamente.', 'error.network': 'Não foi possível conectar ao servidor. Verifique sua conexão.', 'error.unexpected': 'Não foi possível concluir o cadastro agora.', 'error.pending': 'Aguarde o envio atual terminar.'
};

const EN = {
  ...PT,
  'review.identity': 'Verify your identity',
  'review.instructions': 'We will email a code to the address on file. It expires in 10 minutes.',
  'review.send': 'Send code',
  'review.code': 'Six-digit code',
  'review.verify': 'Verify code',
  'review.sent': 'Code sent. Wait one minute to request another.',
  'review.invalid': 'Invalid or expired code.',
  'review.title': 'Review your details',
  'review.check': 'Check your details and make any necessary changes.',
  'review.blind': 'Enter only the details you want to change. The business will review your request.',
  'review.confirm': 'Confirm my details',
  'review.save': 'Save changes',
  'review.propose': 'Submit for approval',
  'review.pending': 'Changes submitted for approval',
  'review.done': 'Review complete',
  'review.close': 'Thank you! You may close this page.',
  'review.consent': 'I confirm that the information I am submitting is correct.',
  'review.required': 'Confirm your details before submitting. Include at least one change for a proposal.',
  'review.limit': 'Attempt limit reached. Wait or request a new invitation.',
  'review.address': 'Address',
  'signup.heading': 'Register your details',
  'signup.address': 'Add address (optional)',
  'signup.trade': 'Trading name',
  'signup.name': 'Full name',
  'signup.business': 'Legal business name',
  'signup.doc': 'Tax ID',
  'signup.region': 'State or region',
  'signup.done': 'Registration complete!',
  'signup.footer': 'Powered by SIXOAPP',
  'signup.thanks': 'Thank you, {name}! Your details were sent to {company}. You can close this page.',
  'error.contact': 'Check the phone number and any tax ID provided.',
  title: 'Customer registration', description: 'Complete your customer registration through a secure link.',
  'access.skip': 'Skip to registration', 'nav.aria': 'Registration navigation', 'language.aria': 'Select language',
  'topbar.eyebrow': 'Public registration',
  'company.eyebrow': 'Business service',
  'company.contact': 'Contact',
  'company.security': 'Secure temporary link',
  'company.description': 'Review the business details and complete your registration securely.',
  'context.eyebrow': 'Secure customer registration', 'context.title': 'Review your details with confidence.', 'context.body': 'Fill in the essentials to unlock service. If you want, add your address and extra context for the business.', 'context.security': 'The link is validated before submission and can only be used once.',
  'context.trust.company': 'Your details stay linked to the business that shared this link.',
  'context.trust.quality': 'The progress indicator shows when the registration is already good enough for service.',
  'context.trust.complete': 'You can finish in simple mode or continue to the complete registration.',
  'loading.message': 'Validating link...', 'error.eyebrow': 'Link unavailable', 'error.title': 'Registration could not be opened', 'error.retry': 'Try again', 'error.home': 'Back to the home page',
  'form.eyebrow': 'Self-registration', 'form.title': 'Tell us a little about yourself', 'form.subtitle': 'Essential details identify your profile. The rest helps the business serve you better.',
  'journey.legend': 'How would you like to fill this in?', 'journey.simple.title': 'Simple registration', 'journey.simple.body': 'Essential details only.', 'journey.complete.title': 'Complete registration', 'journey.complete.body': 'Includes address and more context.',
  'quality.title': 'Registration quality', 'quality.initial': 'Just getting started', 'quality.essential': 'Essential profile ready', 'quality.detailed': 'Well-detailed profile', 'quality.excellent': 'Excellent profile', 'quality.complete': 'Excellent profile. Ready to send.',
  'quality.name': 'Enter your name to get started.', 'quality.document': 'Enter your document to identify the profile.', 'quality.phone': 'Add a phone number to make contact easier.', 'quality.email': 'Add a valid email address.', 'quality.zip': 'Add a postal code.', 'quality.address': 'Complete the address to streamline deliveries.', 'quality.notes': 'Add a note that may help with service.',
  'step.essential.simple': 'Step 1 of 1 · Essentials', 'step.essential.complete': 'Step 1 of 2 · Essentials', 'step.details': 'Step 2 of 2 · Address and context',
  'form.personType': 'Person type', 'form.person.pf': 'Individual', 'form.person.pj': 'Business', 'form.name': 'Full name / Legal name', 'form.document': 'Tax ID / Document', 'form.phone': 'Phone', 'form.email': 'Email', 'form.consent': 'I confirm that these details are mine and authorize their use for service and relationship with this business.',
  'form.zip': 'Postal code', 'form.street': 'Street', 'form.number': 'Number', 'form.complement': 'Additional address', 'form.neighborhood': 'District', 'form.city': 'City', 'form.state': 'State', 'form.notes': 'Service notes', 'form.continue': 'Continue', 'form.back': 'Back', 'form.submit': 'Complete registration', 'form.loading': 'Sending...',
  'success.eyebrow': 'Registration complete', 'success.title': 'Your details were sent', 'success.body': 'The business received your registration. This link no longer needs to be used.', 'success.home': 'Go to the home page', 'noscript.message': 'Enable JavaScript to validate and send this registration.',
  'error.invalidLink': 'This registration link is invalid. Ask the business for a new link.', 'error.required': 'Enter your name and phone number and confirm consent.', 'error.emailInvalid': 'Enter a valid email address.', 'error.expired': 'This link has expired. Ask the business for a new link.', 'error.used': 'This invitation is no longer available. Ask the business for a new link.', 'error.notFound': 'This link was not found. Check the address you received.', 'error.duplicate': 'Registration could not be completed. Contact the business to confirm or update your details.', 'error.rateLimit': 'Too many attempts. Wait a few minutes and try again.', 'error.config': 'Secure registration could not be prepared.', 'error.unavailable': 'The service is temporarily unavailable. Try again shortly.', 'error.timeout': 'The connection took longer than expected.', 'error.network': 'Could not connect to the server. Check your connection.', 'error.unexpected': 'Registration could not be completed right now.', 'error.pending': 'Wait for the current submission to finish.'
};

const ES = {
  ...PT,
  'review.identity': 'Confirma tu identidad',
  'review.instructions': 'Enviaremos un código al correo registrado. Caduca en 10 minutos.',
  'review.send': 'Enviar código',
  'review.code': 'Código de seis dígitos',
  'review.verify': 'Verificar código',
  'review.sent': 'Código enviado. Espera un minuto para solicitar otro.',
  'review.invalid': 'Código incorrecto o caducado.',
  'review.title': 'Revisa tus datos',
  'review.check': 'Comprueba tus datos y actualiza lo necesario.',
  'review.blind': 'Indica solo los datos que quieras cambiar. La empresa revisará tu solicitud.',
  'review.confirm': 'Confirmar mis datos',
  'review.save': 'Guardar cambios',
  'review.propose': 'Enviar para aprobación',
  'review.pending': 'Cambios enviados para aprobación',
  'review.done': 'Revisión completada',
  'review.close': '¡Gracias! Puedes cerrar esta página.',
  'review.consent': 'Confirmo que la información enviada es correcta.',
  'review.required': 'Confirma tus datos antes de enviar. Incluye al menos un cambio en tu propuesta.',
  'review.limit': 'Se alcanzó el límite. Espera o solicita otra invitación.',
  'review.address': 'Dirección',
  'signup.heading': 'Completa tu registro',
  'signup.address': 'Agregar dirección (opcional)',
  'signup.trade': 'Nombre comercial',
  'signup.name': 'Nombre completo',
  'signup.business': 'Razón social',
  'signup.doc': 'Identificación fiscal',
  'signup.region': 'Estado o región',
  'signup.done': '¡Registro completado!',
  'signup.footer': 'Tecnología SIXOAPP',
  'signup.thanks': '¡Gracias, {name}! Tus datos se enviaron a {company}. Ya puedes cerrar esta página.',
  'error.contact': 'Revisa el teléfono y el documento, si lo informaste.',
  title: 'Registro de cliente', description: 'Completa tu registro de cliente mediante un enlace seguro.',
  'access.skip': 'Ir al registro', 'nav.aria': 'Navegación del registro', 'language.aria': 'Seleccionar idioma',
  'topbar.eyebrow': 'Registro público',
  'company.eyebrow': 'Atención de la empresa',
  'company.contact': 'Contacto',
  'company.security': 'Enlace seguro y temporal',
  'company.description': 'Revisa los datos de la empresa y completa tu registro de forma segura.',
  'context.eyebrow': 'Registro seguro de cliente', 'context.title': 'Revisa tus datos con tranquilidad.', 'context.body': 'Completa lo esencial para habilitar la atención. Si quieres, agrega la dirección y más contexto para la empresa.', 'context.security': 'El enlace se valida antes del envío y solo puede usarse una vez.',
  'context.trust.company': 'Los datos enviados quedan vinculados al comercio que compartió este enlace.',
  'context.trust.quality': 'El indicador muestra cuándo el registro ya es suficiente para la atención.',
  'context.trust.complete': 'Puedes finalizar en modo simple o continuar con el registro completo.',
  'loading.message': 'Validando enlace...', 'error.eyebrow': 'Enlace no disponible', 'error.title': 'No fue posible abrir el registro', 'error.retry': 'Intentar nuevamente', 'error.home': 'Volver a la página inicial',
  'form.eyebrow': 'Auto registro', 'form.title': 'Cuéntanos un poco sobre ti', 'form.subtitle': 'Los datos esenciales identifican tu perfil. Los demás ayudan a la empresa a atenderte mejor.',
  'journey.legend': '¿Cómo deseas completar el registro?', 'journey.simple.title': 'Registro simple', 'journey.simple.body': 'Solo los datos esenciales.', 'journey.complete.title': 'Registro completo', 'journey.complete.body': 'Incluye dirección y más contexto.',
  'quality.title': 'Calidad del registro', 'quality.initial': 'Comenzando ahora', 'quality.essential': 'Perfil esencial listo', 'quality.detailed': 'Perfil bien detallado', 'quality.excellent': 'Perfil excelente', 'quality.complete': 'Perfil excelente. Listo para enviar.',
  'quality.name': 'Informa tu nombre para comenzar.', 'quality.document': 'Informa tu documento para identificar el perfil.', 'quality.phone': 'Agrega un teléfono para facilitar el contacto.', 'quality.email': 'Agrega un correo válido.', 'quality.zip': 'Informa el código postal.', 'quality.address': 'Completa la dirección para agilizar entregas.', 'quality.notes': 'Agrega una observación que ayude en la atención.',
  'step.essential.simple': 'Paso 1 de 1 · Esenciales', 'step.essential.complete': 'Paso 1 de 2 · Esenciales', 'step.details': 'Paso 2 de 2 · Dirección y contexto',
  'form.personType': 'Tipo de persona', 'form.person.pf': 'Persona física', 'form.person.pj': 'Persona jurídica', 'form.name': 'Nombre completo / Razón social', 'form.document': 'Documento fiscal', 'form.phone': 'Teléfono', 'form.email': 'Correo', 'form.consent': 'Confirmo que estos datos son míos y autorizo su uso para la atención y relación con esta empresa.',
  'form.zip': 'Código postal', 'form.street': 'Calle', 'form.number': 'Número', 'form.complement': 'Complemento', 'form.neighborhood': 'Barrio', 'form.city': 'Ciudad', 'form.state': 'Estado', 'form.notes': 'Observaciones para la atención', 'form.continue': 'Continuar', 'form.back': 'Volver', 'form.submit': 'Completar registro', 'form.loading': 'Enviando...',
  'success.eyebrow': 'Registro concluido', 'success.title': 'Tus datos fueron enviados', 'success.body': 'La empresa recibió tu registro. Este enlace ya no necesita ser utilizado.', 'success.home': 'Ir a la página inicial', 'noscript.message': 'Activa JavaScript para validar y enviar este registro.',
  'error.invalidLink': 'Este enlace de registro es inválido. Solicita uno nuevo a la empresa.', 'error.required': 'Completa el nombre y el teléfono y confirma la autorización.', 'error.emailInvalid': 'Informa un correo válido.', 'error.expired': 'Este enlace expiró. Solicita uno nuevo a la empresa.', 'error.used': 'Esta invitación ya no está disponible. Solicita un nuevo enlace al establecimiento.', 'error.notFound': 'Este enlace no fue encontrado. Revisa la dirección recibida.', 'error.duplicate': 'No se pudo completar el registro. Contacta con el establecimiento para confirmar o actualizar tus datos.', 'error.rateLimit': 'Demasiados intentos. Espera unos minutos e intenta nuevamente.', 'error.config': 'No fue posible preparar el registro seguro.', 'error.unavailable': 'El servicio no está disponible temporalmente.', 'error.timeout': 'La conexión tardó más de lo esperado.', 'error.network': 'No fue posible conectar al servidor.', 'error.unexpected': 'No fue posible completar el registro ahora.', 'error.pending': 'Espera que termine el envío actual.'
};

export const CUSTOMER_SIGNUP_DICTIONARY = Object.freeze({
  pt: Object.freeze(PT), en: Object.freeze(EN), es: Object.freeze(ES),
});

export class CustomerSignupValidationError extends Error {
  constructor(code) { super(code); this.name = 'CustomerSignupValidationError'; this.code = code; }
}
export class CustomerSignupHttpError extends Error {
  constructor(status, backendCode = null) { super(`HTTP ${status}`); this.name = 'CustomerSignupHttpError'; this.status = status; this.backendCode = backendCode; }
}
export class CustomerSignupTimeoutError extends Error {
  constructor() { super('Customer signup request timeout'); this.name = 'CustomerSignupTimeoutError'; }
}
export class CustomerSignupNetworkError extends Error {
  constructor() { super('Customer signup network failure'); this.name = 'CustomerSignupNetworkError'; }
}

export { resolvePublicApiConfig };

function safeText(value, maxLength = 240) {
  return String(value || '').trim().slice(0, maxLength);
}

function safeLogo(value) {
  const normalized = safeText(value, 400000);
  if (!normalized) return '';
  return normalized.startsWith('data:') ? normalized : `data:image/jpeg;base64,${normalized}`;
}

export function normalizeCustomerSignupCompany(raw) {
  const company = raw && typeof raw === 'object' ? raw : {};
  const legalName = safeText(company.nomeEmpresa || company.legalName || company.name, 160);
  const tradeName = safeText(company.nomeFantasia || company.displayName, 160);
  const displayName = tradeName || legalName;
  return Object.freeze({
    countryCode: safeText(company.countryCode, 2).toUpperCase() || 'BR',
    legalName,
    name: tradeName,
    displayName,
    phone: safeText(company.telefone || company.phone, 60),
    whatsapp: safeText(company.whatsapp, 60),
    email: safeText(company.email, 180),
    site: safeText(company.site, 240),
    address: safeText(company.endereco || company.address, 240),
    logoBase64: safeLogo(company.logoBase64),
  });
}

export function normalizeCustomerSignupValidationResponse(payload) {
  const response = payload && typeof payload === 'object' ? payload : {};
  return Object.freeze({
    status: safeText(response.status, 32),
    code: safeText(response.code, 80),
    message: safeText(response.message, 280),
    company: normalizeCustomerSignupCompany(response.empresa),
    customer: normalizeCustomerSignupCustomer(response.cliente),
  });
}

export function normalizeCustomerSignupCustomer(raw) {
  const customer = raw && typeof raw === 'object' ? raw : {};
  const uf = safeText(customer.uf, 60).toUpperCase();
  return Object.freeze({
    tipoCadastro: safeText(customer.tipoCadastro, 32).toUpperCase() === 'COMPLETO' ? 'COMPLETO' : 'SIMPLES',
    percentualQualidadeCadastro: Math.max(0, Math.min(100, Number(customer.percentualQualidadeCadastro) || 0)),
    tipoPessoa: safeText(customer.tipoPessoa, 8).toUpperCase() === 'PJ' ? 'PJ' : 'PF',
    documento: safeText(customer.documento, 24),
    nome: safeText(customer.nome, 160),
    telefone: safeText(customer.telefone, 32),
    email: safeText(customer.email, 254).toLowerCase(),
    cep: safeText(customer.cep, 16),
    logradouro: safeText(customer.logradouro, 180),
    numero: safeText(customer.numero, 24),
    complemento: safeText(customer.complemento, 100),
    bairro: safeText(customer.bairro, 100),
    cidade: safeText(customer.cidade, 100),
    uf,
    enderecoCompleto: safeText(customer.enderecoCompleto, 280),
    observacoes: safeText(customer.observacoes, 600),
  });
}

function normalizeIdentifier(value, code) {
  const normalized = String(value || '').trim();
  if (!/^[A-Za-z0-9_-]{8,160}$/.test(normalized) || normalized.toLowerCase() === 'flutter') {
    throw new CustomerSignupValidationError(code);
  }
  return normalized;
}

export function extractCustomerSignupLink(search) {
  const params = new URLSearchParams(String(search || '').replace(/^\?/, ''));
  return Object.freeze({
    token: normalizeIdentifier(params.get('token'), 'invalidLink'),
    companyId: normalizeIdentifier(params.get('idUnicoDaEmpresa'), 'invalidLink'),
    tipoPessoa: String(params.get('tipo') || '').toUpperCase() === 'PJ' ? 'PJ' : 'PF',
    documento: String(params.get('doc') || '').trim().slice(0, 24),
  });
}

function text(value, maxLength) { return String(value || '').trim().slice(0, maxLength); }
function validEmail(value) { return !value || (/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value) && value.length <= 254); }

export function calculateCustomerSignupQuality(values) {
  const complete = values.tipoCadastro === 'COMPLETO';
  const fields = complete
    ? [
        ['name', 20, Boolean(text(values.nome, 160))],
        ['document', 20, Boolean(text(values.documento, 24))],
        ['phone', 15, text(values.telefone, 32).replace(/\D/g, '').length >= 8],
        ['email', 10, Boolean(text(values.email, 254)) && validEmail(text(values.email, 254))],
        ['zip', 10, Boolean(text(values.cep, 16))],
        ['address', 25, ['logradouro', 'numero', 'cidade', ...(values.countryCode && values.countryCode !== 'BR' ? [] : ['bairro', 'uf'])].every((key) => Boolean(text(values[key], 180)))],
      ]
    : [
        ['name', 35, Boolean(text(values.nome, 160))],
        ['document', 30, Boolean(text(values.documento, 24))],
        ['phone', 20, text(values.telefone, 32).replace(/\D/g, '').length >= 8],
        ['email', 15, Boolean(text(values.email, 254)) && validEmail(text(values.email, 254))],
      ];
  const percentage = fields.reduce((sum, item) => sum + (item[2] ? item[1] : 0), 0);
  const missing = fields.filter((item) => !item[2]).sort((a, b) => b[1] - a[1]);
  return Object.freeze({ percentage, missing: Object.freeze(missing.map((item) => item[0])) });
}

export function buildCustomerSignupPayload(values, link) {
  const br = (values.countryCode || 'BR') === 'BR';
  const address = ['logradouro', 'numero', 'cidade', 'cep', ...(br ? ['bairro', 'uf'] : [])];
  const tipoCadastro = address.every(key => text(values[key], 180)) ? 'COMPLETO' : 'SIMPLES';
  const nome = text(values.nome, 160);
  const documento = text(values.documento, 24);
  const email = text(values.email, 254).toLowerCase();
  if (!nome || !text(values.telefone, 32) || values.consentimento !== true) throw new CustomerSignupValidationError('required');
  const phone = text(values.telefone, 32).replace(/[(). -]/g, '');
  const phoneFormat = br && !phone.startsWith('+') ? /^\d{10,11}$/ : /^\+?\d{7,15}$/;
  const docFormat = values.tipoPessoa === 'PJ' ? /^\d{14}$/ : /^\d{11}$/;
  if (!phoneFormat.test(phone) || (documento && !(br ? docFormat.test(documento.replace(/[./ -]/g, '')) : /[a-z0-9]/i.test(documento)))) {
    throw new CustomerSignupValidationError('contact');
  }
  if (!validEmail(email)) throw new CustomerSignupValidationError('emailInvalid');
  const percentualQualidadeCadastro = calculateCustomerSignupQuality({ ...values, tipoCadastro }).percentage;
  const payload = {
    idUnicoDaEmpresa: link.companyId, token: link.token, tipoCadastro,
    percentualQualidadeCadastro,
    documentoOriginal: text(values.documentoOriginal || link.documento, 24),
    tipoPessoa: values.tipoPessoa === 'PJ' ? 'PJ' : 'PF', documento, nome,
    nomeFantasia: values.tipoPessoa === 'PJ' ? text(values.nomeFantasia, 160) : '',
    telefone: text(values.telefone, 32), email,
    cep: text(values.cep, 16),
    logradouro: text(values.logradouro, 180),
    numero: text(values.numero, 24),
    complemento: text(values.complemento, 100),
    bairro: text(values.bairro, 100),
    cidade: text(values.cidade, 100),
    uf: text(values.uf, br ? 2 : 60).toUpperCase(),
    observacoes: text(values.observacoes, 600),
    origem: 'PUBLIC_HTML', enviadoEm: new Date().toISOString(),
  };
  payload.enderecoCompleto = [payload.logradouro, payload.numero, payload.complemento, payload.bairro, payload.cidade, payload.uf, payload.cep].filter(Boolean).join(', ');
  return Object.freeze(payload);
}

export function buildCustomerSignupValidationRequest({ apiBaseUrl, link }) {
  const base = normalizeApiBaseUrl(apiBaseUrl);
  const doc = text(link.documento, 24);
  const params = new URLSearchParams({
    idUnicoDaEmpresa: link.companyId,
    token: link.token,
  });
  if (doc) params.set('doc', doc);
  return Object.freeze({ endpoint: `${base}/public/api/auto-customer/token?${params.toString()}`, options: Object.freeze({ method: 'GET', credentials: 'omit', cache: 'no-store', headers: Object.freeze({ Accept: 'application/json' }) }) });
}

export function buildCustomerSignupRequest({ apiBaseUrl, link, values }) {
  return Object.freeze({ endpoint: `${normalizeApiBaseUrl(apiBaseUrl)}/public/api/auto-customer`, options: Object.freeze({ method: 'POST', credentials: 'omit', cache: 'no-store', headers: Object.freeze({ 'Content-Type': 'application/json', Accept: 'application/json', idUnicoDaEmpresa: link.companyId }), body: JSON.stringify(buildCustomerSignupPayload(values, link)) }) });
}

async function requestJson(request, fetchImpl, timeoutMs) {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const response = await fetchImpl(request.endpoint, { ...request.options, signal: controller.signal });
    const raw = await response.text();
    let payload = null;
    try { payload = raw ? JSON.parse(raw) : null; } catch (_) { payload = null; }
    if (!response.ok) throw new CustomerSignupHttpError(response.status, payload && payload.code);
    return payload;
  } catch (error) {
    if (error instanceof CustomerSignupHttpError) throw error;
    if (error && error.name === 'AbortError') throw new CustomerSignupTimeoutError();
    if (error instanceof TypeError) throw new CustomerSignupNetworkError();
    throw error;
  } finally { clearTimeout(timeout); }
}

export function validateCustomerSignupLink({ apiBaseUrl, link, fetchImpl = fetch, timeoutMs = CUSTOMER_SIGNUP_TIMEOUT_MS }) {
  return requestJson(buildCustomerSignupValidationRequest({ apiBaseUrl, link }), fetchImpl, timeoutMs);
}
export function submitCustomerSignup({ apiBaseUrl, link, values, fetchImpl = fetch, timeoutMs = CUSTOMER_SIGNUP_TIMEOUT_MS }) {
  return requestJson(buildCustomerSignupRequest({ apiBaseUrl, link, values }), fetchImpl, timeoutMs);
}

export function customerSignupErrorKey(error) {
  if (error instanceof CustomerSignupValidationError) return `error.${error.code}`;
  if (error instanceof CustomerSignupTimeoutError) return 'error.timeout';
  if (error instanceof CustomerSignupNetworkError) return 'error.network';
  if (error instanceof CustomerSignupHttpError) {
    const code = String(error.backendCode || '').toUpperCase();
    if (code === 'INVALID_CONTACT') return 'error.contact';
    if (code.includes('EXPIRED')) return 'error.expired';
    if (code.includes('USED')) return 'error.used';
    if (code.includes('NOT_FOUND') || code.includes('INVALID_TOKEN')) return 'error.notFound';
    if (code.includes('ALREADY_EXISTS')) return 'error.duplicate';
    if (error.status === 429) return 'error.rateLimit';
    if (error.status >= 500) return 'error.unavailable';
    if (error.status === 404) return 'error.notFound';
  }
  return 'error.unexpected';
}
