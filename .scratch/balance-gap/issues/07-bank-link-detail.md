# Voir la transaction bancaire liée à une opération, badge certifié

Status: ready-for-agent
Type: task
Blocked by: Q06
UI: oui

Demande de l'utilisateur (2026-12-03) : « de manière générale pouvoir cliquer sur une transaction et voir quelle est la transaction bancaire associée (mettre un petit badge certifié en gros quand ça a été lié à une donnée de la banque) ».

Maquette : `?screen=ops`, ouvrir Carrefour City (rapprochée) ou Navigo (banque) ; badge dans Opérations et sur l'accueil.

## À faire

- Listes (Opérations, accueil) : une opération de source `bank` ou `matched` montre un **badge certifié** (petit sceau coché de 14 px, trait gris `#8A8A92`, sans fond, `Semantics` « Validée par la banque · créée depuis le relevé » ou « … · liée à une transaction ») à la place de la pastille texte « Banque » / « Rapproché ». Les autres sources gardent leur pastille texte.
- Écran Modifier l'opération (S04) : le bandeau « Validée par la banque » devient une carte : grand sceau (rond noir de 44 px), titre « Validée par la banque », sous-titre « Créée depuis le relevé bancaire » (`bank`) ou « Votre saisie est liée à cette transaction » (`matched`) ; bloc BANQUE avec le libellé brut (monospace), « Passée à la banque <jour> (+N j) · Réf. <référence> » (l'écart en jours avec la date de l'opération, seulement s'il y en a un) et le montant de la banque ; puis « Le montant vient du relevé : la banque fait foi. La date reste la vôtre, la banque passe souvent les opérations avec retard. » et « Modifier quand même ».
- **La date de l'app fait foi, plus celle de la banque** : seul le montant d'une opération `bank` / `matched` est fixé par la banque. La date se change librement (pas de cadenas, pas de « Modifier quand même »). La date de la banque reste en base sur la transaction bancaire liée, à titre d'info. À changer : `_fixedByBank` (`lib/ui/screens/add/add_screen.dart`) ne bloque plus que le montant ; `updateTransaction` (`lib/application/entry.dart`) ne lève `FixedByBank` que sur un changement de montant ; textes `editAnywayBody` (fr/en) sans « ou la date ». Le rapprochement garde déjà la date de la saisie (`matchEntryToBank`).
- La transaction bancaire vient de la base (transaction bancaire connue de même `bankReference`) ; si elle est introuvable (historique purgé), la carte garde le titre et la référence seule.
- Pas de changement de lien depuis ce détail : on passe par Correction d'écart (Q06).

## Critères d'acceptation

- [ ] Opérations : Carrefour City (rapprochée) et Navigo (banque) montrent le sceau ; Boulangerie (manuelle) garde « Manuel ».
- [ ] Ouvrir Carrefour City ⇒ carte avec CB CARREFOUR CITY, sa date de comptabilisation, sa référence et −23,40 €.
- [ ] Ouvrir une opération manuelle ⇒ pas de carte.
- [ ] Opération rapprochée : changer la date sans déverrouiller ⇒ enregistrée, aucune alerte ; changer le montant ⇒ toujours bloqué sans « Modifier quand même ».
