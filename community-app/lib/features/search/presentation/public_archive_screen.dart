import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_video_player_plus/cached_video_player_plus.dart';
import 'package:video_player/video_player.dart';

import '../../../models/cultural_resource.dart';
import '../../../services/firebase_providers.dart';
import '../../home/presentation/post_detail_screen.dart';
import '../../profile/presentation/public_profile_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ─── Tanzania regions ───────────────────────────────────────────────────────
const tanzaniaRegions = [
  'Arusha', 'Dar es Salaam', 'Dodoma', 'Geita', 'Iringa', 'Kagera',
  'Katavi', 'Kigoma', 'Kilimanjaro', 'Lindi', 'Manyara', 'Mara',
  'Mbeya', 'Morogoro', 'Mtwara', 'Mwanza', 'Njombe', 'Pemba North',
  'Pemba South', 'Pwani', 'Rukwa', 'Ruvuma', 'Shinyanga', 'Simiyu',
  'Singida', 'Songwe', 'Tabora', 'Tanga', 'Zanzibar North', 'Zanzibar South',
  'Zanzibar West',
];

// ─── State ───────────────────────────────────────────────────────────────────
final archiveFiltersProvider = StateProvider<ArchiveFilters>((ref) => const ArchiveFilters());

final publishedResourcesProvider = FutureProvider.autoDispose<List<CulturalResource>>((ref) async {
  final filters = ref.watch(archiveFiltersProvider);
  final all = await ref.watch(resourceServiceProvider).fetchPublished(
        query: filters.query,
        category: filters.category,
        region: filters.region,
      );

  return all.where((r) {
    if (filters.uploader != null && filters.uploader!.isNotEmpty) {
      if (!(r.contributorName?.toLowerCase().contains(filters.uploader!.toLowerCase()) ?? false)) return false;
    }
    if (filters.year != null && r.createdAt.year != filters.year) return false;
    if (filters.month != null && r.createdAt.month != filters.month) return false;
    if (filters.mediaType != null && r.mediaType != filters.mediaType) return false;
    // local text search across title + description
    if (filters.query != null && filters.query!.isNotEmpty) {
      final q = filters.query!.toLowerCase();
      if (!r.title.toLowerCase().contains(q) && !r.description.toLowerCase().contains(q)) return false;
    }
    return true;
  }).toList();
});

final usersSearchProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final filters = ref.watch(archiveFiltersProvider);
  if (filters.category != 'Users') return [];
  
  final snapshot = await FirebaseFirestore.instance.collection('users').get();
  final query = filters.query?.toLowerCase() ?? '';
  
  return snapshot.docs.map((d) => d.data()).where((user) {
    if (query.isEmpty) return true;
    final username = (user['username'] as String? ?? '').toLowerCase();
    final fullName = (user['full_name'] as String? ?? '').toLowerCase();
    return username.contains(query) || fullName.contains(query);
  }).toList();
});

class ArchiveFilters {
  const ArchiveFilters({this.query, this.category, this.region, this.uploader, this.year, this.month, this.mediaType});

  final String? query;
  final String? category;
  final String? region;
  final String? uploader;
  final int? year;
  final int? month;
  final MediaType? mediaType;

  ArchiveFilters copyWith({
    String? query, String? category, String? region, String? uploader, int? year, int? month, MediaType? mediaType,
    bool clearQuery = false, bool clearCategory = false, bool clearRegion = false,
    bool clearUploader = false, bool clearYear = false, bool clearMonth = false, bool clearMediaType = false,
  }) {
    return ArchiveFilters(
      query: clearQuery ? null : query ?? this.query,
      category: clearCategory ? null : category ?? this.category,
      region: clearRegion ? null : region ?? this.region,
      uploader: clearUploader ? null : uploader ?? this.uploader,
      year: clearYear ? null : year ?? this.year,
      month: clearMonth ? null : month ?? this.month,
      mediaType: clearMediaType ? null : mediaType ?? this.mediaType,
    );
  }
}

// ─── Main Screen ─────────────────────────────────────────────────────────────
class PublicArchiveScreen extends ConsumerStatefulWidget {
  const PublicArchiveScreen({super.key});

  @override
  ConsumerState<PublicArchiveScreen> createState() => _PublicArchiveScreenState();
}

