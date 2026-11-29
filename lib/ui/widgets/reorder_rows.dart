import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/palettes.dart';

/// A reorderable list (drag handle on the right of every row). [rowBuilder]
/// draws the row without its handle; [onReorder] gets the new order.
class ReorderRows<T> extends StatelessWidget {
  const ReorderRows({
    super.key,
    required this.items,
    required this.idOf,
    required this.rowBuilder,
    required this.onReorder,
  });

  final List<T> items;
  final String Function(T) idOf;
  final Widget Function(BuildContext context, T item) rowBuilder;
  final ValueChanged<List<T>> onReorder;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tooltip = AppLocalizations.of(context).reorderHandleTooltip;
    return ReorderableListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      onReorderItem: (oldIndex, newIndex) {
        final next = [...items];
        next.insert(newIndex, next.removeAt(oldIndex));
        onReorder(next);
      },
      children: [
        for (final (index, item) in items.indexed)
          Padding(
            key: ValueKey(idOf(item)),
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(child: rowBuilder(context, item)),
                ReorderableDragStartListener(
                  index: index,
                  // No Tooltip: its long press would compete with the drag.
                  child: Semantics(
                    label: tooltip,
                    child: SizedBox(
                      key: Key('reorder.handle.${idOf(item)}'),
                      width: 48,
                      height: 48,
                      child: Icon(Icons.drag_handle_rounded, color: p.ink),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
