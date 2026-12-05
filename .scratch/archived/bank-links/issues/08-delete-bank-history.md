# Supprimer des transactions de l'historique de la banque

Status: resolved
Type: task
Blocked by: N07
UI: oui

Spec : `../../archived/bank-links/spec.md` (Lien opération ↔ transaction bancaire : délier). Maquette : `docs/product/maquette/index.html`, Synchro › Associations (corbeille de l'en-tête, et « Supprimer de l'historique » en bas du drawer). **Suivre la maquette** : textes, ordre, couleurs (rouge `#B42318` pour les actions de suppression).

## Contexte

Retour d'usage (bug) : un virement Wero reçu (+140 €) apparaît deux fois dans l'historique local de la banque, le 27 et le 30 novembre, alors que la banque ne le montre qu'une fois, le 30. Cause probable : avant B06, la synchro importait aussi les transactions en attente (`PDNG`) ; la version en attente (27 nov.) a été gardée, puis la version comptabilisée (30 nov.) est arrivée avec une autre référence. Rien n'efface jamais une ligne de `BankTransactions`, et le doublon empêche de lier la seule opération locale. Décision de l'utilisateur : pas de nettoyage automatique, mais deux suppressions manuelles, chacune précédée d'un avertissement qui dit qu'une prochaine synchro peut remettre ce qui est supprimé.

## À faire

### Règles (communes aux deux suppressions)

- Supprimer une transaction bancaire retire sa ligne de la table `BankTransactions` (historique local). Rien n'est envoyé à la banque.
- **Les opérations de l'app ne sont jamais supprimées.** Une opération liée à une transaction supprimée est déliée, avec la règle de « Délier » : elle perd sa `bankReference`, `matched` repasse en `manual`, une opération `bank` garde sa source.
- Après la suppression, un toast avec **Annuler** remet l'état d'avant : les lignes (avec leur statut) et les liens (référence, source, montant inchangé).
- Les écrans qui lisent l'historique (Associations, compteurs de la carte Écart de solde, statut bancaire des opérations) se mettent à jour seuls (flux Drift).
- Une transaction supprimée que la banque renvoie encore revient à la synchro suivante, comme une nouvelle (comportement voulu, annoncé dans l'avertissement).

### Supprimer une transaction (drawer)

- En bas de la vue options du drawer, sous la note « Automatique : … » : bouton texte rouge avec icône corbeille, **Supprimer de l'historique** (`Key('associations.drawer.delete')`).
- Il ouvre un avertissement : pastille « Historique de la banque », titre « Supprimer de l'historique ? », la ligne de la transaction (icône banque sur fond gris, libellé brut, « <date> · <compte court> », montant), puis le message « La transaction disparaît de l'historique de l'app, pas de la banque. [« <libellé de l'opération> » est conservée et déliée. ]Une prochaine synchro peut la remettre si la banque la renvoie encore. » Boutons **Annuler** et **Supprimer** (rouge).
- Supprimer ferme l'avertissement et le drawer ; toast « Transaction supprimée de l'historique » avec Annuler.

### Supprimer sur une période (en-tête d'Associations)

- Dans l'en-tête, à droite de la pastille de statut : bouton rond corbeille (44 dp, tooltip « Supprimer l'historique sur une période », `Key('associations.purge')`).
- Il ouvre une feuille du bas « Supprimer l'historique », sous-titre « Transactions bancaires conservées dans l'app · <compte> » : le compte est celui du filtre de compte de l'écran (« tous les comptes » sinon).
- Deux champs **Du** et **Au** (sélecteur de date), par défaut le 1er du mois courant et aujourd'hui (`Clock`). Bornes incluses, sur la date de la transaction bancaire. Du après Au : aucune transaction.
- Un aperçu : « N transactions bancaires » et « X liées · Y non saisies » (« aucune liée · Y non saisies ») ; sans transaction, « Aucune transaction sur cette période » et « Changez les dates ou le compte ».
- Note : « Les opérations de l'app ne sont jamais supprimées : celles liées à ces transactions sont seulement déliées. »
- Bouton plein rouge « Supprimer N transactions » (`Key('associations.purge.confirm')`), grisé et inactif sans transaction.
- Il ouvre un avertissement : pastille « Historique de la banque », titre « Supprimer N transactions bancaires ? », message « Du <date> au <date> · <compte>. Elles disparaissent de l'historique de l'app, pas de la banque[ ; X opérations liées sont conservées et déliées]. Une prochaine synchro peut remettre celles que la banque renvoie encore. » Boutons **Annuler** et **Supprimer** (rouge).
- Supprimer ferme l'avertissement et la feuille ; toast « N transactions supprimées de l'historique » avec Annuler.

