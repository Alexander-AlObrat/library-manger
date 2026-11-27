import 'package:flutter/material.dart';

import '../../../../domain/models/app_settings.dart';
import '../../../../domain/models/library_filter.dart';
import '../../../../domain/models/media_enums.dart';
import '../../../../domain/models/media_item.dart';
import '../../../core/constants/genres.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/skeleton_loader.dart';
import '../view_models/library_view_model.dart';
import 'widgets/media_card.dart';

/// Separate Games or Anime library page with search (by name/genre), filters, and sorting.
class MediaListPage extends StatefulWidget {
  const MediaListPage({
    super.key,
    required this.type,
    required this.viewModel,
    required this.settings,
    required this.onAddItem,
    required this.onOpenItem,
  });

  final MediaType type;
  final LibraryViewModel viewModel;
  final AppSettings settings;
  final VoidCallback onAddItem;
  final ValueChanged<LibraryItem> onOpenItem;

  @override
  State<MediaListPage> createState() => _MediaListPageState();
}

class _MediaListPageState extends State<MediaListPage> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: widget.viewModel.filterFor(widget.type).searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _pageTitle =>
      widget.type == MediaType.game ? 'مكتبة الألعاب' : 'مكتبة الأنمي';

  Future<void> _openFilterSheet(LibraryFilter current) async {
    var selectedGenres = Set<String>.from(current.selectedGenres);
    var minRating = current.minRating;
    var adultMode = current.adultFilter;
    var sortBy = current.sortBy;
    var ascending = current.ascending;

    final updated = await showModalBottomSheet<LibraryFilter>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.78,
              minChildSize: 0.5,
              maxChildSize: 0.92,
              builder: (_, scrollController) {
                return ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'تصفية وترتيب $_pageTitle',
                          style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(ctx, const LibraryFilter());
                          },
                          child: const Text('إعادة ضبط'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'الترتيب حسب',
                      style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in {
                          LibrarySortBy.updatedAt: 'آخر تحديث',
                          LibrarySortBy.createdAt: 'تاريخ الإضافة',
                          LibrarySortBy.title: 'الاسم',
                          LibrarySortBy.rating: 'التقييم',
                        }.entries)
                          ChoiceChip(
                            label: Text(entry.value),
                            selected: sortBy == entry.key,
                            onSelected: (_) =>
                                setSheetState(() => sortBy = entry.key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('ترتيب تصاعدي'),
                      value: ascending,
                      onChanged: (v) => setSheetState(() => ascending = v),
                    ),
                    const Divider(height: 24),
                    Text(
                      'الحد الأدنى للتقييم: ${minRating.toStringAsFixed(1)}',
                      style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Slider(
                      value: minRating,
                      min: 0,
                      max: 10,
                      divisions: 20,
                      label: minRating.toStringAsFixed(1),
                      onChanged: (v) => setSheetState(() => minRating = v),
                    ),
                    const Divider(height: 24),
                    Text(
                      'محتوى البالغين (+18)',
                      style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<AdultFilterMode>(
                      segments: const [
                        ButtonSegment(
                          value: AdultFilterMode.all,
                          label: Text('الكل'),
                        ),
                        ButtonSegment(
                          value: AdultFilterMode.excludeAdult,
                          label: Text('آمن فقط'),
                        ),
                        ButtonSegment(
                          value: AdultFilterMode.onlyAdult,
                          label: Text('للبالغين فقط'),
                        ),
                      ],
                      selected: {adultMode},
                      onSelectionChanged: (s) =>
                          setSheetState(() => adultMode = s.first),
                    ),
                    const Divider(height: 24),
                    Text(
                      'التصنيفات والفئات',
                      style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: LibraryGenres.all.map((g) {
                        final selected = selectedGenres.contains(g.id);
                        return FilterChip(
                          label: Text(g.arabicLabel),
                          selected: selected,
                          selectedColor: g.isAdult
                              ? Colors.redAccent.withValues(alpha: 0.25)
                              : null,
                          onSelected: (val) {
                            setSheetState(() {
                              if (val) {
                                selectedGenres.add(g.id);
                              } else {
                                selectedGenres.remove(g.id);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(
                          ctx,
                          current.copyWith(
                            selectedGenres: selectedGenres,
                            minRating: minRating,
                            adultFilter: adultMode,
                            sortBy: sortBy,
                            ascending: ascending,
                          ),
                        );
                      },
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('تطبيق الفلاتر'),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );

    if (updated != null) {
      await widget.viewModel.updateFilter(widget.type, updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final filter = widget.viewModel.filterFor(widget.type);
        final isLoading = widget.viewModel.isLoadingFor(widget.type);
        var items = widget.viewModel.itemsFor(widget.type);
        if (!widget.settings.showAdultContent &&
            filter.adultFilter == AdultFilterMode.all) {
          items = items.where((e) => !e.isAdult).toList();
        }

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Icon(
                  widget.type == MediaType.game
                      ? Icons.sports_esports_rounded
                      : Icons.movie_filter_rounded,
                ),
                const SizedBox(width: 10),
                Text(
                  _pageTitle,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'تصفية وترتيب',
                onPressed: () => _openFilterSheet(filter),
                icon: Badge(
                  isLabelVisible: filter.hasActiveFilters,
                  child: const Icon(Icons.tune_rounded),
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) {
                          widget.viewModel.updateFilter(
                            widget.type,
                            filter.copyWith(searchQuery: value),
                          );
                        },
                        decoration: InputDecoration(
                          hintText: widget.type == MediaType.game
                              ? 'ابحث في الألعاب بالاسم أو التصنيف...'
                              : 'ابحث في الأنمي بالاسم أو التصنيف...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    widget.viewModel.updateFilter(
                                      widget.type,
                                      filter.copyWith(searchQuery: ''),
                                    );
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                )
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    PopupMenuButton<LibrarySortBy>(
                      tooltip: 'فرز سريع',
                      icon: const Icon(Icons.sort_rounded),
                      onSelected: (sort) {
                        final nextAsc = filter.sortBy == sort
                            ? !filter.ascending
                            : (sort == LibrarySortBy.title);
                        widget.viewModel.updateFilter(
                          widget.type,
                          filter.copyWith(sortBy: sort, ascending: nextAsc),
                        );
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: LibrarySortBy.updatedAt,
                          child: Text('فرز حسب آخر تحديث'),
                        ),
                        PopupMenuItem(
                          value: LibrarySortBy.rating,
                          child: Text('فرز حسب التقييم'),
                        ),
                        PopupMenuItem(
                          value: LibrarySortBy.title,
                          child: Text('فرز أبجدي بالاسم'),
                        ),
                        PopupMenuItem(
                          value: LibrarySortBy.createdAt,
                          child: Text('فرز حسب الإضافة'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        label: const Text('الكل'),
                        selected: filter.selectedGenres.isEmpty,
                        onSelected: (_) {
                          widget.viewModel.updateFilter(
                            widget.type,
                            filter.copyWith(selectedGenres: {}),
                          );
                        },
                      ),
                    ),
                    ...LibraryGenres.all.map((genre) {
                      final selected = filter.selectedGenres.contains(genre.id);
                      return Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: FilterChip(
                          label: Text(genre.arabicLabel),
                          selected: selected,
                          onSelected: (val) {
                            final next = Set<String>.from(filter.selectedGenres);
                            if (val) {
                              next.add(genre.id);
                            } else {
                              next.remove(genre.id);
                            }
                            widget.viewModel.updateFilter(
                              widget.type,
                              filter.copyWith(selectedGenres: next),
                            );
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: isLoading
                    ? const MediaGridSkeleton()
                    : items.isEmpty
                    ? EmptyStateView(
                        icon: widget.type == MediaType.game
                            ? Icons.sports_esports_outlined
                            : Icons.movie_creation_outlined,
                        title: filter.hasActiveFilters
                            ? 'لا توجد نتائج مطابقة'
                            : (widget.type == MediaType.game
                                  ? 'قائمة الألعاب فارغة'
                                  : 'قائمة الأنمي فارغة'),
                        subtitle: filter.hasActiveFilters
                            ? 'جرّب تغيير كلمات البحث أو إزالة بعض الفلاتر'
                            : 'ابدأ بإضافة أول عنصر إلى مكتبتك الشخصية',
                        actionLabel: filter.hasActiveFilters
                            ? 'إعادة ضبط الفلاتر'
                            : 'إضافة عنصر جديد',
                        onAction: filter.hasActiveFilters
                            ? () {
                                _searchController.clear();
                                widget.viewModel.resetFilter(widget.type);
                              }
                            : widget.onAddItem,
                      )
                    : RefreshIndicator(
                        onRefresh: () => widget.type == MediaType.game
                            ? widget.viewModel.loadGames()
                            : widget.viewModel.loadAnime(),
                        child: GridView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 250,
                                mainAxisSpacing: 16,
                                crossAxisSpacing: 16,
                                childAspectRatio: 0.68,
                              ),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return MediaCard(
                              item: item,
                              onTap: () => widget.onOpenItem(item),
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
