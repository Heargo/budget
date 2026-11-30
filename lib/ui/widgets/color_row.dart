import 'package:material_ui/material_ui.dart';

import '../../domain/model/color_ref.dart';
import '../theme/palettes.dart';

class ColorRow extends StatelessWidget {
  const ColorRow({
    super.key,
    required this.selected,
    required this.customArgb,
    required this.tooltipOf,
    required this.customTooltip,
    required this.onSelect,
    required this.onCustom,
  });

  final ColorRef selected;
  final int? customArgb;
  final String Function(int n) tooltipOf;
  final String customTooltip;
  final ValueChanged<ColorRef> onSelect;
  final VoidCallback onCustom;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget pill({
      required String tooltip,
      required bool isSelected,
      required VoidCallback onTap,
      required BoxDecoration decoration,
    }) => Tooltip(
      message: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 36,
          height: 44,
          alignment: Alignment.center,
          child: Container(
            width: 34,
            height: 34,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? p.ink : Colors.transparent,
                width: 2,
              ),
            ),
            child: DecoratedBox(decoration: decoration),
          ),
        ),
      ),
    );
    final customSelected = selected.argb != null;
    return Wrap(
      spacing: 0,
      runSpacing: 0,
      children: [
        for (var i = 0; i < p.categoryColors.length; i++)
          pill(
            tooltip: tooltipOf(i + 1),
            isSelected: selected.paletteIndex == i,
            onTap: () => onSelect(ColorRef.palette(i)),
            decoration: BoxDecoration(
              color: p.categoryColors[i],
              shape: BoxShape.circle,
            ),
          ),
        pill(
          tooltip: customTooltip,
          isSelected: customSelected,
          onTap: onCustom,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: customArgb == null ? null : Color(customArgb!),
            gradient: customArgb == null
                ? const SweepGradient(
                    colors: [
                      Color(0xFFFF5F5F),
                      Color(0xFFFFC857),
                      Color(0xFF7BD88F),
                      Color(0xFF5FB4FF),
                      Color(0xFFB07CFF),
                      Color(0xFFFF5F5F),
                    ],
                  )
                : null,
          ),
        ),
      ],
    );
  }
}
