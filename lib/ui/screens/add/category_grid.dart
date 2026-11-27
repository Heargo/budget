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
        // 4 columns fill the width; more categories scroll horizontally.
        final gap = ((constraints.maxWidth - 4 * _tile) / 3).clamp(
          8.0,
          double.infinity,
        );
        return SizedBox(
          height: 2 * _tile + 8,
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            itemCount: categories.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisExtent: _tile,
              mainAxisSpacing: gap,
              crossAxisSpacing: 8,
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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? p.ink : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: selected ? p.ink : p.resolve(category.colorRef),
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
              style: TextStyle(fontSize: 10, color: p.ink),
            ),
          ],
        ),
      ),
    );
  }
}
