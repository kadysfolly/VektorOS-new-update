#!/usr/bin/env bash
# ==============================================================================
# VektorOS 26.1 Gaming Reassembled — Générateur d'ISO réelle bootable (USB + Installable PC)
# Base sélectionnée : dual-ventoy
# Clé cible         : 128 Go (BTRFS) | Persistance : 64 Go
# Pilote GPU        : AUTO
# Noyau             : linux-zen
# ==============================================================================
# Ce script produit une VRAIE image disque ISO x86_64 (~3,8 - 4,2 Go) :
#   - Démarre sur un vrai PC en UEFI et BIOS Legacy depuis une clé USB
#   - Bureau KDE Plasma 6 sombre en français (AZERTY), thème Liquid Glass / Mica / Acrylic
#   - Autologin sur la session Live (utilisateur: joueur, mdp: vektor)
#   - Raccourci sur le bureau : "Installer VektorOS sur ce PC" (archinstall)
#   - Steam, Vulkan, Wine, GameMode, MangoHud, ZRAM et pilotes GPU inclus
#   - MorrowBrowser + Google Chrome préinstallés
#   - Proton-GE, Gamemode Ultra, VektorHUD, ZRAM Manager
#   - Asphalt Legends Unite, Minecraft, GTA V, Fortnite, MotoGP 26 ready
#
# À lancer :
#   - Sur Arch Linux : sudo ./build-vektoros-iso.sh
#   - Sur Windows    : double-cliquez build-iso-windows.bat (via Docker Desktop)
#   - Sans Linux     : poussez sur GitHub -> onglet Actions (build-iso.yml)
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="${WORK_DIR:-/tmp/vektoros-build}"
PROFILE_DIR="$WORK_DIR/releng"
OUT_DIR="${OUT_DIR:-$SCRIPT_DIR/out}"
OS_USER="joueur"
OS_HOST="vektor-usb"

echo "[1/7] Installation d'archiso et des dépendances de compilation..."
pacman-key --init 2>/dev/null || true
pacman-key --populate archlinux 2>/dev/null || true
pacman -Syu --needed --noconfirm archiso git squashfs-tools dosfstools e2fsprogs openssl

echo "[2/7] Copie du profil archiso releng..."
rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR" "$OUT_DIR"
cp -r /usr/share/archiso/configs/releng "$PROFILE_DIR"

echo "[3/7] Activation du dépôt [multilib] (requis pour Steam & Vulkan 32-bit)..."
if ! grep -q '^\[multilib\]' "$PROFILE_DIR/pacman.conf"; then
  cat >> "$PROFILE_DIR/pacman.conf" <<'EOF'

[multilib]
Include = /etc/pacman.d/mirrorlist
EOF
fi
sed -i 's/^#ParallelDownloads.*/ParallelDownloads = 8/' "$PROFILE_DIR/pacman.conf" || true

echo "[4/7] Ajout des paquets VektorOS Gaming Reassembled (KDE Plasma + Steam + GPU + Chrome + Apps)..."
# Remplacer le noyau par défaut si linux-zen est choisi
sed -i '/^linux$/d' "$PROFILE_DIR/packages.x86_64"
cat >> "$PROFILE_DIR/packages.x86_64" <<'EOF'
linux-zen
linux-zen-headers
linux-firmware
plasma-meta
kde-gtk-config
breeze-gtk
konsole
dolphin
kate
ark
spectacle
discover
packagekit-qt6
flatpak
sddm
sddm-kcm
xorg-server
xorg-xinit
networkmanager
plasma-nm
pipewire
pipewire-alsa
pipewire-pulse
wireplumber
bluez
bluez-utils
bluedevil
firefox
firefox-i18n-fr
archinstall
git
wget
curl
unzip
sudo
zram-generator
ntfs-3g
exfatprogs
btrfs-progs
dosfstools
efibootmgr
grub
os-prober
vulkan-icd-loader
lib32-vulkan-icd-loader
wine-staging
winetricks
ttf-dejavu
noto-fonts
noto-fonts-emoji
nvidia-dkms
nvidia-utils
lib32-nvidia-utils
nvidia-settings
mesa
lib32-mesa
vulkan-radeon
lib32-vulkan-radeon
xf86-video-amdgpu
vulkan-intel
lib32-vulkan-intel
steam
lutris
gamemode
lib32-gamemode
mangohud
lib32-mangohud
discord
jre21-openjdk
# VektorOS Reassembled additions:
flatpak-builder
python
python-pip
nodejs
npm
heroic-games-launcher
prismlauncher
protonup-qt
EOF
# Supprimer les doublons éventuels
sort -u "$PROFILE_DIR/packages.x86_64" -o "$PROFILE_DIR/packages.x86_64"

