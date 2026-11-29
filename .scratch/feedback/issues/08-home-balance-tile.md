# Accueil : carte récap blanche, solde des comptes masqué à la place du reste à dépenser

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Carte récap blanche ; Solde sur la carte récap de l'accueil)

## À faire

- `MonthCard` n'utilise plus `DarkCard` : carte blanche (`palette.card`, rayon 28, padding 22), texte `ink`, libellés secondaires `#66666E`, séparateur `#EFEFF2`, anneau sur piste `#EFEFF2` avec l'arc en `palette.accent`. Pastille de statut inchangée. Ne pas toucher aux autres `DarkCard`.
- `lib/ui/screens/dashboard/month_card.dart` : retirer la rangée de tuiles (« Reste à dépenser », « Soit par jour », « Moyenne par mois ») et mettre à la place une tuile pleine largeur `Key('home.balance')`, toujours affichée (toutes périodes, passées comprises) :
  - fond `palette.soft`, rayon 16, icône œil en `#66666E` ;
  - libellé « Solde des comptes » (filtre « Tous les comptes ») ou « Solde · <nom du compte> » ;
  - valeur masquée « •••• € » par défaut, icône `Icons.visibility_off_outlined` ; affichée : le solde formaté (`Money.format`), icône `Icons.visibility_outlined` ;
  - appui = bascule affiché/masqué ; `Semantics(button: true)` avec le libellé « Afficher le solde » / « Masquer le solde », hauteur ≥ 48 dp ; le montant masqué n'est pas exposé à la sémantique.
- Solde : `totalBalanceProvider` (tous les comptes) ou `accountBalanceProvider(id)` (compte filtré), lus depuis l'écran d'accueil et passés à `MonthCard` (le widget reste sans provider). Tant que le solde charge, la tuile montre la valeur masquée.
- État affiché/masqué : un provider en mémoire (non persisté, `false` au démarrage), remis à `false` quand l'app passe en `AppLifecycleState.paused`. Changer de filtre de compte ou de période ne le touche pas.
- l10n (fr et en) : `balanceTile` (« Solde des comptes » / « Account balance »), `balanceTileAccount(name)` (« Solde · {name} » / « Balance · {name} »), `showBalance` / `hideBalance`. Supprimer `remainingTile`, `perDayTile`, `monthlyAverageTile` s'ils ne servent plus ailleurs ; idem `MonthSummary.remaining` / `perDay` / `monthlyAverage` et leurs tests s'ils n'ont plus d'usage.
- Mettre à jour les tests existants qui attendent « Reste à dépenser » / « Soit par jour » (dont `test/ui/screens/dashboard/home_period_test.dart`, `_remainingWeek`).
- Vérifier visuellement contre la maquette (accueil, masqué puis affiché, palettes Pastel et Océan).

## Critères d'acceptation

- [ ] La carte récap de l'accueil a un fond blanc et un texte `ink` ; l'arc de l'anneau suit l'`accent` de la palette (Pastel puis Océan).
- [ ] Les cartes noires des autres écrans (Statistiques, Comptes) ne changent pas.
- [ ] L'accueil (DemoData, « Tous les comptes ») ne montre plus « Reste à dépenser », « Soit par jour » ni « Moyenne par mois ».
- [ ] La tuile montre « Solde des comptes » et « •••• € » ; aucun montant de solde n'est visible ni lu par la sémantique.
- [ ] Toucher la tuile affiche la somme des soldes des comptes (même valeur que le total de l'écran Comptes, 11 532,72 € dans la maquette) ; la retoucher la masque.
- [ ] Filtre « Compte joint » avec le solde affiché : « Solde · Compte joint » et le solde du compte joint.
- [ ] Changer de période (semaine, année, mois passé) garde la tuile et son état affiché/masqué.
- [ ] Après `AppLifecycleState.paused` puis `resumed`, le solde est de nouveau masqué.
- [ ] La tuile est un bouton sémantique ≥ 48 dp annoncé « Afficher le solde » puis « Masquer le solde ».
- [ ] E2E : à l'accueil, le solde est masqué ; le toucher l'affiche.
