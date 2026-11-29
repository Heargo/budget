# Toasts ancrés en haut, au style de l'app

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Toasts en haut)

## À faire

- `lib/ui/widgets/app_toast.dart` : `showAppToast(BuildContext context, String message, {AppToastKind kind = AppToastKind.success, String? actionLabel, VoidCallback? onAction})`, affiché dans l'`Overlay` racine, en haut (encart système haut + 16, marges 16). Carte blanche (`palette.card`), rayon 20, ombre douce, hauteur ≥ 56 ; pastille 28 (`a2` + coche en succès, `a3` + « ! » en avertissement) ; texte `ink` 13 / w500, 2 lignes max ; action en pilule `palette.soft`, cible ≥ 44 dp, `Key('toast.action')`. Racine `Key('toast')`.
- Comportement : glisse du haut + fondu à l'entrée (220 ms, pas de glissement si `MediaQuery.disableAnimations`) ; disparaît après 2,6 s, ou 4,5 s avec une action ; toucher l'action l'exécute et ferme le toast ; un glissement vers le haut le ferme ; un nouveau toast remplace l'ancien. `Semantics(liveRegion: true)`.
- Remplacer tous les `showSnackBar` de `lib/` (9 appels) par `showAppToast` :
  - avertissement : `add_screen.dart` (montant manquant, opération verrouillée, et les autres refus de saisie), `new_category_sheet.dart` (nom manquant) ;
  - succès : `add_screen.dart` (message d'enregistrement), `habit_actions.dart` (habitude supprimée + « Annuler »), `export_backup_sheet.dart`, `restore_backup_sheet.dart`, `import_spreadsheet_sheet.dart` (un échec de restauration ou d'import reste un avertissement).
- Plus aucun `SnackBar` dans `lib/` ; mettre à jour `test/ui/screens/stats/delete_habit_test.dart` et `test/ui/screens/settings/edit_category_test.dart` qui en cherchent.
- Vérifier visuellement contre la maquette (toast succès avec « Annuler », toast avertissement), palettes Pastel et Océan.

## Critères d'acceptation

- [ ] Supprimer une habitude (Statistiques › Saison) montre en haut de l'écran « Habitude « … » supprimée » avec « Annuler » ; « Annuler » la rétablit et ferme le toast.
- [ ] Enregistrer une dépense sans montant montre en haut un toast d'avertissement « Saisissez un montant », au-dessus du clavier ouvert.
- [ ] Le toast est sous la barre d'état (encart haut respecté) et ne couvre pas la barre de navigation du bas.
- [ ] Il disparaît seul (2,6 s ; 4,5 s avec une action) ; un second toast remplace le premier ; un glissement vers le haut le ferme.
- [ ] Il est annoncé (live region) ; l'action est un bouton ≥ 44 dp.
- [ ] `grep -rn SnackBar lib/` ne trouve rien.
- [ ] E2E : supprimer une habitude, voir le toast en haut, « Annuler » la rétablit.