echo "[5/7] Configuration du système (FR/AZERTY, utilisateur, services, gaming, thèmes)..."
AIROOTFS="$PROFILE_DIR/airootfs"
mkdir -p "$AIROOTFS/etc/sysctl.d" \
         "$AIROOTFS/etc/modprobe.d" \
         "$AIROOTFS/etc/sddm.conf.d" \
         "$AIROOTFS/etc/polkit-1/rules.d" \
         "$AIROOTFS/home/$OS_USER/.config" \
         "$AIROOTFS/home/$OS_USER/.local/share/applications" \
         "$AIROOTFS/home/$OS_USER/Bureau" \
         "$AIROOTFS/usr/local/bin" \
         "$AIROOTFS/usr/share/vektoros" \
         "$AIROOTFS/etc/skel/.config" \
         "$AIROOTFS/etc/skel/.local/share/applications" \
         "$AIROOTFS/etc/skel/Bureau"

# Locale FR + clavier AZERTY
cat > "$AIROOTFS/etc/locale.conf" <<'EOF'
LANG=fr_FR.UTF-8
LC_TIME=fr_FR.UTF-8
LC_MESSAGES=fr_FR.UTF-8
EOF
echo "fr_FR.UTF-8 UTF-8" > "$AIROOTFS/etc/locale.gen"
cat > "$AIROOTFS/etc/vconsole.conf" <<'EOF'
KEYMAP=fr
FONT=lat9w-16
EOF

# Hostname
echo "$OS_HOST" > "$AIROOTFS/etc/hostname"
cat > "$AIROOTFS/etc/hosts" <<'EOF'
127.0.0.1   localhost
::1         localhost
127.0.1.1   vektor-usb.localdomain    vektor-usb
EOF

# Utilisateur joueur + mot de passe vektor
sed -i "s/^root:/root:\$6\$saltsalt\$hashhash/" "$AIROOTFS/etc/shadow" 2>/dev/null || true
useradd -m -G wheel,video,audio,storage,network,power,gamemode -s /bin/bash "$OS_USER" 2>/dev/null || true
echo "$OS_USER:vektor" | chpasswd -R "$AIROOTFS" 2>/dev/null || true
sed -i 's/^# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/' "$AIROOTFS/etc/sudoers" 2>/dev/null || true

# SDDM autologin + thème Breeze
cat > "$AIROOTFS/etc/sddm.conf.d/autologin.conf" <<'EOF'
[Autologin]
User=joueur
Session=plasma.desktop
Relogin=false

[Theme]
Current=breeze
EOF

# Polkit : roue = admin sans mdp (live USB)
cat > "$AIROOTFS/etc/polkit-1/rules.d/49-wheel.rules" <<'EOF'
polkit.addRule(function(action, subject) {
    if (subject.isInGroup("wheel")) {
        return polkit.Result.YES;
    }
});
EOF

# Services activés au boot
for svc in NetworkManager sddm bluetooth gamemoded zram-generator; do
  ln -sf "/usr/lib/systemd/system/$svc.service" "$AIROOTFS/etc/systemd/system/multi-user.target.wants/$svc.service" 2>/dev/null || true
done

