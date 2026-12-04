# Résumé d'un run `flutter test --reporter expanded` (just test-summary,
# just e2e-summary) : chaque test en échec sur sa ligne, puis la ligne de
# résultat avec les compteurs. Un échec ne passe jamais sans son nom.
#
# Entrée : la sortie du reporter expanded. Les lignes de progression ont la
# forme « 01:57 +1471 -2: <fichier>: <test> [E] ».

/\[E\]$/ {
  line = $0
  sub(/^[0-9:]+ [^:]*: /, "", line)   # horodatage et compteurs
  sub(/ \[E\]$/, "", line)
  gsub(root, "", line)                 # chemins relatifs au dépôt
  if (!seen[line]++) print "FAIL " line
  next
}

/All tests passed!|Some tests failed\./ { last = $0 }

END {
  if (last == "") print "Aucune ligne de résultat : la suite n'a pas tourné jusqu'au bout."
  else print last
}
