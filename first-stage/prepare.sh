#!/usr/bin/env bash
# Etapa 1, pasos 0 y 1. Se carga desde install.sh (no se ejecuta solo).

# ---------- Paso 0: preflight ----------
step_preflight() {
  [[ $EUID -eq 0 ]]            || die "Ejecuta como root (sudo ./install.sh)."
  [[ -f /etc/arch-release ]]   || die "No es Arch Linux."
  [[ $(uname -m) == x86_64 ]]  || die "Solo x86_64."
  [[ -d /sys/firmware/efi ]]   || warn "No hay UEFI (modo BIOS). Continuo, pero revisa el bootloader."
  ping -c1 -W3 archlinux.org &>/dev/null || die "Sin internet."
  [[ ! -e /var/lib/pacman/db.lck ]] || die "pacman está ocupado (db.lck)."

  # Espacio libre mínimo en / (≈ 10 GB)
  local free_kb; free_kb=$(df --output=avail / | tail -1)
  (( free_kb > 10*1024*1024 )) || die "Menos de 10 GB libres en /."

  # Nivel de CPU soportado (v2/v3/v4) según ld.so
  CPU_LEVEL=v1
  local help; help=$(/lib/ld-linux-x86-64.so.2 --help)
  grep -q 'x86-64-v2 (supported' <<<"$help" && CPU_LEVEL=v2
  grep -q 'x86-64-v3 (supported' <<<"$help" && CPU_LEVEL=v3
  grep -q 'x86-64-v4 (supported' <<<"$help" && CPU_LEVEL=v4
  log "Nivel de CPU: x86-64-$CPU_LEVEL"
  [[ $CPU_LEVEL == v1 ]] && die "CPU sin x86-64-v2: los repos optimizados no sirven."
  echo "$CPU_LEVEL" > "$STATE_DIR/cpu_level"

  # Respaldos (solo la primera vez)
  backup_file /etc/pacman.conf
  backup_file /etc/pacman.d/mirrorlist
  [[ -e $BACKUP_DIR/pkgs.txt ]] || pacman -Qqe > "$BACKUP_DIR/pkgs.txt"

  # Snapshot btrfs opcional
  if [[ $(findmnt -no FSTYPE /) == btrfs ]] && command -v snapper &>/dev/null; then
    snapper -c root create -d "antes de cachy-min" || warn "No se pudo crear snapshot."
  fi
}

# ---------- Paso 1: base Arch al día + multilib ----------
step_base() {
  # Habilitar [multilib] si está comentado
  if ! grep -q '^\[multilib\]' /etc/pacman.conf; then
    sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf
    grep -q '^\[multilib\]' /etc/pacman.conf || die "No pude activar [multilib]."
    log "[multilib] activado."
  fi

  log "Actualizando Arch (aún sin repos de CachyOS)..."
  pacman -Syu --noconfirm
  pacman -S --needed --noconfirm base-devel git curl

  # Headers del kernel Arch solo si está instalado (fallback)
  pacman -Q linux &>/dev/null && pacman -S --needed --noconfirm linux-headers

  # Verificación real
  grep -q '^\[multilib\]' /etc/pacman.conf || die "multilib no quedó activo."
  pacman -Q base-devel git &>/dev/null     || die "Faltan base-devel/git."
}