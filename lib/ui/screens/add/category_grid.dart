import 'package:material_ui/material_ui.dart';

import '../../../domain/model/category.dart';
import '../../theme/palettes.dart';
import '../../widgets/category_icons.dart';

class CategoryGrid extends StatelessWidget {
  const CategoryGrid({
    super.key,
    required this.categories,
    required this.selected,
    required this.onSelect,
  });

  static const _tile = 58.0;

  final List<Category> categories;
  final Category? selected;
  final ValueChanged<Category> onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Mockup: two 58 px rows, four tiles across the width, 6 px gaps;
        // more categories scroll horizontally.
        const gap = 6.0;
        final width = (constraints.maxWidth - 3 * gap) / 4;
        return SizedBox(
          height: 2 * _tile + gap,
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            itemCount: categories.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisExtent: width,
              mainAxisSpacing: gap,
              crossAxisSpacing: gap,
            ),
            itemBuilder: (context, i) => CategoryTile(
              category: categories[i],
              selected: categories[i].id == selected?.id,
              onTap: () => onSelect(categories[i]),
            ),
          ),
        );
      },
    );
  }
}

class CategoryTile extends StatelessWidget {
  const CategoryTile({
    super.key,
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // Mockup: pastel tile in the category colour, white dot with the icon
    // (ink when selected), 2 px ink border when selected.
    return Material(
      color: p.resolve(category.colorRef),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? p.ink : Colors.transparent,
          width: 2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: selected ? p.ink : p.card,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  categoryIcon(category.iconId),
                  size: 14,
                  color: selected ? p.card : p.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: p.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
