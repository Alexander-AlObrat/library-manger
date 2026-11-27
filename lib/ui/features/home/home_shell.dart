import 'package:flutter/material.dart';

import '../../../domain/models/media_enums.dart';
import '../../../domain/models/media_item.dart';
import '../../core/l10n/app_strings.dart';
import '../item_detail/views/item_detail_page.dart';
import '../item_form/views/item_form_page.dart';
import '../library/view_models/library_view_model.dart';
import '../library/views/media_list_page.dart';
import '../settings/view_models/settings_view_model.dart';
import '../settings/views/settings_page.dart';

/// Adaptive root shell separating Games, Anime, and Settings.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.libraryViewModel,
    required this.settingsViewModel,
  });

  final LibraryViewModel libraryViewModel;
  final SettingsViewModel settingsViewModel;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  Future<void> _openAddItem(MediaType defaultType) async {
    final added = await Navigator.push<LibraryItem>(
      context,
      MaterialPageRoute(
        builder: (_) => ItemFormPage(initialType: defaultType),
      ),
    );
    if (added != null) {
      await widget.libraryViewModel.loadAll(showSkeleton: false);
    }
  }

  Future<void> _openItemDetail(LibraryItem item) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ItemDetailPage(
          itemId: item.id,
          settingsViewModel: widget.settingsViewModel,
          onChanged: () => widget.libraryViewModel.loadAll(showSkeleton: false),
          onGenreSelected: (genreId) {
            final currentFilter = widget.libraryViewModel.filterFor(item.type);
            widget.libraryViewModel.updateFilter(
              item.type,
              currentFilter.copyWith(selectedGenres: {genreId}),
            );
            setState(() {
              _selectedIndex = item.type == MediaType.game ? 0 : 1;
            });
          },
        ),
      ),
    );
    await widget.libraryViewModel.loadAll(showSkeleton: false);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settingsViewModel,
      builder: (context, _) {
        final settings = widget.settingsViewModel.settings;
        final s = AppStrings(settings.languageCode);
        final pages = [
          MediaListPage(
            type: MediaType.game,
            viewModel: widget.libraryViewModel,
            settings: settings,
            onAddItem: () => _openAddItem(MediaType.game),
            onOpenItem: _openItemDetail,
          ),
          MediaListPage(
            type: MediaType.anime,
            viewModel: widget.libraryViewModel,
            settings: settings,
            onAddItem: () => _openAddItem(MediaType.anime),
            onOpenItem: _openItemDetail,
          ),
          SettingsPage(
            settingsViewModel: widget.settingsViewModel,
            libraryViewModel: widget.libraryViewModel,
          ),
        ];

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 760;
            final showFab = _selectedIndex < 2;
            final fabType = _selectedIndex == 0
                ? MediaType.game
                : MediaType.anime;

            if (isWide) {
              return Scaffold(
                body: Row(
                  children: [
                    NavigationRail(
                      selectedIndex: _selectedIndex,
                      onDestinationSelected: (idx) =>
                          setState(() => _selectedIndex = idx),
                      labelType: NavigationRailLabelType.all,
                      leading: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: FloatingActionButton(
                          heroTag: 'rail_add_fab',
                          tooltip: s.addItem,
                          onPressed: () => _openAddItem(fabType),
                          child: const Icon(Icons.add_rounded),
                        ),
                      ),
                      destinations: [
                        NavigationRailDestination(
                          icon: const Icon(Icons.sports_esports_outlined),
                          selectedIcon: const Icon(Icons.sports_esports_rounded),
                          label: Text(s.navGames),
                        ),
                        NavigationRailDestination(
                          icon: const Icon(Icons.movie_filter_outlined),
                          selectedIcon: const Icon(Icons.movie_filter_rounded),
                          label: Text(s.navAnime),
                        ),
                        NavigationRailDestination(
                          icon: const Icon(Icons.settings_outlined),
                          selectedIcon: const Icon(Icons.settings_rounded),
                          label: Text(s.navSettings),
                        ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: IndexedStack(
                        index: _selectedIndex,
                        children: pages,
                      ),
                    ),
                  ],
                ),
              );
            }

            return Scaffold(
              body: IndexedStack(
                index: _selectedIndex,
                children: pages,
              ),
              floatingActionButton: showFab
                  ? FloatingActionButton.extended(
                      onPressed: () => _openAddItem(fabType),
                      icon: const Icon(Icons.add_rounded),
                      label: Text(
                        fabType == MediaType.game ? s.addGame : s.addAnime,
                      ),
                    )
                  : null,
              bottomNavigationBar: NavigationBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (idx) =>
                    setState(() => _selectedIndex = idx),
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Icons.sports_esports_outlined),
                    selectedIcon: const Icon(Icons.sports_esports_rounded),
                    label: s.navGames,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.movie_filter_outlined),
                    selectedIcon: const Icon(Icons.movie_filter_rounded),
                    label: s.navAnime,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.settings_outlined),
                    selectedIcon: const Icon(Icons.settings_rounded),
                    label: s.navSettings,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
