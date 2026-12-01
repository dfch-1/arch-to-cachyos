#!/usr/bin/env bash
# Funciones comunes. Se carga con: source lib/common.sh

STATE_DIR=/var/lib/cachy-min
BACKUP_DIR=$STATE_DIR/backup
LOG_FILE=/var/log/cachy-min.log

log()  { printf '\e[1;34m[*]\e[0m %s\n' "$*" | tee -a "$LOG_FILE"; }
warn() { printf '\e[1;33m[!]\e[0m %s\n' "$*" | tee -a "$LOG_FILE" >&2; }
die()  { printf '\e[1;31m[x]\e[0m %s\n' "$*" | tee -a "$LOG_FILE" >&2; exit 1; }

is_done() { [[ -f $STATE_DIR/$1.done ]]; }
mark()    { date -Is > "$STATE_DIR/$1.done"; }

# Copia un archivo al directorio de respaldo solo si aún no existe respaldo
backup_file() {
  local src=$1 dst=$BACKUP_DIR/$(basename "$1").orig
  [[ -e $src && ! -e $dst ]] && cp -a "$src" "$dst" && log "Respaldo: $dst"
  return 0
}