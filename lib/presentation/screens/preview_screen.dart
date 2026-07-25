import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:video_player/video_player.dart';
import '../../core/constants.dart';
import '../../domain/entities/media_info.dart';
import '../providers/app_providers.dart';

class PreviewScreen extends ConsumerStatefulWidget {
  final MediaInfo mediaInfo;

  const PreviewScreen({super.key, required this.mediaInfo});

  @override
  ConsumerState<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends ConsumerState<PreviewScreen> {
  bool _isDownloading = false;
  double _downloadProgress = 0.0;
  
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;
  
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final Set<int> _selectedIndices = {};

  bool get isCarousel => widget.mediaInfo.children != null && widget.mediaInfo.children!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (isCarousel) {
      for (int i = 0; i < widget.mediaInfo.children!.length; i++) {
        _selectedIndices.add(i); // Select all by default
      }
      _initMediaForPage(0);
    } else {
      _selectedIndices.add(0);
      _initMediaForPage(0);
    }
  }

  void _initMediaForPage(int index) {
    _videoController?.dispose();
    _videoController = null;
    _isVideoInitialized = false;
    
    final type = isCarousel ? widget.mediaInfo.children![index].type : widget.mediaInfo.type;
    final url = isCarousel ? widget.mediaInfo.children![index].mediaUrl : widget.mediaInfo.mediaUrl;

    if (type == MediaType.reel || type == MediaType.video) {
      _videoController = VideoPlayerController.networkUrl(Uri.parse(url))
        ..initialize().then((_) {
          if (mounted) {
            setState(() {
              _isVideoInitialized = true;
            });
            _videoController?.setLooping(true);
            _videoController?.play();
          }
        });
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _startDownload() async {
    if (_selectedIndices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one item to download.')),
      );
      return;
    }

    setState(() {
      _isDownloading = true;
      _downloadProgress = 0.0;
    });

    try {
      final repo = ref.read(instaRepositoryProvider);
      final total = _selectedIndices.length;
      int completed = 0;

      for (int i in _selectedIndices.toList()..sort()) {
        final itemToDownload = isCarousel ? widget.mediaInfo.children![i] : null;
        
        // Create a temporary MediaInfo just for downloading this specific item
        final downloadInfo = MediaInfo(
          id: widget.mediaInfo.id + '_$i', // temporary ID
          username: widget.mediaInfo.username,
          thumbnailUrl: isCarousel ? itemToDownload!.thumbnailUrl : widget.mediaInfo.thumbnailUrl,
          mediaUrl: isCarousel ? itemToDownload!.mediaUrl : widget.mediaInfo.mediaUrl,
          type: isCarousel ? itemToDownload!.type : widget.mediaInfo.type,
          caption: widget.mediaInfo.caption,
          timestamp: widget.mediaInfo.timestamp,
        );

        await repo.downloadMedia(
          downloadInfo,
          onProgress: (progress) {
            if (mounted) {
              setState(() => _downloadProgress = (completed + progress) / total);
            }
          },
        );

        if (mounted) {
          ref.read(downloadsProvider.notifier).addDownload(downloadInfo);
        }
        completed++;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved $completed items to gallery!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }

  void _copyCaption() {
    Clipboard.setData(ClipboardData(text: widget.mediaInfo.caption));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Caption copied to clipboard')),
    );
  }

  Widget _buildMediaView({required String url, required String thumb, required MediaType type, required int index}) {
    final bool isVideo = type == MediaType.video || type == MediaType.reel;
    final bool isSelected = _selectedIndices.contains(index);
    final theme = Theme.of(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        if (isVideo && _videoController != null && _currentPage == index)
          _isVideoInitialized
              ? Stack(
                  alignment: Alignment.center,
                  children: [
                    AspectRatio(
                      aspectRatio: _videoController!.value.aspectRatio,
                      child: VideoPlayer(_videoController!),
                    ),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          if (_videoController!.value.isPlaying) {
                            _videoController!.pause();
                          } else {
                            _videoController!.play();
                          }
                        });
                      },
                      child: Container(
                        color: Colors.transparent,
                        width: double.infinity,
                        height: double.infinity,
                        child: !_videoController!.value.isPlaying
                            ? const Icon(Icons.play_circle_fill, size: 60, color: Colors.white70)
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ],
                )
              : const Center(child: CircularProgressIndicator())
        else
          CachedNetworkImage(
            imageUrl: isVideo ? thumb : url,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              color: theme.colorScheme.surfaceContainerHighest,
              child: const Center(child: CircularProgressIndicator()),
            ),
            errorWidget: (context, url, error) => Container(
              color: theme.colorScheme.surfaceContainerHighest,
              child: const Icon(Icons.error, size: 40),
            ),
          ),
          
        // Selection Overlay
        Positioned(
          top: 12,
          right: 12,
          child: GestureDetector(
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedIndices.remove(index);
                } else {
                  _selectedIndices.add(index);
                }
              });
            },
            child: Container(
              decoration: BoxDecoration(
                color: isSelected ? theme.colorScheme.primary : Colors.black45,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              padding: const EdgeInsets.all(4),
              child: Icon(
                isSelected ? Icons.check : Icons.circle,
                size: 20,
                color: isSelected ? theme.colorScheme.onPrimary : Colors.transparent,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedCount = _selectedIndices.length;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Preview'),
      ),
      body: SingleChildScrollView(
        padding: AppConstants.defaultPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Media Thumbnail or Video Player
            ClipRRect(
              borderRadius: BorderRadius.circular(AppConstants.borderRadius),
              child: AspectRatio(
                aspectRatio: 1.0, // Fixed aspect ratio for carousels to prevent jumping
                child: isCarousel 
                    ? PageView.builder(
                        controller: _pageController,
                        onPageChanged: (idx) {
                          setState(() => _currentPage = idx);
                          _initMediaForPage(idx);
                        },
                        itemCount: widget.mediaInfo.children!.length,
                        itemBuilder: (context, idx) {
                          return _buildMediaView(
                            url: widget.mediaInfo.children![idx].mediaUrl,
                            thumb: widget.mediaInfo.children![idx].thumbnailUrl,
                            type: widget.mediaInfo.children![idx].type,
                            index: idx,
                          );
                        },
                      )
                    : _buildMediaView(
                        url: widget.mediaInfo.mediaUrl,
                        thumb: widget.mediaInfo.thumbnailUrl,
                        type: widget.mediaInfo.type,
                        index: 0,
                      ),
              ),
            ),
            if (isCarousel)
              Padding(
                padding: const EdgeInsets.only(top: 12.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    widget.mediaInfo.children!.length,
                    (index) => Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _currentPage == index 
                            ? theme.colorScheme.primary 
                            : theme.colorScheme.surfaceContainerHighest,
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 24),
            
            // User and Type Info
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(Icons.person, color: theme.colorScheme.onPrimaryContainer),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.mediaInfo.username,
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        isCarousel ? 'CAROUSEL (${widget.mediaInfo.children!.length} items)' : widget.mediaInfo.type.name.toUpperCase(),
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.secondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.share),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Share functionality coming soon')),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Caption
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Caption', style: theme.textTheme.titleSmall),
                      InkWell(
                        onTap: _copyCaption,
                        child: Text(
                          'COPY',
                          style: TextStyle(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.mediaInfo.caption,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            
            // Download Button
            if (_isDownloading) ...[
              LinearProgressIndicator(
                value: _downloadProgress,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 8),
              Text(
                'Downloading... ${( _downloadProgress * 100).toStringAsFixed(0)}%',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ] else
              ElevatedButton.icon(
                onPressed: _startDownload,
                icon: const Icon(Icons.download),
                label: Text(
                  selectedCount > 1 ? 'Download Selected ($selectedCount)' : 'Download Media',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  disabledBackgroundColor: theme.colorScheme.surfaceContainerHighest,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
