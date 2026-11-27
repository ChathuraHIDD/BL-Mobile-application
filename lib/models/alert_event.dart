import 'package:cloud_firestore/cloud_firestore.dart';

/// One grid-outage alarm, stored at users/{uid}/alerts/{id}.
class AlertEvent {
  final String id;
  final String title;
  final String message;
  final String sourceApp;
  final DateTime receivedAt;
  final DateTime? acknowledgedAt;
  final bool isTest;

  const AlertEvent({
    required this.id,
    required this.title,
    required this.message,
    required this.sourceApp,
    required this.receivedAt,
    this.acknowledgedAt,
    this.isTest = false,
  });

  /// From the native Android side (epoch millis).
  factory AlertEvent.fromNative(Map<dynamic, dynamic> m) => AlertEvent(
        id: m['id'] as String,
        title: (m['title'] as String?) ?? 'Grid power outage',
        message: (m['message'] as String?) ?? '',
        sourceApp: (m['sourceApp'] as String?) ?? '',
        receivedAt: DateTime.fromMillisecondsSinceEpoch((m['receivedAt'] as num?)?.toInt() ?? 0),
        acknowledgedAt: m['acknowledgedAt'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch((m['acknowledgedAt'] as num).toInt()),
        isTest: m['isTest'] == true,
      );

  factory AlertEvent.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const {};
    DateTime? ts(Object? v) => v is Timestamp ? v.toDate() : null;
    return AlertEvent(
      id: d.id,
      title: (m['title'] as String?) ?? 'Grid power outage',
      message: (m['message'] as String?) ?? '',
      sourceApp: (m['sourceApp'] as String?) ?? '',
      receivedAt: ts(m['receivedAt']) ?? DateTime.now(),
      acknowledgedAt: ts(m['acknowledgedAt']),
      isTest: m['isTest'] == true,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'title': title,
        'message': message,
        'sourceApp': sourceApp,
        'receivedAt': Timestamp.fromDate(receivedAt),
        if (acknowledgedAt != null) 'acknowledgedAt': Timestamp.fromDate(acknowledgedAt!),
        'isTest': isTest,
      };

  String get sourceLabel {
    final s = sourceApp.toLowerCase();
    if (s.contains('goodwe') || s.contains('sems')) return 'GoodWe SEMS';
    if (s == 'test' || isTest) return 'Test alarm';
    return sourceApp.isEmpty ? 'Unknown' : sourceApp;
  }
}
