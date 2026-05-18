import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Demo video shown below the Plan Journey button.
/// Does NOT auto-load — only initialises when user taps Play.
/// Plays once; shows a replay button when finished.
class AppDemoAnimation extends StatefulWidget {
  const AppDemoAnimation({super.key});

  @override
  State<AppDemoAnimation> createState() => _AppDemoAnimationState();
}

class _AppDemoAnimationState extends State<AppDemoAnimation>
    with WidgetsBindingObserver {
  static const _primary = Color(0xFF003B36);
  static const _accent  = Color(0xFF4DB6AC);

  VideoPlayerController? _ctrl;
  bool _initialised = false;
  bool _playing     = false;
  bool _finished    = false;
  bool _loading     = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Pause when app goes to background — prevents black screen & battery drain
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _ctrl?.pause();
      if (mounted) setState(() => _playing = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ctrl?.dispose();
    super.dispose();
  }

  // ── Load & play ──────────────────────────────────────────────────────────

  Future<void> _startVideo() async {
    if (_initialised) {
      // Already loaded — just replay from start
      await _ctrl!.seekTo(Duration.zero);
      await _ctrl!.play();
      if (mounted) setState(() { _playing = true; _finished = false; });
      return;
    }

    setState(() => _loading = true);

    final ctrl = VideoPlayerController.asset('assets/app_demo.mp4');
    await ctrl.setLooping(false);  // play once only
    await ctrl.setVolume(0);
    await ctrl.initialize();

    ctrl.addListener(() {
      if (!mounted) return;
      final pos      = ctrl.value.position;
      final duration = ctrl.value.duration;
      // Detect end of video
      if (duration > Duration.zero && pos >= duration - const Duration(milliseconds: 300)) {
        if (!_finished) {
          setState(() { _playing = false; _finished = true; });
        }
      }
    });

    if (!mounted) { ctrl.dispose(); return; }

    setState(() {
      _ctrl        = ctrl;
      _initialised = true;
      _loading     = false;
      _playing     = true;
      _finished    = false;
    });

    await ctrl.play();
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Section label ─────────────────────────────────────────────────
        Row(
          children: [
            Container(
              width: 3, height: 16,
              decoration: BoxDecoration(
                color: _accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'SEE HOW IT WORKS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                color: _primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // ── Video area ─────────────────────────────────────────────────────
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: AspectRatio(
            aspectRatio: (_initialised && _ctrl != null)
                ? _ctrl!.value.aspectRatio
                : 9 / 16,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Video frame (or dark placeholder)
                if (_initialised && _ctrl != null)
                  VideoPlayer(_ctrl!)
                else
                  Container(
                    color: _primary.withValues(alpha: 0.08),
                    child: const Center(
                      child: Icon(Icons.play_circle_outline,
                          size: 64, color: _accent),
                    ),
                  ),

                // Loading spinner
                if (_loading)
                  Container(
                    color: Colors.black38,
                    child: const Center(
                      child: CircularProgressIndicator(
                          color: _accent, strokeWidth: 2),
                    ),
                  ),

                // Play / Replay button overlay
                if (!_loading && !_playing)
                  GestureDetector(
                    onTap: _startVideo,
                    child: Container(
                      color: Colors.transparent,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _finished
                                ? Icons.replay
                                : Icons.play_arrow,
                            color: Colors.white,
                            size: 44,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
