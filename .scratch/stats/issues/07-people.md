# Statistiques › Personnes : les dépenses du compte joint par personne

Status: ready-for-agent
Type: task
Blocked by: Y02
UI: oui

Spec : `.scratch/stats/spec-people.md` (toutes les sections). Maquette : `docs/product/maquette/index.html`, `?screen=stats&tab=who` (bloc `tab.who`).

## À faire

- **Domaine** (`lib/domain/stats/`, pur) : à partir des opérations d'un compte joint, de ses deux personnes et de `today`, les 6 derniers mois avec les dépenses de « Moi », de l'autre et à préciser ; pour un mois, le détail par catégorie et les dépenses à préciser, de la plus récente à la plus ancienne. Réutiliser `expenseCents` et `jointPeopleOf`.
- **Application** : `StatsTab.people` ; un provider pour les données de l'onglet, un pour le compte joint affiché, un pour le mois choisi. Attribuer une personne passe par `updateTransaction`, avec `accounts` pour que les deux personnes soient enregistrées si le compte n'en a pas encore.
- **UI** : `lib/ui/screens/stats/people_tab.dart`, l'onglet conditionnel dans `stats_tab_bar.dart`, le cas Personnes dans `stats_filter.dart`. Réutiliser `PersonDot` et `niceTicks`.
- Textes fr et en. `Semantics` : chaque mois est un bouton, `selected` ou non, annoncé « Juin : Sam 190 €, Léa 140 €, À préciser 90 € » ; les boutons d'attribution, « Cinéma : fait par Léa ».

## Critères d'acceptation

- [ ] Sans compte joint, l'onglet Personnes est absent. Avec un compte joint, il est entre Catégories et Épargne.
- [ ] Onglet Personnes affiché, puis le mode joint désactivé : Statistiques revient sur Évolution, sans erreur.
- [ ] Le bouton de l'en-tête affiche le compte joint, même si l'accueil est filtré sur un autre compte ; de retour sur Évolution, le filtre d'avant est inchangé.
- [ ] Avec deux comptes joints, la feuille ne liste qu'eux, et en choisir un change les chiffres de l'onglet seulement.
- [ ] La somme des parts d'un mois égale le total du même mois dans Tendance, filtré sur ce compte. Revenus et virements ne comptent pas, même avec une personne.
- [ ] Une dépense sans personne, ou avec une personne étrangère au compte, est À préciser.
- [ ] Une personne sans dépense reste affichée à 0,00 € ; À préciser à zéro n'est pas affiché.
- [ ] Toucher « Léa » sur une dépense à préciser l'ajoute à sa part et la retire de la liste ; « Annuler » revient à l'état d'avant. Une opération liée à la banque ne demande pas de confirmation.
- [ ] Plus de 3 dépenses à préciser : 3 affichées, « Voir les N autres » affiche le reste.
- [ ] Toucher un mois passé change le total, les parts, les dépenses à préciser et les catégories.
- [ ] Un mois sans dépense affiche 0,00 € et 0 %, sans erreur ni division par zéro.
- [ ] Prénoms vides : « Moi » et « L'autre ». Après un partage, « Moi » est la personne de ce téléphone.
- [ ] Pas de débordement à 320 dp, ni à 360 dp avec un facteur de texte de 1,3, avec des prénoms longs.
- [ ] Textes en anglais.
- [ ] E2E : Statistiques › Personnes, attribuer une dépense à l'autre personne, voir sa part augmenter, puis choisir un mois passé.

## Pistes pour les seams

- Clés proposées : `stats.tab.people`, `stats.people.total`, `stats.people.row.<me|other|unset>`, `stats.people.assign.<transactionId>.<me|other>`, `stats.people.more`, `stats.people.month.<yyyy-MM>`, `stats.people.category.<categoryId>`, `stats.filter.joint.<accountId>`.
- `DemoData` n'a ni personne ni `personId` (`v1.json` inchangé) : tout y est À préciser. Les tests posent leurs personnes avec `test/helpers/joint_fixtures.dart`.
- Les chiffres de la maquette sont fictifs, et elle ne liste les dépenses à préciser que pour novembre : l'app le fait pour chaque mois.
- Le sixième onglet décale Épargne, Saison et Tendance : des tests existants qui font défiler la barre peuvent être à revoir.
