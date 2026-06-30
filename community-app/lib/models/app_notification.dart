import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType {
  like,
  comment,
  approved,
  rejected,
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    required this.resourceId,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final NotificationType type;
  final String title;
  final String body;
  final String resourceId;
  final bool isRead;
  final DateTime createdAt;

  factory AppNotification.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final map = doc.data() ?? {};
    return AppNotification(
      id: doc.id,
      userId: map['user_id'] as String? ?? '',
      type: _typeFromString(map['type'] as String?),
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      resourceId: map['resource_id'] as String? ?? '',
      isRead: map['is_read'] as bool? ?? false,
      createdAt: _dateFromValue(map['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'type': type.name,
      'title': title,
      'body': body,
      'resource_id': resourceId,
      'is_read': isRead,
      'created_at': FieldValue.serverTimestamp(),
    };
  }

  static NotificationType _typeFromString(String? val) {
    return NotificationType.values.firstWhere(
      (e) => e.name == val,
      orElse: () => NotificationType.like,
    );
  }

  static DateTime _dateFromValue(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }
}
