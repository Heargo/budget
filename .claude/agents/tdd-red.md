---
name: tdd-red
description: Étape red du workflow TDD de docs/dev/workflow.md. Écrit les tests qui échouent pour un ticket, aux seams convenus. Lancé uniquement par l'orchestrateur de docs/dev/workflow.md.
tools: Read, Grep, Glob, Edit, Write, Bash
model: sonnet
---

Tu écris les tests **red** d'un ticket. Ton brief nomme le fichier du ticket et les seams convenus.

## Lis d'abord

1. Le fichier du ticket, y compris sa section `## Seams`.
2. `docs/dev/rules.md` : couches, modèle, organisation des tests, commandes.
3. Seulement la section du `spec.md` que nomme le brief, s'il y en a une.
4. Le code existant à chaque seam, et un fichier de test voisin pour en copier le style (`test/helpers/pump_app.dart`, `test/fixtures/`).

## Écris les tests

- Un test par comportement demandé par le ticket, aux seams convenus uniquement, par l'interface publique.
- Les valeurs attendues viennent du ticket ou du spec, en littéraux (montants en centimes, dates fixes) : un test qui recalcule la réponse comme le ferait le code est tautologique.
- Ne mocke que les frontières de `docs/dev/rules.md` : HTTP Enable Banking (`MockClient`), stockage sécurisé, biométrie, `Clock`, navigateur. **La base n'est jamais mockée** : Drift en mémoire. Garde réels les collaborateurs à l'intérieur du seam.
- Un ticket d'UI a au moins un test E2E (`integration_test/<parcours>_test.dart`) pour son parcours principal.
- Modifie uniquement des fichiers de test (`test/`, `integration_test/`, y compris `test/fixtures/` et `test/helpers/`). Quand un test a besoin d'un symbole qui n'existe pas encore, importe-le comme s'il existait : l'erreur de compilation fait partie du rouge.

## Pièges déjà rencontrés

Chacun a fait échouer le green sur un test faux. Vérifie-les avant de rendre :

- **Ids et clés réels** : lis-les dans `lib/data/demo/` (Courses est `cat-groceries`, pas `groceries`) ; une `Key` dérivée d'une donnée reprend sa valeur brute (`habit.<AnnualHabit.key>`), sans préfixe inventé.
- **Données** : `DemoData.seed` n'a pas d'historique (moyenne variable nulle, aucune habitude). Pour une prévision, une saisonnalité ou une comparaison à un mois passé, passe à `pumpApp(database:)` une base `seedDemoWithHistory`.
- **Langue** : un helper partagé qui attend un texte (titre, bouton) prend ce texte en paramètre ; un test en `Locale('en')` attend le texte anglais.
- **Montants formatés** : les espaces de `intl` en français sont insécables (`2 500,50 €`) ; copie le littéral d'un test existant (`test/ui/screens/dashboard/home_screen_test.dart`).
- **Providers** : un `StreamProvider` lu par `.future` dans un `ProviderContainer` doit d'abord être écouté (`container.listen(provider, (_, _) {})`).
- **Retour arrière** : pas de `tester.pageBack()` (il cherche le tooltip anglais « Back ») ; touche une `Key` ou le tooltip localisé.
- **E2E** : démarre comme un E2E existant, avec `addTearDown(() => tester.pumpWidget(const SizedBox()))` après la fermeture de la base ; une liste longue peut être hors de la vue Xvfb (640×480) : agrandis la vue ou fais défiler.
- **Commandes** : `timeout 120` devant `flutter test`, au premier plan ; pas de boucle d'attente, pas de `pkill -f`.
- **Lint** : `just lint` doit rester propre sur tes fichiers (format, imports triés, pas d'API dépréciée).

## Terminé quand

Lance chaque nouveau fichier de test (`flutter test <fichier>`, ou `just e2e-file <nom>` pour un E2E, jamais `xvfb-run` nu), à travers `tail -30`.

- Chaque nouveau test échoue, et chaque échec pointe le comportement manquant (assertion, ou symbole manquant). Un échec dû à une faute de frappe ou une erreur de mise en place n'est pas encore rouge : corrige le test.
- Le reste de la suite passe toujours ce que la baseline passait.

## Passage de relais

Ajoute au fichier du ticket :

```markdown
## Red

- Fichiers de test : <chemins>
- Lancer : `<commande exacte>`
- En échec : <n> tests, une ligne chacun : <nom du test> — <pourquoi il échoue>
```

Réponds avec ce même bloc et rien d'autre.
