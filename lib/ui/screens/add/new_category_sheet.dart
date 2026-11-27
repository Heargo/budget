import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/categories.dart';
import '../../../domain/model/category.dart';
import '../../../domain/model/color_ref.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/bottom_sheet_scaffold.dart';
import '../../widgets/category_icons.dart';

/// Opens the "Nouvelle catégorie" sheet; resolves to the created category,
/// or null when dismissed. [initialType] preselects Dépense or Revenu.
Future<Category?> showNewCategorySheet(
  BuildContext context, {
  CategoryType initialType = CategoryType.expense,
}) => showModalBottomSheet<Category>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => _NewCategorySheet(initialType: initialType),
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
  const _NewCategorySheet({required this.initialType});

  final CategoryType initialType;

  @override
  ConsumerState<_NewCategorySheet> createState() => _NewCategorySheetState();
}

class _NewCategorySheetState extends ConsumerState<_NewCategorySheet> {
  final _name = TextEditingController();
  final _budget = TextEditingController();
  late CategoryType _type = widget.initialType;
  String _iconId = categoryIconChoices.first;
  ColorRef _color = const ColorRef.palette(0);
  int? _customArgb;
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
      final category = await createCategory(
        ref.read(useCaseRefProvider),
        type: _type,
        name: _name.text,
        iconId: _iconId,
        colorRef: _color,
        monthlyBudget: _budget.text,
      );
      navigator.pop(category);
    } finally {
      _creating = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final sectionStyle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: p.textSecondary,
    );
    return BottomSheetScaffold(
      title: l10n.newCategoryTitle,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TypeSegment(
              labels: [l10n.segmentExpense, l10n.segmentIncome],
              selected: _type.index,
              onSelect: (i) => setState(() => _type = CategoryType.values[i]),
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
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _create,
                child: Text(
                  l10n.createCategoryButton,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

InputDecoration fieldDecoration(Palette p, String label) => InputDecoration(
  labelText: label,
  filled: true,
  fillColor: p.card,
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide.none,
  ),
);

class TypeSegment extends StatelessWidget {
  const TypeSegment({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(i),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? p.ink : null,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: i == selected ? p.card : p.ink,
                    ),
                  ),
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
          height: 36,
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
    );
    final customSelected = selected.argb != null;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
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

/// Parses `#RRGGBB` / `RRGGBB` to an opaque ARGB value; null if invalid.
int? parseHexColor(String input) {
  final hex = input.trim().replaceFirst('#', '');
  if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)) return null;
  return 0xFF000000 | int.parse(hex, radix: 16);
}

class CustomColorDialog extends StatefulWidget {
  const CustomColorDialog({super.key, this.initial});

  final int? initial;

  @override
  State<CustomColorDialog> createState() => CustomColorDialogState();
}

class CustomColorDialogState extends State<CustomColorDialog> {
  late final _code = TextEditingController(
    text: widget.initial == null
        ? ''
        : '#${(widget.initial! & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
  );

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final argb = parseHexColor(_code.text);
    return AlertDialog(
      title: Text(l10n.customColorTooltip),
      content: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: argb == null ? null : Color(argb),
              border: Border.all(color: context.palette.textSecondary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _code,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: l10n.colorCodeLabel,
                hintText: '#FF8800',
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancelButton),
        ),
        TextButton(
          onPressed: argb == null
              ? null
              : () => Navigator.of(context).pop(argb),
          child: Text(l10n.okButton),
        ),
      ],
    );
  }
}
