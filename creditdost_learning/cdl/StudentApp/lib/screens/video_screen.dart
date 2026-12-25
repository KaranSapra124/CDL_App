import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import 'app_scope.dart';
import 'sheets.dart';
import 'widgets.dart';

/// Opens the player for one module of the course.
void openVideo(BuildContext context, ModuleItem module) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => VideoScreen(module: module)));
}

/// Plays a module from the backend's HLS stream. Watch position is saved every 10 seconds, when
/// the video pauses and when the screen closes. The lesson is marked complete at the end.
class VideoScreen extends StatefulWidget {
  const VideoScreen({super.key, required this.module});

  final ModuleItem module;

  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  AppState? _state;
  VideoPlayerController? _controller;
  String? _error;
  bool _started = false;
  bool _completeSent = false;
  Timer? _saveTimer;
  bool _fullscreen = false;
  double _speed = 1.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _state = AppScope.of(context);
    _load();
  }

  Future<void> _load() async {
    final s = _state!;
    final m = widget.module;
    if (m.locked) {
      setState(() => _error = 'This lesson is locked. Enrol in the course to watch it.');
      return;
    }
    if (!m.ready) {
      setState(() => _error = 'This lesson is still being prepared.');
      return;
    }
    final uri = s.repo.moduleStreamUrl(m.id);
    try {
      final headers = await s.repo.streamHeaders(uri);
      final c = VideoPlayerController.networkUrl(uri, httpHeaders: headers);
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      final resumeAt = m.watchedSeconds;
      if (resumeAt > 0 && resumeAt < c.value.duration.inSeconds) {
        await c.seekTo(Duration(seconds: resumeAt));
      }
      c.addListener(_onTick);
      setState(() => _controller = c);
    } catch (_) {
      if (mounted) setState(() => _error = 'This lesson could not be played. Check your connection and try again.');
    }
  }

  void _onTick() {
    final c = _controller;
    if (c == null || !mounted) return;
    if (c.value.isCompleted && !_completeSent) _complete();
    setState(() {});
  }

  void _togglePlay() {
    final c = _controller;
    final s = _state;
    if (c == null || s == null) return;
    if (c.value.isPlaying) {
      c.pause();
      _saveTimer?.cancel();
      _saveTimer = null;
      _save();
      return;
    }
    c.play();
    _saveTimer ??= Timer.periodic(const Duration(seconds: 10), (_) => _save());
  }

  Future<void> _toggleFullscreen() async {
    setState(() => _fullscreen = !_fullscreen);
    if (_fullscreen) {
      await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  Future<void> _setSpeed(double speed) async {
    setState(() => _speed = speed);
    await _controller?.setPlaybackSpeed(speed);
  }

  void _save() {
    final c = _controller;
    if (c == null || _state == null) return;
    _state!
        .recordProgress(widget.module.id, watchedSeconds: c.value.position.inSeconds, completed: false)
        .catchError((_) {});
  }

  Future<void> _complete() async {
    if (_completeSent) return;
    _completeSent = true;
    final c = _controller;
    _saveTimer?.cancel();
    _saveTimer = null;
    c?.pause();
    try {
      await _state!.recordProgress(
        widget.module.id,
        watchedSeconds: c?.value.duration.inSeconds ?? 0,
        completed: true,
      );
      await _state!.refreshCourse();
      if (mounted) {
        setState(() {});
        toast(context, 'Lesson marked complete');
      }
    } catch (_) {
      _completeSent = false;
      if (mounted) toast(context, 'Could not save your progress. Try again.');
    }
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _saveTimer?.cancel();
    final c = _controller;
    if (c != null) {
      if (!_completeSent) _save();
      c.removeListener(_onTick);
      c.dispose();
    }
    _state?.refreshCourse().catchError((_) {});
    super.dispose();
  }

  static String _fmt(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final m = widget.module;
    final c = _controller;
    final isDemo = m.id == s.demo?.id;
    final lessonNo = s.lessons.indexOf(m) + 1;
    final displayTitle = m.title.trim().isEmpty ? 'Lesson $lessonNo' : m.title;
    final totalMinutes = ((m.durationSeconds ?? 0) / 60).round();
    final done = m.completed || _completeSent;
    if (_fullscreen) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SizedBox.expand(child: _player(c)),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  BackLink('← Back', onTap: () => Navigator.of(context).pop()),
                  const Spacer(),
                  Eyebrow(isDemo ? 'Free demo' : 'Lesson $lessonNo of ${s.lessons.length}'),
                ],
              ),
            ),
            if (displayTitle.isNotEmpty || m.description.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                color: C.bg,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(displayTitle, style: kH2.copyWith(fontSize: 20, fontWeight: FontWeight.w800, color: C.text)),
                    if (m.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(m.description, style: const TextStyle(fontSize: 13, height: 1.45, color: C.sub, fontWeight: FontWeight.w400)),
                    ],
                  ],
                ),
              ),
            Container(
              height: 210,
              width: double.infinity,
              color: Colors.black,
              child: _player(c),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  Text(m.title, style: kH2.copyWith(fontSize: 22, fontWeight: FontWeight.w800, color: C.text)),
                  const SizedBox(height: 6),
                  if (m.description.isNotEmpty) Text(m.description, style: const TextStyle(fontSize: 14, height: 1.5, color: C.sub, fontWeight: FontWeight.w400)),
                  const SizedBox(height: 6),
                  SubText(totalMinutes > 0 ? '$totalMinutes minutes' : ''),
                  const SizedBox(height: 14),
                  FilterChipBtn(
                    label: 'Language: ${s.lang} ▾',
                    selected: true,
                    onTap: () => showLanguageSheet(context),
                  ),
                  const SizedBox(height: 18),
                  // A lesson completes by itself when the video reaches the end. The next one unlocks then.
                  SubText(
                    done
                        ? 'Completed. The next lesson is now unlocked.'
                        : 'Watch to the end to complete this lesson. The next lesson unlocks after it.',
                    size: 12,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _player(VideoPlayerController? c) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SubText(_error!, align: TextAlign.center, color: C.bad),
        ),
      );
    }
    if (c == null || !c.value.isInitialized) {
      return const Center(child: CircularProgressIndicator(color: C.gold));
    }
    final playing = c.value.isPlaying;
    return ClipRect(
      child: GestureDetector(
        onTap: _togglePlay,
        child: Stack(
          fit: StackFit.expand,
        alignment: Alignment.center,
        children: [
          FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(width: c.value.size.width, height: c.value.size.height, child: VideoPlayer(c)),
          ),
          if (!playing)
            Center(
              child: SizedBox(
                width: 48,
                height: 48,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: .2),
                    border: Border.fromBorderSide(BorderSide(color: Colors.white, width: 2)),
                  ),
                  child: const Center(child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 25)),
                ),
              ),
            ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 8,
            child: Column(
              children: [
                VideoProgressIndicator(
                  c,
                  allowScrubbing: true,
                  colors: const VideoProgressColors(
                    playedColor: C.gold,
                    bufferedColor: Colors.white24,
                    backgroundColor: Colors.white12,
                  ),
                ),
                Row(
                  children: [
                    Text(_fmt(c.value.position), style: const TextStyle(fontSize: 11.5)),
                    const Spacer(),
                    PopupMenuButton<double>(
                      tooltip: 'Playback speed',
                      initialValue: _speed,
                      onSelected: _setSpeed,
                      padding: EdgeInsets.zero,
                      color: Colors.black87,
                      itemBuilder: (_) => [0.5, 0.75, 1.0, 1.25, 1.5, 2.0].map((v) => PopupMenuItem(value: v, child: Text('${v}x', style: const TextStyle(color: Colors.white)))).toList(),
                      child: Text('${_speed}x', style: const TextStyle(fontSize: 11.5, color: Colors.white)),
                    ),
                    IconButton(
                      tooltip: _fullscreen ? 'Exit fullscreen' : 'Fullscreen',
                      onPressed: _toggleFullscreen,
                      icon: Icon(_fullscreen ? Icons.fullscreen_exit : Icons.fullscreen, color: Colors.white, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(width: 30, height: 30),
                    ),
                    const SizedBox(width: 4),
                    Text(_fmt(c.value.duration), style: const TextStyle(fontSize: 11.5)),
                  ],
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
