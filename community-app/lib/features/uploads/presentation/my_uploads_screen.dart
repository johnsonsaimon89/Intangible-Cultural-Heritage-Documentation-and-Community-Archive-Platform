import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/page_frame.dart';
import '../../../models/cultural_resource.dart';
import '../../../services/firebase_providers.dart';
import '../../home/presentation/widgets/media_gallery.dart';
import '../../home/presentation/post_detail_screen.dart';

final myUploadsProvider = FutureProvider.autoDispose<List<CulturalResource>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  return ref.watch(resourceServiceProvider).fetchMine(user.uid);
});

class MyUploadsScreen extends ConsumerWidget {
  const MyUploadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uploads = ref.watch(myUploadsProvider);

    return PageFrame(
      title: 'My uploads',
      subtitle: 'Track submissions and reviewer decisions.',
      actions: [
        IconButton(
          tooltip: 'Refresh',
          onPressed: () => ref.invalidate(myUploadsProvider),
          icon: const Icon(Icons.refresh),
        ),
      ],
      child: uploads.when(
        data: (items) => LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;
            return GridView.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.75,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) => _UploadGridItem(resource: items[index]),
            );
          },
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('$error')),
      ),
    );
  }
}

class _UploadGridItem extends StatelessWidget {
  const _UploadGridItem({required this.resource});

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
                // Status Badge
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getStatusColor(resource.status),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      resource.status.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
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
          // Category and Date
          Text(
            '${resource.category ?? 'Uncategorized'} • ${DateFormat.yMMMd().format(resource.createdAt)}',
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

  Color _getStatusColor(ResourceStatus status) {
    switch (status) {
      case ResourceStatus.approved:
        return Colors.green;
      case ResourceStatus.rejected:
        return Colors.red;
      case ResourceStatus.published:
        return Colors.blue;
      default:
        return Colors.orange;
    }
  }
}
