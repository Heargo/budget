# Icônes de statut bancaire dans les listes d'opérations

Status: ready-for-agent
Type: task
Blocked by: N01
UI: oui

Spec : `../spec.md` (Statut bancaire d'une opération). Maquette : `?screen=ops` et l'accueil ; ouvrir Carrefour City pour l'écran Modifier. **Suivre la maquette.**

## À faire

- Opérations et Dernières opérations de l'accueil : sous le montant, une icône de 14 px selon `bankStatus` :
  - chaîne grise `#8A8A92` (`Semantics` « Liée à la banque · <libellé bancaire> ») ;
  - horloge grise (« En attente de la banque ») ;
  - chaîne brisée rouge `#B42318` (« Introuvable à la banque »).

  Sans statut, la pastille de source s'affiche comme avant (« Manuel », « Importé », « Ajustement »).
- Opérations : sous la liste, la légende de la maquette : « … À droite : chaîne = liée à la banque, horloge = en attente de la banque (5 jours ou moins), chaîne brisée rouge = introuvable à la banque. »
- Écran Modifier, carte bancaire (Q07) :
  - grand sceau remplacé par la chaîne blanche sur rond noir ;
  - titre « Liée à la banque » au lieu de « Validée par la banque » ;
  - la carte s'affiche pour toute opération qui porte une `bankReference` (et non plus selon la source).
- Les icônes chaîne, horloge, chaîne brisée et cercle-plus vont dans le jeu d'icônes partagé (`category_icons.dart` ou équivalent), pour qu'Associations et Synchro les réutilisent.

## Code à supprimer dans ce ticket

- Le sceau certifié et son tracé, dans `source_badge.dart` et `bank_card.dart`.
- Les cas `bank` / `matched` devenus morts dans le `switch` de `SourceBadge`.
- Les clés l10n « Validée par la banque · … », `sourceBank` / `sourceMatched` si elles ne servent plus.
- Les tests qui figent le sceau (`bank_badge_test.dart`, parties de `bank_link_detail_test.dart`), réécrits vers les icônes.

Une recherche des symboles retirés ne renvoie rien.

## Critères d'acceptation

- [ ] Démo, Opérations :
  - [ ] Carrefour City : chaîne ;
  - [ ] Boulangerie, Le Petit Bistrot, Spotify : horloge ;
  - [ ] Monoprix, Courses drive : chaîne brisée rouge ;
  - [ ] Livret A sans transactions bancaires : aucune icône sur ses opérations antérieures à la couverture.
- [ ] Une opération importée de 2024 n'a pas d'icône et garde « Importé ».
- [ ] Ouvrir Carrefour City ⇒ carte « Liée à la banque » avec la chaîne ; une opération manuelle n'a pas de carte.
