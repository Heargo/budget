import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Key of the drag handle of the row of [id] in a reorder list.
Key reorderHandle(String id) => Key('reorder.handle.$id');

/// Drags the handle of [movedId] onto the handle of [targetId] (long press
/// first, so it works with an immediate or a delayed drag listener).
Future<void> dragHandleOnto(
  WidgetTester tester,
  String movedId,
  String targetId,
) async {
  final from = tester.getCenter(find.byKey(reorderHandle(movedId)));
  final to = tester.getCenter(find.byKey(reorderHandle(targetId)));
  final gesture = await tester.startGesture(from);
  await tester.pump(const Duration(milliseconds: 600));
  final delta = to - from;
  const steps = 10;
  for (var i = 1; i <= steps; i++) {
    await gesture.moveBy(delta / steps.toDouble());
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pump(const Duration(milliseconds: 200));
  await gesture.up();
  await tester.pumpAndSettle();
}

/// The texts of [labels] found on screen, sorted top to bottom (then left to
/// right) by position.
List<String> onScreenOrder(WidgetTester tester, List<String> labels) {
  final positions = <String, Offset>{
    for (final l in labels) l: tester.getTopLeft(find.text(l).first),
  };
  final sorted = [...labels]
    ..sort((a, b) {
      final pa = positions[a]!;
      final pb = positions[b]!;
      final byY = pa.dy.compareTo(pb.dy);
      return byY != 0 ? byY : pa.dx.compareTo(pb.dx);
    });
  return sorted;
}

/// Same as [onScreenOrder] but left to right first (horizontal rows).
List<String> onScreenOrderHorizontal(WidgetTester tester, List<String> labels) {
  final positions = <String, Offset>{
    for (final l in labels) l: tester.getTopLeft(find.text(l).first),
  };
  final sorted = [...labels]
    ..sort((a, b) => positions[a]!.dx.compareTo(positions[b]!.dx));
  return sorted;
}

/// Order of [labels] in a grid filled column by column (the Ajout category
/// grid: two rows, scrolling sideways): by column, then top to bottom.
/// Uses centers, since labels are centered in their tiles.
List<String> onScreenOrderByColumn(WidgetTester tester, List<String> labels) {
  final positions = <String, Offset>{
    for (final l in labels) l: tester.getCenter(find.text(l).first),
  };
  final sorted = [...labels]
    ..sort((a, b) {
      final pa = positions[a]!;
      final pb = positions[b]!;
      final byX = pa.dx.round().compareTo(pb.dx.round());
      return byX != 0 ? byX : pa.dy.compareTo(pb.dy);
    });
  return sorted;
}