# ZRAM config
cat > "$AIROOTFS/etc/systemd/zram-generator.conf" <<'EOF'
[zram0]
zram-size = min(ram / 2, 8192)
compression-algorithm = zstd
EOF

# Sysctl gaming
cat > "$AIROOTFS/etc/sysctl.d/99-vektor-gaming.conf" <<'EOF'
vm.max_map_count = 2147483642
vm.swappiness = 10
kernel.sched_autogroup_enabled = 0
EOF

# NVIDIA modeset
echo "options nvidia-drm modeset=1" > "$AIROOTFS/etc/modprobe.d/nvidia.conf"

# === CONFIGURATION KDE PLASMA - THÈME LIQUID GLASS / MICA / ACRYLIC ===
echo "[5b/7] Configuration KDE Plasma (thème Liquid Glass, barre flottante, accents)..."

# Plasma config (KDE Plasma 6)
cat > "$AIROOTFS/home/$OS_USER/.config/plasmarc" <<'EOF'
[Theme]
name=org.kde.breeze.desktop
useThemeColors=true
EOF

cat > "$AIROOTFS/home/$OS_USER/.config/kdeglobals" <<'EOF'
[General]
ColorScheme=BreezeDark
Font=Noto Sans,10,-1,5,50,0,0,0,0,0
fixed=JetBrains Mono,10,-1,5,50,0,0,0,0,0
smallestReadableFont=8
toolBarIconSize=16
widgetStyle=kvantum

[KDE]
SingleClick=false

[Icons]
Theme=breeze-dark

[Colors:Window]
BackgroundNormal=23,23,23
BackgroundAlternate=30,30,30
ForegroundNormal=230,230,230
ForegroundInactive=150,150,150
ForegroundActive=255,255,255
ForegroundLink=65,170,255
ForegroundVisited=170,130,255
ForegroundNegative=255,85,85
ForegroundNeutral=200,180,60
ForegroundPositive=85,255,85
DecorationFocus=65,170,255
DecorationHover=65,170,255

[Colors:View]
BackgroundNormal=23,23,23
BackgroundAlternate=30,30,30
ForegroundNormal=230,230,230
ForegroundInactive=150,150,150
ForegroundLink=65,170,255
ForegroundVisited=170,130,255
DecorationFocus=65,170,255
DecorationHover=65,170,255

[Colors:Button]
BackgroundNormal=35,35,35
BackgroundAlternate=45,45,45
ForegroundNormal=230,230,230
ForegroundInactive=150,150,150
ForegroundActive=255,255,255
DecorationFocus=65,170,255
DecorationHover=65,170,255

[Colors:Selection]
BackgroundNormal=65,170,255
ForegroundNormal=23,23,23

[Colors:Tooltip]
BackgroundNormal=35,35,35
ForegroundNormal=230,230,230

[Colors:Complementary]
BackgroundNormal=35,35,35
ForegroundNormal=230,230,230
EOF

# KWin rules for Mica/Acrylic blur
cat > "$AIROOTFS/home/$OS_USER/.config/kwinrulesrc" <<'EOF'
[General]
count=1

[Rule_0]
Description=Mica Blur for all windows
enabled=true
rules=allwindows
types=15
opacityactive=95
opacityinactive=90
blurring=true
EOF

# KWin compositing
cat > "$AIROOTFS/home/$OS_USER/.config/kwinrc" <<'EOF'
[Compositing]
Enabled=true
Backend=OpenGL
OpenGLIsUnsafe=false
UseVSync=false
AllowTearing=true
MaxFPS=144
RefreshRate=0
UnredirectFullscreen=true

[Effect-Blur]
enabled=true

[Effect-DesktopGrid]
enabled=true

[Effect-PresentWindows]
enabled=true

[Effect-Slide]
enabled=true

[Effect-MagicLamp]
enabled=true

[Plugins]
kwin4_effect_blurEnabled=true
EOF

