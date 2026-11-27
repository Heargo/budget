# Spec : fondations (F)

Status: ready-for-agent
Date: 2026-11-27

## But

Un projet Flutter où l'on peut développer ticket par ticket avec `docs/dev/workflow.md` : projet Android + Linux desktop, `just`, analyse stricte, l10n FR/EN, harnais de tests widget (`pumpApp`) et E2E (`integration_test` sous Xvfb), thème de la maquette avec palettes interchangeables.

## Décisions

- Outils et couches : `docs/dev/rules.md`, ADR 0001 à 0003.
- Package `budget`, application id Android `dev.budget.app`.
- Flutter dans le `PATH` ou `~/.local/share/flutter/bin` (le `justfile` l'ajoute).
- Dépendances de départ : `flutter_riverpod`, `drift`, `drift_flutter`, `sqlite3_flutter_libs`, `intl`, `uuid`, `fl_chart`, `collection` ; dev : `drift_dev`, `build_runner`, `flutter_lints`, `integration_test`.
- Police Poppins embarquée (`assets/fonts/`, 400/500/600/700, licence OFL incluse).
- Palettes (valeurs de la maquette) :
  - Pastel : bg `#F2F2F4`, a1 `#E3D8F6`, a2 `#CDE8DF`, a3 `#FBE2C4`, accent `#9F7AE0`, soft `#F1ECFA`, catégories `#E3D8F6 #CDE8DF #FBE2C4 #F7D4DE #D3E4F7 #F3EDC2 #D9EEC9 #E6E1DA`
  - Océan : bg `#F0F3F7`, a1 `#D3E3F8`, a2 `#CBECEA`, a3 `#E4E0F8`, accent `#4E7FE0`, soft `#E9F1FC`, catégories `#D3E3F8 #CBECEA #E4E0F8 #D6F0F7 #DDE6EE #E2F1DB #F2E3EC #F6ECD5`
  - Sunset : bg `#F6F2F0`, a1 `#F9D6CE`, a2 `#FCE8C2`, a3 `#E7DAF3`, accent `#E0704F`, soft `#FCEEEA`, catégories `#F9D6CE #FCE8C2 #E7DAF3 #F8D9E6 #FBE0C9 #E5E9CF #D8E6F0 #F1DCD3`
  - Sauge : bg `#F1F3EE`, a1 `#DAE6CF`, a2 `#F0E5CC`, a3 `#D0E2E6`, accent `#5E8E4A`, soft `#ECF2E6`, catégories `#DAE6CF #F0E5CC #D0E2E6 #E8DCCB #DDE3F0 #EAE2D3 #D5EADF #F0D9D3`
  - Communs : ink `#141416`, carte `#FFFFFF`, texte secondaire `#66666E`, positif `#1F7A55`.
