import 'package:cloud_firestore/cloud_firestore.dart';

enum ResourceStatus { pending, approved, rejected, published }

enum MediaType { image, audio, video, document, mixed }

const culturalCategories = [
  'Oral History',
  'Traditional Food',
  'Traditional Music',
  'Cultural Ceremony',
  'Indigenous Knowledge',
  'Traditional Crafts',
  'Historical Events',
];

class CulturalResource {
  const CulturalResource({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.region,
    required this.status,
    required this.userId,
    required this.createdAt,
    this.latitude,
    this.longitude,
    this.mediaUrl,
    this.mediaUrls = const [],
    this.mediaType = MediaType.mixed,
    this.contributorName,
    this.likes = const [],
    this.commentCount = 0,
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final String region;
  final double? latitude;
  final double? longitude;
  final String? mediaUrl;
  final List<String> mediaUrls;
  final MediaType mediaType;
  final ResourceStatus status;
  final String userId;
  final String? contributorName;
  final List<String> likes;
  final int commentCount;
  final DateTime createdAt;

  factory CulturalResource.fromMap(Map<String, dynamic> map) {
    return CulturalResource(
      id: map['id'] as String,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      category: map['category'] as String? ?? '',
      region: map['region'] as String? ?? '',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      mediaUrl: map['media_url'] as String?,
      mediaUrls: List<String>.from(map['media_urls'] ?? []),
      mediaType: MediaType.values.firstWhere(
        (value) => value.name == map['media_type'],
        orElse: () => MediaType.mixed,
      ),
      status: ResourceStatus.values.firstWhere(
        (value) => value.name == map['status'],
        orElse: () => ResourceStatus.pending,
      ),
      userId: map['user_id'] as String? ?? '',
      contributorName: map['contributor_name'] as String?,
      likes: List<String>.from(map['likes'] ?? []),
      commentCount: map['comment_count'] as int? ?? 0,
      createdAt: _dateFromValue(map['created_at']),
    );
  }

  factory CulturalResource.fromDocument(DocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data() ?? {};
    return CulturalResource.fromMap({...data, 'id': document.id});
  }

  Map<String, dynamic> toInsertMap() {
    return {
      'title': title,
      'description': description,
      'category': category,
      'region': region,
      'latitude': latitude,
      'longitude': longitude,
      'media_url': mediaUrl ?? (mediaUrls.isNotEmpty ? mediaUrls.first : null),
      'media_urls': mediaUrls,
      'media_type': mediaType.name,
      'status': status.name,
      'user_id': userId,
      'contributor_name': contributorName,
      'likes': likes,
      'comment_count': commentCount,
      'region_keywords': _keywords(region),
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }

  static DateTime _dateFromValue(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  static List<String> _keywords(String value) {
    final lower = value.toLowerCase().trim();
    final parts = lower.split(RegExp(r'\s+')).where((part) => part.isNotEmpty);
    return {lower, ...parts}.toList();
  }
}