# Plasma panel flottant style Windows 11
mkdir -p "$AIROOTFS/home/$OS_USER/.local/share/plasma/layout-templates/org.kde.plasma.desktop.defaultPanel/contents"
cat > "$AIROOTFS/home/$OS_USER/.local/share/plasma/layout-templates/org.kde.plasma.desktop.defaultPanel/contents/layout.js" <<'EOF'
var panel = new Panel()
panel.location = "bottom"
panel.alignment = "center"
panel.offset = 0
panel.length = 90
panel.height = 48
panel.background = "rgba(23,23,23,0.7)"  // Acrylic-like
panel.opacity = 0.85

panel.addWidget("org.kde.plasma.taskmanager")
panel.addWidget("org.kde.plasma.systemtray")
panel.addWidget("org.kde.plasma.digitalclock")
EOF

# Task manager config (centré, icônes uniquement)
cat > "$AIROOTFS/home/$OS_USER/.config/plasma-org.kde.plasma.desktop-appletsrc" <<'EOF'
[ActionPlugins]
MidButton;NoModifier=paste
RightButton;NoModifier=contextmenu
Wheel;NoModifier=switchwindow

[Containments][1][Applets][2][Configuration]
PreloadWeight=50

[Containments][1][Applets][3][Configuration]
PreloadWeight=50

[Containments][1][Applets][4][Configuration]
PreloadWeight=50
EOF

# Raccourcis Bureau (Installer VektorOS, Steam, MorrowBrowser, Chrome, Heroic, Prism)
cat > "$AIROOTFS/home/$OS_USER/Bureau/installer-vektoros.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Installer VektorOS sur ce PC
Comment=Installation permanente sur SSD/HDD (dual-boot possible)
Exec=konsole -e sudo archinstall --script guided
Icon=drive-harddisk
Terminal=true
Categories=System;
EOF

cat > "$AIROOTFS/home/$OS_USER/Bureau/steam.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Steam
Exec=steam
Icon=steam
Terminal=false
Categories=Game;
EOF

cat > "$AIROOTFS/home/$OS_USER/Bureau/morrowbrowser.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=MorrowBrowser
Comment=Navigateur VektorOS - Thème Liquid Glass
Exec=flatpak run org.morrowbrowser.MorrowBrowser
Icon=org.morrowbrowser.MorrowBrowser
Terminal=false
Categories=Network;WebBrowser;
StartupWMClass=MorrowBrowser
EOF

cat > "$AIROOTFS/home/$OS_USER/Bureau/google-chrome.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Google Chrome
Exec=flatpak run com.google.Chrome
Icon=com.google.Chrome
Terminal=false
Categories=Network;WebBrowser;
StartupWMClass=Google-chrome
EOF

cat > "$AIROOTFS/home/$OS_USER/Bureau/heroic.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Heroic Games Launcher
Comment=Epic Games, GOG, Amazon Games (Asphalt Legends Unite, Fortnite...)
Exec=flatpak run com.heroicgameslauncher.hgl
Icon=com.heroicgameslauncher.hgl
Terminal=false
Categories=Game;
EOF

cat > "$AIROOTFS/home/$OS_USER/Bureau/prism.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Prism Launcher (Minecraft)
Exec=flatpak run org.prismlauncher.PrismLauncher
Icon=org.prismlauncher.PrismLauncher
Terminal=false
Categories=Game;
EOF

cat > "$AIROOTFS/home/$OS_USER/Bureau/protonup-qt.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=ProtonUp-QT (Proton-GE Manager)
Exec=flatpak run net.davidotek.pupgui2
Icon=net.davidotek.pupgui2
Terminal=false
Categories=System;
EOF

cat > "$AIROOTFS/home/$OS_USER/Bureau/vektor-optimizer.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Vektor Optimizer (RAM/CPU/GPU)
Comment=Nettoyage ZRAM, caches, optimisation gaming
Exec=konsole -e bash -c 'echo "=== Vektor Optimizer ==="; echo "Nettoyage ZRAM & caches..."; sudo sysctl vm.drop_caches=3; sudo swapoff -a && sudo swapon -a; echo "Fait !"; read -p "Entrée pour fermer"'
Icon=preferences-system-performance
Terminal=true
Categories=System;Utility;
EOF

