import 'package:material_ui/material_ui.dart';

import '../../../domain/model/category.dart';
import '../../../l10n/app_localizations.dart';
import '../../widgets/bottom_sheet_scaffold.dart';
import '../../widgets/category_grid.dart';

/// Opens the category sheet; resolves to the chosen category, if any.
Future<Category?> showGapCategorySheet(
  BuildContext context, {
  required List<Category> categories,
  required Category? selected,
}) => showModalBottomSheet<Category>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (context) => BottomSheetScaffold(
    title: AppLocalizations.of(context).gapCategorySheetTitle,
    child: CategoryGrid(
      categories: categories,
      selected: selected,
      onSelect: (c) => Navigator.of(context).pop(c),
    ),
  ),
);