class _PublicArchiveScreenState extends ConsumerState<PublicArchiveScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAdvancedFilters() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => const _AdvancedFilterSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(archiveFiltersProvider);
    final isUsersTab = filters.category == 'Users';
    
    final resourcesAsync = isUsersTab ? const AsyncValue.data(<CulturalResource>[]) : ref.watch(publishedResourcesProvider);
    final usersAsync = isUsersTab ? ref.watch(usersSearchProvider) : const AsyncValue.data(<Map<String, dynamic>>[]);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore Archive'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search archive...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: filters.query != null && filters.query!.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                ref.read(archiveFiltersProvider.notifier).state =
                                    filters.copyWith(clearQuery: true);
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                    onChanged: (value) => ref.read(archiveFiltersProvider.notifier).state =
                        value.isEmpty ? filters.copyWith(clearQuery: true) : filters.copyWith(query: value),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: _showAdvancedFilters,
                  icon: const Icon(Icons.tune),
                ),
              ],
            ),
          ),
        ),
      ),
      body: isUsersTab
          ? usersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (users) => _UsersBody(users: users, filters: filters),
            )
          : resourcesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (resources) => _ArchiveBody(resources: resources, filters: filters),
            ),
    );
  }
}

// ─── Filter Sheet ─────────────────────────────────────────────────────────────
class _AdvancedFilterSheet extends ConsumerStatefulWidget {
  const _AdvancedFilterSheet();

  @override
  ConsumerState<_AdvancedFilterSheet> createState() => _AdvancedFilterSheetState();
}

class _AdvancedFilterSheetState extends ConsumerState<_AdvancedFilterSheet> {
  final _uploaderController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _uploaderController.text = ref.read(archiveFiltersProvider).uploader ?? '';
  }

  @override
  void dispose() {
    _uploaderController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(archiveFiltersProvider);
    return Padding(
      padding: EdgeInsets.only(
        left: 16, right: 16, top: 24, bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Advanced Filters', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _uploaderController,
            decoration: const InputDecoration(labelText: 'Username / Contributor', border: OutlineInputBorder()),
            onChanged: (val) {
              ref.read(archiveFiltersProvider.notifier).state = filters.copyWith(
                uploader: val, clearUploader: val.isEmpty,
              );
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String?>(
            decoration: const InputDecoration(labelText: 'Region', border: OutlineInputBorder()),
            value: filters.region,
            items: [
              const DropdownMenuItem(value: null, child: Text('Any Region')),
              for (final r in tanzaniaRegions) DropdownMenuItem(value: r, child: Text(r)),
            ],
            onChanged: (val) {
              ref.read(archiveFiltersProvider.notifier).state = filters.copyWith(
                region: val, clearRegion: val == null,
              );
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<MediaType?>(
            decoration: const InputDecoration(labelText: 'Media Type', border: OutlineInputBorder()),
            value: filters.mediaType,
            items: [
              const DropdownMenuItem(value: null, child: Text('Any Media')),
              for (final t in MediaType.values) DropdownMenuItem(value: t, child: Text(t.name.toUpperCase())),
            ],
            onChanged: (val) {
              ref.read(archiveFiltersProvider.notifier).state = filters.copyWith(
                mediaType: val, clearMediaType: val == null,
              );
            },
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Apply Filters'),
          ),
        ],
      ),
    );
  }
}

// ─── Body ─────────────────────────────────────────────────────────────────────
class _ArchiveBody extends ConsumerWidget {
  const _ArchiveBody({required this.resources, required this.filters});

  final List<CulturalResource> resources;
  final ArchiveFilters filters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CustomScrollView(
      slivers: [
        // ── Filter chips ──────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: _FilterBar(filters: filters),
        ),

        // ── Content Grid ──────────────────────────────────────────────────
        resources.isEmpty
            ? const SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.search_off, size: 64, color: Colors.grey),
                      SizedBox(height: 12),
                      Text('No results found', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
              )
            : SliverPadding(
                padding: const EdgeInsets.fromLTRB(2, 0, 2, 80), // Padding for FAB
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 2,
                    mainAxisSpacing: 2,
                    childAspectRatio: 1.0,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => _GridItem(resource: resources[i]),
                    childCount: resources.length,
                  ),
                ),
              ),
      ],
    );
  }
}

