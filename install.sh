#!/usr/bin/env bash
set -Eeuo pipefail  # -E: el trap ERR también aplica dentro de funciones
cd "$(dirname "$(readlink -f "$0")")"
source ./lib/common.sh
source ./first-stages/prepare.sh

trap 'die "Falló el paso: ${CURRENT_STEP:-?} (línea $LINENO). Corrige y vuelve a ejecutar."' ERR
mkdir -p "$STATE_DIR" "$BACKUP_DIR"; touch "$LOG_FILE"

STEPS=(preflight base)   # se irán agregando: repos update kernel ... finished

show() { for s in "${STEPS[@]}"; do is_done "$s" && echo "[x] $s" || echo "[ ] $s"; done; }

case "${1:-}" in
  --status) show; exit 0;;
  --reset)  rm -f "$STATE_DIR"/*.done; echo "Estado borrado."; exit 0;;
esac

for s in "${STEPS[@]}"; do
  is_done "$s" && continue
  log "== Paso: $s =="
  CURRENT_STEP=$s
  "step_$s"          # sin "||": así set -e sí aborta si algo falla dentro
  mark "$s"
done
show