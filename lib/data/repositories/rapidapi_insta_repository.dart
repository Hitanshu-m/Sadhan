import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:gal/gal.dart';
import '../../domain/entities/media_info.dart';
import '../../domain/repositories/insta_repository.dart';

class RapidApiInstaRepository implements InstaRepository {
  final String apiKey;
  final String apiHost = 'instagram-downloader-scraper-reels-igtv-posts-stories.p.rapidapi.com';

  RapidApiInstaRepository({required this.apiKey});

  @override
  Future<MediaInfo> getMediaInfo(String url) async {
    if (apiKey.isEmpty) {
      throw Exception('API Key is missing. Please add it in Settings.');
    }

    final uri = Uri.https(apiHost, '/scraper', {'url': url});
    
    final response = await http.get(uri, headers: {
      'x-rapidapi-key': apiKey,
      'x-rapidapi-host': apiHost,
    });

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      
      // The new API returns a JSON array or a JSON object
      if (data is List && data.isNotEmpty) {
        String? mediaUrl;
        bool isVideo = false;
        List<CarouselItem> children = [];
        
        for (var item in data) {
           if (item['url'] != null) {
             bool isMediaVideo = (item['type'] == 'video');
             children.add(CarouselItem(
               mediaUrl: item['url'],
               type: isMediaVideo ? MediaType.video : MediaType.post,
               thumbnailUrl: item['thumbnail'] ?? 'https://picsum.photos/400/600',
             ));
           }
        }
        
        if (children.isNotEmpty) {
          mediaUrl = children.first.mediaUrl;
          isVideo = children.first.type == MediaType.video;
          final thumbnail = children.first.thumbnailUrl;
          
          MediaType determinedType = isVideo ? MediaType.video : MediaType.post;
          if (isVideo && url.contains('reel')) determinedType = MediaType.reel;
          
          return MediaInfo(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            username: '@instagram_user',
            thumbnailUrl: thumbnail,
            mediaUrl: mediaUrl,
            type: determinedType,
            caption: 'Instagram Media',
            timestamp: DateTime.now(),
            children: children.length > 1 ? children : null,
          );
        } else {
           throw Exception('No media found in the response.');
        }
      } else if (data is Map && data['url'] != null) {
        // Single media item response
        bool isVideo = (data['type'] == 'video');
        MediaType determinedType = isVideo ? MediaType.video : MediaType.post;
        if (isVideo && url.contains('reel')) determinedType = MediaType.reel;
        
        return MediaInfo(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          username: '@instagram_user',
          thumbnailUrl: data['thumbnail'] ?? 'https://picsum.photos/400/600',
          mediaUrl: data['url'],
          type: determinedType,
          caption: 'Instagram Media',
          timestamp: DateTime.now(),
        );
      } else if (data is Map) {
        String msg = 'Failed to fetch media. Make sure it is a valid public post.';
        if (data['message'] != null) {
          msg = data['message'];
        } else if (data['error'] != null && data['error'] is String) {
          msg = data['error'];
        }
        throw Exception('$msg \n\n(Debug Response: ${response.body})');
      } else {
        throw Exception('Failed to fetch media. Make sure it is a valid public post. \n\n(Debug Response: ${response.body})');
      }
    } else if (response.statusCode == 429) {
      throw Exception('API Rate Limit Exceeded (Error 429). You have made too many requests. Please wait a while or upgrade your RapidAPI plan.');
    } else {
      String errorMessage = 'API Error: ${response.statusCode}';
      try {
        final errorData = json.decode(response.body);
        if (errorData['message'] != null) {
          errorMessage = errorData['message'];
        } else if (errorData['error'] != null && errorData['error'] is String) {
          errorMessage = errorData['error'];
        }
      } catch (_) {}
      
      throw Exception(errorMessage);
    }
  }

  @override
  Future<String> downloadMedia(MediaInfo mediaInfo, {Function(double progress)? onProgress}) async {
    try {
      final dio = Dio();
      final tempDir = await getTemporaryDirectory();
      
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileExtension = (mediaInfo.type == MediaType.reel || mediaInfo.type == MediaType.video) ? '.mp4' : '.jpg';
      final tempFilePath = '${tempDir.path}/sadhan_$timestamp$fileExtension';
      
      // Request permission
      if (!await Gal.hasAccess(toAlbum: true)) {
        final access = await Gal.requestAccess(toAlbum: true);
        if (!access) throw Exception('Gallery access denied');
      }

      await dio.download(
        mediaInfo.mediaUrl,
        tempFilePath,
        onReceiveProgress: (received, total) {
          if (total != -1 && onProgress != null) {
            onProgress(received / total);
          }
        },
      );
      
      // Save to gallery
      if (mediaInfo.type == MediaType.reel || mediaInfo.type == MediaType.video) {
        await Gal.putVideo(tempFilePath);
      } else {
        await Gal.putImage(tempFilePath);
      }
      
      return tempFilePath;
    } catch (e) {
      throw Exception('Download failed: $e');
    }
  }
}
