# Écran Réglages : palette et catégories

Status: resolved
Type: task
Blocked by: F02, S03
UI: oui

Spec: `../spec.md`

## Critères d'acceptation

- [x] Choisir Sunset change le fond de l'app (`#F6F2F0`) et survit à un redémarrage (conteneur recréé sur la même base).
- [x] Les groupes affichent « Dépenses · 8 » et « Revenus · 3 » avec `DemoData`.
- [x] « + Ajouter » du groupe Revenus ouvre la feuille avec le type Revenu.
- [x] Les interrupteurs de synchro et de biométrie sont persistés.
- [x] E2E : Réglages → Océan → retour accueil, le fond a changé (vérifié par la couleur exposée en `Semantics` de l'écran ou par une `Key`).

## Baseline

`just test-summary` (develop, après T04) : 283 passed, 0 failed. `just e2e-summary` : 14 passed (92 s).

## Seams

- **Réglages persistés** (provider / dépôt de `lib/application/` et `lib/data/` dans un `ProviderContainer`, base Drift en mémoire) : attrape la palette choisie et les interrupteurs (synchro quotidienne, synchro au lancement, verrouillage biométrique) relus à l'identique par un second conteneur sur la même base ; rate l'UI.
- **Écran Réglages** en test widget (`pumpApp`, démo) : attrape Sunset qui change le fond de l'app (`#F6F2F0`, exposé par une `Key`/`Semantics` documentée), les groupes « Dépenses · 8 » / « Revenus · 3 », « + Ajouter » de Revenus qui ouvre la feuille Nouvelle catégorie avec le type Revenu, les interrupteurs, la carte Accès bancaire « non configuré » ; rate l'effet réel de la synchro et de la biométrie (B01, B05).
- **E2E `integration_test/settings_test.dart`** : Réglages → Océan → retour à l'accueil, le fond a changé.

Hors ticket : toucher une pastille pour modifier ou archiver une catégorie (R02).

## Red

- Fichiers de test : `test/application/settings_test.dart`, `test/ui/screens/settings/settings_screen_test.dart`, `integration_test/settings_test.dart`
- Lancer : `flutter test test/application/settings_test.dart test/ui/screens/settings/settings_screen_test.dart` puis `just e2e-file settings`
- Contrat attendu (symboles et clés) : `lib/application/settings.dart` avec `dailySyncProvider`, `syncOnLaunchProvider`, `biometricLockProvider` (`AsyncNotifierProvider<_, bool>`, `.notifier.set(bool)`) ; bouton « Réglages » de l'accueil (tooltip existant) ouvrant l'écran ; `Key('app.background')` sur un `ColoredBox` de couleur `palette.bg` dans l'écran d'accueil ; clés `settings.palette.<ocean|sunset|…>`, `settings.addCategory.<expense|income>`, `settings.dailySync`, `settings.syncOnLaunch`, `settings.biometricLock` ; textes « Dépenses · 8 », « Revenus · 3 », « Synchro quotidienne », « Synchro au lancement », « Verrouillage biométrique », « Accès bancaire », « Non configuré » ; retour par le bouton retour de la route.
- En échec : 9 tests
  - settings_test.dart (2) : relecture des trois interrupteurs par un second conteneur ; remise à faux persistée — `settings.dart` / providers inexistants (erreur de compilation)
  - settings_screen_test.dart (6) : Sunset change le fond ; groupes « Dépenses · 8 » / « Revenus · 3 » ; « + Ajouter » Revenus ouvre la feuille en Revenu ; « + Ajouter » Dépenses en Dépense ; interrupteurs persistés ; carte Accès bancaire « Non configuré » — providers inexistants (erreur de compilation) et écran absent
  - settings_test.dart E2E (1) : Réglages → Océan → retour, fond `#F0F3F7` — `app.background` et écran Réglages absents

## Green

- Fichiers : `lib/application/settings.dart`, `lib/ui/screens/settings/settings_screen.dart`, `lib/ui/widgets/new_category_sheet.dart` (déplacé depuis `screens/add/`), `lib/ui/shell.dart`, `lib/ui/screens/dashboard/home_screen.dart`, `lib/domain/settings_repository.dart` + `lib/data/repositories/drift_settings_repository.dart` (ajout de `get`), `lib/l10n/app_{fr,en}.arb` (+ généré)
- Changement : trois providers `AsyncNotifierProvider<BoolSettingNotifier, bool>` (table `settings` clé/valeur existante, pas de migration), synchrones une fois le flux Drift émis (nécessaire pour `await .future` sans pump dans le test widget), réchauffés par le Shell. Écran Réglages (palette, groupes de catégories avec « + Ajouter », interrupteurs, carte Accès bancaire), deux colonnes si largeur >= 600 pour que tout soit tapable dans 800x600. `Key('app.background')` sur l'accueil et sur Réglages ; ouverture via le Shell (règle d'architecture entre écrans), feuille de catégorie déplacée dans `widgets/`.
- Suite : 291 réussis / 0 échoué (baseline 283 + 8 nouveaux) ; lint propre ; `just e2e-file settings` vert ; aucun fichier de test modifié.
- Questions ouvertes : le bouton retour de Réglages a le tooltip littéral `'Back'` car `WidgetTester.pageBack` le cherche en anglais alors que le test est en `fr` (Material dirait « Retour ») : à arbitrer en review (test ou i18n). Blocage initial de `flutter test` : `await provider.future` dans un test widget ne se résout que si l'état est déjà chargé (pas de pump après une E/S réelle), d'où le build synchrone ; aucun flux ouvert après démontage.

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/ui/shell.dart:38-41 — le réchauffage des trois providers suit le précédent accounts/categories et évite un flash « faux » à l'ouverture, mais sa raison documentée est le test widget (`await .future` sans pump) ; reformuler le commentaire sur la raison UX, ou supprimer le réchauffage si la relecture synchrone du `build` suffit.
  - lib/ui/screens/settings/settings_screen.dart:37-39 — `Scaffold(backgroundColor: p.bg)` et `ColoredBox(p.bg)` redondants ; garder le `ColoredBox` seul (clé), ou le Scaffold seul.
  - lib/ui/screens/settings/settings_screen.dart:133-155 — `build` de ~160 lignes avec `LayoutBuilder` imbriqué ; extraire l'en-tête et les deux colonnes en widgets. Ligne vide parasite l.156.
  - lib/ui/screens/dashboard/home_screen.dart — `_RoundButton` passe de `Container` à `GestureDetector` sans `Semantics(button)` ni cible 48 dp (44 dp). Préférer `InkResponse`/`IconButton`.
  - lib/application/settings.dart:25 — `build` mêle `watch` du flux et `get` ponctuel ; double chemin à justifier par un commentaire.

## Answer

- Application : `dailySyncProvider`, `syncOnLaunchProvider`, `biometricLockProvider` (`lib/application/settings.dart`), persistés dans la table `settings` existante (pas de migration) ; chargés au démarrage dans le Shell pour éviter un affichage « faux » des interrupteurs. La palette réutilise la persistance de F02 (critère « survit à un redémarrage » déjà couvert par `test/ui/theme/palettes_test.dart`).
- UI : écran Réglages (palettes, groupes « Dépenses · N » / « Revenus · N » avec « + Ajouter », interrupteurs synchro et biométrie, carte Accès bancaire « Non configuré »), deux colonnes au-delà de 600 px ; `Key('app.background')` sur l'accueil et Réglages. La feuille Nouvelle catégorie passe dans `lib/ui/widgets/` (règle d'architecture : un écran n'importe pas un autre écran).
- Orchestrateur : le bouton retour avait un tooltip « Back » en dur pour `pageBack()` ; il prend `MaterialLocalizations.backButtonTooltip` et `Key('settings.back')`, que l'E2E touche.
- Vérifié : 291 passed (baseline 283), `just lint` propre, `just e2e-summary` 15/15 en 102 s. Consider reportés dans `.scratch/FOLLOWUPS.md`.
