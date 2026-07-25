import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/media_info.dart';
import '../../domain/repositories/insta_repository.dart';
import '../../data/repositories/local_insta_repository.dart';
import '../../data/repositories/rapidapi_insta_repository.dart';

// Provides the SharedPreferences instance
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError();
});

// Provides the Instagram repository2
final instaRepositoryProvider = Provider<InstaRepository>((ref) {
  // Yahan apni RapidAPI key paste karna hai.
  final apiKey = '9a95a122b9msh0e5728e06ec58ebp172154jsn3295489d0c56'; 
  return RapidApiInstaRepository(apiKey: apiKey);
});

// Provides the current ThemeMode (light/dark)
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const _key = 'themeMode';

  @override
  ThemeMode build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final isDark = prefs.getBool(_key);
    if (isDark == null) return ThemeMode.system;
    return isDark ? ThemeMode.dark : ThemeMode.light;
  }

  void toggleTheme() {
    final prefs = ref.read(sharedPreferencesProvider);
    state = state == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    prefs.setBool(_key, state == ThemeMode.dark);
  }
}

class DownloadsNotifier extends Notifier<List<MediaInfo>> {
  static const _key = 'saved_downloads';

  @override
  List<MediaInfo> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final String? jsonStr = prefs.getString(_key);
    if (jsonStr == null) return [];
    
    try {
      final List<dynamic> jsonList = jsonDecode(jsonStr);
      return jsonList.map((item) => MediaInfo.fromJson(item as Map<String, dynamic>)).toList();
    } catch (e) {
      return [];
    }
  }

  void _save(List<MediaInfo> newState) {
    final prefs = ref.read(sharedPreferencesProvider);
    final jsonList = newState.map((item) => item.toJson()).toList();
    prefs.setString(_key, jsonEncode(jsonList));
  }

  void addDownload(MediaInfo info) {
    if (!state.any((element) => element.id == info.id)) {
      state = [info, ...state];
      _save(state);
    }
  }

  void removeDownloads(Set<String> ids) {
    state = state.where((item) => !ids.contains(item.id)).toList();
    _save(state);
  }

  void clearAll() {
    state = [];
    _save(state);
  }
}

final downloadsProvider = NotifierProvider<DownloadsNotifier, List<MediaInfo>>(DownloadsNotifier.new);
