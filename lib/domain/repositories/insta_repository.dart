import '../entities/media_info.dart';

abstract class InstaRepository {
  /// Fetches the media information for a given Instagram URL.
  Future<MediaInfo> getMediaInfo(String url);

  /// Downloads the media associated with [mediaInfo].
  /// Returns the local path where the file was saved.
  Future<String> downloadMedia(MediaInfo mediaInfo, {Function(double progress)? onProgress});
}
