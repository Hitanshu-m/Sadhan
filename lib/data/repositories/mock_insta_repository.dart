import 'dart:async';
import '../../domain/entities/media_info.dart';
import '../../domain/repositories/insta_repository.dart';

class MockInstaRepository implements InstaRepository {
  @override
  Future<MediaInfo> getMediaInfo(String url) async {
    // Validate URL structure roughly
    if (!url.contains('instagram.com')) {
      throw Exception('Invalid Instagram URL');
    }

    // Simulate network delay
    await Future.delayed(const Duration(seconds: 2));
    
    // Return mock data
    return MediaInfo(
      id: 'mock_12345',
      username: '@mock_creator',
      thumbnailUrl: 'https://picsum.photos/400/600', // Mock placeholder image
      mediaUrl: 'https://www.w3schools.com/html/mov_bbb.mp4', // Mock video
      type: url.contains('reel') ? MediaType.reel : MediaType.post,
      caption: 'This is a mocked caption for the preview. It will be truncated if it is too long to fit in the UI properly. Enjoy this beautiful mock content!',
      timestamp: DateTime.now(),
    );
  }

  @override
  Future<String> downloadMedia(MediaInfo mediaInfo, {Function(double progress)? onProgress}) async {
    // Simulate download progress
    for (int i = 1; i <= 10; i++) {
      await Future.delayed(const Duration(milliseconds: 300));
      if (onProgress != null) {
        onProgress(i / 10.0);
      }
    }
    
    // Return mock file path
    return '/mock/path/to/downloaded_${mediaInfo.id}.mp4';
  }
}
