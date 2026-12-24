#!/usr/bin/env bash
# Baut das Plugin zu einem fertigen Plugin-Ordner: übersetzt das Programm mit
# `dart compile exe` unter dem Namen, den `program` in plugin.json nennt, und
# legt es mit plugin.json, skills/ und LICENSE in den Zielordner. Unter Linux
# und macOS; unter Windows tut bauen.ps1 dasselbe.
#
#   bash bauen.sh [Zielordner]
#
# Vorgabe für den Zielordner ist build/ais. Ist er nicht leer und enthält keine
# plugin.json, bricht das Skript ab, ohne etwas zu ändern.
#
# Das dart kommt aus dem Suchpfad oder aus der Umgebungsvariablen DART.
set -euo pipefail

ORDNER="$(cd "$(dirname "$0")" && pwd)"
ZIEL="${1:-$ORDNER/build/ais}"
DART="${DART:-dart}"

PROGRAMM="$(sed -n 's/.*"program"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$ORDNER/plugin.json" | head -n 1)"
if [[ -z "$PROGRAMM" ]]; then
  echo 'plugin.json nennt kein program.' >&2
  exit 2
fi
if [[ -e "$ZIEL" && ! -d "$ZIEL" ]]; then
  echo "Der Zielordner ist eine Datei: $ZIEL" >&2
  exit 2
fi
if [[ -d "$ZIEL" && -n "$(ls -A "$ZIEL")" && ! -f "$ZIEL/plugin.json" ]]; then
  echo "Der Zielordner ist nicht leer und kein Plugin-Ordner: $ZIEL" >&2
  exit 2
fi
mkdir -p "$ZIEL"
ZIEL="$(cd "$ZIEL" && pwd)"

# Erst übersetzen, dann ersetzen: Schlägt das Übersetzen fehl, bleibt der
# Zielordner, wie er war.
cd "$ORDNER"
"$DART" pub get --enforce-lockfile
"$DART" compile exe bin/ais.dart -o "$ZIEL/$PROGRAMM.neu"
rm -rf "${ZIEL:?}/skills" "$ZIEL/plugin.json" "$ZIEL/LICENSE" "${ZIEL:?}/$PROGRAMM"
mv "$ZIEL/$PROGRAMM.neu" "$ZIEL/$PROGRAMM"
cp plugin.json LICENSE "$ZIEL/"
cp -R skills "$ZIEL/skills"
echo "Das Plugin liegt fertig in $ZIEL"
