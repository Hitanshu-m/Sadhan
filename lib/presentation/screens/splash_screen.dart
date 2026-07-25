import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';
import 'main_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late VideoPlayerController _controller;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset('assets/animation.mp4')
      ..initialize().then((_) {
        // Play video at normal speed
        _controller.setPlaybackSpeed(1.0);
        if (kIsWeb) {
          _controller.setVolume(0.0); // Mute only for web autoplay
        }
        
        setState(() {});
        _controller.play().catchError((e) {
          if (!_isNavigating && mounted) {
            _isNavigating = true;
            _navigateToMain();
          }
        });
      }).catchError((e) {
        if (!_isNavigating && mounted) {
          _isNavigating = true;
          _navigateToMain();
        }
      });

    _controller.addListener(() {
      if (!_isNavigating && 
          _controller.value.isInitialized && 
          _controller.value.position >= _controller.value.duration) {
        _isNavigating = true;
        _navigateToMain();
      }
    });

    // Fallback timer for web or in case video takes too long to load
    Future.delayed(const Duration(seconds: 15), () {
      if (!_isNavigating && mounted) {
        _isNavigating = true;
        _navigateToMain();
      }
    });
  }

  void _navigateToMain() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const MainScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 300), // Snappier transition
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: _controller.value.isInitialized
            ? SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _controller.value.size.width,
                    height: _controller.value.size.height,
                    child: VideoPlayer(_controller),
                  ),
                ),
              )
            // Empty container instead of loading spinner for a seamless start
            : const SizedBox.shrink(),
      ),
    );
  }
}
