import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../models/cultural_resource.dart';
import '../../../services/firebase_providers.dart';
import '../../../services/preload_service.dart';
import 'post_detail_screen.dart';
import 'widgets/media_gallery.dart';

class HomeFeed extends ConsumerStatefulWidget {
  const HomeFeed({super.key});

  @override
  ConsumerState<HomeFeed> createState() => _HomeFeedState();
}

class _HomeFeedState extends ConsumerState<HomeFeed> {
  final ScrollController _scrollController = ScrollController();
  final List<CulturalResource> _resources = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _loadInitial();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoadingMore && _hasMore) {
        _loadMore();
      }
    }
  }

  Future<void> _refresh() async {
    _resources.clear();
    _hasMore = true;
    await _loadInitial();
  }

  Future<void> _loadInitial() async {
    setState(() => _isLoading = true);
    try {
      final resources = await ref.read(resourceServiceProvider).fetchApproved(limit: 10);
      if (resources != null) {
        PreloadService().preloadResources(resources);
        if (mounted) {
          setState(() {
            _resources.addAll(resources);
            _hasMore = resources.length == 10;
            _isLoading = false;
          });
        }
      } else if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadMore() async {
    if (_resources.isEmpty) return;
    
    setState(() => _isLoadingMore = true);
    final lastDate = _resources.last.createdAt ?? DateTime.now(); 
    
    try {
      final resources = await ref.read(resourceServiceProvider).fetchApproved(limit: 10, startAfterDate: lastDate);
      PreloadService().preloadResources(resources);
      
      if (mounted) {
        setState(() {
          _resources.addAll(resources);
          _isLoadingMore = false;
          _hasMore = resources.length == 10;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: CircularProgressIndicator(),
        ),
      );
    }
    if (_resources.isEmpty) {
      return Center(
        child: Padding(
          padding: AppSpacing.screenPadding,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.account_balance,
                size: 64,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'No stories yet',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                    ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Be the first to share cultural heritage',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
                    ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.separated(
        controller: _scrollController,
        padding: AppSpacing.horizontalSM,
        itemCount: _resources.length + (_hasMore ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, index) {
          if (index == _resources.length) {
            return const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final resource = _resources[index];
          if (resource == null) return const SizedBox.shrink();
          return FeedPost(resource: resource);
        },
      ),
    );
  }
}

class FeedPost extends ConsumerStatefulWidget {
  const FeedPost({super.key, required this.resource});

  final CulturalResource resource;

  @override
  ConsumerState<FeedPost> createState() => _FeedPostState();
}

class _FeedPostState extends ConsumerState<FeedPost> {
  late bool isLiked;
  late bool isSaved;
  late int likeCount;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _initializeState();
  }

  @override
  void didUpdateWidget(FeedPost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resource != widget.resource) {
      _initializeState();
    }
  }

  void _initializeState() {
    final currentUser = ref.read(currentUserProvider);
    final currentUid = currentUser?.uid;
    isLiked = currentUid != null && widget.resource.likes.contains(currentUid);
    likeCount = widget.resource.likes.length;
    isSaved = false; // TODO: Implement saved state
  }

  void _toggleLike() async {
    final currentUser = ref.read(currentUserProvider);
    if (currentUser == null) return;

    final wasLiked = isLiked;
    setState(() {
      isLiked = !isLiked;
      likeCount += isLiked ? 1 : -1;
    });

    try {
      await ref.read(resourceServiceProvider).toggleLike(widget.resource.id, currentUser.uid);
    } catch (e) {
      // Revert on error
      setState(() {
        isLiked = wasLiked;
        likeCount += wasLiked ? -1 : 1;
      });
    }
  }

  void _toggleSave() {
    setState(() {
      isSaved = !isSaved;
    });
    // TODO: Implement save functionality
  }

  void _showComments() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _CommentsSheet(resourceId: widget.resource.id),
    );
  }

  void _showProfile() {
    context.push('/user/${widget.resource.userId}');
  }

  void _openDetail() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PostDetailScreen(resource: widget.resource),
      ),
    );
  }

  void _sharePost() {
    final title = widget.resource.title.isNotEmpty ? widget.resource.title : 'Untitled';
    Share.share('Check out this cultural content: $title on https://johnsonsaimon.com/post/${widget.resource.id}');
  }

  String _formatTimestamp(DateTime? dateTime) {
    if (dateTime == null) return 'Unknown time';
    
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat.yMMMd().format(dateTime);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = widget.resource;

    // Validate resource has required fields
    if (r.id.isEmpty || r.title.isEmpty) {
      return const SizedBox.shrink();
    }

    final allMedia = <MediaItem>[];
    if (r.mediaUrls.isNotEmpty) {
      for (final url in r.mediaUrls) {
        if (url.isNotEmpty) {
          allMedia.add(MediaItem(url: url, type: r.mediaType));
        }
      }
    } else if (r.mediaUrl != null && r.mediaUrl!.isNotEmpty) {
      allMedia.add(MediaItem(url: r.mediaUrl!, type: r.mediaType));
    }

    return AnimatedScale(
      scale: 1.0,
      duration: const Duration(milliseconds: 200),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
        // User Header
        Padding(
          padding: AppSpacing.cardPadding,
          child: Row(
            children: [
              // Profile Picture
              InkWell(
                onTap: _showProfile,
                borderRadius: BorderRadius.circular(20),
                child: CircleAvatar(
                  radius: 20,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  child: Text(
                    (r.contributorName?.isNotEmpty == true ? r.contributorName![0] : 'U').toUpperCase(),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Username and Location
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: _showProfile,
                      child: Text(
                        r.contributorName?.isNotEmpty == true ? r.contributorName! : 'Unknown User',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (r.region.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 12,
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            r.region,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        
        // Cover Image
        InkWell(
          onTap: _openDetail,
          child: Stack(
            children: [
              if (allMedia.isNotEmpty)
                MediaGallery(items: allMedia)
              else
                Container(
                  width: double.infinity,
                  height: 280,
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: Icon(
                    Icons.image,
                    size: 48,
                    color: theme.colorScheme.onSurface.withOpacity(0.3),
                  ),
                ),
              
              // Category Badge
              if (r.category.isNotEmpty)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      r.category.isNotEmpty ? r.category : 'General',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        
        // Content Section
        Padding(
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title
              Text(
                r.title ?? 'Untitled',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              
              const SizedBox(height: AppSpacing.sm),
              
              // Description with Read More
              if (r.description != null && r.description.isNotEmpty) ...[
                Text(
                  r.description!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.8),
                  ),
                  maxLines: _isExpanded ? null : 3,
                  overflow: _isExpanded ? null : TextOverflow.ellipsis,
                ),
                if (r.description!.length > 150 && !_isExpanded)
                  GestureDetector(
                    onTap: () => setState(() => _isExpanded = true),
                    child: Text(
                      'Read more',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (_isExpanded)
                  GestureDetector(
                    onTap: () => setState(() => _isExpanded = false),
                    child: Text(
                      'Show less',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
              ],
              
              // Timestamp
              Text(
                _formatTimestamp(r.createdAt),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.5),
                ),
              ),
              
              const SizedBox(height: AppSpacing.sm),
              
              // Action Buttons
              Row(
                children: [
                  // Like
                  _IconButton(
                    icon: isLiked ? Icons.favorite : Icons.favorite_border,
                    isFilled: isLiked,
                    onTap: _toggleLike,
                    label: likeCount > 0 ? '$likeCount' : null,
                  ),
                  
                  // Comment
                  _IconButton(
                    icon: Icons.comment,
                    onTap: _showComments,
                    label: r.commentCount > 0 ? '${r.commentCount}' : null,
                  ),
                  
                  // Share
                  _IconButton(
                    icon: Icons.share,
                    onTap: _sharePost,
                  ),
                  
                  const Spacer(),
                ],
              ),
            ],
          ),
        ),
      ],
      ),
    );
  }
}

class _IconButton extends StatefulWidget {
  const _IconButton({
    required this.icon,
    required this.onTap,
    this.isFilled = false,
    this.label,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool isFilled;
  final String? label;

  @override
  State<_IconButton> createState() => _IconButtonState();
}

class _IconButtonState extends State<_IconButton> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.85).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    _controller.forward().then((_) => _controller.reverse());
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: InkWell(
            onTap: _handleTap,
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 44,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      widget.icon,
                      size: 20,
                      color: widget.isFilled 
                          ? theme.colorScheme.secondary 
                          : theme.colorScheme.onSurface.withOpacity(0.6),
                    ),
                    if (widget.label != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        widget.label!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}



class _CommentsSheet extends ConsumerStatefulWidget {
  const _CommentsSheet({required this.resourceId});

  final String resourceId;

  @override
  ConsumerState<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends ConsumerState<_CommentsSheet> {
  final _textController = TextEditingController();

  Future<void> _submit() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    final user = ref.read(currentUserProvider);
    if (user == null) return;

    final displayName = user.displayName?.isNotEmpty == true ? user.displayName! : 'Anonymous';
    _textController.clear();
    
    try {
      await ref.read(resourceServiceProvider).addComment(
        widget.resourceId,
        user.uid,
        displayName,
        text,
      );
    } catch (e) {
      // Handle error silently or show error message
    }
  }

  @override
  Widget build(BuildContext context) {
    final stream = ref.read(resourceServiceProvider).streamComments(widget.resourceId);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text('Comments', style: Theme.of(context).textTheme.titleLarge),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder(
                stream: stream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const Center(child: Text('Error loading comments'));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: Text('No comments yet.'));
                  }
                  
                  final docs = snapshot.data!.docs;
                  if (docs.isEmpty) {
                    return const Center(child: Text('No comments yet.'));
                  }
                  
                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final data = docs[index].data();
                      final userName = data['user_name'] as String?;
                      final commentText = data['text'] as String?;
                      
                      if (userName == null && commentText == null) {
                        return const SizedBox.shrink();
                      }
                      
                      final initial = userName?.isNotEmpty == true ? userName![0].toUpperCase() : '?';
                      
                      return ListTile(
                        leading: CircleAvatar(child: Text(initial)),
                        title: Text(userName ?? 'Anonymous'),
                        subtitle: Text(commentText ?? ''),
                      );
                    },
                  );
                },
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      decoration: const InputDecoration(
                        hintText: 'Write a comment...',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _submit,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
