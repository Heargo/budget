# Toasts ancrés en haut, au style de l'app

Status: resolved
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

- [x] Supprimer une habitude (Statistiques › Saison) montre en haut de l'écran « Habitude « … » supprimée » avec « Annuler » ; « Annuler » la rétablit et ferme le toast.
- [x] Enregistrer une dépense sans montant montre en haut un toast d'avertissement « Saisissez un montant », au-dessus du clavier ouvert.
- [x] Le toast est sous la barre d'état (encart haut respecté) et ne couvre pas la barre de navigation du bas.
- [x] Il disparaît seul (2,6 s ; 4,5 s avec une action) ; un second toast remplace le premier ; un glissement vers le haut le ferme.
- [x] Il est annoncé (live region) ; l'action est un bouton ≥ 44 dp.
- [x] `grep -rn SnackBar lib/` ne trouve rien.
- [x] E2E : supprimer une habitude, voir le toast en haut, « Annuler » la rétablit.

## Baseline

`just test-summary` : 882 tests, All tests passed! (après U13)

## Seams

- **Widget `showAppToast` en test widget** (dans un `MaterialApp` de test via `pumpApp`) par `Key('toast')`, `Key('toast.action')`, textes et `Semantics` : position en haut (sous l'encart haut + 16, `MediaQuery.viewPadding` simulé), au-dessus du contenu ; disparition après 2,6 s (4,5 s avec action) avec `tester.pump(duration)` ; remplacement par un second toast ; fermeture par l'action et par un glissement vers le haut ; live region ; action ≥ 44 dp ; sorte succès / avertissement exposée (icône ou `Semantics`). Rate les couleurs et l'animation : vérifiées par capture contre la maquette.
- **Écrans en test widget** (`pumpApp`, `DemoData`) : supprimer une habitude (Statistiques › Saison, base avec historique) montre le toast en haut avec « Annuler » qui la rétablit ; Enregistrer sans montant (Ajout) montre l'avertissement « Saisissez un montant » ; plus aucun `SnackBar` (tests existants `delete_habit_test.dart`, `edit_category_test.dart` mis à jour).
- **E2E** : supprimer une habitude, voir le toast en haut, « Annuler » la rétablit.

## Red

- Fichiers de test : `test/ui/widgets/app_toast_test.dart` (nouveau), `test/ui/screens/add/add_screen_test.dart`, `test/ui/screens/stats/delete_habit_test.dart`, `test/ui/screens/settings/edit_category_test.dart`, `integration_test/delete_habit_test.dart` (modifiés)
- Lancer : `timeout 120 flutter test test/ui/widgets/app_toast_test.dart test/ui/screens/add/add_screen_test.dart test/ui/screens/stats/delete_habit_test.dart test/ui/screens/settings/edit_category_test.dart` ; E2E : `just e2e-file delete_habit`
- En échec : 
  - `app_toast_test.dart` (9 tests, fichier non compilable) — `package:budget/ui/widgets/app_toast.dart`, `showAppToast` et `AppToastKind` n'existent pas.
  - `add_screen_test` « saving with an empty amount shows a warning toast at the top » — pas de `Key('toast')` (SnackBar).
  - `delete_habit_test` : « confirming deletes… », « "Annuler" … enabled », « "Annuler" … disabled » — pas de `Key('toast')` ni `Key('toast.action')`.
  - `edit_category_test` « changing the type of Courses is refused with a message » — pas de `Key('toast')`.
  - E2E `delete_habit_test` — pas de toast en haut ni d'action `toast.action`.
- Aucun `SnackBar` ne reste dans `test/` ni `integration_test/` hors les assertions `findsNothing`. `just lint` ne signale que le symbole manquant `app_toast.dart`.

## Green

- Fichiers : lib/ui/widgets/app_toast.dart (nouveau), lib/ui/widgets/habit_actions.dart, lib/ui/widgets/new_category_sheet.dart, lib/ui/screens/add/add_screen.dart, lib/ui/screens/settings/{export_backup,restore_backup,import_spreadsheet}_sheet.dart
- Changement : `showAppToast` / `AppToastKind` dans l'Overlay racine (entrée glissée + fondu, minuteur annulé au dispose, remplacement par retrait de l'entrée précédente, glissement vers le haut via Listener). Les 12 occurrences de SnackBar de `lib/` sont remplacées (avertissement pour les refus de saisie et le type verrouillé, succès ailleurs). Le toast laisse passer les touchers hors action (fond non captant), sinon les tests d'import ne pouvaient plus toucher « Réglages ».
- Suite : 892 réussis, 0 échoué (baseline 882, +10 tests). Lint propre ; aucun fichier de test modifié hors index ; `grep -rn SnackBar lib/` vide.
- Questions ouvertes : « nom manquant » (new_category_sheet) n'existe pas dans le code, seul le refus de type verrouillé y affichait un SnackBar ; E2E et capture contre la maquette non lancés.

### Correctifs après capture et review

- Texte : `DefaultTextStyle` pris du thème (plus de police de repli), action 12 / w700.
- Sémantique : `Semantics(liveRegion, container, label: message)` ; badge et texte exclus de l'arbre sémantique (`_Inert`), l'action reste un bouton.
- Robustesse : retrait de l'entrée précédente seulement si `entry.mounted`, `_runAction` ignoré pendant la fermeture, `CurvedAnimation` et tween en champs du State, libérés au dispose.
- Suite : 892 réussis, 0 échoué ; lint propre.

## Review

- Verdict : ship.
- Défaut trouvé en capture et corrigé : le texte du toast s'affichait dans une police de repli. L'`OverlayEntry` n'avait pas de `DefaultTextStyle` du thème au-dessus de lui.
- Consider traités :
  - TalkBack : la région live porte maintenant le message (`container`, `label`) ;
  - pas de `remove()` sur une entrée orpheline ;
  - un toucher sur l'action est ignoré pendant la fermeture ;
  - animations construites une seule fois et libérées.
- Consider laissés : un glissement commencé sur le toast fait aussi défiler la liste en dessous (le fond laisse passer les touchers, pour ne pas bloquer l'écran) ; le test de live region est lourd à lire.

## Answer

- `showAppToast` (`lib/ui/widgets/app_toast.dart`), deux sortes `AppToastKind` :
  - présentation : toast affiché dans l'Overlay racine, en haut (encart haut + 16, marges 16) ; carte blanche de rayon 20 avec ombre douce ; pastille `a2` avec coche (succès) ou `a3` avec « ! » (avertissement) ; texte 13 / w500 ; action « Annuler » en pilule `soft` ≥ 44 dp ;
  - comportement : glissement et fondu à l'entrée (sans glissement si `disableAnimations`) ; durée de 2,6 s, ou 4,5 s avec une action ; un nouveau toast remplace l'ancien ; un glissement vers le haut le ferme ; live region annoncée.
- Les 12 `SnackBar` de `lib/` sont remplacés :
  - avertissement : montant manquant, deux comptes requis, opération verrouillée, type de catégorie verrouillé ;
  - succès : tous les autres cas.
  - Le cas « nom de catégorie manquant » prévu par le ticket n'existe pas dans le code.
- Vérifié :
  - `just test-summary` : 892 réussis (baseline 882) ;
  - lint propre ;
  - `just e2e-summary` : 40 réussis, après correction d'un test fragile hors ticket (`home_test.dart` : attente du calcul asynchrone de la prévision avant de la vérifier, comme les autres E2E sur l'historique) ;
  - captures Pastel (succès avec « Annuler », avertissement) comparées à la maquette. Pas de capture Océan : le script de capture échoue au retour depuis l'écran Ajout.
