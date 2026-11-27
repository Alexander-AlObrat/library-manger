import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../data/repositories/library_repository.dart';
import '../../../../data/services/file_scanner_service.dart';
import '../../../../domain/models/anime_part.dart';
import '../../../../domain/models/app_settings.dart';
import '../../../../domain/models/episode_file.dart';
import '../../../../domain/models/media_enums.dart';
import '../../../../domain/models/media_item.dart';
import '../../../../domain/models/watch_progress.dart';
import '../../../core/constants/genres.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/widgets/skeleton_loader.dart';
import '../../../core/widgets/star_rating_bar.dart';
import '../../item_form/views/item_form_page.dart';
import '../../settings/view_models/settings_view_model.dart';
import 'anime_player_page.dart';

/// Read-only item details page. Editing requires tapping the small corner
/// Edit button and confirming in a dialog (Req 11).
class ItemDetailPage extends StatefulWidget {
  const ItemDetailPage({
    super.key,
    required this.itemId,
    required this.settingsViewModel,
    required this.onChanged,
    this.onGenreSelected,
  });

  final String itemId;
  final SettingsViewModel settingsViewModel;
  final VoidCallback onChanged;
  final ValueChanged<String>? onGenreSelected;

  @override
  State<ItemDetailPage> createState() => _ItemDetailPageState();
}

class _ItemDetailPageState extends State<ItemDetailPage> {
  final _repository = LibraryRepository();
  final _scanner = FileScannerService.instance;

  LibraryItem? _item;
  bool _loading = true;
  int _selectedPartIndex = 0;
  List<EpisodeFile> _episodes = const [];
  Map<String, WatchProgress> _watchProgress = const {};
  String? _detectedGameExe;
  bool _scanningEpisodes = false;

  @override
  void initState() {
    super.initState();
    _loadItem();
  }

  Future<void> _loadItem() async {
    setState(() => _loading = true);
    final loaded = await _repository.getItemById(widget.itemId);
    String? detectedExe;
    if (loaded != null && loaded.type == MediaType.game) {
      detectedExe = await _scanner.detectGameExecutable(
        loaded.filePath,
        itemTitle: loaded.title,
      );
    }
    if (!mounted) return;
    setState(() {
      _item = loaded;
      _detectedGameExe = detectedExe;
      _loading = false;
      _selectedPartIndex = 0;
    });
    if (loaded != null && loaded.type == MediaType.anime) {
      await _loadEpisodesForCurrentPart();
    }
  }

  Future<void> _loadEpisodesForCurrentPart() async {
    final item = _item;
    if (item == null) return;

    String? folder;
    if (item.animeParts.isNotEmpty) {
      final safeIdx = _selectedPartIndex.clamp(0, item.animeParts.length - 1);
      folder = item.animeParts[safeIdx].folderPath ?? item.filePath;
    } else {
      folder = item.filePath;
    }

    if (folder == null || folder.isEmpty) {
      setState(() {
        _episodes = const [];
        _watchProgress = const {};
        _scanningEpisodes = false;
      });
      return;
    }

    setState(() => _scanningEpisodes = true);
    final scanned = await _scanner.scanAnimeEpisodes(folder);
    final progress = await _repository.getWatchProgressForItem(item.id);
    if (!mounted) return;
    setState(() {
      _episodes = scanned;
      _watchProgress = progress;
      _scanningEpisodes = false;
    });
  }

  Future<void> _toggleEpisodeWatched(EpisodeFile ep, bool currentWatched) async {
    final item = _item;
    if (item == null) return;
    await _repository.setEpisodeWatched(
      filePath: ep.filePath,
      itemId: item.id,
      isWatched: !currentWatched,
    );
    final progress = await _repository.getWatchProgressForItem(item.id);
    if (mounted) {
      setState(() => _watchProgress = progress);
    }
  }

  Future<void> _launchGameExe(String exePath) async {
    final res = await _scanner.launchGameExecutable(exePath);
    _showSnack(res.message);
  }

