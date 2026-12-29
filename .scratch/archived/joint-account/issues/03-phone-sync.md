# Synchro du compte joint entre deux téléphones

Status: resolved
Type: task
Blocked by: Y02
UI: oui

Spec: `.scratch/archived/joint-account/spec.md` › « Partage entre deux téléphones »

Décisions techniques : `docs/adr/0008-synchro-du-compte-joint.md`.

## Ce qu'on reprend de Nook

Dépôt voisin `/home/hugo/dev/nook` (lecture seule), même auteur. On copie `src/packages/nook_link` avec ses tests utiles, sans fichiers, textes ni arrière-plan. On ne reprend pas `nook_sync_engine`.

## À faire

- **ADR 0008** : fait.
- **Domaine** `lib/domain/sharing/` : état partagé (JSON validé et borné), fusion à trois versions, désaccords, réunion des historiques, choix de la catégorie, retrait des informations d'un compte non partagé. Fonctions pures.
- **Données** : migration du schéma (v15 : partage, état convenu et offre, désaccords et choix, catégories associées, liens bancaires reçus, date du dernier changement par enregistrement) ; transport dans `lib/data/link/`.
- **Application** : associer, réunir, synchroniser (lancement, modification, demande), trancher un désaccord, arrêter. Identifiant déterministe des échéances. Dédoublonnage par référence bancaire. Arrêt du partage à la restauration.
- **UI**, textes fr et en : écran `lib/ui/screens/joint/` et ses feuilles, entrées depuis « Modifier le compte » et Synchro, état sur la carte du compte, verrou des virements dont l'autre compte n'est pas ici.
- **Android** : permission pour la découverte mDNS (`CHANGE_WIFI_MULTICAST_STATE` et verrou multicast). Scan du QR code avec le même outil que l'association de Nook (Google Code Scanner : pas de permission caméra), QR code dessiné avec le paquet `qr`.
- **Docs** : `rules.md` (nouvelles frontières simulées : transport, scanner), `GLOSSARY.md` (Partage, Association, Désaccord ; ne pas confondre avec la **Synchro** bancaire), `docs/privacy/index.html` et README (le compte joint passe d'un téléphone à l'autre, sans serveur).

## Référence bancaire entre deux accès (vérifié le 2026-12-26)

Sources : documentation Enable Banking, référence de l'API (Transaction, SessionAccount) et FAQ.

- `entry_reference` est unique et immuable pour les comptes de même `identification_hash`, et la FAQ dit ce hash stable d'une session et d'un utilisateur à l'autre. Il sert donc de clé entre deux téléphones. La doc ne donne pas explicitement le cas de deux co-titulaires : à confirmer à l'essai réel.
- `entry_reference` est optionnel, et quelques banques en envoient des doublons.
- `transaction_id` peut changer à chaque lecture : jamais une clé entre téléphones. La référence de repli `budget-fallback:` non plus si elle dépend de l'identifiant local du compte.
- Donc : même `entry_reference`, **et** même montant, donnent la même opération. Sans `entry_reference` d'un côté ou de l'autre, repli sur même date bancaire, même montant et même libellé brut, une transaction n'en absorbant qu'une. Il faut donc savoir d'où vient une référence, et transporter date et libellé brut de la transaction liée quand elle n'a pas d'`entry_reference`. À écrire dans l'ADR.

## Critères d'acceptation

Deux bases en mémoire reliées par un transport simulé, sauf mention contraire.

- [x] Une dépense saisie sur A apparaît sur B avec la même date, le même montant, la même personne et la même catégorie ; les deux soldes du compte joint sont égaux.
- [x] Aucun message envoyé ne contient le nom, l'identifiant, le solde ou une opération d'un compte non partagé, y compris pour un virement au libellé par défaut.
- [x] Un message reçu qui vise un autre compte ou qui dépasse les bornes est refusé sans rien écrire.
- [x] À l'association, avec 38 opérations communes, 12 propres à A et 5 propres à B, chaque téléphone finit avec 55 opérations et le résumé donne ces nombres. Deux opérations identiques du même côté restent deux.
- [x] Libellé changé sur A et catégorie changée sur B : les deux changements sont gardés, sans question.
- [x] Montant changé des deux côtés : un désaccord sur chaque téléphone, chacun garde sa valeur ; choisir sur l'un règle les deux.
- [x] Suppression sur A et modification sur B : la question est posée ; suppression seule : l'opération disparaît des deux.
- [x] La même transaction bancaire importée sur A et B donne une seule opération, et n'est « non saisie » sur aucun des deux.
- [x] Une échéance du compte joint créée sur les deux téléphones hors ligne donne une seule opération après la synchro.
- [x] Coupure à chaque étape de l'échange, puis reprise : les deux téléphones finissent identiques, sans doublon ni perte (test par tirages, graine fixe).
- [x] Un virement depuis un compte non partagé est verrouillé en face, sauf la personne, la catégorie et le libellé.
- [x] Codes différents à l'association : rien n'est enregistré ni envoyé.
- [x] Un certificat inconnu est refusé (test sur le vrai transport, en local).
- [x] Restaurer une sauvegarde arrête le partage, après l'avoir annoncé.
- [x] E2E : associer un second téléphone simulé, recevoir une opération, trancher un désaccord, arrêter le partage.
- [ ] Essai sur deux vrais téléphones Android, sur le même Wi-Fi : association, saisie, coupure du Wi-Fi puis reprise. À faire par l'utilisateur, noté dans `## Answer`.

## Contrat

