import 'dart:async';

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../../../data/repositories/library_repository.dart';
import '../../../../data/services/file_scanner_service.dart';
import '../../../../domain/models/episode_file.dart';
import '../../../../domain/models/watch_progress.dart';
import '../../../core/l10n/app_strings.dart';

/// Built-in cross-platform anime video player using libmpv (media_kit),
/// supporting episode playlist switching, watch-progress resume/tracking,
/// and external player handoff.
class AnimePlayerPage extends StatefulWidget {
  const AnimePlayerPage({
    super.key,
    required this.itemId,
    required this.episodes,
    required this.initialIndex,
    required this.animeTitle,
    this.customExternalPlayerPath,
  });

  final String itemId;
  final List<EpisodeFile> episodes;
  final int initialIndex;
  final String animeTitle;
  final String? customExternalPlayerPath;

  @override
  State<AnimePlayerPage> createState() => _AnimePlayerPageState();
}

class _AnimePlayerPageState extends State<AnimePlayerPage> {
  final _repository = LibraryRepository();
  late final Player _player;
  late final VideoController _videoController;
  late int _currentIndex;
  double _playbackRate = 1.0;

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  int _lastSavedSecond = -1;
  int? _pendingSeekSeconds;
  Duration _currentPosition = Duration.zero;
  Duration _currentDuration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _player = Player();
    _videoController = VideoController(_player);

    _durationSub = _player.stream.duration.listen((dur) async {
      _currentDuration = dur;
      if (_pendingSeekSeconds != null && dur.inSeconds > 0) {
        final target = _pendingSeekSeconds!;
        _pendingSeekSeconds = null;
        if (target < dur.inSeconds - 5) {
          await _player.seek(Duration(seconds: target));
        }
      }
    });

    _positionSub = _player.stream.position.listen((pos) {
      _currentPosition = pos;
      final sec = pos.inSeconds;
      if (sec > 0 && (_lastSavedSecond < 0 || (sec - _lastSavedSecond).abs() >= 5)) {
        _lastSavedSecond = sec;
        unawaited(_persistCurrentProgress());
      }
    });

    _openEpisode(_currentIndex);
  }

  @override
  void dispose() {
    unawaited(_persistCurrentProgress());
    _positionSub?.cancel();
    _durationSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _persistCurrentProgress({int? overrideIndex}) async {
    final idx = overrideIndex ?? _currentIndex;
    if (idx < 0 || idx >= widget.episodes.length) return;
    final episode = widget.episodes[idx];
    final posSec = _currentPosition.inSeconds;
    final durSec = _currentDuration.inSeconds;
    if (posSec <= 0 && durSec <= 0) return;

    final existing = await _repository.getWatchProgress(episode.filePath);
    final reachedEnd = durSec > 30 && posSec >= (durSec * 0.9).floor();
    final isWatched = (existing?.isWatched ?? false) || reachedEnd;

    await _repository.saveWatchProgress(
      WatchProgress(
        filePath: episode.filePath,
        itemId: widget.itemId,
        positionSeconds: posSec,
        durationSeconds: durSec,
        isWatched: isWatched,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> _openEpisode(int index) async {
    if (_currentPosition.inSeconds > 0) {
      await _persistCurrentProgress(overrideIndex: _currentIndex);
    }

    setState(() {
      _currentIndex = index;
      _currentPosition = Duration.zero;
      _currentDuration = Duration.zero;
      _lastSavedSecond = -1;
      _pendingSeekSeconds = null;
    });

    final episode = widget.episodes[index];
    final saved = await _repository.getWatchProgress(episode.filePath);
    if (saved != null && !saved.isWatched && saved.positionSeconds > 5) {
      _pendingSeekSeconds = saved.positionSeconds;
    }

    await _player.open(Media(episode.filePath));
  }

  Future<void> _switchToExternalPlayer() async {
    await _player.pause();
    await _persistCurrentProgress();
    final episode = widget.episodes[_currentIndex];
    final result = await FileScannerService.instance.openVideoExternally(
      episode.filePath,
      customPlayerPath: widget.customExternalPlayerPath,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(result.message)));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final episode = widget.episodes[_currentIndex];
    final hasPrev = _currentIndex > 0;
    final hasNext = _currentIndex < widget.episodes.length - 1;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.animeTitle,
              style: const TextStyle(fontSize: 14, color: Colors.white70),
            ),
            Text(
              episode.episodeNumber != null
                  ? '${s.episodesTitle} ${episode.episodeNumber} - ${episode.title}'
                  : episode.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          PopupMenuButton<double>(
            tooltip: s.playbackSpeed,
            icon: const Icon(Icons.speed_rounded),
            onSelected: (rate) async {
              setState(() => _playbackRate = rate);
              await _player.setRate(rate);
            },
            itemBuilder: (_) => [0.5, 0.75, 1.0, 1.25, 1.5, 2.0].map((r) {
              return PopupMenuItem(
                value: r,
                child: Row(
                  children: [
                    if (_playbackRate == r)
                      const Icon(Icons.check, size: 18)
                    else
                      const SizedBox(width: 18),
                    const SizedBox(width: 8),
                    Text('${r}x'),
                  ],
                ),
              );
            }).toList(),
          ),
          IconButton(
            tooltip: s.openExternalPlayer,
            onPressed: _switchToExternalPlayer,
            icon: const Icon(Icons.open_in_new_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: Video(
                controller: _videoController,
              ),
            ),
          ),
          Container(
            color: const Color(0xFF11131A),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                OutlinedButton.icon(
                  onPressed: hasPrev
                      ? () => _openEpisode(_currentIndex - 1)
                      : null,
                  icon: const Icon(Icons.skip_previous_rounded),
                  label: Text(s.prevEpisode),
                ),
                Text(
                  '${_currentIndex + 1} / ${widget.episodes.length}',
                  style: const TextStyle(color: Colors.white70),
                ),
                FilledButton.icon(
                  onPressed: hasNext
                      ? () => _openEpisode(_currentIndex + 1)
                      : null,
                  icon: const Icon(Icons.skip_next_rounded),
                  label: Text(s.nextEpisode),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
