#!/usr/bin/env bash
set -euo pipefail

BIN_FILE="${HOME}/.local/bin/pantalla-tablet"
APP_FILE="${HOME}/.local/share/applications/Pantalla-Tablet.desktop"

remove_if_exists() {
  local target="$1"
  if [[ -e "$target" || -L "$target" ]]; then
    rm -f "$target"
    echo "✓ Eliminado: ${target}"
  fi
}

remove_if_exists "$BIN_FILE"
remove_if_exists "$APP_FILE"

if command -v xdg-user-dir >/dev/null 2>&1; then
  DESKTOP_DIR="$(xdg-user-dir DESKTOP 2>/dev/null || true)"
  [[ -n "$DESKTOP_DIR" ]] && remove_if_exists "${DESKTOP_DIR}/Pantalla-Tablet.desktop"
fi
remove_if_exists "${HOME}/Desktop/Pantalla-Tablet.desktop"
remove_if_exists "${HOME}/Escritorio/Pantalla-Tablet.desktop"

if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "${HOME}/.local/share/applications" 2>/dev/null || true
fi

echo ""
echo "Desinstalación completada."
echo "Nota: ~/.config/sunshine/sunshine.conf no se eliminó para preservar tu configuración de Sunshine."
