import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../../../data/services/file_scanner_service.dart';
import '../../../../domain/models/episode_file.dart';

/// Built-in cross-platform anime video player using libmpv (media_kit),
/// supporting episode playlist switching and external player handoff.
class AnimePlayerPage extends StatefulWidget {
  const AnimePlayerPage({
    super.key,
    required this.episodes,
    required this.initialIndex,
    required this.animeTitle,
    this.customExternalPlayerPath,
  });

  final List<EpisodeFile> episodes;
  final int initialIndex;
  final String animeTitle;
  final String? customExternalPlayerPath;

  @override
  State<AnimePlayerPage> createState() => _AnimePlayerPageState();
}

class _AnimePlayerPageState extends State<AnimePlayerPage> {
  late final Player _player;
  late final VideoController _videoController;
  late int _currentIndex;
  double _playbackRate = 1.0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _player = Player();
    _videoController = VideoController(_player);
    _openEpisode(_currentIndex);
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _openEpisode(int index) async {
    setState(() => _currentIndex = index);
    final episode = widget.episodes[index];
    await _player.open(Media(episode.filePath));
  }

  Future<void> _switchToExternalPlayer() async {
    await _player.pause();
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
                  ? 'الحلقة ${episode.episodeNumber} - ${episode.title}'
                  : episode.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          PopupMenuButton<double>(
            tooltip: 'سرعة التشغيل',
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
            tooltip: 'تشغيل في مشغل خارجي',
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
                  label: const Text('الحلقة السابقة'),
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
                  label: const Text('الحلقة التالية'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
