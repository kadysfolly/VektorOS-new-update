#!/usr/bin/env bash
# ==============================================================================
# VektorOS 26.1 Gaming Reassembled — Générateur d'ISO réelle bootable
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="${WORK_DIR:-/tmp/vektoros-build}"
PROFILE_DIR="$WORK_DIR/releng"
OUT_DIR="${OUT_DIR:-$SCRIPT_DIR/out}"
OS_USER="joueur"
OS_HOST="vektor-usb"

echo "[1/7] Installation d'archiso..."
pacman -Syu --needed --noconfirm archiso git squashfs-tools dosfstools e2fsprogs openssl

echo "[2/7] Copie du profil..."
rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR" "$OUT_DIR"
cp -r /usr/share/archiso/configs/releng "$PROFILE_DIR"

echo "[3/7] Configuration des dépôts..."
if ! grep -q '^\[multilib\]' "$PROFILE_DIR/pacman.conf"; then
  cat >> "$PROFILE_DIR/pacman.conf" <<'EOF'

[multilib]
Include = /etc/pacman.d/mirrorlist
EOF
fi

echo "[4/7] Installation des paquets..."
sed -i '/^linux$/d' "$PROFILE_DIR/packages.x86_64"
cat >> "$PROFILE_DIR/packages.x86_64" <<'EOF'
linux-zen
linux-zen-headers
linux-firmware
plasma-meta
sddm
networkmanager
gamemode
lib32-gamemode
mangohud
lib32-mangohud
steam
vulkan-icd-loader
lib32-vulkan-icd-loader
nvidia-dkms
nvidia-utils
lib32-nvidia-utils
EOF
sort -u "$PROFILE_DIR/packages.x86_64" -o "$PROFILE_DIR/packages.x86_64"

echo "[5/7] Correction des chemins de boot (Systemd-Boot)..."
# Écraser les entrées de boot pour pointer sur linux-zen
mkdir -p "$PROFILE_DIR/loader/entries"
cat > "$PROFILE_DIR/loader/entries/01-archiso-linux.conf" <<'EOF'
title   VektorOS 26.1 Gaming Reassembled
linux   /arch/boot/x86_64/vmlinuz-linux-zen
initrd  /arch/boot/x86_64/initramfs-linux-zen.img
options archisobasedir=arch archisolabel=VEKTOROS_261 cow_label=VEKTOR_PERSIST cow_spacesize=64G quiet splash nvidia-drm.modeset=1
EOF

# Corriger le lien dans le profil pour s'assurer que c'est bien lui qui est utilisé
sed -i 's/vmlinuz-linux/vmlinuz-linux-zen/g' "$PROFILE_DIR/efiboot/loader/entries/01-archiso-x86_64-linux.conf" || true

echo "[6/7] Compilation..."
mkarchiso -v -w "$WORK_DIR/work" -o "$OUT_DIR" "$PROFILE_DIR"

echo "[7/7] Terminé."
