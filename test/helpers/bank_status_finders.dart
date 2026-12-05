import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The `Semantics` widget carrying exactly [label].
Finder semanticsLabel(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label,
);

/// Any `Semantics` whose label starts with [prefix].
Finder semanticsStarting(String prefix) => find.byWidgetPredicate(
  (w) => w is Semantics && (w.properties.label ?? '').startsWith(prefix),
);

const linkedPrefix = 'Liée à la banque · ';
const pendingLabel = 'En attente de la banque';
const absentLabel = 'Introuvable à la banque';
