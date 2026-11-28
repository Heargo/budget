import 'package:material_ui/material_ui.dart';

import '../../../domain/model/category.dart';
import '../../theme/palettes.dart';
import '../../widgets/category_icons.dart';

class CategoryGrid extends StatefulWidget {
  const CategoryGrid({
    super.key,
    required this.categories,
    required this.selected,
    required this.onSelect,
  });

  static const _tile = 58.0;
  static const _gap = 6.0;

  final List<Category> categories;
  final Category? selected;
  final ValueChanged<Category> onSelect;

  @override
  State<CategoryGrid> createState() => _CategoryGridState();
}

class _CategoryGridState extends State<CategoryGrid> {
  final _controller = ScrollController();
  double _columnWidth = 0;
  double _viewport = 0;
  String? _revealId;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(CategoryGrid old) {
    super.didUpdateWidget(old);
    final selectedId = widget.selected?.id;
    if (selectedId != old.selected?.id) _revealId = selectedId;
    final id = _revealId;
    if (id == null) return;
    // Bring the newly selected tile into view (e.g. a category just created,
    // which may reach the list one frame after the selection).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      final index = widget.categories.indexWhere((c) => c.id == id);
      if (index < 0) return;
      _revealId = null;
      final start = (index ~/ 2) * (_columnWidth + CategoryGrid._gap);
      final end = start + _columnWidth;
      final pos = _controller.position;
      if (start < pos.pixels) {
        _controller.jumpTo(start.clamp(0, pos.maxScrollExtent));
      } else if (end > pos.pixels + _viewport) {
        _controller.jumpTo((end - _viewport).clamp(0, pos.maxScrollExtent));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Mockup: two 58 px rows, four tiles across the width, 6 px gaps;
        // more categories scroll horizontally.
        const gap = CategoryGrid._gap;
        final width = (constraints.maxWidth - 3 * gap) / 4;
        _columnWidth = width;
        _viewport = constraints.maxWidth;
        return SizedBox(
          height: 2 * CategoryGrid._tile + gap,
          child: GridView.builder(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            itemCount: widget.categories.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisExtent: width,
              mainAxisSpacing: gap,
              crossAxisSpacing: gap,
            ),
            itemBuilder: (context, i) => CategoryTile(
              category: widget.categories[i],
              selected: widget.categories[i].id == widget.selected?.id,
              onTap: () => widget.onSelect(widget.categories[i]),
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