  /// Req 11: Confirm before entering Edit mode via the small corner Edit button.
  Future<void> _confirmAndEdit() async {
    final item = _item;
    if (item == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد التعديل'),
        content: Text('هل تريد فتح وضع تعديل بيانات "${item.title}"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.edit_rounded, size: 18),
            label: const Text('نعم، تعديل'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final updated = await Navigator.push<LibraryItem>(
      context,
      MaterialPageRoute(
        builder: (_) => ItemFormPage(existingItem: item),
      ),
    );
    if (updated != null) {
      widget.onChanged();
      await _loadItem();
    }
  }

  Future<void> _confirmAndDelete() async {
    final item = _item;
    if (item == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف العنصر'),
        content: Text('هل أنت متأكد من حذف "${item.title}" من المكتبة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _repository.deleteItem(item.id);
      widget.onChanged();
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _openLinkedPath(String? path) async {
    if (path == null || path.trim().isEmpty) {
      _showSnack('لم يتم ربط مسار ملف أو مجلد لهذا العنصر');
      return;
    }
    final res = await _scanner.openLinkedPath(path);
    _showSnack(res.message);
  }

  Future<void> _playEpisode(int index, {bool askPlayer = false}) async {
    final item = _item;
    if (item == null || index < 0 || index >= _episodes.length) return;

    var choice = widget.settingsViewModel.settings.playerPreference;

    if (askPlayer) {
      final selected = await showModalBottomSheet<VideoPlayerPreference>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(
                title: Text(
                  'اختر مشغل الفيديو',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.play_circle_filled_rounded),
                title: const Text('المشغل الداخلي للتطبيق'),
                subtitle: const Text('يدعم الترجمة وجميع الصيغ (MKV/MP4)'),
                onTap: () => Navigator.pop(ctx, VideoPlayerPreference.builtIn),
              ),
              ListTile(
                leading: const Icon(Icons.open_in_new_rounded),
                title: const Text('المشغل الافتراضي للنظام / تطبيق خارجي'),
                subtitle: const Text('فتح عبر مشغل الجهاز أو VLC / MX Player'),
                onTap: () =>
                    Navigator.pop(ctx, VideoPlayerPreference.externalDefault),
              ),
              if (Platform.isWindows &&
                  widget
                      .settingsViewModel
                      .settings
                      .customPlayerPath
                      .isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.desktop_windows_rounded),
                  title: const Text('المشغل الخارجي المخصص'),
                  subtitle: Text(
                    widget.settingsViewModel.settings.customPlayerPath,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () =>
                      Navigator.pop(ctx, VideoPlayerPreference.externalCustom),
                ),
            ],
          ),
        ),
      );
      if (selected == null) return;
      choice = selected;
    }

    if (!mounted) return;
    if (choice == VideoPlayerPreference.builtIn) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => AnimePlayerPage(
            itemId: item.id,
            episodes: _episodes,
            initialIndex: index,
            animeTitle: item.title,
            customExternalPlayerPath:
                widget.settingsViewModel.settings.customPlayerPath,
          ),
        ),
      );
      final updatedProgress = await _repository.getWatchProgressForItem(item.id);
      if (mounted) {
        setState(() => _watchProgress = updatedProgress);
      }
    } else {
      final ep = _episodes[index];
      final res = await _scanner.openVideoExternally(
        ep.filePath,
        customPlayerPath: choice == VideoPlayerPreference.externalCustom
            ? widget.settingsViewModel.settings.customPlayerPath
            : null,
      );
      _showSnack(res.message);
    }
  }

  void _openGalleryPreview(int initialIndex) {
    final paths = _item?.galleryPaths ?? const [];
    if (paths.isEmpty) return;

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            PageView.builder(
              controller: PageController(initialPage: initialIndex),
              itemCount: paths.length,
              itemBuilder: (_, idx) => InteractiveViewer(
                child: Center(
                  child: Image.file(File(paths[idx]), fit: BoxFit.contain),
                ),
              ),
            ),
            Positioned(
              top: 16,
              left: 16,
              child: IconButton.filled(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(s.itemDetails)),
        body: const ItemDetailSkeleton(),
      );
    }

    final item = _item;
    if (item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(s.itemNotFound)),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final hasCover =
        item.coverPath != null &&
        item.coverPath!.isNotEmpty &&
        File(item.coverPath!).existsSync();

    return Scaffold(
      appBar: AppBar(
        title: Text(item.title),
        actions: [
          // Req 11: Small edit button in the corner requiring confirmation
          IconButton(
            tooltip: 'تعديل العنصر',
            iconSize: 20,
            onPressed: _confirmAndEdit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'حذف العنصر',
            iconSize: 20,
            onPressed: _confirmAndDelete,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
            children: [
              // Header Card (Read-only)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 520;
                      final coverWidget = ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          width: isCompact ? double.infinity : 170,
                          height: isCompact ? 220 : 240,
                          child: hasCover
                              ? Image.file(
                                  File(item.coverPath!),
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  color: scheme.primaryContainer,
                                  child: Icon(
                                    item.type == MediaType.game
                                        ? Icons.sports_esports_rounded
                                        : Icons.movie_filter_rounded,
                                    size: 56,
                                    color: scheme.onPrimaryContainer,
                                  ),
                                ),
                        ),
                      );

                      final metaWidget = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Chip(
                                avatar: Icon(
                                  item.type == MediaType.game
                                      ? Icons.sports_esports_rounded
                                      : Icons.movie_filter_rounded,
                                  size: 16,
                                ),
                                label: Text(
                                  item.type == MediaType.game ? 'لعبة' : 'أنمي',
                                ),
                              ),
                              const SizedBox(width: 8),
                              RatingBadge(rating: item.rating),
                              if (item.isAdult) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent.withValues(
                                      alpha: 0.16,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.redAccent),
                                  ),
                                  child: const Text(
                                    '+18 للبالغين',
                                    style: TextStyle(
                                      color: Colors.redAccent,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            item.title,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 10),
                          if (item.genres.isNotEmpty)
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: item.genres.map((g) {
                                final adult = LibraryGenres.isAdultGenre(g);
                                return ActionChip(
                                  tooltip: s.tapGenreToSearch,
                                  label: Text(
                                    LibraryGenres.labelFor(
                                      g,
                                      languageCode: s.languageCode,
                                    ),
                                  ),
                                  backgroundColor: adult
                                      ? Colors.redAccent.withValues(alpha: 0.12)
                                      : null,
                                  onPressed: widget.onGenreSelected == null
                                      ? null
                                      : () {
                                          widget.onGenreSelected!(g);
                                          Navigator.pop(context);
                                        },
                                );
                              }).toList(),
                            ),
                          const SizedBox(height: 14),
                          if (item.filePath != null &&
                              item.filePath!.isNotEmpty)
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              children: [
                                if (item.type == MediaType.game &&
                                    _detectedGameExe != null) ...[
                                  FilledButton.icon(
                                    onPressed: () =>
                                        _launchGameExe(_detectedGameExe!),
                                    icon: const Icon(Icons.play_arrow_rounded),
                                    label: Text(s.playGame),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        _openLinkedPath(item.filePath),
                                    icon: const Icon(Icons.folder_open_rounded),
                                    label: Text(s.openGameFolder),
                                  ),
                                ] else
                                  FilledButton.icon(
                                    onPressed: () =>
                                        _openLinkedPath(item.filePath),
                                    icon: const Icon(Icons.folder_open_rounded),
                                    label: Text(
                                      item.type == MediaType.game
                                          ? s.goToGamePath
                                          : s.goToAnimePath,
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      );

                      if (isCompact) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            coverWidget,
                            const SizedBox(height: 16),
                            metaWidget,
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          coverWidget,
                          const SizedBox(width: 20),
                          Expanded(child: metaWidget),
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Synopsis & Personal Comment (Req 2)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'النبذة',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.synopsis.isNotEmpty
                            ? item.synopsis
                            : 'لا توجد نبذة مضافة.',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const Divider(height: 24),
                      Text(
                        'التعليق الشخصي',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest.withValues(
                            alpha: 0.45,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          item.comment.isNotEmpty
                              ? item.comment
                              : 'لم تضف تعليقاً شخصياً بعد.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Game Versions & Gallery OR Anime Parts & Episodes
              if (item.type == MediaType.game) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'الإصدارات وتواريخ التحديث (${item.gameVersions.length})',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 10),
                        if (item.gameVersions.isEmpty)
                          Text(
                            'لا توجد إصدارات مسجلة.',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          )
                        else
                          ...item.gameVersions.map((v) {
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: scheme.primaryContainer,
                                child: const Icon(Icons.update_rounded),
                              ),
                              title: Text(
                                v.versionLabel,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                'تاريخ التحديث: ${DateFormat('yyyy-MM-dd').format(v.updateDate)}'
                                '${v.notes.isNotEmpty ? '\n${v.notes}' : ''}',
                              ),
                              trailing: v.filePath != null
                                  ? IconButton(
                                      tooltip: 'فتح مسار هذا الإصدار',
                                      onPressed: () =>
                                          _openLinkedPath(v.filePath),
                                      icon: const Icon(
                                        Icons.open_in_new_rounded,
                                      ),
                                    )
                                  : null,
                            );
                          }),
                      ],
                    ),
                  ),
                ),
                if (item.galleryPaths.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'المحتوى الإضافي - صور اللعبة (${item.galleryPaths.length})',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 150,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: item.galleryPaths.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (_, idx) {
                                final path = item.galleryPaths[idx];
                                return InkWell(
                                  onTap: () => _openGalleryPreview(idx),
                                  borderRadius: BorderRadius.circular(14),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: Image.file(
                                      File(path),
                                      width: 240,
                                      height: 150,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ] else ...[
                // Anime: Parts first when present, then Episodes
                if (item.animeParts.isNotEmpty) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'الأجزاء والمواسم (${item.animeParts.length})',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: item.animeParts.asMap().entries.map((e) {
                              final idx = e.key;
                              final AnimePart part = e.value;
                              final selected = idx == _selectedPartIndex;
                              return ChoiceChip(
                                selected: selected,
                                label: Text(
                                  '${part.partTitle} (${part.seasonYearLabel})',
                                ),
                                onSelected: (_) {
                                  setState(() => _selectedPartIndex = idx);
                                  _loadEpisodesForCurrentPart();
                                },
                              );
                            }).toList(),
                          ),
                          if (item.animeParts[_selectedPartIndex].folderPath !=
                              null) ...[
                            const SizedBox(height: 10),
                            TextButton.icon(
                              onPressed: () => _openLinkedPath(
                                item.animeParts[_selectedPartIndex].folderPath,
                              ),
                              icon: const Icon(Icons.folder_open_rounded),
                              label: const Text('فتح مجلد هذا الجزء'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'الحلقات (${_episodes.length})',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            TextButton.icon(
                              onPressed: _loadEpisodesForCurrentPart,
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('إعادة الفحص'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (_scanningEpisodes)
                          const EpisodeListSkeleton()
                        else if (_episodes.isEmpty)
                          Text(
                            'لم يتم العثور على ملفات فيديو في المجلد المحدد. تأكد من ربط مجلد يحتوي على الحلقات.',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          )
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _episodes.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (_, idx) {
                              final ep = _episodes[idx];
                              final wp = _watchProgress[ep.filePath];
                              final isWatched = wp?.isWatched ?? false;
                              final hasResume =
                                  !isWatched &&
                                  wp != null &&
                                  wp.positionSeconds > 5;

                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: isWatched
                                      ? Colors.green.withValues(alpha: 0.2)
                                      : hasResume
                                      ? scheme.primaryContainer
                                      : null,
                                  child: isWatched
                                      ? const Icon(
                                          Icons.check_rounded,
                                          color: Colors.green,
                                        )
                                      : Text(
                                          ep.episodeNumber?.toString() ??
                                              '${idx + 1}',
                                        ),
                                ),
                                title: Text(
                                  ep.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isWatched
                                        ? scheme.onSurfaceVariant
                                        : null,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isWatched
                                          ? '${ep.formattedSize} • ${s.watched}'
                                          : hasResume
                                          ? '${ep.formattedSize} • ${s.resumeFrom(wp.formattedPosition)}'
                                          : '${ep.formattedSize} • ${s.unwatched}',
                                    ),
                                    if (hasResume && wp.durationSeconds > 0) ...[
                                      const SizedBox(height: 4),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          value: wp.progressRatio,
                                          minHeight: 4,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: isWatched
                                          ? s.markUnwatched
                                          : s.markWatched,
                                      onPressed: () =>
                                          _toggleEpisodeWatched(ep, isWatched),
                                      icon: Icon(
                                        isWatched
                                            ? Icons.check_circle_rounded
                                            : Icons.check_circle_outline_rounded,
                                        color: isWatched ? Colors.green : null,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: s.playGame,
                                      onPressed: () => _playEpisode(idx),
                                      icon: const Icon(
                                        Icons.play_arrow_rounded,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: s.choosePlayer,
                                      onPressed: () =>
                                          _playEpisode(idx, askPlayer: true),
                                      icon: const Icon(
                                        Icons.video_settings_rounded,
                                      ),
                                    ),
                                  ],
                                ),
                                onTap: () => _playEpisode(idx),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
