import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:app/ui/widgets/pixel_pressable.dart';
import 'package:material_ui/material_ui.dart';

/// One entry of a [PixelTabBar].
@immutable
class PixelTab {
  const new({required this.id, required this.label, required this.icon});

  /// Stable name: the tab's key is `tab-<id>`.
  final String id;
  final String label;

  /// A pixel icon name.
  final String icon;
}

/// The bar of destinations along the bottom of the office: a wooden shelf
/// of icon buttons. Tabs open sheets, so none stays selected.
class PixelTabBar extends StatelessWidget {
  const new({required this.tabs, required this.onSelected, super.key});

  final List<PixelTab> tabs;
  final ValueChanged<PixelTab> onSelected;

  @override
  Widget build(BuildContext context) => PixelPanel(
    style: PixelBoxStyle.wood,
    padding: const EdgeInsets.symmetric(horizontal: Space.xs),
    child: Row(
      children: [
        for (final tab in tabs)
          Expanded(
            child: _TabButton(tab: tab, onTap: () => onSelected(tab)),
          ),
      ],
    ),
  );
}

class _TabButton extends StatelessWidget {
  const new({required this.tab, required this.onTap});

  final PixelTab tab;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: tab.label,
    excludeSemantics: true,
    onTap: onTap,
    child: PixelPressable(
      key: Key('tab-${tab.id}'),
      onTap: onTap,
      builder: (context, {required pressed}) => Opacity(
        opacity: pressed ? 0.7 : 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PixelIcon(tab.icon),
              Text(
                tab.label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GameText.labelSmall.copyWith(color: Palette.paper),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
