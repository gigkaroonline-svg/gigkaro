enum CommunicationChannel {
  call('Call'),
  note('Note'),
  interview('Interview'),
  whatsApp('WhatsApp note'),
  sms('SMS note'),
  email('Email note');

  const CommunicationChannel(this.label);

  final String label;
}

class CommunicationEvent {
  const CommunicationEvent({
    required this.id,
    required this.recruiterId,
    required this.candidateId,
    required this.channel,
    required this.summary,
    required this.occurredAt,
  });

  final String id;
  final String recruiterId;
  final String candidateId;
  final CommunicationChannel channel;
  final String summary;
  final DateTime occurredAt;
}
