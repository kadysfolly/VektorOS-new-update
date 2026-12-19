#!/usr/bin/env bash
# ==============================================================================
# VektorOS 26.1 Gaming Reassembled — Script de reconstruction officiel
# RÈGLE D'OR : AUCUNE modification du menu de boot d'origine (archiso standard)
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="${WORK_DIR:-/tmp/vektoros-build}"
PROFILE_DIR="$WORK_DIR/releng"
OUT_DIR="${OUT_DIR:-$SCRIPT_DIR/out}"

echo "[1/6] Préparation de l'environnement archiso..."
pacman-key --init 2>/dev/null || true
pacman-key --populate archlinux 2>/dev/null || true
pacman -Syu --needed --noconfirm archiso git squashfs-tools dosfstools e2fsprogs openssl

echo "[2/6] Copie du profil releng d'origine (pour conserver le menu de boot intact)..."
rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR" "$OUT_DIR"
cp -r /usr/share/archiso/configs/releng "$PROFILE_DIR"

echo "[3/6] Activation du dépôt [multilib] pour Steam et les jeux 32-bit..."
if ! grep -q '^\[multilib\]' "$PROFILE_DIR/pacman.conf"; then
  cat >> "$PROFILE_DIR/pacman.conf" <<'EOF'

[multilib]
Include = /etc/pacman.d/mirrorlist
EOF
fi

echo "[4/6] Ajout des paquets Gaming (KDE Plasma + Steam + Wine + Pilotes)..."
sed -i '/^linux$/d' "$PROFILE_DIR/packages.x86_64"
cat >> "$PROFILE_DIR/packages.x86_64" <<'EOF'
linux-zen
linux-zen-headers
linux-firmware
plasma-meta
sddm
networkmanager
pipewire
pipewire-pulse
bluez
bluez-utils
firefox
archinstall
vulkan-icd-loader
lib32-vulkan-icd-loader
wine-staging
winetricks
nvidia-dkms
nvidia-utils
lib32-nvidia-utils
steam
lutris
gamemode
lib32-gamemode
mangohud
lib32-mangohud
heroic-games-launcher
prismlauncher
protonup-qt
flatpak
EOF
sort -u "$PROFILE_DIR/packages.x86_64" -o "$PROFILE_DIR/packages.x86_64"

echo "[5/6] Configuration utilisateur et services (Sans toucher au boot)..."
AIROOTFS="$PROFILE_DIR/airootfs"
mkdir -p "$AIROOTFS/etc/sddm.conf.d" "$AIROOTFS/home/joueur/Bureau"

# Autologin joueur
cat > "$AIROOTFS/etc/sddm.conf.d/autologin.conf" <<'EOF'
[Autologin]
User=joueur
Session=plasma.desktop
Relogin=false
EOF

# Services
for svc in NetworkManager sddm bluetooth; do
  ln -sf "/usr/lib/systemd/system/$svc.service" "$AIROOTFS/etc/systemd/system/multi-user.target.wants/$svc.service" 2>/dev/null || true
done

# Raccourci installateur sur le bureau
cat > "$AIROOTFS/home/joueur/Bureau/installer-vektoros.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Installer VektorOS sur ce PC
Exec=konsole -e sudo archinstall --script guided
Icon=drive-harddisk
Terminal=true
EOF

echo "[6/6] Compilation de l'ISO avec le menu de boot d'origine intact..."
mkarchiso -v -w "$WORK_DIR/work" -o "$OUT_DIR" "$PROFILE_DIR"

echo "Terminé ! L'ISO est dans $OUT_DIR"
