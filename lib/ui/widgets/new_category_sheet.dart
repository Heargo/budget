import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/categories.dart';
import '../../domain/budget_error.dart';
import '../../domain/model/category.dart';
import '../../domain/model/color_ref.dart';
import '../../domain/money.dart';
import '../../l10n/app_localizations.dart';
import '../theme/palettes.dart';
import 'bottom_sheet_scaffold.dart';
import 'category_icons.dart';
import 'color_row.dart';
import 'custom_color_dialog.dart';
import 'field_decoration.dart';
import 'segmented_toggle.dart';

/// Opens the "Nouvelle catégorie" sheet; resolves to the created category,
/// or null when dismissed. [initialType] preselects Dépense or Revenu. With
/// [category], the sheet edits it (prefilled, with an Archiver button).
Future<Category?> showNewCategorySheet(
  BuildContext context, {
  CategoryType initialType = CategoryType.expense,
  Category? category,
}) => showModalBottomSheet<Category>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) =>
      _NewCategorySheet(initialType: initialType, existing: category),
);

String _iconLabel(AppLocalizations l10n, String id) => switch (id) {
  'courses' => l10n.categoryIcon_courses,
  'restaurant' => l10n.categoryIcon_restaurant,
  'transport' => l10n.categoryIcon_transport,
  'maison' => l10n.categoryIcon_maison,
  'vacances' => l10n.categoryIcon_vacances,
  'voyage' => l10n.categoryIcon_voyage,
  'cadeau' => l10n.categoryIcon_cadeau,
  'vetements' => l10n.categoryIcon_vetements,
  'energie' => l10n.categoryIcon_energie,
  'education' => l10n.categoryIcon_education,
  'travail' => l10n.categoryIcon_travail,
  _ => l10n.categoryIcon_loisirs,
};

class _NewCategorySheet extends ConsumerStatefulWidget {
  const _NewCategorySheet({required this.initialType, this.existing});

  final CategoryType initialType;
  final Category? existing;

  @override
  ConsumerState<_NewCategorySheet> createState() => _NewCategorySheetState();
}

class _NewCategorySheetState extends ConsumerState<_NewCategorySheet> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _budget = TextEditingController(
    text: switch (widget.existing?.monthlyBudget) {
      final b? => formatEuroInput(b.cents),
      null => '',
    },
  );
  late CategoryType _type = widget.existing?.type ?? widget.initialType;
  late String _iconId = widget.existing?.iconId ?? categoryIconChoices.first;
  late ColorRef _color = widget.existing?.colorRef ?? const ColorRef.palette(0);
  late int? _customArgb = widget.existing?.colorRef.argb;
  bool _nameMissing = false;
  bool _creating = false;

  @override
  void dispose() {
    _name.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _pickCustom() async {
    final argb = await showDialog<int>(
      context: context,
      builder: (_) => CustomColorDialog(initial: _customArgb),
    );
    if (argb == null) return;
    setState(() {
      _customArgb = argb;
      _color = ColorRef.custom(argb);
    });
  }

  Future<void> _create() async {
    if (_creating) return;
    if (_name.text.trim().isEmpty) {
      setState(() => _nameMissing = true);
      return;
    }
    _creating = true;
    final navigator = Navigator.of(context);
    try {
      final existing = widget.existing;
      final Category category;
      if (existing == null) {
        category = await createCategory(
          ref.read(useCaseRefProvider),
          type: _type,
          name: _name.text,
          iconId: _iconId,
          colorRef: _color,
          monthlyBudget: _budget.text,
        );
      } else {
        category = await updateCategory(
          ref.read(useCaseRefProvider),
          id: existing.id,
          type: _type,
          name: _name.text,
          iconId: _iconId,
          colorRef: _color,
          monthlyBudget: _budget.text,
        );
      }
      navigator.pop(category);
    } on CategoryTypeLocked {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).categoryTypeLocked),
        ),
      );
    } finally {
      _creating = false;
    }
  }

  Future<void> _archive() async {
    final existing = widget.existing;
    if (existing == null) return;
    final navigator = Navigator.of(context);
    await archiveCategory(ref.read(useCaseRefProvider), existing.id);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final editing = widget.existing != null;
    final sectionStyle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: p.textSecondary,
    );
    return BottomSheetScaffold(
      title: editing ? l10n.editCategoryTitle : l10n.newCategoryTitle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedToggle(
                    labels: [l10n.segmentExpense, l10n.segmentIncome],
                    selected: _type.index,
                    onSelect: (i) =>
                        setState(() => _type = CategoryType.values[i]),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) {
                      if (_nameMissing) setState(() => _nameMissing = false);
                    },
                    decoration: fieldDecoration(p, l10n.nameLabel),
                  ),
                  if (_nameMissing)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 4),
                      child: Text(
                        l10n.categoryNameRequired,
                        style: TextStyle(
                          fontSize: 12,
                          color: context.palette.negative,
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Text(l10n.iconSection, style: sectionStyle),
                  const SizedBox(height: 8),
                  _IconGrid(
                    selected: _iconId,
                    labelOf: (id) => _iconLabel(l10n, id),
                    onSelect: (id) => setState(() => _iconId = id),
                  ),
                  const SizedBox(height: 16),
                  Text(l10n.colorSection, style: sectionStyle),
                  const SizedBox(height: 8),
                  ColorRow(
                    selected: _color,
                    customArgb: _customArgb,
                    tooltipOf: l10n.colorTooltip,
                    customTooltip: l10n.customColorTooltip,
                    onSelect: (c) => setState(() => _color = c),
                    onCustom: _pickCustom,
                  ),
                  if (_type == CategoryType.expense) ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: _budget,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: fieldDecoration(
                        p,
                        l10n.monthlyBudgetLabel,
                      ).copyWith(suffixText: l10n.perMonthSuffix),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _create,
              child: Text(
                editing ? l10n.saveButton : l10n.createCategoryButton,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (editing)
            SizedBox(
              width: double.infinity,
              height: 48,
              child: TextButton(
                onPressed: _archive,
                child: Text(
                  l10n.archiveCategoryButton,
                  style: TextStyle(color: p.negative),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _IconGrid extends StatelessWidget {
  const _IconGrid({
    required this.selected,
    required this.labelOf,
    required this.onSelect,
  });

  final String selected;
  final String Function(String id) labelOf;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final id in categoryIconChoices)
          Tooltip(
            message: labelOf(id),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(id),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: id == selected ? p.ink : p.card,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  categoryIcon(id),
                  size: 20,
                  color: id == selected ? p.card : p.ink,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