Toutes les chaînes en fr et en en (pluriels ICU).

## Critères d'acceptation

- [ ] Supprimer une transaction non liée : elle disparaît de l'historique, aucune opération ne change.
- [ ] Supprimer une transaction liée à une opération `matched` : l'opération reste, sans `bankReference`, en `manual` ; une opération `bank` garde sa source.
- [ ] Annuler après une suppression (unitaire ou par période) remet les lignes, leur statut et les liens.
- [ ] Période du 23 au 27 nov. 2026 sur tous les comptes : seules les transactions datées dans ces bornes (incluses) sont supprimées ; avec le filtre d'un compte, seules celles de ce compte.
- [ ] L'aperçu de la feuille compte les transactions, liées et non saisies, de la période et du compte ; bouton inactif à zéro.
- [ ] Les deux avertissements affichent le texte sur la prochaine synchro ; Annuler dans l'avertissement ne supprime rien.
- [ ] Une transaction supprimée renvoyée par la banque est réimportée à la synchro suivante.

## Comments

- Maquette mise à jour et validée par l'utilisateur le 2026-12-05 (commitée avec ce ticket).

## Baseline

`just test-summary` : All tests passed! (1489 tests, après N07)

## Seams

1. **Cas d'usage de `lib/application/bank_links.dart` dans un `ProviderContainer`** (Drift en mémoire, `Clock` fixe) : un provider public qui supprime une liste de transactions bancaires et renvoie un `Undo`, plus la sélection d'une période (fonction pure publique : historique, du, au, compte → transactions, liées, non saisies). Attrape les règles (délier, sources, bornes incluses, filtre de compte, annuler, réimport par `runSync` avec `FakeBankSource`) ; rate l'UI.
2. **Écran Associations en test widget** (`pumpApp`, `DemoData`) : bouton `associations.drawer.delete` et son avertissement, feuille `associations.purge` (aperçu, bouton `associations.purge.confirm` inactif à zéro), avertissement, toast et Annuler, textes fr. Attrape le branchement et les textes ; rate l'app complète.
3. **E2E `integration_test/`** : Synchro › Associations › corbeille › période › Supprimer › avertissement › la liste se vide pour la période, puis Annuler la remet. Attrape le parcours principal.

## Red

- Fichiers de test : `test/application/delete_bank_history_test.dart`, `test/ui/screens/associations/delete_bank_history_test.dart`, `integration_test/delete_bank_history_test.dart`
- Lancer : `timeout 120 flutter test test/application/delete_bank_history_test.dart test/ui/screens/associations/delete_bank_history_test.dart` puis `just e2e-file delete_bank_history`
- Symboles attendus (importés de `lib/application/bank_links.dart`) : `deleteBankTransactionsProvider` (`Provider<Future<Undo> Function(List<String> references)>`), `selectBankPeriod(List<BankHistoryItem> history, {from, to, AccountFilter account})` renvoyant `BankPeriodSelection { transactions (List<BankHistoryItem>), linked, unentered }` (ré-exporter `BankPeriodSelection`). Clés UI : `associations.drawer.delete`, `associations.purge`, `associations.purge.confirm`. Période par défaut du 1er nov. au 27 nov. : 21 transactions (demo-k15 du 31 oct. exclue), 15 liées, 6 non saisies. Le message de l'avertissement « période » n'est vérifié qu'en deux morceaux (`Du 1 nov. au ` et la suite après la date de fin).
- En échec : 19 tests
  - application (8) : 5 « delete » (non liée, matched/bank, flux, annuler, réimport par runSync) et 3 « selectBankPeriod » (bornes 23-27 tous comptes, un compte, Du après Au) — `deleteBankTransactionsProvider`, `selectBankPeriod` et `BankPeriodSelection` n'existent pas (erreur de compilation du fichier entier)
  - widget (10) : bouton drawer, avertissement drawer, Annuler de l'avertissement, Supprimer + toast, transaction liée déliée + Annuler, feuille (corbeille, aperçu par défaut), filtre de compte Joint, avertissement période + Annuler, Supprimer période + Annuler, période vide — les clés `associations.drawer.delete`, `associations.purge`, `associations.purge.confirm` n'existent pas
  - E2E (1) : parcours corbeille › période › Supprimer › Annuler — `associations.purge` introuvable

