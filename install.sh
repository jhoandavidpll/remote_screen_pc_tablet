#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="${HOME}/.local/bin"
APP_DIR="${HOME}/.local/share/applications"
SUNSHINE_CONF_DIR="${HOME}/.config/sunshine"

SCRIPT_SRC="${REPO_DIR}/scripts/pantalla-tablet"
SCRIPT_DEST="${BIN_DIR}/pantalla-tablet"
DESKTOP_TEMPLATE="${REPO_DIR}/desktop/Pantalla-Tablet.desktop.in"
DESKTOP_DEST="${APP_DIR}/Pantalla-Tablet.desktop"
SUNSHINE_EXAMPLE="${REPO_DIR}/config/sunshine.conf.example"
SUNSHINE_CONF="${SUNSHINE_CONF_DIR}/sunshine.conf"

CREATE_DESKTOP_SHORTCUT=false
APPLY_SUNSHINE_CONFIG=false

usage() {
  cat <<'EOF'
Uso: ./install.sh [OPCIONES]

Instala el script pantalla-tablet en ~/.local/bin y crea el lanzador en
~/.local/share/applications con la ruta de tu usuario actual.

Opciones:
  --desktop           Crea también un acceso directo en el Escritorio
  --sunshine-config   Copia config/sunshine.conf.example a ~/.config/sunshine/sunshine.conf
                      (solo si aún no existe; no sobrescribe configuraciones previas)
  -h, --help          Muestra esta ayuda
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --desktop)
      CREATE_DESKTOP_SHORTCUT=true
      shift
      ;;
    --sunshine-config)
      APPLY_SUNSHINE_CONFIG=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: opción desconocida: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

# 1. Instalar script ejecutable
install -Dm755 "$SCRIPT_SRC" "$SCRIPT_DEST"
echo "✓ Script instalado en: ${SCRIPT_DEST}"

# 2. Generar e instalar lanzador .desktop con la ruta del usuario actual
mkdir -p "$APP_DIR"
sed "s|__EXEC_PATH__|${SCRIPT_DEST}|g" "$DESKTOP_TEMPLATE" > "$DESKTOP_DEST"
chmod 644 "$DESKTOP_DEST"
echo "✓ Lanzador instalado en: ${DESKTOP_DEST}"

if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$APP_DIR" 2>/dev/null || true
fi

# 3. Acceso directo opcional en el Escritorio
if [[ "$CREATE_DESKTOP_SHORTCUT" == true ]]; then
  DESKTOP_DIR=""
  if command -v xdg-user-dir >/dev/null 2>&1; then
    DESKTOP_DIR="$(xdg-user-dir DESKTOP 2>/dev/null || true)"
  fi
  if [[ -z "$DESKTOP_DIR" || ! -d "$DESKTOP_DIR" ]]; then
    if [[ -d "${HOME}/Desktop" ]]; then
      DESKTOP_DIR="${HOME}/Desktop"
    elif [[ -d "${HOME}/Escritorio" ]]; then
      DESKTOP_DIR="${HOME}/Escritorio"
    fi
  fi

  if [[ -n "$DESKTOP_DIR" && -d "$DESKTOP_DIR" ]]; then
    install -Dm755 "$DESKTOP_DEST" "${DESKTOP_DIR}/Pantalla-Tablet.desktop"
    echo "✓ Acceso directo creado en: ${DESKTOP_DIR}/Pantalla-Tablet.desktop"
  else
    echo "! Aviso: no se encontró carpeta de Escritorio; se omitió el acceso directo." >&2
  fi
fi

# 4. Plantilla opcional de Sunshine
if [[ "$APPLY_SUNSHINE_CONFIG" == true ]]; then
  mkdir -p "$SUNSHINE_CONF_DIR"
  if [[ -f "$SUNSHINE_CONF" ]]; then
    echo "! Ya existe ${SUNSHINE_CONF}; no se sobrescribió."
    echo "  Revisa ${SUNSHINE_EXAMPLE} para asegurarte de tener: output_name = Virtual-Tablet"
  else
    cp "$SUNSHINE_EXAMPLE" "$SUNSHINE_CONF"
    echo "✓ Configuración base de Sunshine copiada en: ${SUNSHINE_CONF}"
    echo "  Ajusta 'encoder' en ese archivo si usas GPU NVIDIA (nvenc) o CPU (software)."
  fi
fi

# 5. Verificaciones informativas
echo ""
if [[ ":${PATH}:" != *":${BIN_DIR}:"* ]]; then
  echo "! Aviso: ${BIN_DIR} no está en tu PATH. Puedes agregarlo en ~/.bashrc o ~/.zshrc:"
  echo "  export PATH=\"\$HOME/.local/bin:\$PATH\""
fi

missing=()
command -v krfb-virtualmonitor >/dev/null 2>&1 || missing+=("krfb (krfb-virtualmonitor)")
command -v sunshine >/dev/null 2>&1 || missing+=("sunshine")

if (( ${#missing[@]} > 0 )); then
  echo "! Dependencias faltantes detectadas:"
  for dep in "${missing[@]}"; do
    echo "  - $dep"
  done
  echo "  Consulta el README.md para instalarlas."
else
  echo "✓ Dependencias detectadas: krfb-virtualmonitor y sunshine."
fi

echo ""
echo "Instalación completada. Puedes iniciar 'Pantalla Tablet' desde tu menú de aplicaciones o ejecutando:"
echo "  pantalla-tablet"
