#!/usr/bin/env bash
# Gibt einen geprüften Stand für alle Betriebe frei (ADR-073): schiebt den Zweig
# `stable` auf GitHub auf einen Commit von main. Läuft auf dem Entwicklungsrechner.
#
#   infra/release.sh            # neuester Stand von main
#   infra/release.sh 16f255b    # ein bestimmter Commit von main
#
# Voraussetzung: Die Tests auf GitHub (Workflow CI) sind für diesen Commit grün. Danach
# setzt der Workflow Stable das fertige Programm :stable; Server mit automatischen Updates
# holen es am nächsten Sonntag, neue Server richten sich gleich damit ein.
set -euo pipefail

cd "$(dirname "$0")/.."
fehler() { echo "Fehler: $*" >&2; exit 1; }

git fetch -q origin
ziel=$(git rev-parse --verify "${1:-origin/main}^{commit}")
git merge-base --is-ancestor "$ziel" origin/main || fehler "$ziel liegt nicht auf main"

if git rev-parse -q --verify origin/stable >/dev/null; then
  [[ $(git rev-parse origin/stable) != "$ziel" ]] || { echo "Schon freigegeben."; exit 0; }
  git merge-base --is-ancestor origin/stable "$ziel" ||
    fehler "$ziel ist älter als der freigegebene Stand"
  echo "Neu für alle Betriebe:"
  git log --oneline --no-decorate origin/stable.."$ziel" | sed 's/^/  /'
else
  echo "Erste Freigabe: $(git log -1 --oneline --no-decorate "$ziel")"
fi

ci=$(gh run list --commit "$ziel" --workflow ci.yml --limit 1 \
  --json status,conclusion -q '.[0] | "\(.status) \(.conclusion)"')
[[ $ci == "completed success" ]] || fehler "Tests auf GitHub für ${ziel:0:7}: ${ci:-kein Lauf}"
echo "Tests auf GitHub: grün"

read -r -p "Freigeben? (ja/nein) " antwort
[[ $antwort == [jJyY]* ]] || { echo "Abgebrochen."; exit 1; }
git push -q origin "$ziel:refs/heads/stable"
echo "Freigegeben: ${ziel:0:7}. Das Programm :stable steht in ein paar Minuten bereit:"
echo "  gh run watch \$(gh run list --workflow stable.yml --limit 1 --json databaseId -q '.[0].databaseId')"