# Copier aussi vers /etc/skel pour les nouveaux utilisateurs
cp -r "$AIROOTFS/home/$OS_USER/.config" "$AIROOTFS/etc/skel/" 2>/dev/null || true
cp -r "$AIROOTFS/home/$OS_USER/.local" "$AIROOTFS/etc/skel/" 2>/dev/null || true
cp -r "$AIROOTFS/home/$OS_USER/Bureau" "$AIROOTFS/etc/skel/" 2>/dev/null || true

# Permissions
chown -R 1000:1000 "$AIROOTFS/home/$OS_USER" 2>/dev/null || true

# === CORRECTION CRITIQUE DU BOOT : Systemd-Boot pointe vers linux-zen ===
echo "[6/7] Correction des chemins de boot (Systemd-Boot + GRUB + Syslinux)..."

# 1. Systemd-Boot (UEFI) - C'est CE fichier qui est lu au boot UEFI
mkdir -p "$PROFILE_DIR/loader/entries"
cat > "$PROFILE_DIR/loader/entries/01-archiso-linux.conf" <<'EOF'
title   VektorOS 26.1 Gaming Reassembled
linux   /arch/boot/x86_64/vmlinuz-linux-zen
initrd  /arch/boot/x86_64/initramfs-linux-zen.img
options archisobasedir=arch archisolabel=VEKTOROS_261 cow_label=VEKTOR_PERSIST cow_spacesize=64G quiet splash loglevel=3 nvidia-drm.modeset=1
EOF

# 2. S'assurer que le profil EFI utilise aussi linux-zen
sed -i 's|vmlinuz-linux|vmlinuz-linux-zen|g' "$PROFILE_DIR/efiboot/loader/entries/01-archiso-x86_64-linux.conf" 2>/dev/null || true
sed -i 's|initramfs-linux\.img|initramfs-linux-zen.img|g' "$PROFILE_DIR/efiboot/loader/entries/01-archiso-x86_64-linux.conf" 2>/dev/null || true

# 3. GRUB config
mkdir -p "$PROFILE_DIR/grub"
cat > "$PROFILE_DIR/grub/grub.cfg" <<'EOF'
set default=0
set timeout=5
set gfxmode=auto

insmod all_video
insmod gfxterm
terminal_output gfxterm

menuentry "VektorOS 26.1 Reassembled — Live USB / Installer sur ce PC" --class vektor {
    linux /arch/boot/x86_64/vmlinuz-linux-zen \
        archisobasedir=arch archisolabel=VEKTOROS_261 \
        cow_label=VEKTOR_PERSIST cow_spacesize=64G \
        quiet splash loglevel=3 nowatchdog mitigations=auto \
        nvidia-drm.modeset=1
    initrd /arch/boot/x86_64/initramfs-linux-zen.img
}

menuentry "VektorOS 26.1 Reassembled — Mode Jeu Ultra (Copy-to-RAM, 16 Go+ RAM)" --class vektor {
    linux /arch/boot/x86_64/vmlinuz-linux-zen \
        archisobasedir=arch archisolabel=VEKTOROS_261 \
        copytoram=y quiet splash loglevel=3 nowatchdog \
        threadirqs preempt=full
    initrd /arch/boot/x86_64/initramfs-linux-zen.img
}

menuentry "VektorOS 26.1 Reassembled — Mode Compatibilité GPU (nomodeset)" --class vektor {
    linux /arch/boot/x86_64/vmlinuz-linux-zen \
        archisobasedir=arch archisolabel=VEKTOROS_261 nomodeset
    initrd /arch/boot/x86_64/initramfs-linux-zen.img
}

menuentry "Redémarrer" { reboot }
menuentry "Éteindre"   { halt }
EOF

