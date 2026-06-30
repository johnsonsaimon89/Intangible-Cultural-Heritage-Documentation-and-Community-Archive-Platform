import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/cultural_resource.dart';
import '../models/app_notification.dart';

class ResourceService {
  const ResourceService(this._db, this._storage);

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  Future<List<CulturalResource>> fetchPublished({
    String? query,
    String? category,
    String? region,
  }) async {
    Query<Map<String, dynamic>> request = _db
        .collection('cultural_resources')
        .where('status', isEqualTo: 'published')
        .orderBy('created_at', descending: true);
    if (category != null && category.isNotEmpty) {
      request = request.where('category', isEqualTo: category);
    }
    if (region != null && region.isNotEmpty) {
      request = request.where('region_keywords', arrayContains: region.toLowerCase());
    }
    final snapshot = await request.get();
    final resources = snapshot.docs.map(CulturalResource.fromDocument).toList();
    if (query == null || query.isEmpty) return resources;
    final normalized = query.toLowerCase();
    return resources
        .where(
          (resource) =>
              resource.title.toLowerCase().contains(normalized) ||
              resource.description.toLowerCase().contains(normalized),
        )
        .toList();
  }

  Future<List<CulturalResource>> fetchMine(String userId) async {
    final snapshot = await _db
        .collection('cultural_resources')
        .where('user_id', isEqualTo: userId)
        .orderBy('created_at', descending: true)
        .get();
    return snapshot.docs.map(CulturalResource.fromDocument).toList();
  }

  Future<String?> uploadFile(PlatformFile? file, String userId) async {
    final bytes = file?.bytes;
    if (file == null || bytes == null) return null;
    final path = '$userId/${DateTime.now().millisecondsSinceEpoch}_${file.name}';
    final reference = _storage.ref('heritage_media/$path');
    await reference.putData(bytes);
    return reference.getDownloadURL();
  }

  UploadTask? uploadFileWithProgress(PlatformFile? file, String userId) {
    final bytes = file?.bytes;
    if (file == null || bytes == null) return null;
    final path = '$userId/${DateTime.now().millisecondsSinceEpoch}_${file.name}';
    final reference = _storage.ref('heritage_media/$path');
    return reference.putData(bytes);
  }

  Future<void> createResource(CulturalResource resource) async {
    await _db.collection('cultural_resources').add(resource.toInsertMap());
  }

  Future<List<CulturalResource>> fetchApproved({int limit = 10, DateTime? startAfterDate}) async {
    Query<Map<String, dynamic>> query = _db
        .collection('cultural_resources')
        .where('status', isEqualTo: 'published')
        .orderBy('created_at', descending: true)
        .limit(limit);

    if (startAfterDate != null) {
      query = query.startAfter([Timestamp.fromDate(startAfterDate)]);
    }

    final snapshot = await query.get();
    return snapshot.docs.map(CulturalResource.fromDocument).toList();
  }

  Future<CulturalResource?> fetchById(String resourceId) async {
    final doc = await _db.collection('cultural_resources').doc(resourceId).get();
    if (!doc.exists) return null;
    return CulturalResource.fromDocument(doc);
  }

  Future<void> toggleLike(String resourceId, String userId) async {
    final docRef = _db.collection('cultural_resources').doc(resourceId);
    final doc = await docRef.get();
    if (!doc.exists) return;
    
    final resource = CulturalResource.fromDocument(doc);
    if (resource.likes.contains(userId)) {
      await docRef.update({
        'likes': FieldValue.arrayRemove([userId])
      });
    } else {
      await docRef.update({
        'likes': FieldValue.arrayUnion([userId])
      });
      // Send notification if not liking own post
      if (resource.userId != userId) {
        final notifRef = _db.collection('users').doc(resource.userId).collection('notifications').doc();
        final notif = AppNotification(
          id: notifRef.id,
          userId: resource.userId,
          type: NotificationType.like,
          title: 'New Like',
          body: 'Someone liked your post "${resource.title}".',
          resourceId: resourceId,
          isRead: false,
          createdAt: DateTime.now(),
        );
        await notifRef.set(notif.toMap());
      }
    }
  }

  Future<void> addComment(String resourceId, String userId, String userName, String text) async {
    final docRef = _db.collection('cultural_resources').doc(resourceId);
    
    await _db.runTransaction((transaction) async {
      final doc = await transaction.get(docRef);
      if (!doc.exists) return;
      
      final currentCount = doc.data()?['comment_count'] as int? ?? 0;
      
      final commentRef = docRef.collection('comments').doc();
      transaction.set(commentRef, {
        'user_id': userId,
        'user_name': userName,
        'text': text,
        'created_at': FieldValue.serverTimestamp(),
      });
      
      transaction.update(docRef, {
        'comment_count': currentCount + 1,
      });

      // Send notification if not commenting on own post
      final resourceUserId = doc.data()?['user_id'] as String?;
      final resourceTitle = doc.data()?['title'] as String? ?? 'your post';
      if (resourceUserId != null && resourceUserId != userId) {
        final notifRef = _db.collection('users').doc(resourceUserId).collection('notifications').doc();
        final notif = AppNotification(
          id: notifRef.id,
          userId: resourceUserId,
          type: NotificationType.comment,
          title: 'New Comment',
          body: '$userName commented on $resourceTitle: "$text"',
          resourceId: resourceId,
          isRead: false,
          createdAt: DateTime.now(),
        );
        transaction.set(notifRef, notif.toMap());
      }
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamComments(String resourceId, {int limit = 20}) {
    return _db
        .collection('cultural_resources')
        .doc(resourceId)
        .collection('comments')
        .orderBy('created_at', descending: true)
        .limit(limit)
        .snapshots();
  }

  /// Permanently deletes a resource document. Only call after verifying the
  /// caller is admin or reviewer.
  Future<void> deleteResource(String resourceId) async {
    await _db.collection('cultural_resources').doc(resourceId).delete();
  }

  /// Fetches ALL resources regardless of status (for admin/reviewer review).
  Future<List<CulturalResource>> fetchAll({int limit = 50}) async {
    final snapshot = await _db
        .collection('cultural_resources')
        .orderBy('created_at', descending: true)
        .limit(limit)
        .get();
    return snapshot.docs.map(CulturalResource.fromDocument).toList();
  }
}
