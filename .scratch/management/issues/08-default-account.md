# Compte par défaut

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Compte par défaut)

## À faire

- `SettingsRepository` : `defaultAccountId` et `homeAccountFilter` (`all` | `default`), lecture en flux et écriture. Sauvegarde JSON : les deux réglages (absents : valeurs par défaut).
- Provider du compte par défaut effectif : le réglage s'il désigne un compte actif, sinon le premier compte actif.
- Réglages : section « Comptes et budget » ; ligne `Key('settings.defaultAccount')` qui ouvre la feuille de comptes existante ; ligne `Key('settings.homeFilter')` à deux choix.
- Ajout : compte présélectionné = compte par défaut (dépense, revenu, « Depuis » d'un virement), sauf `accountId` passé par l'appelant ou édition.
- Comptes : carte sélectionnée à l'ouverture = compte par défaut.
- Filtre de l'accueil et des Statistiques au lancement (`accountFilterProvider`) selon « Accueil ouvert sur ».
- Libellés fr / en.

## Critères d'acceptation

- [ ] Compte par défaut = Joint : une nouvelle dépense est sur Joint ; un virement part de Joint ; Comptes s'ouvre sur Joint.
- [ ] « + Ajouter un paiement programmé » depuis Livret A garde Livret A.
- [ ] « Accueil ouvert sur » = compte par défaut : au lancement, l'accueil et les Statistiques sont filtrés sur Joint ; les pastilles changent toujours le filtre.
- [ ] Archiver Joint : Ajout retombe sur le premier compte actif, sans erreur.
- [ ] Les réglages survivent au redémarrage et à une sauvegarde restaurée.
- [ ] E2E : choisir Joint comme compte par défaut puis saisir une dépense.
