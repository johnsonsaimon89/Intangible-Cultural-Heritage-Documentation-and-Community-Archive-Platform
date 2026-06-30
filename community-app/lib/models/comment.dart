import 'package:cloud_firestore/cloud_firestore.dart';

class Comment {
  const Comment({
    required this.id,
    required this.resourceId,
    required this.userId,
    required this.userName,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String resourceId;
  final String userId;
  final String userName;
  final String text;
  final DateTime createdAt;

  factory Comment.fromMap(Map<String, dynamic> map, String id) {
    return Comment(
      id: id,
      resourceId: map['resource_id'] as String? ?? '',
      userId: map['user_id'] as String? ?? '',
      userName: map['user_name'] as String? ?? '',
      text: map['text'] as String? ?? '',
      createdAt: _dateFromValue(map['created_at']),
    );
  }

  factory Comment.fromDocument(DocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data() ?? {};
    return Comment.fromMap(data, document.id);
  }

  Map<String, dynamic> toMap() {
    return {
      'resource_id': resourceId,
      'user_id': userId,
      'user_name': userName,
      'text': text,
      'created_at': FieldValue.serverTimestamp(),
    };
  }

  static DateTime _dateFromValue(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }
}
