#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Uso: ./build_apk.sh <ambiente> [--aab] [-y]"
  echo "  ambiente: dev o prod (usa .env.<ambiente>)"
  echo "  --aab: genera el .aab para Google Play en vez del APK"
  echo "  -y: no pedir confirmación"
  exit 1
}

[ $# -ge 1 ] || usage
ENV_NAME="$1"
shift
ASSUME_YES=""
FORMAT="apk"
for arg in "$@"; do
  case "$arg" in
    -y) ASSUME_YES="-y" ;;
    --aab) FORMAT="aab" ;;
    *) usage ;;
  esac
done

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

SOURCE=".env.$ENV_NAME"
if [ ! -f "$SOURCE" ]; then
  echo "No existe $SOURCE"
  exit 1
fi

keys() {
  grep -E '^[A-Za-z_][A-Za-z0-9_]*=' "$1" | cut -d= -f1 | sort -u
}

value() {
  grep -E "^$1=" "$SOURCE" | tail -1 | cut -d= -f2- | sed -E 's/^[[:space:]]+|[[:space:]]+$//g'
}

property() {
  grep -E "^$1=" android/key.properties | tail -1 | cut -d= -f2-
}

if [ -f .env ]; then
  MISSING="$(comm -23 <(keys .env) <(keys "$SOURCE"))"
  if [ -n "$MISSING" ]; then
    echo "A $SOURCE le faltan variables que sí están en .env:"
    echo "$MISSING" | sed 's/^/  - /'
    exit 1
  fi
fi

EMPTY=""
for key in $(keys "$SOURCE"); do
  [ -n "$(value "$key")" ] && continue
  case "$key" in
    GOOGLE_MAPS_KEY_*) echo "Aviso: $key está vacía en $SOURCE; esa plataforma no mostrará el mapa" ;;
    *) EMPTY="$EMPTY $key" ;;
  esac
done
if [ -n "$EMPTY" ]; then
  echo "Variables vacías en $SOURCE:$EMPTY"
  exit 1
fi

VERSION="$(grep -E '^version:' pubspec.yaml | awk '{print $2}')"
VERSION_NAME="${VERSION%%+*}"
if [ "$(value VERSION)" != "$VERSION_NAME" ]; then
  echo "VERSION en $SOURCE es $(value VERSION), pero pubspec.yaml dice $VERSION_NAME"
  exit 1
fi

if [ ! -f android/key.properties ]; then
  echo "No existe android/key.properties: no se puede firmar"
  exit 1
fi
KEYSTORE="$(property storeFile)"
[ -f "$KEYSTORE" ] || KEYSTORE="android/app/$KEYSTORE"
if [ ! -f "$KEYSTORE" ]; then
  echo "No existe la llave de firma $(property storeFile)"
  exit 1
fi
EXPECTED_SHA="$(keytool -list -v -keystore "$KEYSTORE" -alias "$(property keyAlias)" \
  -storepass "$(property storePassword)" 2>/dev/null | awk '/SHA256:/ {print $2; exit}')"
if [ -z "$EXPECTED_SHA" ]; then
  echo "No se pudo leer la llave de firma: revisa android/key.properties"
  exit 1
fi

OUTPUT="dist/amaia-$ENV_NAME-$VERSION.$FORMAT"

echo "Ambiente:        $ENV_NAME ($SOURCE)"
echo "Formato:         $FORMAT"
echo "Versión:         $VERSION"
echo "Llamada SOS:     $(value RECIPIENTS_CALL_EMERGENCY)"
echo "SMS SOS:         $(value LIST_RECIPIENTS_SMS_EMERGENCY)"
echo "Recordatorios:   $(value URL_REMINDERS)"
echo "Firma SHA-256:   $EXPECTED_SHA"
echo "Salida:          $OUTPUT"

if [ "$ASSUME_YES" != "-y" ]; then
  read -r -p "¿Generar el $FORMAT? [s/N] " answer
  case "$answer" in
    s|S|si|SI|sí|SÍ) ;;
    *) echo "Cancelado"; exit 1 ;;
  esac
fi

BACKUP=""
if [ -f .env ]; then
  BACKUP="$(mktemp)"
  cp .env "$BACKUP"
fi

restore() {
  if [ -n "$BACKUP" ]; then
    cp "$BACKUP" .env
    rm -f "$BACKUP"
  else
    rm -f .env
  fi
}
trap restore EXIT

cp "$SOURCE" .env
mkdir -p dist

if [ "$FORMAT" = "aab" ]; then
  flutter build appbundle --release
  cp build/app/outputs/bundle/release/app-release.aab "$OUTPUT"
  PACKAGED_ENV="base/assets/flutter_assets/.env"
  ACTUAL_SHA="$(keytool -printcert -jarfile "$OUTPUT" 2>/dev/null | awk '/SHA256:/ {print $2; exit}')"
else
  flutter build apk --release
  cp build/app/outputs/flutter-apk/app-release.apk "$OUTPUT"
  PACKAGED_ENV="assets/flutter_assets/.env"
  SDK="$(grep -E '^sdk.dir=' android/local.properties | cut -d= -f2-)"
  APKSIGNER="$(ls -d "$SDK"/build-tools/*/apksigner 2>/dev/null | sort -V | tail -1)"
  ACTUAL_SHA=""
  if [ -n "$APKSIGNER" ]; then
    ACTUAL_SHA="$("$APKSIGNER" verify --print-certs "$OUTPUT" 2>/dev/null \
      | awk -F': ' '/certificate SHA-256 digest/ {print toupper($2); exit}' \
      | sed -E 's/(..)/\1:/g; s/:$//')"
  fi
fi

if ! unzip -p "$OUTPUT" "$PACKAGED_ENV" | cmp -s - "$SOURCE"; then
  echo "El .env dentro de $OUTPUT no coincide con $SOURCE"
  exit 1
fi

if [ "$ACTUAL_SHA" != "$EXPECTED_SHA" ]; then
  echo "La firma de $OUTPUT (${ACTUAL_SHA:-sin firma}) no es la de la llave de release"
  exit 1
fi

echo "Listo: $OUTPUT"
