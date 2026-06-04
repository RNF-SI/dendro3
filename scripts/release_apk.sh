#!/usr/bin/env bash
#
# Génère une APK de release dendro3 et affiche les valeurs EXACTES à reporter
# côté GeoNature pour la mise à jour automatique (évite la désync settings.json /
# version_code qui provoque mauvais affichage ou boucle de MAJ).
#
# Usage :
#   scripts/release_apk.sh <versionName> <versionCode> [mode]
#     <versionName>  ex: 1.0.7   (le X.Y.Z, = settings.json version_name)
#     <versionCode>  ex: 6       (entier, = t_mobile_apps.version_code)
#     [mode]         debug (défaut) | release
#
# Ex : scripts/release_apk.sh 1.0.7 6
#
set -euo pipefail

if [ "$#" -lt 2 ]; then
  echo "Usage: $0 <versionName> <versionCode> [debug|release]" >&2
  exit 1
fi

VN="$1"
VC="$2"
MODE="${3:-debug}"

# Racine du projet (le script est dans scripts/)
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "==> Bump version : ${VN}+${VC}  (mode: ${MODE})"
sed -i -E "s/^version: .*/version: ${VN}+${VC}/" pubspec.yaml
sed -i -E "s/^flutter\.versionName=.*/flutter.versionName=${VN}/" android/local.properties
sed -i -E "s/^flutter\.versionCode=.*/flutter.versionCode=${VC}/" android/local.properties

echo "==> Build APK (${MODE}, ENV=DEV)"
fvm flutter build apk --"${MODE}" --dart-define=ENV=DEV

SRC="build/app/outputs/flutter-apk/app-${MODE}.apk"
APK="dendro3-${VN}-vc${VC}.apk"
cp "$SRC" "$ROOT/$APK"

# Vérification : le versionCode/versionName INTERNES de l'APK doivent matcher.
AAPT="$(ls "$HOME"/Android/Sdk/build-tools/*/aapt 2>/dev/null | sort -V | tail -1 || true)"
if [ -n "$AAPT" ]; then
  BADGING="$("$AAPT" dump badging "$ROOT/$APK")"
  REAL_VC="$(echo "$BADGING" | sed -nE "s/.*versionCode='([0-9]+)'.*/\1/p" | head -1)"
  REAL_VN="$(echo "$BADGING" | sed -nE "s/.*versionName='([^']+)'.*/\1/p" | head -1)"
  if [ "$REAL_VC" != "$VC" ] || [ "$REAL_VN" != "$VN" ]; then
    echo "!! INCOHÉRENCE : APK interne = ${REAL_VN}/${REAL_VC} mais demandé = ${VN}/${VC}" >&2
    exit 2
  fi
  echo "==> Vérifié : APK interne versionName=${REAL_VN}, versionCode=${REAL_VC}"
fi

cat <<EOF

============================================================
 APK prêt : ${ROOT}/${APK}
============================================================
 À reporter côté GeoNature (les DEUX, sinon désync) :

 1) Admin > section mobile (t_mobile_apps) :
      relative_path_apk -> (emplacement de ${APK})
      version_code      -> ${VC}

 2) media/mobile/dendro3/settings.json :
      "version_name": "${VN}"
============================================================
EOF