## Green

- Fichiers : `lib/application/bank_links.dart`, `lib/domain/reconciliation/associations.dart`, `lib/domain/bank_sync_repository.dart`, `lib/data/repositories/drift_bank_sync_repository.dart`, `lib/ui/screens/associations/{associations_screen,associate_drawer,purge_sheet}.dart`, `lib/ui/widgets/operation_dialogs.dart`, `lib/l10n/app_{fr,en}.arb`
- Changement : `deleteBankTransactionsProvider` (délie les opérations liées, supprime les lignes, Undo qui réimporte les lignes avec leur statut et remet les liens), `selectBankPeriod`/`BankPeriodSelection` (domaine, ré-exportés), `BankSyncRepository.delete`. UI : bouton « Supprimer de l'historique » du drawer, corbeille d'en-tête et feuille de période (`purge_sheet.dart`), avertissements via `confirmWithBadge` (nouveaux paramètres `summary` et `danger`), chaînes fr/en.
- Suite : 1505 réussis, 2 échoués (baseline 1489 tous réussis ; +17 nouveaux tests verts) ; E2E `delete_bank_history` vert ; lint propre ; aucun fichier de test modifié.
- Questions ouvertes : 2 tests rouges sont faux, je n'y touche pas. (1) « avertissement : ligne de la transaction et message » attend `'−10,99 €'` avec une espace simple, alors que `Money.format` émet U+00A0 (le commentaire du fichier le dit aussi) : le test doit utiliser une NBSP. (2) « liée : le message cite l'opération… » attend `TransactionSource.bank` pour `tx-09`, or `tx-09` est `matched` dans DemoData : la règle du ticket donne `manual` après suppression et `matched` après Annuler (ou prendre une opération `bank` de la démo).

## Review

- Verdict : ship (après correction par l'orchestrateur de deux assertions rouges fausses : espace insécable dans `−10,99 €`, et `tx-09` `matched` dans DemoData → `manual` après suppression, `matched` après Annuler).
- Consider : reportés dans `.scratch/FOLLOWUPS.md` (N08).

## Answer

- Construit : `deleteBankTransactionsProvider` (supprime des lignes de `BankTransactions`, délie les opérations liées sans les supprimer, renvoie un `Undo` qui remet lignes, statuts et liens), `selectBankPeriod` / `BankPeriodSelection` (domaine, bornes incluses, filtre de compte), `BankSyncRepository.delete`. UI : « Supprimer de l'historique » en bas du drawer, corbeille dans l'en-tête d'Associations, feuille de période (`purge_sheet.dart`, Du/Au, aperçu, bouton inactif à zéro), avertissements via `confirmWithBadge` (`summary`, `danger`), toasts avec Annuler, chaînes fr/en.
- Décisions : dates absolues dans l'avertissement période (« Du 1 nov. au 27 nov. ») au lieu du « au aujourd'hui » de la maquette ; période par défaut du 1er du mois à aujourd'hui (`Clock`) ; la feuille suit le filtre de compte de l'écran.
- Vérifié : 18 tests (cas d'usage + widget) et l'E2E `delete_bank_history` ; suite 1507 réussis (baseline 1489) ; `just lint` propre ; suite E2E complète.