class _GridItem extends StatelessWidget {
  const _GridItem({required this.resource});
  final CulturalResource resource;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => PostDetailScreen(resource: resource)),
        );
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          _GridMediaPreview(resource: resource),
          // Gradient for text readability
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withValues(alpha: 0.6)],
                  stops: const [0.6, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 4,
            left: 4,
            right: 4,
            child: Text(
              resource.title,
              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (resource.mediaType != MediaType.image)
            Positioned(
              top: 4,
              right: 4,
              child: Icon(
                resource.mediaType == MediaType.video
                    ? Icons.play_circle_outline
                    : resource.mediaType == MediaType.audio
                        ? Icons.audiotrack
                        : Icons.description,
                color: Colors.white,
                size: 16,
              ),
            ),
        ],
      ),
    );
  }
}

class _GridMediaPreview extends StatefulWidget {
  const _GridMediaPreview({required this.resource});
  final CulturalResource resource;

  @override
  State<_GridMediaPreview> createState() => _GridMediaPreviewState();
}

class _GridMediaPreviewState extends State<_GridMediaPreview> {
  CachedVideoPlayerPlus? _cachedPlayer;
  VideoPlayerController? _controller;

  @override
  void initState() {
    super.initState();
    if (widget.resource.mediaType == MediaType.video && widget.resource.mediaUrls.isNotEmpty) {
      _cachedPlayer = CachedVideoPlayerPlus.networkUrl(Uri.parse(widget.resource.mediaUrls.first));
      _cachedPlayer!.initialize().then((_) {
        if (mounted) {
          _controller = _cachedPlayer!.controller;
          _controller!.setVolume(0);
          _controller!.setLooping(true);
          _controller!.play();
          setState(() {});
        }
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.resource.mediaType == MediaType.video && _controller != null) {
      return _controller!.value.isInitialized
          ? SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _controller!.value.size.width,
                  height: _controller!.value.size.height,
                  child: VideoPlayer(_controller!),
                ),
              ),
            )
          : Container(color: Colors.black12);
    }

    if (widget.resource.mediaType == MediaType.image && widget.resource.mediaUrls.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: widget.resource.mediaUrls.first,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(color: Colors.black12),
        errorWidget: (context, url, error) => const Icon(Icons.error),
      );
    }

    // Fallback for audio/documents
    return Container(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Center(
        child: Icon(
          widget.resource.mediaType == MediaType.audio ? Icons.audiotrack : Icons.description,
          size: 32,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
      ),
    );
  }
}

class _FilterBar extends ConsumerWidget {
  const _FilterBar({required this.filters});
  final ArchiveFilters filters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final categories = ['All', 'Users', ...culturalCategories];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: categories.map((cat) {
          final isSelected = (filters.category == null && cat == 'All') || filters.category == cat;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: GestureDetector(
              onTap: () {
                ref.read(archiveFiltersProvider.notifier).state = cat == 'All'
                    ? filters.copyWith(clearCategory: true)
                    : filters.copyWith(category: cat);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? theme.colorScheme.primaryContainer : theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(24),
                  border: isSelected
                      ? null
                      : Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.2), width: 1.5),
                ),
                child: Text(
                  cat,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: isSelected ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSurface,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _UsersBody extends ConsumerWidget {
  const _UsersBody({required this.users, required this.filters});

  final List<Map<String, dynamic>> users;
  final ArchiveFilters filters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: _FilterBar(filters: filters),
        ),
        users.isEmpty
            ? const SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.person_search, size: 64, color: Colors.grey),
                      SizedBox(height: 12),
                      Text('No users found', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
              )
            : SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) {
                      final user = users[i];
                      final photoUrl = user['photo_url'] as String?;
                      final username = user['username'] as String? ?? user['full_name'] as String? ?? 'User';
                      final bio = user['bio'] as String? ?? '';
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundImage: photoUrl != null ? CachedNetworkImageProvider(photoUrl) : null,
                            child: photoUrl == null ? Text(username.isNotEmpty ? username[0].toUpperCase() : 'U') : null,
                          ),
                          title: Text(username, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: bio.isNotEmpty ? Text(bio, maxLines: 1, overflow: TextOverflow.ellipsis) : null,
                          onTap: () {
                            if (user['uid'] != null) {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfileScreen(userId: user['uid'])));
                            }
                          },
                        ),
                      );
                    },
                    childCount: users.length,
                  ),
                ),
              ),
      ],
    );
  }
}
