import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'bottom_bar.dart' show SearchSuggestion;

/// Window width from which the web version shows the centred dock instead of
/// the full-width bottom bar and star panel used on phones.
const double kDesktopDockBreakpoint = 900;

/// Widest the dock gets; it is centred at the bottom of the window.
const double kDesktopDockMaxWidth = 760;

const Color _dockSurface = Color(0xF50F172A);
const double _dockRadius = 14;

BoxDecoration _dockDecoration() {
  return BoxDecoration(
    color: _dockSurface,
    borderRadius: BorderRadius.circular(_dockRadius),
    border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.35),
        blurRadius: 24,
        offset: const Offset(0, 8),
      ),
    ],
  );
}

/// Search field and main controls for wide windows: one compact row, with the
/// search suggestions opening above it.
class DesktopDockBar extends StatelessWidget {
  final bool atmosphereEnabled;
  final bool gyroscopeEnabled;
  final bool gyroscopeAvailable;
  final TextEditingController searchController;
  final VoidCallback onAtmosphereTap;
  final VoidCallback onGyroscopeTap;
  final VoidCallback onSearchTap;
  final ValueChanged<String> onSearchSubmitted;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback onHamburgerTap;
  final VoidCallback? onScanTap;
  final List<SearchSuggestion> searchSuggestions;
  final ValueChanged<SearchSuggestion>? onSuggestionTap;
  final bool isSearching;

  const DesktopDockBar({
    super.key,
    required this.atmosphereEnabled,
    required this.gyroscopeEnabled,
    required this.gyroscopeAvailable,
    required this.searchController,
    required this.onAtmosphereTap,
    required this.onGyroscopeTap,
    required this.onSearchTap,
    required this.onSearchSubmitted,
    this.onSearchChanged,
    required this.onHamburgerTap,
    this.onScanTap,
    this.searchSuggestions = const [],
    this.onSuggestionTap,
    this.isSearching = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (searchSuggestions.isNotEmpty) ...[
          _DockSuggestions(
            suggestions: searchSuggestions,
            onSuggestionTap: onSuggestionTap,
          ),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            Expanded(child: _buildSearchField(context, l10n)),
            const SizedBox(width: 10),
            Container(
              decoration: _dockDecoration(),
              clipBehavior: Clip.antiAlias,
              child: Material(
                type: MaterialType.transparency,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _DockIconButton(
                      icon: Icons.wb_sunny_outlined,
                      tooltip: l10n.atmosphereButton,
                      isActive: atmosphereEnabled,
                      onTap: onAtmosphereTap,
                    ),
                    const _DockDivider(),
                    _DockIconButton(
                      icon: Icons.screen_rotation,
                      tooltip: l10n.movementButton,
                      isActive: gyroscopeEnabled && gyroscopeAvailable,
                      onTap: gyroscopeAvailable ? onGyroscopeTap : null,
                    ),
                    if (onScanTap != null) ...[
                      const _DockDivider(),
                      _DockIconButton(
                        icon: Icons.document_scanner_outlined,
                        tooltip: l10n.scanCertificate,
                        isActive: true,
                        onTap: onScanTap,
                      ),
                    ],
                    const _DockDivider(),
                    _DockIconButton(
                      icon: Icons.menu,
                      tooltip: l10n.menu,
                      isActive: true,
                      onTap: onHamburgerTap,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchField(BuildContext context, AppLocalizations l10n) {
    return Container(
      height: 52,
      decoration: _dockDecoration(),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 10),
            child: Icon(
              Icons.search,
              color: Colors.white.withValues(alpha: 0.6),
              size: 22,
            ),
          ),
          Expanded(
            child: TextField(
              controller: searchController,
              cursorColor: Colors.white,
              style: const TextStyle(color: Colors.white, fontSize: 15),
              decoration: InputDecoration(
                hintText: l10n.searchPlaceholder,
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 15,
                ),
                border: InputBorder.none,
                isCollapsed: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onTap: onSearchTap,
              onChanged: onSearchChanged,
              onSubmitted: onSearchSubmitted,
            ),
          ),
          if (isSearching)
            const Padding(
              padding: EdgeInsets.only(left: 8, right: 16),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(Colors.white70),
                ),
              ),
            )
          else if (searchController.text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: IconButton(
                icon: Icon(
                  Icons.clear,
                  color: Colors.white.withValues(alpha: 0.7),
                  size: 20,
                ),
                onPressed: () {
                  searchController.clear();
                  onSearchChanged?.call('');
                },
              ),
            )
          else
            const SizedBox(width: 16),
        ],
      ),
    );
  }
}

class _DockDivider extends StatelessWidget {
  const _DockDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 50,
      color: Colors.white.withValues(alpha: 0.1),
    );
  }
}

class _DockIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool isActive;
  final VoidCallback? onTap;

  const _DockIconButton({
    required this.icon,
    required this.tooltip,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final color = !enabled
        ? Colors.white.withValues(alpha: 0.25)
        : isActive
            ? Colors.white
            : Colors.white.withValues(alpha: 0.5);

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 50,
          height: 50,
          child: Icon(icon, color: color, size: 22),
        ),
      ),
    );
  }
}

class _DockSuggestions extends StatelessWidget {
  final List<SearchSuggestion> suggestions;
  final ValueChanged<SearchSuggestion>? onSuggestionTap;

  const _DockSuggestions({
    required this.suggestions,
    this.onSuggestionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _dockDecoration(),
      clipBehavior: Clip.antiAlias,
      constraints: const BoxConstraints(maxHeight: 320),
      child: Material(
        type: MaterialType.transparency,
        child: ListView.builder(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 6),
          itemCount: suggestions.length,
          itemBuilder: (context, index) {
            final suggestion = suggestions[index];
            return InkWell(
              onTap: () => onSuggestionTap?.call(suggestion),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    Icon(
                      suggestion.icon,
                      color: suggestion.iconColor,
                      size: 22,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            suggestion.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (suggestion.subtitle != null)
                            Text(
                              suggestion.subtitle!,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.6),
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
