import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/accounts.dart';
import '../../domain/model/joint_people.dart';
import '../../l10n/app_localizations.dart';
import '../theme/palettes.dart';

/// [name], or « Moi » / « L'autre » when it is empty.
String shownPersonName(
  AppLocalizations l10n,
  String name, {
  required bool isMe,
}) => name.isNotEmpty ? name : (isMe ? l10n.personMe : l10n.personOther);

/// The initial of a person on a round background.
class PersonDot extends StatelessWidget {
  const PersonDot({
    super.key,
    required this.name,
    required this.color,
    this.size = 28,
    this.border,
  });

  final String name;
  final Color color;
  final double size;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: border,
      ),
      child: Text(
        name.characters.first.toUpperCase(),
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: size < 24 ? 9 : 12,
          height: 1,
          fontWeight: FontWeight.w700,
          color: context.palette.card,
        ),
      ),
    );
  }
}

/// [child] (a category icon) with the badge of who made the operation; bare
/// when nobody is known or the mode is off.
class DoneByBadge extends ConsumerWidget {
  const DoneByBadge({super.key, required this.personId, required this.child});

  final String? personId;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final person = ref.watch(doneByProvider)[personId];
    if (person == null) return child;
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final name = shownPersonName(l10n, person.name, isMe: person.isMe);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          right: -5,
          bottom: -4,
          child: Semantics(
            image: true,
            label: l10n.doneBySemantics(name),
            child: ExcludeSemantics(
              child: PersonDot(
                name: name,
                color: person.isMe ? p.ink : p.accent,
                size: 20,
                border: Border.all(color: p.card, width: 2),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// « Fait par », under the amount: one choice per person.
class DoneByPicker extends StatelessWidget {
  const DoneByPicker({
    super.key,
    required this.persons,
    required this.selected,
    required this.onSelect,
  });

  final JointPeople persons;

  /// Null when the person is still to be set.
  final String? selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    // « Moi » first.
    final ordered = [
      ...persons.people.where((x) => x.id == persons.me),
      ...persons.people.where((x) => x.id != persons.me),
    ];
    // The choices go under the title when both do not fit beside it.
    return SizedBox(
      key: const Key('add.who'),
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.doneByTitle,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.ink,
                ),
              ),
              if (!persons.people.any((x) => x.id == selected))
                Text(
                  l10n.doneByUnset,
                  style: TextStyle(fontSize: 10, color: p.textSecondary),
                ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final person in ordered)
                _Choice(
                  key: Key(
                    person.id == persons.me ? 'add.who.me' : 'add.who.other',
                  ),
                  name: shownPersonName(
                    l10n,
                    person.name,
                    isMe: person.id == persons.me,
                  ),
                  color: person.id == persons.me ? p.ink : p.accent,
                  selected: person.id == selected,
                  onTap: () => onSelect(person.id),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.name,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(
            minHeight: 48,
            maxWidth: MediaQuery.textScalerOf(context).scale(130),
          ),
          padding: const EdgeInsets.only(left: 8, right: 16),
          decoration: BoxDecoration(
            color: selected ? p.a2 : p.bg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: selected ? p.ink : Colors.transparent,
              width: 2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: PersonDot(name: name, color: color),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