- `lib/domain/sharing/phone_link.dart`, frontière simulée dans les tests :
  - `PhoneLink` : `start()`, `stop()`, `String? get invitation` (texte du QR code), `Future<PairingAttempt> join(String invitation)`, `Stream<PairingAttempt> get pairingRequests`, `PairedPhone? get paired`, `Future<void> forget()`, `Future<Map<String, Object?>> exchange(Map<String, Object?> request)` vers le téléphone associé (lève `PhoneUnreachable`), `set responder(Future<Map<String, Object?>> Function(Map<String, Object?>)?)` ;
  - `PairingAttempt` : `String code` (6 chiffres), `Future<bool> confirm()` (vrai si l'autre a aussi confirmé), `Future<void> reject()`.
  - `QrScanner` : `Future<String?> scan()` (null si annulé).
- L'état partagé ne contient aucun identifiant local : compte sans identifiant, personnes et catégories par identifiant partagé. À l'association, le téléphone qui a scanné adopte les identifiants des personnes de l'autre, et « Moi » y devient l'autre personne ; ses opérations sont réétiquetées.
- Une catégorie voyage par identifiant partagé avec son nom, son type, son icône et sa couleur, lus seulement à la première rencontre : renommer reste local.
- Virement avec un compte non partagé : le mouvement garde un `transferId` opaque et n'a pas de vis-à-vis en face. C'est ce qui le verrouille. Un libellé par défaut part vide. Un virement programmé sans vis-à-vis n'est créé que par le téléphone qui a les deux comptes.
- Identifiants des échéances créées : UUID v5 du paiement et de la date d'échéance d'origine, pour tous les paiements.
- La date de dernier changement d'un enregistrement sert seulement à l'affichage d'un désaccord.

## Lots

Le ticket est gros : red et green se font en trois lots, avec une review sur l'ensemble et un seul commit.

- **A** : domaine, base et application, avec un `PhoneLink` simulé.
- **B** : transport réel (`lib/data/link/`), scanner et Android.
- **C** : écrans, déclenchement automatique, textes, docs et E2E.

## Baseline

`just test-summary` : 1606 tests, All tests passed! `just e2e-summary` : 64, All tests passed!

## Seams

- **Domaine `lib/domain/sharing/`**, Dart pur : lire et valider un état reçu, fusionner à trois versions, réunir deux historiques. Attrape les règles et les entrées hostiles ; rate le stockage.
- **Deux téléphones** : deux `ProviderContainer` (Drift en mémoire, `Clock` fixe) reliés par un `PhoneLink` simulé qui peut couper avant ou après chaque message ; plus le vrai transport entre deux nœuds sur `127.0.0.1`. Attrape l'échange complet, les coupures, les fuites et la sécurité ; rate le rendu et le Wi-Fi réel.
- **Écrans** en test widget (`pumpApp`, `PhoneLink` et `QrScanner` simulés) et parcours E2E. Rate le vrai scan, à essayer sur téléphone.

## Red (lot B)

- Fichiers de test : `test/data/link/{link_support,pairing_test,exchange_test,dns_codec_test,lan_address_test,mdns_discovery_test}.dart`, `test/android_manifest_test.dart`
- Lancer : `timeout 120 flutter test test/data/link test/android_manifest_test.dart`
- Contrat supposé (à respecter ou à signaler) :
  - `lib/data/link/lan_phone_link.dart` : `LanPhoneLink implements PhoneLink` ; `LanPhoneLink({required SecretStore secrets, required LinkDiscovery discovery, String? host, int port = defaultPort, Duration headerTimeout, Duration pairingTimeout, Duration syncResponseTimeout, Duration syncClientMargin, int maxMessageBytes})` (tous les délais et la borne ont un défaut) ; `static const defaultPort` différent de 47821.
  - `discovery.dart` : `LinkDiscovery`, `InMemoryDiscovery` (avec `Future<void> unannounce(String id)`, surchargée par un test). `link_device.dart` : `LinkDevice({required id, required name, required isDesktop, host, port, ...})`.
  - `mdns_discovery.dart` : `MdnsDiscovery({queryInterval, deviceLifetime, openSocket})`, `serviceType == '_budget._tcp'`, `devices`, `announce`, `unannounce`, `stop`. `dns_codec.dart` et `lan_address.dart` comme dans Nook. `pairing_session.dart` : `pairingCommit`, `pairingCode` comme dans Nook.
  - Invitation : `budget://pair?` avec `id`, `host`, `port`, `fp` (64 caractères hexadécimaux). La clé privée est rangée en PEM (texte contenant `PRIVATE KEY`) dans le `SecretStore`.
  - `join` lève une `Exception` (type libre) sur un texte étranger, ou si l'empreinte du QR code n'est pas celle du certificat servi (Nook ne le vérifie pas : à ajouter). `exchange` lève `PhoneUnreachable` dans tous les échecs (non associé, pas de `responder`, refus, coupure, délai, borne dépassée en requête ou en réponse). `maxMessageBytes` borne ce que ce téléphone reçoit.
  - Un téléphone déjà associé ne montre aucune demande et n'en associe pas un autre.
  - Aucun champ de `PairedPhone` n'est lu.
  - `pubspec.yaml` : `basic_utils`, `crypto`, `meta` comme dans Nook.
- Vérification des tests : contre un portage jetable de `nook_link` hors dépôt, les 50 tests de `test/data/link/` passent et l'analyse est propre. Les tests utilisent `openssl` (déjà requis par `test/helpers/openssl.dart`).
- Non couvert ici : `QrScanner` réel (natif) et verrou multicast (canal Android), à essayer sur téléphone.
- En échec : 51 tests, une ligne chacun :
  - `dns_codec_test.dart` « a compression loop or a pointer out of the packet is ignored » — ne compile pas : `lib/data/link/dns_codec.dart` absent
  - `dns_codec_test.dart` « a name over 255 bytes is ignored » — ne compile pas : `lib/data/link/dns_codec.dart` absent
  - `dns_codec_test.dart` « a truncated packet is ignored, wherever it is cut » — ne compile pas : `lib/data/link/dns_codec.dart` absent
  - `dns_codec_test.dart` « an encoded response is read back » — ne compile pas : `lib/data/link/dns_codec.dart` absent
  - `dns_codec_test.dart` « lying lengths and counts are ignored » — ne compile pas : `lib/data/link/dns_codec.dart` absent
  - `dns_codec_test.dart` « random and damaged packets never throw » — ne compile pas : `lib/data/link/dns_codec.dart` absent
  - `exchange_test.dart` « a large state (300 Ko) passes both ways » — ne compile pas : `LanPhoneLink`, `InMemoryDiscovery`, `PhoneUnreachable` absents
  - `exchange_test.dart` « bounds a header line over 64 Ko closes the connection » — ne compile pas : `LanPhoneLink`, `InMemoryDiscovery`, `PhoneUnreachable` absents
  - `exchange_test.dart` « bounds a mute client is disconnected after the header delay » — ne compile pas : `LanPhoneLink`, `InMemoryDiscovery`, `PhoneUnreachable` absents
  - `exchange_test.dart` « bounds a request over the limit is refused before the responder » — ne compile pas : `LanPhoneLink`, `InMemoryDiscovery`, `PhoneUnreachable` absents
  - `exchange_test.dart` « bounds a response over the limit is refused » — ne compile pas : `LanPhoneLink`, `InMemoryDiscovery`, `PhoneUnreachable` absents
  - `exchange_test.dart` « cuts and addresses a failing responder cuts the exchange, the next one passes » — ne compile pas : `LanPhoneLink`, `InMemoryDiscovery`, `PhoneUnreachable` absents
  - `exchange_test.dart` « cuts and addresses the other phone stopped during an exchange, then back on another port, is reached again » — ne compile pas : `LanPhoneLink`, `InMemoryDiscovery`, `PhoneUnreachable` absents
  - `exchange_test.dart` « delays a responder that never answers is cut after its delay » — ne compile pas : `LanPhoneLink`, `InMemoryDiscovery`, `PhoneUnreachable` absents
  - `exchange_test.dart` « delays the caller waits the response delay plus its margin » — ne compile pas : `LanPhoneLink`, `InMemoryDiscovery`, `PhoneUnreachable` absents
  - `exchange_test.dart` « each phone sends requests and gets the answers of the other » — ne compile pas : `LanPhoneLink`, `InMemoryDiscovery`, `PhoneUnreachable` absents
  - `exchange_test.dart` « refused a phone without a responder answers nothing » — ne compile pas : `LanPhoneLink`, `InMemoryDiscovery`, `PhoneUnreachable` absents
  - `exchange_test.dart` « refused a server with another certificate at the address of the paired phone receives nothing » — ne compile pas : `LanPhoneLink`, `InMemoryDiscovery`, `PhoneUnreachable` absents
  - `exchange_test.dart` « refused after forget(), the other phone is refused » — ne compile pas : `LanPhoneLink`, `InMemoryDiscovery`, `PhoneUnreachable` absents
  - `exchange_test.dart` « refused an unknown certificate, or none, is refused by the server » — ne compile pas : `LanPhoneLink`, `InMemoryDiscovery`, `PhoneUnreachable` absents
  - `exchange_test.dart` « refused forget() cuts the exchange under way » — ne compile pas : `LanPhoneLink`, `InMemoryDiscovery`, `PhoneUnreachable` absents
  - `exchange_test.dart` « refused without a pairing, an exchange reaches nobody » — ne compile pas : `LanPhoneLink`, `InMemoryDiscovery`, `PhoneUnreachable` absents
  - `lan_address_test.dart` « the Wi-Fi address is kept, loopback, VPN and containers are not » — ne compile pas : `lib/data/link/lan_address.dart` absent
  - `lan_address_test.dart` « the announced host is the source of the packet when announced » — ne compile pas : `lib/data/link/lan_address.dart` absent
  - `lan_address_test.dart` « without a physical interface, the virtual one then the loopback » — ne compile pas : `lib/data/link/lan_address.dart` absent
  - `mdns_discovery_test.dart` « a goodbye removes it at once » — ne compile pas : `mdns_discovery.dart`, `link_device.dart`, `dns_codec.dart` absents
  - `mdns_discovery_test.dart` « a lost socket is reopened, reannounces and finds again » — ne compile pas : `mdns_discovery.dart`, `link_device.dart`, `dns_codec.dart` absents
  - `mdns_discovery_test.dart` « a phone gone silent is removed after its lifetime » — ne compile pas : `mdns_discovery.dart`, `link_device.dart`, `dns_codec.dart` absents
  - `mdns_discovery_test.dart` « a phone that answers is found with its address and port » — ne compile pas : `mdns_discovery.dart`, `link_device.dart`, `dns_codec.dart` absents
  - `mdns_discovery_test.dart` « announce reaches the network, unannounce says goodbye » — ne compile pas : `mdns_discovery.dart`, `link_device.dart`, `dns_codec.dart` absents
  - `mdns_discovery_test.dart` « its new address replaces the old one » — ne compile pas : `mdns_discovery.dart`, `link_device.dart`, `dns_codec.dart` absents
  - `mdns_discovery_test.dart` « network down on reopening: it retries until it is back » — ne compile pas : `mdns_discovery.dart`, `link_device.dart`, `dns_codec.dart` absents
  - `mdns_discovery_test.dart` « stop closes the socket and sends no more query » — ne compile pas : `mdns_discovery.dart`, `link_device.dart`, `dns_codec.dart` absents
  - `mdns_discovery_test.dart` « the service is not the one of Nook » — ne compile pas : `mdns_discovery.dart`, `link_device.dart`, `dns_codec.dart` absents
  - `pairing_test.dart` « codes and confirmation a third phone cannot pair while one is already paired » — ne compile pas : `lan_phone_link.dart`, `discovery.dart`, `pairing_session.dart`, `phone_link.dart` absents
  - `pairing_test.dart` « codes and confirmation both confirm: each phone remembers the other » — ne compile pas : `lan_phone_link.dart`, `discovery.dart`, `pairing_session.dart`, `phone_link.dart` absents
  - `pairing_test.dart` « codes and confirmation both phones show the same 6 digit code » — ne compile pas : `lan_phone_link.dart`, `discovery.dart`, `pairing_session.dart`, `phone_link.dart` absents
  - `pairing_test.dart` « codes and confirmation one confirmation alone pairs nobody and lets nothing through » — ne compile pas : `lan_phone_link.dart`, `discovery.dart`, `pairing_session.dart`, `phone_link.dart` absents
  - `pairing_test.dart` « codes and confirmation the QR code phone rejects: nothing is saved nor exchanged » — ne compile pas : `lan_phone_link.dart`, `discovery.dart`, `pairing_session.dart`, `phone_link.dart` absents
  - `pairing_test.dart` « codes and confirmation the code is derived from both fingerprints and both nonces » — ne compile pas : `lan_phone_link.dart`, `discovery.dart`, `pairing_session.dart`, `phone_link.dart` absents
  - `pairing_test.dart` « codes and confirmation the scanning phone rejects: nothing is saved nor exchanged » — ne compile pas : `lan_phone_link.dart`, `discovery.dart`, `pairing_session.dart`, `phone_link.dart` absents
  - `pairing_test.dart` « port and invitation a QR code that is not a Budget invitation is refused » — ne compile pas : `lan_phone_link.dart`, `discovery.dart`, `pairing_session.dart`, `phone_link.dart` absents
  - `pairing_test.dart` « port and invitation a QR code whose fingerprint is not the one of the certificate served is refused » — ne compile pas : `lan_phone_link.dart`, `discovery.dart`, `pairing_session.dart`, `phone_link.dart` absents
  - `pairing_test.dart` « port and invitation a port already taken falls back to a free one » — ne compile pas : `lan_phone_link.dart`, `discovery.dart`, `pairing_session.dart`, `phone_link.dart` absents
  - `pairing_test.dart` « port and invitation no port is open before start() nor after stop() » — ne compile pas : `lan_phone_link.dart`, `discovery.dart`, `pairing_session.dart`, `phone_link.dart` absents
  - `pairing_test.dart` « port and invitation the fixed port is not the one of Nook » — ne compile pas : `lan_phone_link.dart`, `discovery.dart`, `pairing_session.dart`, `phone_link.dart` absents
  - `pairing_test.dart` « port and invitation the invitation is a budget://pair link to the phone » — ne compile pas : `lan_phone_link.dart`, `discovery.dart`, `pairing_session.dart`, `phone_link.dart` absents
  - `pairing_test.dart` « secret store a forgotten phone stays forgotten after a restart » — ne compile pas : `lan_phone_link.dart`, `discovery.dart`, `pairing_session.dart`, `phone_link.dart` absents
  - `pairing_test.dart` « secret store the paired phone is found again after both restart » — ne compile pas : `lan_phone_link.dart`, `discovery.dart`, `pairing_session.dart`, `phone_link.dart` absents
  - `pairing_test.dart` « secret store the private key is kept there, and the identity survives a restart » — ne compile pas : `lan_phone_link.dart`, `discovery.dart`, `pairing_session.dart`, `phone_link.dart` absents
  - `android_manifest_test.dart` « the main manifest lets the app receive multicast packets » — assertion : `CHANGE_WIFI_MULTICAST_STATE` n'est pas déclarée

## Red (lot A)

- Fichiers de test : `test/application/{sharing_pairing,sharing_sync,sharing_cuts,sharing_bank,sharing_security,sharing_stop,scheduled_occurrence_ids}_test.dart`, `test/data/sharing_migration_test.dart`, `test/helpers/{fake_phone_link,two_phones}.dart`
- Lancer : `for f in test/application/sharing_*_test.dart test/application/scheduled_occurrence_ids_test.dart test/data/sharing_migration_test.dart; do timeout 120 flutter test $f | tail -30; done`
- Contrat fixé par les tests (à respecter ou à signaler) :
  - `lib/domain/sharing/phone_link.dart` : le contrat du ticket, plus `const PhoneUnreachable()` et `const PairedPhone({required String id, required String name})` (aucun champ lu par le lot B). `phoneLinkProvider` dans `lib/application/providers.dart`.
  - `lib/application/sharing.dart` : `sharingProvider` (`Provider<Sharing>`), qui exporte aussi `Disagreement`, `SharingState`, `UnionSummary`, `SyncOutcome`.
    - `Sharing` : `offer(String accountId)`, `join(String invitation)` → `PairingAttempt`, `pairingRequests` (flux), `confirm(attempt)` → `Future<bool>`, `reject(attempt)`, `preview({String? accountId})` et `unite({String? accountId})` → `UnionSummary` (null : nouveau compte ; lèvent `PhoneUnreachable`), `resume()`, `synchronize()` → `SyncOutcome`, `settle(String disagreementId, {required bool keepMine})`, `stop()`, `watchState()` → `Stream<SharingState>` dont le premier élément est l'état courant.
    - `SharingState` : `accountId` (compte partagé sur ce téléphone, null sinon), `disagreements`, `pending` (modifications en attente). `Disagreement` : `id`, `recordId` (id de l'opération ou du paiement), `mineDeleted`, `theirsDeleted`. `UnionSummary` : `merged`, `received`, `sent`, vus du téléphone qui a scanné. `SyncOutcome` : `done`, `unreachable`, `stopped`, `updateRequired`.
  - `offer` et `join` posent le `responder` ; `synchronize` rend `done` seulement si l'échange a été écrit.
  - Les messages donnés au `PhoneLink` sont du JSON en clair (la compression est l'affaire du transport, sinon la recherche de fuite ne voit rien), avec une clé `version` (int) au premier niveau, les montants en centimes entiers, les dates en `yyyy-MM-dd`, les ids et libellés en chaînes.
  - Verrou du virement sans vis-à-vis : `updateTransaction` qui change montant ou date lève une `BudgetError` ; `deleteTransaction` ne supprime pas. `updateAccount` qui retire le mode joint d'un compte partagé lève une `BudgetError`.
  - `stop()` (et la restauration) préviennent l'autre téléphone s'il est joignable avant `forget()` : avec le contrat actuel, c'est le seul moyen qu'il l'apprenne.
  - Le schéma v15 doit être figé (`just schema-dump`, `just gen`) pour le test de migration.
- Non couvert, à voir en review :
  - Si `stop()` a lieu hors de portée, l'autre ne reçoit que `PhoneUnreachable` : « l'autre l'apprend à la prochaine tentative » n'est pas tenable avec le contrat. Seul est testé que plus rien ne passe.
  - Pas de test des identifiants d'état sans rapport (association à refaire) ni de la date du dernier changement (affichage seul, à fixer au lot C).
  - Pas de test unitaire propre à `lib/domain/sharing/` : tous les comportements passent par le seam « deux téléphones », le découpage du domaine reste libre.
  - La durée du test par tirages (limite 30 s) n'est pas mesurable tant que rien n'existe.
- Vérification des tests : analyse propre et mise en place des deux téléphones exécutée contre des bouchons jetables hors dépôt.
- En échec : 76 tests, une ligne chacun :
  - `sharing_pairing` « association both phones show the same code, and after both confirm they are paired » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_pairing` « association codes that differ, refused: nothing is stored nor sent » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_pairing` « association nothing is exchanged before both sides confirmed » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_pairing` « association only a joint account can be offered, and only one at a time » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_pairing` « association the joint mode cannot be turned off while the account is shared » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_pairing` « reuniting two histories the summary counts them before anything is written » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_pairing` « reuniting two histories 38 common, 12 on A and 5 on B: 55 operations on each phone » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_pairing` « reuniting two histories an operation absorbs at most one of the other phone: two identical coffees of one side stay two » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_pairing` « reuniting two histories the same bank reference is the same operation whatever the date » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_pairing` « reuniting two histories the settings of the account come from the phone that showed the code ; colour stays local » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_pairing` « reuniting two histories B adopts the persons of A: « Moi » becomes the other person and its operations are relabelled » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_pairing` « reuniting two histories B can create the account instead of choosing one » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_pairing` « categories same type and name, accents and case aside: the local category is used, on both sides » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_pairing` « categories an unknown category is created with its name, type, icon and colour, without the budget » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_pairing` « categories renaming stays local, and the association is kept » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « plain changes an expense entered on A shows on B with the same date, amount, person and category ; the balances are equal » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « plain changes either phone can start: B receives the changes of A and sends its own » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « plain changes label changed on A and category on B: both kept, no question » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « plain changes a deletion alone removes the operation from both, without a question » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « plain changes the settings of the account follow, the colour aside » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « plain changes a scheduled payment travels with its pause and its shift » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « plain changes unreachable: nothing is lost, the changes are counted and leave at the next sync » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « plain changes a restart keeps the share: a new session resumes and syncs » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « disagreements amount changed on both: one question on each phone, each keeps its value » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « disagreements the other fields still merge while the question is open » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « disagreements choosing on A (keepMine: true) settles both phones » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « disagreements choosing on A (keepMine: false) settles both phones » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « disagreements two contrary choices: the most recent one wins » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « disagreements deleted on A, changed on B: the question is asked, and keeping the deletion (true) settles both » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « disagreements deleted on A, changed on B: the question is asked, and keeping the deletion (false) settles both » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « scheduled payments an occurrence created on both phones offline is one operation after the sync » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « scheduled payments materializedThrough takes the latest date and the shift follows it, without a question » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « transfer with an account that is not shared only the movement of the joint account arrives, with its transferId and nothing facing it » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « transfer with an account that is not shared person and label changed on B reach A, the other movement is untouched in amount and date » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « transfer with an account that is not shared B cannot change its amount or date, nor delete it » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « transfer with an account that is not shared whatever B writes, A keeps both movements, their amount and date » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « transfer with an account that is not shared A changes the amount, then deletes: B follows » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_sync` « transfer with an account that is not shared a scheduled transfer is materialized only by the phone that has both accounts » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_cuts` « lost response then A starts: no duplicate, no question » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_cuts` « lost response A changed the same field again, then A starts: its last value, no false disagreement » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_cuts` « lost response B changed what it had received, then A starts: B wins without a question » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_cuts` « lost response A deleted what it had just added, then A starts: gone from both » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_cuts` « lost response both changed the field since, then A starts: a real disagreement » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_cuts` « lost response two responses lost in a row, then A starts » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_cuts` « lost response then B starts: no duplicate, no question » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_cuts` « lost response A changed the same field again, then B starts: its last value, no false disagreement » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_cuts` « lost response B changed what it had received, then B starts: B wins without a question » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_cuts` « lost response A deleted what it had just added, then B starts: gone from both » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_cuts` « lost response both changed the field since, then B starts: a real disagreement » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_cuts` « lost response two responses lost in a row, then B starts » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_cuts` « cut at every step of an exchange, then resumed: identical, without duplicate nor loss » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_cuts` « the union cut (request lost), then done again: no duplicate » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_cuts` « the union cut (response lost), then done again: no duplicate » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_cuts` « changes made while the exchange is running are not lost » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_cuts` « random changes, deletions, cuts and initiators (fixed seed): after two clean syncs the shared states are equal, open disagreements aside » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_bank` « one transaction imported on both phones (the same entry_reference) is one operation, entered on both » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_bank` « one transaction imported on both phones (fallback references that differ: date, amount and raw label) is one operation, entered on both » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_bank` « an entry typed by hand wins over the operation created by the bank » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_bank` « the same reference with another amount stays two operations » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_bank` « a pending transaction of B is handled when the operation arrives » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_bank` « B fetches the bank after receiving the operation (entry-88): nothing « non saisie », no second operation » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_bank` « B fetches the bank after receiving the operation (budget-fallback:bbbb): nothing « non saisie », no second operation » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_security` « no message holds the name, identifier, balance or an operation of an account that is not shared » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_security` « hostile messages mistyped, out of bounds or aimed at another account: refused without writing anything » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_security` « hostile messages a scheduled payment bearing the id of a private one is refused » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_security` « hostile messages a bad response is not written by the initiator » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_security` « hostile messages a version that is not understood pauses the sync and asks for the update » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_stop` « stopping: each phone keeps its copy, nothing passes any more, the other one learns it » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_stop` « stopping while the other is away: its later changes do not pass » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_stop` « resuming with nothing shared does not listen » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_stop` « the backup holds the persons, never the association » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `sharing_stop` « restoring a backup stops the share: old data does not come back to the other phone » — ne compile pas : `application/sharing.dart` et `domain/sharing/phone_link.dart` absents
  - `scheduled_occurrence_ids` « the id of an occurrence is a UUID v5 of the payment and its due date » — assertion : les identifiants des échéances sont des UUID v4 aléatoires
  - `scheduled_occurrence_ids` « a shifted occurrence keeps the id of its original due date » — assertion : les identifiants des échéances sont des UUID v4 aléatoires
  - `scheduled_occurrence_ids` « both movements of a transfer, and their transferId, are deterministic » — assertion : les identifiants des échéances sont des UUID v4 aléatoires
  - `sharing_migration` « migrates v14 to v15: all data is kept » — le schéma 15 n'existe pas

## Green (lot B)

- Fichiers : `lib/domain/sharing/phone_link.dart`, `lib/data/link/` (15 fichiers, dont `lan_phone_link.dart`, `android_qr_scanner.dart`, `multicast_lock.dart`), `pubspec.yaml`, `pubspec.lock`, `android/app/{build.gradle.kts,src/main/AndroidManifest.xml}`, `android/app/src/main/kotlin/dev/budget/budget/{MainActivity,SharingChannel}.kt`
- Changement : portage de `nook_link` réduit à une requête et sa réponse par connexion TLS épinglée (JSON compressé, borne avant et après décompression), un seul téléphone associé, empreinte du QR code vérifiée. Verrou multicast entre `start()` et `stop()`, scanner Google Code Scanner. Port 47831.
- Suite : `timeout 120 flutter test test/data/link test/android_manifest_test.dart` : 53 réussis, 0 échec ; `flutter analyze` propre sur `lib/data/link`, `lib/domain/sharing`, `test/data/link` ; `flutter build apk --debug` réussi (`JAVA_HOME=/opt/android-studio/jbr`). Suite complète non lancée (après la fusion des lots).
- Questions ouvertes :
  - Ajouts au contrat : `QrScanner.supported` (faux hors Android, `scan()` rend alors null) et `QrScannerUnavailable` (lecteur Play Services impossible à ouvrir) dans `phone_link.dart`.
  - `PairedPhone.name` est facultatif (l'aide de test du lot A le remplit) ; le transport réel le laisse null.
  - Aucun provider pour `PhoneLink` ni `QrScanner` : à brancher par le lot A ou C (`LanPhoneLink(secrets:, discovery: MdnsDiscovery())`, `const AndroidQrScanner()`).
  - Scanner et verrou multicast à essayer sur téléphone.

## Red (lot C)

- Fichiers de test : `test/ui/screens/joint/{joint_pairing,joint_screen,joint_auto_sync,joint_guards,joint_layout}_test.dart`, `test/application/sharing_state_test.dart`, `integration_test/joint_share_test.dart`, `test/helpers/joint_screen.dart`
- Lancer : `for f in test/ui/screens/joint/*_test.dart test/application/sharing_state_test.dart; do timeout 120 flutter test $f | tail -30; done` puis `just e2e-file joint_share`
- État à la fin du red : `lib/application/sharing.dart` (lot A) n'existe pas encore, aucun de ces fichiers ne compile. Vérifié sur une copie jetable avec des bouchons : `flutter analyze` ne signale rien d'autre que ce qui manque, et les trois tests du virement verrouillé échouent sur leur assertion (`add.sharedLock` absent). La mécanique des autres (deux téléphones dans un test widget) n'a pas pu être exécutée.
- Contrat ajouté, compatible avec le lot A :
  - `lib/application/providers.dart` : `phoneLinkProvider` (lot A) et `qrScannerProvider` (`Provider<QrScanner>`, `AndroidQrScanner` par défaut). `phoneLinkProvider` doit avoir une valeur par défaut hors test.
  - `SharingState.lastSync` (`DateTime?`, dernier échange réussi, à l'heure du `Clock`, gardé après redémarrage) et `SharingState.unreachable` (`bool`, la dernière tentative n'a pas trouvé l'autre).
  - `Disagreement.label` (`String`), `mine` et `theirs` (`DisagreementVersion?` : `amount` `Money?`, `date` `DateTime?`, `label` `String?`, `changedAt` `DateTime?`). `changedAt` = heure du `Clock` au changement fait par le cas d'usage.
  - `UnionSummary.otherName` et `accountName` (`String`).
  - Déclenchement : une modification du compte joint synchronise après un délai de regroupement compris entre 500 ms et 5 s ; `paused` arrête le lien (`stop()`), `resumed` reprend et synchronise. Fermer la feuille du QR code sans association arrête le lien.
- Clés : `sync.joint` (carte de Synchro), `account.share`, `joint.qr`, `joint.into.same|new`, `joint.sum.merged|received|sent`, `joint.conflict.<recordId>`, `joint.choice.mine|theirs` (sémantique : bouton radio, `checked`), `joint.update` (mise à jour demandée), `backup.restore.sharing`, `add.sharedLock` (explication du verrou).
- Libellés absents de la maquette, fixés par les tests : « Association impossible » (QR code étranger ou `join` en échec), « Lecteur de QR code indisponible », « Téléphone de X introuvable » après une union en échec (la feuille reste ouverte, « Partager ce compte » réessaie). Anglais : « The same joint account on two phones », « Show my QR code », « Scan the other phone's QR code », « Sync now », « Stop sharing », « Léa's phone not found ». Le résumé cite le nom partagé du compte (« Hugo partage « Maison commune » »), sans les quatre chiffres, qui ne sont pas partagés.
- Sans `QrScanner.supported`, le bouton « Scanner » n'apparaît pas.
- Non couvert :
  - « App verrouillée » : le réglage de verrou biométrique n'a pas d'écran de verrouillage dans le code. Seul l'arrière-plan (`paused`) est testé ; si le verrou arrive, `start()` doit attendre le déverrouillage.
  - Verrou d'un virement programmé sans vis-à-vis : sa forme en base vient du lot A.
  - Échec réseau pendant `preview` (avant la confirmation de l'union), vrai scanner, textes anglais autres que ceux ci-dessus, docs.
- En échec : 42 tests. Sauf mention, la cause est la même : ne compile pas (`application/sharing.dart`, `phoneLinkProvider`, `qrScannerProvider` absents).
  - `joint_pairing` « not shared: the screen explains the share and offers to show or to scan a QR code » — ne compile pas
  - `joint_pairing` « the app shows its QR code, then both compare the code and the screen shows the phone of the other person » — ne compile pas
  - `joint_pairing` « closing the QR code sheet stops listening » — ne compile pas
  - `joint_pairing` « codes that differ: nothing is shared » — ne compile pas
  - `joint_pairing` « the app scans: the account is united with the local one, after a summary » — ne compile pas
  - `joint_pairing` « the app scans: a new account can be created instead » — ne compile pas
  - `joint_pairing` « the network fails during the union: the sheet says so and the union can be tried again » — ne compile pas
  - `joint_pairing` « a cancelled scan leaves the screen as it was » — ne compile pas
  - `joint_pairing` « a QR code reader that cannot open is reported » — ne compile pas
  - `joint_pairing` « a QR code of something else is refused » — ne compile pas
  - `joint_pairing` « without a QR code reader, only showing the code is offered » — ne compile pas
  - `joint_pairing` « the screen speaks English » — ne compile pas
  - `joint_screen` « the Sync tab leads to the joint account screen » — ne compile pas
  - `joint_screen` « « Modifier le compte » of a joint account leads to the screen, another account has no such entry » — ne compile pas
  - `joint_screen` « shared and up to date: state, last sync, and the entries say with whom » — ne compile pas
  - `joint_screen` « « Synchroniser maintenant » brings what the other phone has » — ne compile pas
  - `joint_screen` « the other phone not found: the screen says so and counts the changes waiting » — ne compile pas
  - `joint_screen` « a version of the app not understood asks for the update » — ne compile pas
  - `joint_screen` « a disagreement shows both versions, none preselected, and the choice settles both phones » — ne compile pas
  - `joint_screen` « deleted on the other phone, changed here: the choice is between keeping and deleting » — ne compile pas
  - `joint_screen` « stopping asks first, then each phone keeps its copy » — ne compile pas
  - `joint_auto_sync` « at launch the shared account is synced » — ne compile pas
  - `joint_auto_sync` « without a share, the link is never started » — ne compile pas (garde : passera dès que ça compile)
  - `joint_auto_sync` « a change of the joint account is synced, and close changes make one sync » — ne compile pas
  - `joint_auto_sync` « a change of another account does not sync » — ne compile pas
  - `joint_auto_sync` « what the sync writes does not start another one » — ne compile pas
  - `joint_auto_sync` « in the background the app does not listen, and it resumes and syncs when it comes back » — ne compile pas
  - `joint_guards` « restoring a shared account announces the end of the share » — ne compile pas
  - `joint_guards` « without a share the restore sheet says nothing about it, and with one it does » — ne compile pas
  - `joint_guards` « a shared account stays joint (account.joint) » — ne compile pas
  - `joint_guards` « a shared account stays joint (account.savings) » — ne compile pas
  - `joint_guards` « a transfer from an account that is not here: amount, date and deletion are locked, with the reason » — ne compile pas ; avec bouchons : `add.sharedLock` absent
  - `joint_guards` « a locked transfer still takes another person, category and label » — ne compile pas ; avec bouchons : `add.sharedLock` absent
  - `joint_guards` « the lock is only for the movement without the other account: a transfer with both accounts here is free » — ne compile pas ; avec bouchons : `add.sharedLock` absent
  - `joint_layout` « at 320 dp and 1.5 text: the screen, the QR code and the code » — ne compile pas
  - `joint_layout` « at 320 dp and 1.5 text: where to put the account » — ne compile pas
  - `joint_layout` « at 320 dp and 1.5 text: a disagreement and its two versions » — ne compile pas
  - `joint_layout` « at 320 dp and 1.5 text: offline, in English » — ne compile pas
  - `sharing_state` « the state gives the last successful sync and says when the other phone was not found » — ne compile pas
  - `sharing_state` « a disagreement gives both versions and when each was made » — ne compile pas
  - `sharing_state` « the summary names the other person and the shared account » — ne compile pas
  - `joint_share` (E2E) « associate a second phone, receive an operation, settle a disagreement, stop sharing » — ne compile pas

## Green (lot A)

- Fichiers : `lib/domain/sharing/{shared_state,merge,wire,sharing_repository}.dart`, `lib/application/{sharing,sharing_data}.dart`, `lib/data/repositories/drift_sharing_repository.dart`, `lib/data/db/database.dart` (+ `.g.dart`), `lib/application/{providers,entry,scheduled,accounts,backup,sync}.dart`, `lib/domain/{budget_error,backup/backup_codec,forecast/balance_forecast}.dart`, `drift_schemas/drift_schema_v15.json`, `test/data/generated_migrations/` (généré)
- Changement : table `shares` (v15, un JSON), fusion à trois versions et réunion en fonctions pures, messages bornés, `Sharing` (deux files : demandes reçues et envoyées), échéances en UUID v5. Un virement sans son autre compte ici : montant, date et suppression verrouillés, admis seul dans une sauvegarde d'un compte joint, prévu avec son signe.
- Suite : 1733 réussis, 6 échecs, tous des chargements de tests rouges du lot C (`test/ui/screens/joint/*`, `test/application/sharing_state_test.dart`) ; baseline 1606. Les tests du lot A passent ; `flutter analyze lib` propre (`flutter analyze` complet : restent les tests du lot C). Test par tirages : 1,0 s (rejoué hors dépôt sur 3 graines de 150 tirages, sans écart).
- Questions ouvertes :
  - `lib/domain/operations/operations_list.dart` ne garde que le débit d'un virement : un virement reçu vers le compte joint sans son autre compte n'apparaît pas dans Opérations. À corriger au lot C.
  - Lot C : `lastSync`, `unreachable`, versions d'un désaccord avec `changedAt` et noms du résumé ne sont pas faits (`Share.data` est du JSON : pas de migration) ; synchro au lancement et après modification non branchée.
  - Un virement sans son autre compte reste verrouillé après l'arrêt du partage.
  - La réunion ne rapproche pas deux paiements programmés identiques saisis de chaque côté (ids différents) : ils seraient en double.
  - `accounts:` reste facultatif dans `entry.dart` (des tests appellent sans).

## Red (compléments du lot A)

`test/application/sharing_leftovers_test.dart`, écrit par l'orchestrateur après le green du lot A :

- À la réunion, deux paiements programmés de même type, même montant, même rythme et même prochaine échéance n'en font qu'un, un pour un ; celui du téléphone qui a affiché le QR code reste, les opérations de l'autre suivent son identifiant.
- Un virement reçu dont l'autre compte n'est pas ici apparaît dans Opérations.
- Le verrou d'un virement seul ne vaut que pendant le partage : `updateTransaction` et `deleteTransaction` prennent `overrideShared` (faux par défaut), que l'écran passe quand le compte n'est pas partagé.

## Green (lot C)

- Fichiers : `lib/ui/screens/joint/{joint_screen,pairing_sheet,conflict_sheet}.dart`, `lib/ui/widgets/{joint_card,joint_labels,shown_label,round_icon_button}.dart`, `lib/ui/screens/` (accounts, add, dashboard, operations, scheduled, settings, sync), `lib/ui/shell.dart`, `lib/application/{sharing,sharing_auto,providers,navigation,entry,scheduled}.dart`, `lib/domain/{sharing/merge,operations/operations_list}.dart`, `lib/l10n/` (ARB et généré), `pubspec.{yaml,lock}` (`qr`), `docs/dev/rules.md`, `GLOSSARY.md`, `README.md`, `docs/privacy/index.html`, `test/helpers/joint_screen.dart` (`settle` seul)
- Changement : écran du compte joint (sous-écran du shell, barre du bas gardée comme sur la maquette), feuilles d'association et de désaccord, entrées, état sur la carte, verrou du virement, dialogue de restauration. `SharingAuto` synchronise au lancement, au retour et 1 s après une modification. État observable ajouté (dernière synchro, introuvable, mise à jour requise, versions datées d'un désaccord, noms du résumé). Compléments du lot A faits.
- `settle` : 25 tours de 2 ms + 50 ms simulées passés à 200 tours de 1 ms + 6 ms. Les futures créées en zone réelle avaient besoin de plus de tours ; aucune vérification touchée.
- Suite : 1776 réussis, 5 échecs (baseline 1606), tous des tests qui paraissent faux (ci-dessous). `just e2e-file joint_share` réussi. `flutter analyze --fatal-infos` propre ; `just lint` échoue sur le seul format de `joint_pairing_test.dart`, indexé tel quel. Suite E2E complète non lancée.
- Tests qui paraissent faux (non modifiés) :
  - `joint_guards_test.dart`, les trois tests du verrou : ils attendent le verrou sans aucun partage, alors que le complément du lot A et la consigne ne verrouillent que pendant le partage. Vérifié : avec un verrou sans cette condition, les 7 tests du fichier passent. Correction : partager le compte dans ces tests (ou revenir sur la règle, `_locked` dans `add_screen.dart`).
  - `joint_pairing_test.dart` « codes that differ » : `theirs` est la tentative du téléphone qui scanne, à qui `FakeNetwork` donne toujours `482913` ; `105377` va à l'autre. Vérifié : avec `482913`, le test passe.
  - `joint_account_test.dart` (ticket Y02) « does not offer to share it yet » : il refuse tout texte « Partager » dans « Modifier le compte », que ce lot doit afficher. Retirer la ligne 135 et « does not offer to share it yet » du titre.
- Écarts à relire :
  - Le bouton Synchro de l'accueil a pour infobulle « Synchronisation » (comme la maquette), son libellé vocal reste « Synchro » : sinon les tests trouvaient deux « Synchro ».
  - Réunion des paiements programmés : un virement dont l'autre compte est sur le téléphone qui scanne n'est jamais absorbé (deux virements de 400 € le même jour depuis deux comptes personnels sont deux apports).
  - Les messages portent un champ `changed` (date du dernier changement par enregistrement).
  - Une association jamais réunie est abandonnée au lancement suivant.
- Questions ouvertes :
  - À essayer sur deux vrais téléphones : scanner, mDNS, pause de l'app pendant une association.
  - La réunion ne propose que les comptes joints de ce téléphone (et « Créer un nouveau compte ») ; sans compte joint, l'entrée Synchro est absente, comme sur la maquette : il faut d'abord en créer un.

### Tests corrigés par l'orchestrateur après le green du lot C

- `joint_guards_test.dart` : les trois tests du verrou partagent maintenant le compte, puisque le verrou ne vaut que pendant le partage. Ajout du cas inverse : sans partage, un virement seul se modifie et se supprime.
- `joint_pairing_test.dart` : le code `105377` est celui que l'app affiche, pas celui de l'autre téléphone ; les deux sont vérifiés.
- `test/ui/screens/accounts/joint_account_test.dart` (Y02) : retrait de « pas de bouton Partager », que ce ticket ajoute.

## Review

Verdict : **fix first**. Points à corriger, avec la décision prise pour chacun.

1. **Perte d'argent** (`merge.dart`, réunion) : deux virements du même jour et du même montant, chacun venu du compte personnel d'un des deux, étaient réunis en un seul. Décision : deux enregistrements qui ont chacun leur autre compte sur leur téléphone (`sideOwn` des deux côtés) ne sont jamais appariés, par aucune règle.
2. **Sauvegarde impossible à restaurer** (`backup_codec.dart`) : un mouvement seul n'est admis que sur un compte joint. Décision : un virement à un seul mouvement est valide quel que soit le type du compte ; plus de deux mouvements restent refusés. Le contrôle des montants n'est pas ajouté : il refuserait d'anciennes sauvegardes acceptées aujourd'hui.
3. **Fuite avant l'accord** (`preview`) : l'état du compte choisi partait avant « Partager ce compte ». Décision : `preview` ne demande que l'état du compte offert par l'autre et calcule le résumé sur place ; rien du téléphone qui a scanné ne part avant `unite`.
4. **Virement programmé seul, entrant** (`add_screen.dart`) : l'écran inverse le signe. Décision : garder le signe d'origine, pendant et après le partage.
5. **Doublon bancaire** (`merge.dart`) : une opération déjà synchronisée, liée à R1 sur A, et une opération nouvelle créée depuis R1 sur B doivent n'en faire qu'une ; celle déjà connue des deux reste.
6. **Balayage** (`scheduled_section.dart`) : un virement programmé verrouillé ne se supprime pas pendant le partage ; l'écran dit pourquoi.
7. **Après l'arrêt** (`scheduled.dart`) : un virement programmé sans son autre compte est créé comme mouvement seul quand son compte n'est plus partagé ; pendant le partage, il reste ignoré.
8. **Recatégorisation** (`sharing_data.dart`) : une catégorie déjà locale garde son identifiant ; le rapprochement par nom ne sert que pour une catégorie inconnue.
9. **Port rouvert** (`sharing.dart`) : un arrêt pendant une synchro ne doit pas rouvrir le lien.
10. **Coût** : `_stamp` relit tout à chaque écriture. À mesurer avec 5 000 opérations ; au-delà de 50 ms par écriture, le rendre local à l'enregistrement modifié.

## Red (review)

- Fichiers de test : `test/application/sharing_review_test.dart`, `test/ui/screens/joint/joint_review_test.dart` ; adapté : `test/application/restore_backup_test.dart` (« a transfer with a single leg is refused », qui exigeait le refus d'un mouvement seul sur un compte courant, devient « a transfer with three legs is refused » ; il passe)
- Lancer : `for f in test/application/sharing_review_test.dart test/ui/screens/joint/joint_review_test.dart; do timeout 120 flutter test $f -r expanded | tail -30; done`
- Contrat supposé (à respecter ou à signaler) : au point 6, le balayage d'un virement programmé verrouillé ne demande pas « Supprimer ce paiement programmé ? » et montre le texte existant `sharedLockHint` (« L'autre compte de ce virement n'est pas sur ce téléphone… »), une seule fois.
- Point 2 : deux mouvements qui ne s'annulent pas sont acceptés aujourd'hui (le codec ne compte que les mouvements) ; « restent refusés » demande donc un contrôle à ajouter.
- Test par tirages (graine 27122026, 6 tirages, environ 1 s) : passe, aucun autre défaut ; rejoué une fois sur 150 graines consécutives, sans écart. Il compare les catégories par leur icône (le renommage reste local) et n'a ni deux catégories de même nom sur un téléphone, ni virement avant l'association (points 8 et 1).
- Non couvert : point 10 (mesure, pas un test).
- En échec : 26 tests, une ligne chacun :
  - `sharing_review` « 1. same date, amount and label: both movements stay » — résumé (1, 0, 0) au lieu de (0, 1, 1) : les deux virements sont réunis
  - `sharing_review` « 1. same date and amount: both movements stay » — même cause
  - `sharing_review` « 1. same bank reference: both movements stay » — même cause
  - `sharing_review` « 1. each personal account keeps its movement […] both backups can be restored » — le virement de B n'a plus de mouvement sur le compte joint
  - `sharing_review` « 2. is valid on a current account » — `IncompleteTransfer`
  - `sharing_review` « 2. after the share, the joint account becomes a current account […] » — `IncompleteTransfer` à la restauration
  - `sharing_review` « 3. the preview sends nothing of the chosen account » — le message `preview` porte l'état du compte de B
  - `sharing_review` « 5. the same entry_reference, A starts […] » — deux opérations au lieu d'une
  - `sharing_review` « 5. the same entry_reference, B starts […] » — deux opérations au lieu d'une
  - `sharing_review` « 5. fallback references, A starts […] » — deux opérations au lieu d'une
  - `sharing_review` « 5. fallback references, B starts […] » — deux opérations au lieu d'une
  - `sharing_review` « 7. after the share, is made as one signed movement, once » — aucun mouvement créé
  - `sharing_review` « 8. two categories of one name on A » — une opération passe dans l'autre catégorie
  - `sharing_review` « 8. two categories of one name on B » — même cause
  - `sharing_review` « 8. an archived category and its successor on A » — l'opération passe dans la catégorie archivée
  - `sharing_review` « 8. an archived category and its successor on B » — même cause
  - `sharing_review` « 8. an identifier known on both phones under other names […] » — l'opération de B passe de `b-grocer` à `cat-groceries`
  - `sharing_review` « 9. this phone stops while a sync is opening the link » — le lien reste ouvert
  - `sharing_review` « 9. the other phone stops while a sync is opening the link » — le lien reste ouvert
  - `sharing_review` « 9. this phone stops while a resume is opening the link » — le lien reste ouvert
  - `sharing_review` « 9. the other phone stops while a resume is opening the link » — le lien reste ouvert
  - `joint_review` « 4. while the account is shared, saving sp-in with another label keeps 20000 » — le signe inversé est pris pour un changement de montant verrouillé, le libellé n'est pas enregistré
  - `joint_review` « 4. after the share, saving sp-in with another label keeps 20000 » — enregistré à −20000
  - `joint_review` « 4. after the share, a new amount stays money coming in » — enregistré à −15000
  - `joint_review` « 6. a swipe does not delete it while shared, and says why » — la confirmation de suppression s'ouvre

## Green (review)

- Fichiers : `lib/domain/sharing/{merge,sharing_repository}.dart`, `lib/domain/backup/backup_codec.dart`, `lib/application/{sharing,sharing_data,scheduled,backup}.dart`, `lib/data/db/database.dart` (+ `.g.dart`), `lib/data/repositories/drift_sharing_repository.dart`, `lib/ui/screens/{add/add_screen,accounts/scheduled_section}.dart`, `drift_schemas/drift_schema_v15.json`, `test/data/generated_migrations/schema_v15.dart` (généré), `docs/adr/0008-synchro-du-compte-joint.md`
- Changement : les dix points sont corrigés, ADR mis à jour (1, 3, 5, 7, 8). Au point 10, la table `share_touches` (dans v15) et des déclencheurs temporaires datent les écritures sans relire le compte. Au point 7, seul un compte joint, ou qui l'a été, crée le mouvement seul : un virement sans destination ailleurs reste ignoré (`materialize_atomicity_test.dart`).
- Point 10, `_stamp` à 5 000 opérations : avant 77 à 123 ms par écriture (jusqu'à 685 ms juste après la réunion), après 0,06 à 0,14 ms (1 ms à la première). Mesure par un test jetable, supprimé.
- Suite : 1825 réussis, 0 échec (baseline 1606) ; `just lint` propre. Pas d'E2E.
- Scénarios voisins essayés (test jetable) : réponse perdue pour les points 5 et 8, dans les quatre ordres de reprise, sans perte ni doublon d'opération.
- Questions ouvertes :
  - Trouvé, non corrigé : si B lie son propre virement (depuis son compte personnel) à la transaction d'une opération déjà connue des deux, que A vient de lier, il reste deux opérations et le solde joint compte la somme deux fois. L'absorber orphelinerait le mouvement personnel de B ; le rattacher demanderait d'assouplir `checkScope`.
  - La date affichée d'un désaccord suit toute réécriture de l'enregistrement, même sans changement d'un champ partagé (référence bancaire adoptée).
  - `_state` (écran affiché) et `hasUnsent` relisent toujours tout le compte après une modification : non mesurés à part.
  - Le schéma v15 a une table de plus : un appareil qui a déjà installé une version non commitée en v15 doit être réinstallé.

## Review (seconde)

Verdict : **fix first**. Les dix points sont corrigés ; reste à faire, avec la décision prise :

11. **Deux vraies opérations réunies** (`merge.dart`, `sharing_data.dart`) : le repli date, montant et libellé brut s'applique aussi entre deux `entry_reference` différentes. Décision : `bank_transactions` retient si la référence est une `entry_reference` (colonne nullable, v15) et `bank` la transporte. Le repli ne vaut que si l'une des deux références est connue comme n'étant **pas** une `entry_reference`. Provenance inconnue (ligne d'avant v15) : référence `budget-fallback:` = non, sinon traitée comme une `entry_reference`. Un doublon visible vaut mieux qu'une opération perdue. **À la réunion des historiques**, la règle date et montant reste pour les provenances inconnues (sinon tout l'historique d'une banque sans `entry_reference` serait doublé), mais deux références connues comme `entry_reference` et différentes ne sont jamais réunies. Tests : « 11. when the histories are reunited ».
12. **Prénom perdu** (`account_sheet.dart`) : l'entrée « Partager » apparaît dès que l'interrupteur « Compte joint » est activé, et l'ouvrir enregistre d'abord la feuille. Si la feuille n'est pas valide, elle reste ouverte avec son erreur.
13. **Montant verrouillé corrigé par la banque** (`bank_links.dart`) : `linkBankTransaction` avec `correctAmount` sur un mouvement verrouillé d'un compte partagé lève `LockedTransfer` sans rien écrire, et l'écran le dit.
14. **Confidentialité** : la page dit que l'app s'annonce sur le Wi-Fi pendant le partage ou l'association.
15. **Textes** : la suppression d'un paiement programmé en désaccord s'accorde au masculin (fr).

## Red (review, seconde)

- Fichiers de test : `test/application/sharing_review_test.dart`, `test/ui/screens/joint/joint_review_test.dart`, `test/data/banking/banking_mapping_test.dart` (provenance à l'import), `test/data/sharing_migration_test.dart` (v14 → v15)
- Lancer (un fichier à la fois) : `for f in test/application/sharing_review_test.dart test/ui/screens/joint/joint_review_test.dart test/data/banking/banking_mapping_test.dart test/data/sharing_migration_test.dart; do timeout 200 flutter test $f -r expanded | tail -30; done`
- Contrat supposé (à respecter ou à signaler) :
  - `BankTransaction.isEntryReference` (`bool?`, paramètre nommé facultatif), rempli par `mapBankTransaction` (vrai pour `entry_reference`, faux pour `transaction_id` seul ou aucun des deux) et gardé par `importNew` puis `known()`. `EnableBankingSource` recrée la ligne : il doit le recopier.
  - Colonne `bank_transactions.is_entry_reference`, nulle après migration ; `drift_schema_v15.json` et les schémas générés à refaire.
  - Point 13 : l'écran montre le texte `sharedLockHint`.
  - Point 15 : « Supprimé sur l'autre téléphone, modifié ici », « Supprimé ici, modifié sur l'autre téléphone », « Supprimé sur un téléphone et modifié sur l'autre avant la synchro. », « Le garder », « Le supprimer », « supprimé … », « modifié … ». Une opération reste au féminin (test existant de `joint_screen_test.dart`). Vérifié : en remettant le féminin dans les attentes, les deux tests du point 15 passent.
- Tests existants à adapter pour l'ancien repli : aucun repéré à la lecture (ils utilisent une même référence ou des `budget-fallback:`) ; à confirmer au green.
- En échec : 18 tests, une ligne chacun :
  - `sharing_review` « 11. one linked to an operation both know, one new, A starts » — le second achat est absorbé : une opération au lieu de deux
  - `sharing_review` « 11. one linked to an operation both know, one new, B starts » — même cause
  - `sharing_review` « 11. two new ones, A starts » — une opération au lieu de deux
  - `sharing_review` « 11. two new ones, B starts » — même cause
  - `sharing_review` « 11. the second purchase, entered on one phone only […] » — la ligne `e-2` de B est marquée traitée à tort
  - `sharing_review` « 11. unknown provenance on both sides: two operations » — une opération
  - `sharing_review` « 13. it is refused and nothing is written » — le montant verrouillé est corrigé
  - `joint_review` « 12. a current account turned joint offers to share […] » — `account.share` absent
  - `joint_review` « 12. a name just typed […] is saved before the share opens » — le prénom est perdu
  - `joint_review` « 12. an invalid sheet stays open with its error […] » — la feuille se ferme, pas d'erreur
  - `joint_review` « 13. […] the screen says why it cannot » — aucun message
  - `joint_review` « 15. deleted on the other phone » — texte au féminin
  - `joint_review` « 15. deleted here » — texte au féminin
  - `banking_mapping` « entry_reference », « entry_reference before transaction_id », « transaction_id only », « neither » (4) — ne compile pas : `BankTransaction.isEntryReference` absent (tout le fichier ne charge pas d'ici là)
  - `sharing_migration` « v14 to v15: a bank line is kept, its provenance unknown » — `no such column: is_entry_reference`
- Hors des points, constaté par un essai jetable, sans test :
  - À la réunion des historiques, deux achats du même jour et du même montant avec deux `entry_reference` différentes, un de chaque côté, sont réunis en un seul (résumé `merged: 1`) : la règle « même date et montant » de la réunion ne regarde pas la provenance. Le point 11 n'est testé que pour la synchro ; à trancher.
  - `linkBankTransaction` avec `correctAmount` sur un virement aux deux mouvements ne corrige que l'un des deux (+210,00 / −200,00).

## Green (review, seconde)

- Fichiers : `lib/domain/sharing/{shared_state,merge,wire}.dart`, `lib/domain/reconciliation/reconciliation.dart`, `lib/domain/backup/backup_codec.dart`, `lib/application/{sharing,sharing_data,bank_links,backup}.dart`, `lib/data/banking/{banking_mapping,enable_banking_source}.dart`, `lib/data/db/database.dart` (+ `.g.dart`), `lib/data/repositories/drift_bank_sync_repository.dart`, `lib/ui/screens/{accounts/account_sheet,accounts/accounts_screen,associations/associate_drawer,joint/conflict_sheet}.dart`, `lib/l10n/` (ARB fr et généré), `drift_schemas/drift_schema_v15.json`, `test/data/generated_migrations/schema_v15.dart` (généré), `docs/adr/0008-synchro-du-compte-joint.md`, `docs/privacy/index.html`
- Changement : points 11 à 15 corrigés. La provenance de la référence est en base (v15), dans la sauvegarde et dans `bank` ; une ligne inconnue la prend quand elle est relue. « Partager » apparaît aussi sur un nouveau compte, et l'enregistrement qu'il déclenche ne touche pas au solde si le champ n'a pas été modifié. La page de confidentialité dit l'annonce mDNS (nom « Budget », identifiant technique, IP, port) et l'exception de l'association à « seulement quand l'application est ouverte ».
- Suite : 1854 réussis, 0 échec (baseline 1606) ; `just lint` propre ; `flutter build apk --debug` réussi. Pas d'E2E. Aucun test existant ne supposait l'ancien repli.
- Questions ouvertes :
  - Une ligne d'avant v15 avec un `transaction_id` seul est traitée comme une `entry_reference` à la synchro : doublon visible possible.
  - À la réunion, une `entry_reference` connue face à une référence de provenance inconnue est encore réunie par date et montant (conforme à la décision).
  - `correctAmount` sur un virement aux deux mouvements n'en corrige qu'un (déjà là, hors points).
  - Le schéma v15 a une colonne de plus : réinstaller un appareil qui a une version non commitée en v15.

## Answer

- **Construit** : partage d'un compte joint entre deux téléphones sur le même Wi-Fi : association par QR code et code à comparer, réunion des historiques, synchro automatique, désaccords tranchés par l'utilisateur, arrêt du partage. Schéma v15.
- **Décisions** : ADR 0008 (état complet et dernier état commun, au lieu du moteur de Nook ; en cas de doute sur une référence bancaire, deux opérations plutôt qu'une perdue).
- **Reviews** : deux, « fix first » les deux fois, 15 points corrigés avec leurs tests. Les corrections de la seconde (points 11 à 15) ont été relues par l'orchestrateur, sans troisième review.
- **Vérifié** : `just test-summary` 1854 tests verts (baseline 1606), `just lint` propre, `just e2e-summary` vert dont `joint_share`, `flutter build apk --debug` réussi.
- **Reste à faire par l'utilisateur**, sur deux vrais téléphones et le même Wi-Fi : scan du QR code, découverte de l'autre téléphone, saisie d'un côté et arrivée de l'autre, coupure du Wi-Fi puis reprise, passage de l'app en arrière-plan. Rien de cela n'est couvert par les tests.
- **Limites connues** : dans `.scratch/FOLLOWUPS.md` (lignes Y03 et B06).
