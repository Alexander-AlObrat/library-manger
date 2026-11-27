import 'package:flutter/material.dart';

import '../../../../domain/models/app_settings.dart';
import '../../../../domain/models/library_filter.dart';
import '../../../../domain/models/media_enums.dart';
import '../../../../domain/models/media_item.dart';
import '../../../core/constants/genres.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/skeleton_loader.dart';
import '../view_models/library_view_model.dart';
import 'widgets/media_card.dart';

/// Separate Games or Anime library page with search (by name/genre),
/// AND/OR genre matching, in-page wrapped genre selector, filters, and sorting.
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
  bool _genresExpanded = false;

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

  String _pageTitle(AppStrings s) =>
      widget.type == MediaType.game ? s.gamesLibrary : s.animeLibrary;

  Future<void> _openFilterSheet(LibraryFilter current, AppStrings s) async {
    var selectedGenres = Set<String>.from(current.selectedGenres);
    var matchMode = current.genreMatchMode;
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
                          '${s.filterAndSort} - ${_pageTitle(s)}',
                          style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(ctx, const LibraryFilter());
                          },
                          child: Text(s.reset),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      s.quickSort,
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
                          LibrarySortBy.updatedAt: s.sortUpdated,
                          LibrarySortBy.createdAt: s.sortCreated,
                          LibrarySortBy.title: s.sortTitle,
                          LibrarySortBy.rating: s.sortRating,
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
                      title: Text(s.ascending),
                      value: ascending,
                      onChanged: (v) => setSheetState(() => ascending = v),
                    ),
                    const Divider(height: 24),
                    Text(
                      '${s.minRating}: ${minRating.toStringAsFixed(1)}',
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
                      s.adultContent,
                      style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<AdultFilterMode>(
                      segments: [
                        ButtonSegment(
                          value: AdultFilterMode.all,
                          label: Text(s.all),
                        ),
                        ButtonSegment(
                          value: AdultFilterMode.excludeAdult,
                          label: Text(s.safeOnly),
                        ),
                        ButtonSegment(
                          value: AdultFilterMode.onlyAdult,
                          label: Text(s.adultOnly),
                        ),
                      ],
                      selected: {adultMode},
                      onSelectionChanged: (sel) =>
                          setSheetState(() => adultMode = sel.first),
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          s.genresAndCategories,
                          style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SegmentedButton<GenreMatchMode>(
                          segments: [
                            ButtonSegment(
                              value: GenreMatchMode.or,
                              label: Text(s.matchOr),
                            ),
                            ButtonSegment(
                              value: GenreMatchMode.and,
                              label: Text(s.matchAnd),
                            ),
                          ],
                          selected: {matchMode},
                          onSelectionChanged: (sel) =>
                              setSheetState(() => matchMode = sel.first),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: LibraryGenres.all.map((g) {
                        final selected = selectedGenres.contains(g.id);
                        return FilterChip(
                          label: Text(
                            LibraryGenres.labelFor(
                              g.id,
                              languageCode: widget.settings.languageCode,
                            ),
                          ),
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
                            genreMatchMode: matchMode,
                            minRating: minRating,
                            adultFilter: adultMode,
                            sortBy: sortBy,
                            ascending: ascending,
                          ),
                        );
                      },
                      icon: const Icon(Icons.check_rounded),
                      label: Text(s.applyFilters),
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
    final s = AppStrings(widget.settings.languageCode);
    final scheme = Theme.of(context).colorScheme;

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
                  _pageTitle(s),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: s.filterAndSort,
                onPressed: () => _openFilterSheet(filter, s),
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
                              ? s.searchGamesHint
                              : s.searchAnimeHint,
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
                      tooltip: s.quickSort,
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
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: LibrarySortBy.updatedAt,
                          child: Text(s.sortUpdated),
                        ),
                        PopupMenuItem(
                          value: LibrarySortBy.rating,
                          child: Text(s.sortRating),
                        ),
                        PopupMenuItem(
                          value: LibrarySortBy.title,
                          child: Text(s.sortTitle),
                        ),
                        PopupMenuItem(
                          value: LibrarySortBy.createdAt,
                          child: Text(s.sortCreated),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // In-page wrapped genre filter bar (no side overflow) + AND/OR toggle
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ActionChip(
                          avatar: Icon(
                            _genresExpanded
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            size: 18,
                          ),
                          label: Text(
                            filter.selectedGenres.isEmpty
                                ? s.showGenres
                                : '${s.showGenres} (${filter.selectedGenres.length})',
                          ),
                          onPressed: () =>
                              setState(() => _genresExpanded = !_genresExpanded),
                        ),
                        const SizedBox(width: 8),
                        if (filter.selectedGenres.isNotEmpty) ...[
                          ChoiceChip(
                            label: Text(
                              filter.genreMatchMode == GenreMatchMode.and
                                  ? 'AND'
                                  : 'OR',
                            ),
                            selected: true,
                            tooltip: s.genreMatchModeLabel,
                            onSelected: (_) {
                              final nextMode =
                                  filter.genreMatchMode == GenreMatchMode.or
                                  ? GenreMatchMode.and
                                  : GenreMatchMode.or;
                              widget.viewModel.updateFilter(
                                widget.type,
                                filter.copyWith(genreMatchMode: nextMode),
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            onPressed: () {
                              widget.viewModel.updateFilter(
                                widget.type,
                                filter.copyWith(selectedGenres: {}),
                              );
                            },
                            icon: const Icon(Icons.clear_rounded, size: 16),
                            label: Text(s.reset),
                          ),
                        ],
                      ],
                    ),
                    if (!_genresExpanded && filter.selectedGenres.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: filter.selectedGenres.map((id) {
                            return InputChip(
                              label: Text(
                                LibraryGenres.labelFor(
                                  id,
                                  languageCode: widget.settings.languageCode,
                                ),
                              ),
                              onDeleted: () {
                                final next = Set<String>.from(
                                  filter.selectedGenres,
                                )..remove(id);
                                widget.viewModel.updateFilter(
                                  widget.type,
                                  filter.copyWith(selectedGenres: next),
                                );
                              },
                            );
                          }).toList(),
                        ),
                      ),
                    if (_genresExpanded)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest.withValues(
                            alpha: 0.4,
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  s.genreMatchModeLabel,
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                                SegmentedButton<GenreMatchMode>(
                                  segments: [
                                    ButtonSegment(
                                      value: GenreMatchMode.or,
                                      label: Text(s.matchOr),
                                    ),
                                    ButtonSegment(
                                      value: GenreMatchMode.and,
                                      label: Text(s.matchAnd),
                                    ),
                                  ],
                                  selected: {filter.genreMatchMode},
                                  onSelectionChanged: (sel) {
                                    widget.viewModel.updateFilter(
                                      widget.type,
                                      filter.copyWith(
                                        genreMatchMode: sel.first,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ChoiceChip(
                                  label: Text(s.all),
                                  selected: filter.selectedGenres.isEmpty,
                                  onSelected: (_) {
                                    widget.viewModel.updateFilter(
                                      widget.type,
                                      filter.copyWith(selectedGenres: {}),
                                    );
                                  },
                                ),
                                ...LibraryGenres.all.map((genre) {
                                  final selected = filter.selectedGenres
                                      .contains(genre.id);
                                  return FilterChip(
                                    label: Text(
                                      LibraryGenres.labelFor(
                                        genre.id,
                                        languageCode:
                                            widget.settings.languageCode,
                                      ),
                                    ),
                                    selected: selected,
                                    selectedColor: genre.isAdult
                                        ? Colors.redAccent.withValues(
                                            alpha: 0.25,
                                          )
                                        : null,
                                    onSelected: (val) {
                                      final next = Set<String>.from(
                                        filter.selectedGenres,
                                      );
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
                                  );
                                }),
                              ],
                            ),
                          ],
                        ),
                      ),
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
                            ? s.noMatchingResults
                            : (widget.type == MediaType.game
                                  ? s.emptyGames
                                  : s.emptyAnime),
                        subtitle: filter.hasActiveFilters
                            ? s.tryChangingFilters
                            : s.startAdding,
                        actionLabel: filter.hasActiveFilters
                            ? s.resetFilters
                            : s.addNewItem,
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
