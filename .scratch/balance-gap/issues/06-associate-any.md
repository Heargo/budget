# Correction d'écart : associer à n'importe quelle opération

Status: ready-for-agent
Type: task
Blocked by: Q04
UI: oui

Spec : `../../archived/balance-gap/spec.md` (Actions : Associer…). Ce ticket élargit le mode sélection de Q04. Maquette : `?screen=gap`, Associer… sur une manquante ou sur Kebab (absente), et Pointées › Associer à une autre….

## Problème

En mode « Associer… », `pickCandidates` (`lib/ui/screens/gap/gap_logic.dart`) ne propose que les lignes **libres de la période** : pour une transaction bancaire, les saisies absentes et en attente ; pour une saisie, les transactions manquantes. Impossible d'associer à une saisie déjà appariée ou hors période.

## À faire

- Transaction bancaire choisie ⇒ candidates : **toutes les saisies du compte** (hors ajustements), en plus des absentes et en attente :
  - saisies d'une paire « à confirmer » ou « pointée » ;
  - saisies validées par la banque (`matched`, liées à une autre transaction bancaire) ;
  - saisies hors période (avant le début, sans limite de date).
- Saisie choisie ⇒ symétrique : toutes les transactions bancaires connues du compte (manquantes, appariées, validées, hors période : `sync.known` + historique récupéré).
- Tri : écart de montant, puis les lignes libres avant les liées, puis écart de date. Les 6 premières, puis un bouton « Voir N autres opérations ».
- Pastille à droite de la carte : « Déjà liée » ou « Hors période ». Une candidate liée dit à quoi : « Liée à CB AMAZON PAYMENTS du 15 nov. : ce lien sera défait, la transaction redeviendra manquante. » (ou « Liée à la saisie « Amazon » du 11 nov. : … la saisie redeviendra absente ou en attente. »). Son bouton « Associer ici » est secondaire (contour), celui d'une libre est principal.
- Bandeau : « Toutes les opérations du compte, les plus proches en montant puis en date d'abord. Une opération déjà liée perd son lien. »
- Filtre Pointées : chaque ligne (validée par la banque ou pointée) a **Associer à une autre…**, qui ouvre le mode sélection sur sa saisie.
- Toast après une association qui défait un lien : « … pointée … · ancien lien défait ».
- Associer ici sur une candidate déjà liée : l'ancien lien est défait. L'ancienne saisie perd sa `bankReference` et repasse en source `manual` ; l'ancienne transaction bancaire redevient manquante (ou l'ancienne saisie absente / en attente). Pour une paire non validée, l'ancienne paire est rejetée (`reject`) pour ne pas être refaite au recalcul.
- Le nouveau lien suit la règle existante (`_link` : source `matched`, la saisie prend le montant de la banque, items de Régularisation fermés).

## Critères d'acceptation

- [ ] Une transaction manquante propose aussi une saisie d'une paire pointée, une saisie validée par la banque et une saisie du mois précédent.
- [ ] Associer ici sur une saisie validée par la banque ⇒ la nouvelle paire est validée, l'ancienne transaction bancaire apparaît en manquante, l'écart est recalculé.
- [ ] Une saisie absente propose aussi une transaction bancaire déjà appariée ; l'associer défait l'ancienne paire (l'ancienne saisie devient absente / en attente).
- [ ] Jamais deux saisies avec la même `bankReference` après une association.
- [ ] Texte de la candidate liée visible avant d'associer.
