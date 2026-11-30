# Statistiques : onglet Épargne (tous les comptes ou comptes d'épargne, par mois ou par année)

Status: ready-for-agent
Type: task
Blocked by: W01, C05
UI: oui

Spec : `../spec.md` (Onglet Épargne). Maquette : Statistiques › Épargne.

## À faire

- Domaine : `savingsByPeriod` (spec) dans `lib/domain/stats/`, Dart pur, `today` en paramètre.
- Provider de l'onglet (mode, unité, sélection en mémoire de l'écran) ; le filtre de comptes partagé n'est ni lu ni modifié.
- Onglet « Épargne » : la ligne de pastilles de comptes devient « Tous les comptes » / « Comptes d'épargne » (pas d'autre sélecteur), carte du graphique (titre, plage, Par mois / Par année, barres autour de zéro, sélection, encadré de détail, légende `ChartLegend`, ligne d'explication), trois tuiles, carte « Comment c'est calculé ? », carte « Aucun compte d'épargne ».
- Libellés fr / en ; `Semantics` : chaque barre est un bouton annoncé « mars 2026 : +520 € ».

## Critères d'acceptation

- [ ] Tous les comptes, par mois (historique synthétique) : revenus 2 650 €, dépenses 2 130 €, virement de 300 € vers le livret ⇒ +520 € (le virement ne compte pas) ; un mois à dépenses > revenus ⇒ barre négative.
- [ ] Sur l'onglet Épargne, deux pastilles seulement ; revenir à Évolution retrouve la ligne de comptes et le filtre d'avant.
- [ ] Comptes d'épargne : versement 300 €, retrait 600 €, intérêts 142 € ⇒ −158 € ; un compte d'un autre type n'y entre pas.
- [ ] Par année : une barre par année de l'historique, année en cours hachurée ; total et moyenne par an justes.
- [ ] Taux d'épargne = total des économies / total des revenus de la plage (arrondi à l'unité).
- [ ] Toucher une barre : détail de cette période ; défaut : période en cours.
- [ ] Aucun compte d'épargne : carte « Aucun compte d'épargne », « Ouvrir Comptes » mène à Comptes.
- [ ] E2E : Statistiques › Épargne › Comptes d'épargne › Par année : les barres et le détail s'affichent.

## Baseline

## Seams

## Red

## Green

## Review

## Answer