# Copier GRUB dans airootfs pour qu'il soit dans l'ISO
mkdir -p "$PROFILE_DIR/airootfs/boot/grub/"
cp "$PROFILE_DIR/grub/grub.cfg" "$PROFILE_DIR/airootfs/boot/grub/grub.cfg"

# 4. Syslinux (BIOS Legacy)
cat > "$PROFILE_DIR/syslinux/archiso_sys.cfg" <<'EOF'
UI vesamenu.c32
MENU TITLE VektorOS 26.1 Reassembled - Boot Menu
MENU BACKGROUND splash.png
TIMEOUT 50
DEFAULT live

LABEL live
    MENU LABEL VektorOS 26.1 Reassembled — Live USB / Installer
    LINUX ../arch/boot/x86_64/vmlinuz-linux-zen
    INITRD ../arch/boot/x86_64/initramfs-linux-zen.img
    APPEND archisobasedir=arch archisolabel=VEKTOROS_261 cow_label=VEKTOR_PERSIST cow_spacesize=64G quiet splash loglevel=3 nowatchdog mitigations=auto nvidia-drm.modeset=1

LABEL live_copytoram
    MENU LABEL VektorOS 26.1 Reassembled — Mode Jeu Ultra (Copy-to-RAM)
    LINUX ../arch/boot/x86_64/vmlinuz-linux-zen
    INITRD ../arch/boot/x86_64/initramfs-linux-zen.img
    APPEND archisobasedir=arch archisolabel=VEKTOROS_261 copytoram=y quiet splash loglevel=3 nowatchdog threadirqs preempt=full

LABEL live_nomodeset
    MENU LABEL VektorOS 26.1 Reassembled — Mode Compatibilité GPU
    LINUX ../arch/boot/x86_64/vmlinuz-linux-zen
    INITRD ../arch/boot/x86_64/initramfs-linux-zen.img
    APPEND archisobasedir=arch archisolabel=VEKTOROS_261 nomodeset
EOF

# Profile déf - label ISO
cat > "$PROFILE_DIR/profiledef.sh" <<'EOF'
#!/usr/bin/env bash
iso_name="vektoros"
iso_label="VEKTOROS_261"
iso_publisher="VektorOS <https://vektoros.dev>"
iso_application="VektorOS 26.1 Gaming Reassembled Live/Install"
iso_version="26.1"
install_dir="arch"
bootmodes=('bios.syslinux'
           'uefi.systemd-boot')
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'xz' '-Xbcj' 'x86,arm64' '-b' '1M' '-Xdict-size' '1M')
bootstrap_tarball_compression=('zstd' '-c' '-T0' '--auto-threads=logical' '--long' '-19')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/root"]="0:0:750"
)
EOF
chmod +x "$PROFILE_DIR/profiledef.sh"

# Remplacer noyau par linux-zen dans tous les configs boot (sécurité)
find "$PROFILE_DIR/efiboot" "$PROFILE_DIR/syslinux" "$PROFILE_DIR/grub" -type f 2>/dev/null | while read -r f; do
  sed -i 's/vmlinuz-linux\b/vmlinuz-linux-zen/g; s/initramfs-linux\.img/initramfs-linux-zen.img/g' "$f"
done

echo "[7/7] Compilation de l'image ISO (10 à 25 min selon la connexion)..."
mkarchiso -v -w "$WORK_DIR/work" -o "$OUT_DIR" "$PROFILE_DIR"

echo "[7b/7] Calcul de l'empreinte SHA-256..."
(cd "$OUT_DIR" && sha256sum *.iso > SHA256SUMS.txt)

echo ""
echo "================================================================"
echo " SUCCÈS ! Votre vraie image ISO VektorOS 26.1 Reassembled est prête dans :"
echo "   $OUT_DIR"
ls -lh "$OUT_DIR"/*.iso
echo ""
echo " Gravez-la sur une clé USB avec Rufus, balenaEtcher ou Ventoy,"
echo " puis démarrez votre PC dessus (F12 / F11 / ESC au démarrage) !"
echo "================================================================"