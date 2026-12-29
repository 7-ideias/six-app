class BillingAccess {
  const BillingAccess({
    required this.companyId,
    required this.status,
    required this.allowed,
    required this.manualRelease,
    required this.version,
    this.validUntil,
    this.registeredAt,
    this.blocksAt,
    this.fallbackUntil,
    this.blockedReason,
  });
  final String companyId;
  final String status;
  final String? blockedReason;
  final bool allowed;
  final bool manualRelease;
  final int version;
  final DateTime? validUntil, registeredAt, blocksAt, fallbackUntil;
  factory BillingAccess.fromJson(Map<String, dynamic> json) => BillingAccess(
    companyId: json['companyId'] as String,
    status: json['status'] as String,
    blockedReason: json['blockedReason'] as String?,
    allowed: json['allowed'] == true,
    manualRelease: json['manualRelease'] == true,
    version: (json['version'] as num).toInt(),
    registeredAt: DateTime.tryParse(json['registeredAt']?.toString() ?? ''),
    blocksAt: DateTime.tryParse(json['blocksAt']?.toString() ?? ''),
    fallbackUntil: DateTime.tryParse(json['fallbackUntil']?.toString() ?? ''),
    validUntil: DateTime.tryParse(json['validUntil']?.toString() ?? ''),
  );
}
