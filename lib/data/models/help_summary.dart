class HelpSummary {
  const HelpSummary(this.available, this.unread, this.lastMessage);
  final bool available;
  final int unread;
  final DateTime? lastMessage;

  factory HelpSummary.fromJson(Map<String, dynamic> json) => HelpSummary(
    json['equipeDisponivel'] as bool,
    json['naoLidas'] as int,
    DateTime.tryParse(json['ultimaMensagemEm']?.toString() ?? ''),
  );
}
