import 'package:material_ui/material_ui.dart';

import '../theme/palettes.dart';

InputDecoration fieldDecoration(Palette p, String label) => InputDecoration(
  labelText: label,
  filled: true,
  fillColor: p.card,
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide.none,
  ),
);
