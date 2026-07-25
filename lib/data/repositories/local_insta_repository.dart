import 'dart:convert';
import 'dart:io' show Platform;
import 'package:http/http.dart' as http;
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:gal/gal.dart';
import '../../domain/entities/media_info.dart';
import '../../domain/repositories/insta_repository.dart';

class LocalInstaRepository implements InstaRepository {
  // Use 10.0.2.2 for Android Emulator, 127.0.0.1 for iOS Simulator or Windows
  String get _baseUrl {
    try {
      if (Platform.isAndroid) {
        return 'http://10.0.2.2:5000';
      }
    } catch (_) {}
    return 'http://127.0.0.1:5000';
  }

  @override
  Future<MediaInfo> getMediaInfo(String url) async {
    final uri = Uri.parse('$_baseUrl/api/info?url=${Uri.encodeComponent(url)}');
    
    try {
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['media_url'] != null) {
          return MediaInfo(
            id: data['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
            username: data['uploader'] ?? '@instagram_user',
            thumbnailUrl: data['thumbnail'] ?? 'https://picsum.photos/400/600',
            mediaUrl: data['media_url'],
            type: url.contains('reel') ? MediaType.reel : MediaType.post,
            caption: data['title'] ?? 'Instagram Media',
            timestamp: DateTime.now(),
          );
        } else {
          throw Exception('Failed to parse media from local backend.');
        }
      } else {
        final error = json.decode(response.body)['error'] ?? 'Unknown Error';
        throw Exception('Backend Error: $error');
      }
    } catch (e) {
      throw Exception('Failed to connect to local backend. Is Python app.py running? Error: $e');
    }
  }

  @override
  Future<String> downloadMedia(MediaInfo mediaInfo, {Function(double progress)? onProgress}) async {
    try {
      final dio = Dio();
      final tempDir = await getTemporaryDirectory();
      
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileExtension = mediaInfo.type == MediaType.reel ? '.mp4' : '.jpg';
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
      if (mediaInfo.type == MediaType.reel) {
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
