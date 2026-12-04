# Drawer d'association : lier automatiquement, choisir, ajouter

Status: ready-for-agent
Type: task
Blocked by: N03
UI: oui

Spec : `../spec.md` (Lien ; Liaison automatique ; Ajouter comme nouvelle opération). Maquette : `?screen=assoc`. Cas à rejouer :

- PAYPAL *SPOTIFY : lien automatique ;
- PRLV BASIC FIT : mois précédent ;
- CB LECLERC DRIVE : aucune candidate ;
- CB SUMUP › Choisir › Le Petit Bistrot : avertissement de montant ;
- PRLV NAVIGO : déjà liée ;
- CB SNCF › Ajouter.

**Suivre la maquette** : textes, ordre et états grisés.

## À faire

Feuille du bas (poignée, fond assombri, toucher dehors ferme).

**Vue options** (titre « Transaction bancaire ») :

- Bloc BANQUE (fond `bg`) : libellé brut en mono, « <date> · <nom du compte> · Réf. <référence> », montant.
- Si la transaction est liée, bloc LIÉE (fond `soft`, petite chaîne) : libellé de l'opération, « <date> (<écart : même jour, +N j, −N j>) · <compte> · <montant> », bouton **Délier**.
- **Lier automatiquement** : bouton plein `a2`, rond noir avec étincelle. Sous-titre :
  - « « <libellé> » · <date> (<écart>) · <montant> », avec « · déjà liée ailleurs : l'ancien lien sera défait » si la candidate est liée à une autre transaction ;
  - « Aucune opération du même montant à 3 jours près : choisissez-la dans la liste » (bouton grisé) ;
  - « Déjà liée à l'opération la plus probable » (bouton grisé).
- **Choisir une opération** : contour, icône liste, chevron. Sous-titre « Toutes les opérations de l'app, même celles déjà liées ».
- **Ajouter comme nouvelle opération** : contour, icône plus. Sous-titre « <catégorie> (règle <motif> | proposée | par défaut) · <montant> · <date>, modifiable ensuite ». Grisé avec « Déjà liée : déliez-la pour en faire une nouvelle opération » si la transaction est liée.
- Note en bas : « Automatique : même montant, au plus 3 jours d'écart avant ou après, même sur le mois précédent ; la plus proche en date l'emporte. »

**Vue sélection** (titre « Choisir une opération », bouton retour vers les options) :

- Rappel du bloc BANQUE et recherche « Rechercher une opération » (libellé ou catégorie).
- **Toutes** les opérations locales, tous comptes, liées comprises, groupées par jour, la plus récente d'abord. La liste s'ouvre défilée sur le jour le plus proche de la date de la banque.
- Chaque ligne :
  - icône de catégorie ;
  - libellé ;
  - « <compte court> », plus « · liée à <libellé bancaire> » ou « · liée à cette transaction » ;
  - montant signé ;
  - pastille « même montant » (`a2`) si le montant est identique, et chaîne grise si l'opération est liée.
- Note « Une opération déjà liée perd son ancien lien. Si le montant diffère, vous confirmez la correction avant de lier. »

**Avertissement de montant** : boîte de dialogue au-dessus du drawer.

- Pastille « Écart de montant » et titre « Montants différents ».
- Texte « « <libellé> » vaut <montant app> dans l'app et <montant banque> à la banque (écart <signé>). En liant, l'opération de l'app sera corrigée à <montant banque>. »
- Boutons **Annuler** (ferme, le drawer reste en vue sélection) et **Lier et corriger**.

**Toasts avec Annuler** :

- « « <libellé> » liée », avec « · montant corrigé à <montant> » et/ou « · ancien lien défait » selon le cas ;
- « « <libellé> » déliée de la banque » ;
- « « <libellé> » ajoutée dans <catégorie> et liée ».

Dans tous les cas, le drawer se ferme après l'action.

Le bouton « Annuler » de la boîte de dialogue partagée (`operation_dialogs.dart`) garde son libellé. Sa pastille devient paramétrable (« Écart de montant », « Ajustement de solde », « Liée à la banque »).

## Critères d'acceptation

- [ ] Les six cas de la maquette ci-dessus donnent le même résultat, avec les mêmes textes et toasts.
- [ ] Montant identique ⇒ lien sans boîte de dialogue ; montant différent ⇒ boîte de dialogue, Annuler ne change rien.
- [ ] Toast Annuler ⇒ l'opération retrouve son montant, sa source et son ancien lien.
- [ ] La vue sélection s'ouvre sur le jour le plus proche (Basic Fit ⇒ 31 oct. visible).
- [ ] E2E : CB SUMUP › Choisir une opération › Le Petit Bistrot › Lier et corriger ⇒ la ligne passe en liée, et Le Petit Bistrot vaut −54,00 € dans Opérations.
