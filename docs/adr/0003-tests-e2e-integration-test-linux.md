# 0003 Tests E2E avec integration_test sur Linux desktop

Status: accepted (2026-11-27)

Les tests E2E utilisent `integration_test` de Flutter et lancent l'**app complète sur la cible Linux desktop**, sous **Xvfb** : pas d'émulateur Android à maintenir, rapides, lançables par `just e2e` sur la machine de dev. L'app de test démarre avec des overrides (base en mémoire chargée avec les données de démo, `Clock` fixe, faux client bancaire), comme les tests widget.

Limites : ce qui est propre à Android (Keystore, biométrie, travail en arrière-plan, lien profond de retour de la banque) n'est pas couvert par ces E2E ; c'est testé derrière des interfaces avec des fakes, et vérifié sur appareil au ticket X01 et dans les tickets B.
