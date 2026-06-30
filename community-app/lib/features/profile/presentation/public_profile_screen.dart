import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../models/cultural_resource.dart';
import '../../home/presentation/post_detail_screen.dart';
import '../../home/presentation/widgets/media_gallery.dart';

final publicProfileProvider = FutureProvider.family.autoDispose<Map<String, dynamic>?, String>((ref, userId) async {
  final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
  return doc.data();
});

final publicResourcesProvider = FutureProvider.family.autoDispose<List<CulturalResource>, String>((ref, userId) async {
  final snapshot = await FirebaseFirestore.instance
      .collection('cultural_resources')
      .where('user_id', isEqualTo: userId)
      .where('status', isEqualTo: 'approved')
      .orderBy('created_at', descending: true)
      .get();
  return snapshot.docs.map(CulturalResource.fromDocument).toList();
});

class PublicProfileScreen extends ConsumerWidget {
  const PublicProfileScreen({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(publicProfileProvider(userId));
    final resourcesAsync = ref.watch(publicResourcesProvider(userId));

    return Scaffold(
      appBar: AppBar(title: const Text('User Profile')),
      body: profileAsync.when(
        data: (profile) {
          if (profile == null) return const Center(child: Text('User not found.'));
          final photoUrl = profile['photo_url'] as String?;
          final username = profile['username'] as String? ?? profile['full_name'] as String? ?? 'User';
          final bio = profile['bio'] as String? ?? 'No bio provided.';

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundImage: photoUrl != null ? CachedNetworkImageProvider(photoUrl) : null,
                        child: photoUrl == null 
                            ? Text(username.isNotEmpty ? username[0].toUpperCase() : 'U', style: const TextStyle(fontSize: 32))
                            : null,
                      ),
                      const SizedBox(height: 16),
                      Text(username, style: Theme.of(context).textTheme.headlineMedium),
                      const SizedBox(height: 8),
                      Text(bio, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 8),
                      Text('Uploads', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
              resourcesAsync.when(
                data: (resources) {
                  if (resources.isEmpty) {
                    return const SliverToBoxAdapter(
                      child: Center(child: Text('No uploads yet.')),
                    );
                  }
                  return SliverPadding(
                    padding: const EdgeInsets.all(16.0),
                    sliver: LayoutBuilder(
                      builder: (context, constraints) {
                        final crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;
                        return SliverGrid(
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.75,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              return _GridPost(resource: resources[index]);
                            },
                            childCount: resources.length,
                          ),
                        );
                      },
                    ),
                  );
                },
                loading: () => const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator())),
                error: (e, _) => SliverToBoxAdapter(child: Center(child: Text('Error: $e'))),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 80)), // Padding for bottom nav
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _GridPost extends StatelessWidget {
  const _GridPost({required this.resource});

  final CulturalResource resource;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    final allMedia = <MediaItem>[];
    if (resource.mediaUrls != null && resource.mediaUrls!.isNotEmpty) {
      for (final url in resource.mediaUrls!) {
        allMedia.add(MediaItem(url: url, type: resource.mediaType));
      }
    } else if (resource.mediaUrl != null && resource.mediaUrl!.isNotEmpty) {
      allMedia.add(MediaItem(url: resource.mediaUrl!, type: resource.mediaType));
    }

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PostDetailScreen(resource: resource),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image
          Expanded(
            child: Stack(
              children: [
                if (allMedia.isNotEmpty)
                  MediaGallery(items: allMedia)
                else
                  Container(
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: Icon(
                      Icons.image,
                      size: 32,
                      color: theme.colorScheme.onSurface.withOpacity(0.3),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Title
          Text(
            resource.title ?? 'Untitled',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          // Location
          if (resource.region != null && resource.region.isNotEmpty)
            Text(
              resource.region!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }
}
