import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../../data/repositories/library_repository.dart';
import '../../../../data/services/file_scanner_service.dart';
import '../../../../domain/models/anime_part.dart';
import '../../../../domain/models/game_version.dart';
import '../../../../domain/models/media_enums.dart';
import '../../../../domain/models/media_item.dart';
import '../../../../domain/utils/filename_parser.dart';
import '../../../core/constants/genres.dart';
import '../../../core/l10n/app_strings.dart';

/// Add/Edit Item screen implementing all requirements (4a - 4i).
class ItemFormPage extends StatefulWidget {
  const ItemFormPage({
    super.key,
    this.existingItem,
    this.initialType = MediaType.game,
  });

  final LibraryItem? existingItem;
  final MediaType initialType;

  @override
  State<ItemFormPage> createState() => _ItemFormPageState();
}

class _ItemFormPageState extends State<ItemFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _filePathController = TextEditingController();
  final _synopsisController = TextEditingController();
  final _commentController = TextEditingController();
  final _repository = LibraryRepository();
  final _uuid = const Uuid();

  late MediaType _type;
  late double _rating;
  String? _coverPath;
  bool _isAdult = false;
  late Set<String> _selectedGenres;
  late List<GameVersion> _gameVersions;
  late List<AnimePart> _animeParts;
  late List<String> _galleryPaths;
  bool _saving = false;

  bool get _isEditing => widget.existingItem != null;

  @override
  void initState() {
    super.initState();
    final item = widget.existingItem;
    if (item != null) {
      _type = item.type;
      _titleController.text = item.title;
      _filePathController.text = item.filePath ?? '';
      _synopsisController.text = item.synopsis;
      _commentController.text = item.comment;
      _rating = item.rating;
      _coverPath = item.coverPath;
      _isAdult = item.isAdult;
      _selectedGenres = Set<String>.from(item.genres);
      _gameVersions = List<GameVersion>.from(item.gameVersions);
      _animeParts = List<AnimePart>.from(item.animeParts);
      _galleryPaths = List<String>.from(item.galleryPaths);
    } else {
      _type = widget.initialType;
      _rating = 8.0;
      _selectedGenres = <String>{};
      _gameVersions = <GameVersion>[];
      _animeParts = <AnimePart>[];
      _galleryPaths = <String>[];
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _filePathController.dispose();
    _synopsisController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _pickPath({required bool pickFolder}) async {
    String? chosenPath;
    if (pickFolder) {
      final dirUri = await FilePicker.pickDirectory(
        dialogTitle: _type == MediaType.game
            ? 'اختر مجلد اللعبة'
            : 'اختر مجلد الأنمي',
      );
      if (dirUri != null) {
        chosenPath = FileScannerService.instance.resolveDirectoryUri(dirUri);
      }
    } else {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'اختر ملف اللعبة',
        type: FileType.any,
      );
      chosenPath = picked?.path;
    }

    if (chosenPath == null || chosenPath.isEmpty) return;

    setState(() {
      _filePathController.text = chosenPath!;
    });
    _extractFromPath(chosenPath);
  }

  void _extractFromPath(String path) {
    final tempItemId = widget.existingItem?.id ?? 'temp';
    if (_type == MediaType.game) {
      final parsed = FilenameParser.parseGamePath(path);
      if (_titleController.text.trim().isEmpty) {
        _titleController.text = parsed.title;
      }
      if (parsed.version != null && _gameVersions.isEmpty) {
        _gameVersions.add(
          GameVersion(
            id: _uuid.v4(),
            itemId: tempItemId,
            versionLabel: parsed.version!,
            updateDate: DateTime.now(),
            filePath: path,
          ),
        );
      }
    } else {
      final parsed = FilenameParser.parseAnimePath(path);
      if (_titleController.text.trim().isEmpty) {
        _titleController.text = parsed.title;
      }
      if (_animeParts.isEmpty) {
        _animeParts.add(
          AnimePart(
            id: _uuid.v4(),
            itemId: tempItemId,
            partTitle: parsed.partTitle ?? 'الجزء 1',
            partNumber: parsed.partNumber ?? 1,
            season: parsed.season ?? AnimeSeason.winter,
            year: parsed.year ?? DateTime.now().year,
            folderPath: path,
          ),
        );
      }
    }
    setState(() {});
  }

  Future<void> _pickCoverImage() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'اختر صورة الغلاف التعريفية',
      type: FileType.image,
    );
    final path = picked?.path;
    if (path == null) return;

    final stored = await FileScannerService.instance.importImageToLibrary(
      path,
      subfolder: 'covers',
    );
    if (mounted) {
      setState(() => _coverPath = stored);
    }
  }

  Future<void> _pickGalleryImages() async {
    final files = await FilePicker.pickFiles(
      dialogTitle: 'اختر صور عرض محتوى اللعبة',
      type: FileType.image,
    );
    if (files.isEmpty) return;

    final added = <String>[];
    for (final file in files) {
      if (file.path != null) {
        final stored = await FileScannerService.instance.importImageToLibrary(
          file.path!,
          subfolder: 'gallery',
        );
        added.add(stored);
      }
    }
    if (mounted) {
      setState(() => _galleryPaths.addAll(added));
    }
  }

  Future<void> _addOrEditGameVersion({int? editIndex}) async {
    final existing = editIndex != null ? _gameVersions[editIndex] : null;
    final verCtrl = TextEditingController(text: existing?.versionLabel ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    final pathCtrl = TextEditingController(text: existing?.filePath ?? '');
    var updateDate = existing?.updateDate ?? DateTime.now();

    final saved = await showDialog<GameVersion>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            return AlertDialog(
              title: Text(
                existing == null ? 'إضافة إصدار لعبة' : 'تعديل إصدار اللعبة',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: verCtrl,
                      decoration: const InputDecoration(
                        labelText: 'رقم / اسم الإصدار (مثال: v1.2.0)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('تاريخ التحديث'),
                      subtitle: Text(DateFormat('yyyy-MM-dd').format(updateDate)),
                      trailing: const Icon(Icons.calendar_today_rounded),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: updateDate,
                          firstDate: DateTime(1990),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setDlgState(() => updateDate = picked);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: pathCtrl,
                      decoration: InputDecoration(
                        labelText: 'مسار ملف/مجلد الإصدار (اختياري)',
                        suffixIcon: IconButton(
                          onPressed: () async {
                            final f = await FilePicker.pickFile();
                            if (f?.path != null) {
                              pathCtrl.text = f!.path!;
                            }
                          },
                          icon: const Icon(Icons.folder_open_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'ملاحظات التحديث (اختياري)',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: () {
                    if (verCtrl.text.trim().isEmpty) return;
                    Navigator.pop(
                      ctx,
                      GameVersion(
                        id: existing?.id ?? _uuid.v4(),
                        itemId: widget.existingItem?.id ?? 'temp',
                        versionLabel: verCtrl.text.trim(),
                        updateDate: updateDate,
                        filePath: pathCtrl.text.trim().isEmpty
                            ? null
                            : pathCtrl.text.trim(),
                        notes: notesCtrl.text.trim(),
                      ),
                    );
                  },
                  child: const Text('حفظ'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved != null) {
      setState(() {
        if (editIndex != null) {
          _gameVersions[editIndex] = saved;
        } else {
          _gameVersions.insert(0, saved);
        }
      });
    }
  }

  Future<void> _addOrEditAnimePart({int? editIndex}) async {
    final existing = editIndex != null ? _animeParts[editIndex] : null;
    final nextNum = existing?.partNumber ?? (_animeParts.length + 1);
    final titleCtrl = TextEditingController(
      text: existing?.partTitle ?? 'الجزء $nextNum',
    );
    final partNumCtrl = TextEditingController(text: nextNum.toString());
    final yearCtrl = TextEditingController(
      text: (existing?.year ?? DateTime.now().year).toString(),
    );
    final folderCtrl = TextEditingController(text: existing?.folderPath ?? '');
    var season = existing?.season ?? AnimeSeason.winter;

    final saved = await showDialog<AnimePart>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            return AlertDialog(
              title: Text(
                existing == null ? 'إضافة جزء أنمي' : 'تعديل جزء الأنمي',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'اسم الجزء (مثال: الجزء الثاني)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: partNumCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'رقم الجزء',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: yearCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'السنة (مثال: 2026)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<AnimeSeason>(
                      initialValue: season,
                      decoration: const InputDecoration(labelText: 'الفصل'),
                      items: AnimeSeason.values.map((s) {
                        return DropdownMenuItem(
                          value: s,
                          child: Text('${s.arabicLabel} (${s.englishLabel})'),
                        );
                      }).toList(),
                      onChanged: (v) {
                        if (v != null) setDlgState(() => season = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: folderCtrl,
                      decoration: InputDecoration(
                        labelText: 'مجلد حلقات هذا الجزء',
                        suffixIcon: IconButton(
                          onPressed: () async {
                            final dirUri = await FilePicker.pickDirectory(
                              dialogTitle: 'اختر مجلد حلقات الجزء',
                            );
                            if (dirUri != null) {
                              final dir = FileScannerService.instance
                                  .resolveDirectoryUri(dirUri);
                              folderCtrl.text = dir;
                              final parsed = FilenameParser.parseAnimePath(dir);
                              if (titleCtrl.text.trim().isEmpty) {
                                titleCtrl.text = parsed.partTitle ?? 'الجزء $nextNum';
                              }
                            }
                          },
                          icon: const Icon(Icons.folder_open_rounded),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: () {
                    final partNum = int.tryParse(partNumCtrl.text.trim()) ?? nextNum;
                    final year =
                        int.tryParse(yearCtrl.text.trim()) ?? DateTime.now().year;
                    Navigator.pop(
                      ctx,
                      AnimePart(
                        id: existing?.id ?? _uuid.v4(),
                        itemId: widget.existingItem?.id ?? 'temp',
                        partTitle: titleCtrl.text.trim().isEmpty
                            ? 'الجزء $partNum'
                            : titleCtrl.text.trim(),
                        partNumber: partNum,
                        season: season,
                        year: year,
                        folderPath: folderCtrl.text.trim().isEmpty
                            ? null
                            : folderCtrl.text.trim(),
                      ),
                    );
                  },
                  child: const Text('حفظ'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved != null) {
      setState(() {
        if (editIndex != null) {
          _animeParts[editIndex] = saved;
        } else {
          _animeParts.add(saved);
        }
        _animeParts.sort((a, b) => a.partNumber.compareTo(b.partNumber));
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final s = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.saveConfirmTitle),
        content: Text(s.saveConfirmBody(_titleController.text.trim(), _isEditing)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.save_rounded, size: 18),
            label: Text(s.confirmSave),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);

    final itemId = widget.existingItem?.id ?? _uuid.v4();
    final now = DateTime.now();
    final hasAdultGenre = _selectedGenres.any(LibraryGenres.isAdultGenre);

    final fixedVersions = _gameVersions
        .map((v) => v.copyWith(itemId: itemId))
        .toList();
    final fixedParts = _animeParts
        .map((p) => p.copyWith(itemId: itemId))
        .toList();

    final item = LibraryItem(
      id: itemId,
      type: _type,
      title: _titleController.text.trim(),
      synopsis: _synopsisController.text.trim(),
      comment: _commentController.text.trim(),
      rating: double.parse(_rating.toStringAsFixed(1)),
      genres: _selectedGenres.toList(),
      filePath: _filePathController.text.trim().isEmpty
          ? null
          : _filePathController.text.trim(),
      coverPath: _coverPath,
      isAdult: _isAdult || hasAdultGenre,
      createdAt: widget.existingItem?.createdAt ?? now,
      updatedAt: now,
      gameVersions: _type == MediaType.game ? fixedVersions : const [],
      animeParts: _type == MediaType.anime ? fixedParts : const [],
      galleryPaths: _type == MediaType.game ? _galleryPaths : const [],
    );

    await _repository.saveItem(item);
    if (mounted) {
      Navigator.pop(context, item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'تعديل العنصر' : 'إضافة عنصر جديد'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
              children: [
                // 4a: Choose item type first (Game or Anime)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '1. نوع العنصر',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        SegmentedButton<MediaType>(
                          segments: const [
                            ButtonSegment(
                              value: MediaType.game,
                              icon: Icon(Icons.sports_esports_rounded),
                              label: Text('لعبة (Game)'),
                            ),
                            ButtonSegment(
                              value: MediaType.anime,
                              icon: Icon(Icons.movie_filter_rounded),
                              label: Text('أنمي (Anime)'),
                            ),
                          ],
                          selected: {_type},
                          onSelectionChanged: _isEditing
                              ? null
                              : (selection) {
                                  setState(() => _type = selection.first);
                                },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 4b & 4c & 4d: Path picker + auto extraction + cover image
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '2. المسار والغلاف واستخراج الاسم',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkWell(
                              onTap: _pickCoverImage,
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                width: 110,
                                height: 150,
                                decoration: BoxDecoration(
                                  color: scheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: scheme.outlineVariant,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child:
                                    _coverPath != null &&
                                        File(_coverPath!).existsSync()
                                    ? Image.file(
                                        File(_coverPath!),
                                        fit: BoxFit.cover,
                                      )
                                    : Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.add_photo_alternate_rounded,
                                            size: 32,
                                            color: scheme.primary,
                                          ),
                                          const SizedBox(height: 6),
                                          const Text(
                                            'صورة الغلاف',
                                            style: TextStyle(fontSize: 12),
                                            textAlign: TextAlign.center,
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                children: [
                                  TextFormField(
                                    controller: _filePathController,
                                    decoration: InputDecoration(
                                      labelText: _type == MediaType.game
                                          ? 'مسار ملف أو مجلد اللعبة'
                                          : 'مسار مجلد الأنمي',
                                      prefixIcon: const Icon(Icons.link_rounded),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      if (_type == MediaType.game)
                                        OutlinedButton.icon(
                                          onPressed: () =>
                                              _pickPath(pickFolder: false),
                                          icon: const Icon(
                                            Icons.insert_drive_file_rounded,
                                          ),
                                          label: const Text('اختيار ملف'),
                                        ),
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            _pickPath(pickFolder: true),
                                        icon: const Icon(
                                          Icons.folder_open_rounded,
                                        ),
                                        label: const Text('اختيار مجلد'),
                                      ),
                                      if (_filePathController.text.isNotEmpty)
                                        TextButton.icon(
                                          onPressed: () {
                                            _titleController.clear();
                                            _extractFromPath(
                                              _filePathController.text,
                                            );
                                          },
                                          icon: const Icon(
                                            Icons.auto_fix_high_rounded,
                                          ),
                                          label: const Text('استخراج تلقائي'),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _titleController,
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'يرجى إدخال اسم العنصر';
                            }
                            return null;
                          },
                          decoration: const InputDecoration(
                            labelText: 'اسم العنصر *',
                            prefixIcon: Icon(Icons.title_rounded),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 4e, 4f, 2: Synopsis, Comment, Personal Rating
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '3. النبذة والتقييم والتعليق الشخصي',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _synopsisController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'نبذة عن العنصر',
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _commentController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'تعليقك وملاحظاتك الشخصية',
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'التقييم الشخصي',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              '${_rating.toStringAsFixed(1)} / 10',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: scheme.primary,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _rating,
                          min: 0,
                          max: 10,
                          divisions: 20,
                          label: _rating.toStringAsFixed(1),
                          onChanged: (v) => setState(() => _rating = v),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 4g: Categories / Genres including Adult genres
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '4. التصنيفات والفئات',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: LibraryGenres.standardGenres.map((g) {
                            final selected = _selectedGenres.contains(g.id);
                            return FilterChip(
                              label: Text(g.displayLabel),
                              selected: selected,
                              onSelected: (v) {
                                setState(() {
                                  if (v) {
                                    _selectedGenres.add(g.id);
                                  } else {
                                    _selectedGenres.remove(g.id);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'تصنيفات البالغين (+18)',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: Colors.redAccent,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: LibraryGenres.adultGenres.map((g) {
                            final selected = _selectedGenres.contains(g.id);
                            return FilterChip(
                              label: Text(g.displayLabel),
                              selected: selected,
                              selectedColor: Colors.redAccent.withValues(
                                alpha: 0.22,
                              ),
                              onSelected: (v) {
                                setState(() {
                                  if (v) {
                                    _selectedGenres.add(g.id);
                                    _isAdult = true;
                                  } else {
                                    _selectedGenres.remove(g.id);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('تصنيف العنصر كمحتوى للبالغين (+18)'),
                          value: _isAdult,
                          onChanged: (v) => setState(() => _isAdult = v),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 4h & 4i: Game Versions + Gallery OR Anime Parts
                if (_type == MediaType.game) ...[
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
                                '5. إصدارات اللعبة وتواريخ التحديث',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () => _addOrEditGameVersion(),
                                icon: const Icon(Icons.add_rounded),
                                label: const Text('إضافة إصدار'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (_gameVersions.isEmpty)
                            Text(
                              'لم يتم إضافة إصدارات بعد. يمكنك إضافة أكثر من إصدار مع تاريخ تحديثه.',
                              style: TextStyle(color: scheme.onSurfaceVariant),
                            )
                          else
                            ..._gameVersions.asMap().entries.map((entry) {
                              final idx = entry.key;
                              final v = entry.value;
                              return ListTile(
                                leading: const Icon(Icons.new_releases_rounded),
                                title: Text(v.versionLabel),
                                subtitle: Text(
                                  'تاريخ التحديث: ${DateFormat('yyyy-MM-dd').format(v.updateDate)}'
                                  '${v.notes.isNotEmpty ? ' • ${v.notes}' : ''}',
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () => _addOrEditGameVersion(
                                        editIndex: idx,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: () => setState(
                                        () => _gameVersions.removeAt(idx),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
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
                                '6. المحتوى الإضافي (صور عرض اللعبة)',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: _pickGalleryImages,
                                icon: const Icon(Icons.add_photo_alternate),
                                label: const Text('إضافة صور'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (_galleryPaths.isEmpty)
                            Text(
                              'يمكنك إضافة لقطات شاشة وصور لعرض محتوى اللعبة.',
                              style: TextStyle(color: scheme.onSurfaceVariant),
                            )
                          else
                            SizedBox(
                              height: 110,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _galleryPaths.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (_, idx) {
                                  final path = _galleryPaths[idx];
                                  return Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.file(
                                          File(path),
                                          width: 160,
                                          height: 110,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      Positioned(
                                        top: 4,
                                        left: 4,
                                        child: CircleAvatar(
                                          radius: 14,
                                          backgroundColor: Colors.black54,
                                          child: IconButton(
                                            padding: EdgeInsets.zero,
                                            iconSize: 16,
                                            color: Colors.white,
                                            icon: const Icon(Icons.close),
                                            onPressed: () => setState(
                                              () => _galleryPaths.removeAt(idx),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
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
                                '5. أجزاء الأنمي (الفصل والسنة)',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () => _addOrEditAnimePart(),
                                icon: const Icon(Icons.add_rounded),
                                label: const Text('إضافة جزء'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (_animeParts.isEmpty)
                            Text(
                              'لم يتم إضافة أجزاء بعد. أضف جزءاً مع تحديد الفصل والسنة (مثال: شتاء 2026) ومجلد الحلقات.',
                              style: TextStyle(color: scheme.onSurfaceVariant),
                            )
                          else
                            ..._animeParts.asMap().entries.map((entry) {
                              final idx = entry.key;
                              final part = entry.value;
                              return ListTile(
                                leading: CircleAvatar(
                                  child: Text('${part.partNumber}'),
                                ),
                                title: Text(part.partTitle),
                                subtitle: Text(
                                  '${part.seasonYearLabel}'
                                  '${part.folderPath != null ? ' • ${part.folderPath}' : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () =>
                                          _addOrEditAnimePart(editIndex: idx),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: () => setState(
                                        () => _animeParts.removeAt(idx),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  icon: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(_isEditing ? 'حفظ التعديلات' : 'إضافة إلى المكتبة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
