#!/usr/bin/env bash
# ==============================================================================
# VektorOS 26.1 Gaming Reassembled — Optimiseur Runtime (Linux side)
# Ce script est copié dans l'ISO pour être exécuté en live (KDE Plasma)
# ==============================================================================

echo "=== VektorOS 26.1 Reassembled — Optimisation Gaming ==="

# ZRAM
echo "vm.max_map_count = 2147483642" | sudo tee /etc/sysctl.d/99-vektor-gaming.conf > /dev/null
echo "vm.swappiness = 10" | sudo tee -a /etc/sysctl.d/99-vektor-gaming.conf > /dev/null
sudo sysctl --system > /dev/null 2>&1

# CPU Governor
echo "performance" | sudo tee /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor > /dev/null 2>&1

# GameMode
sudo systemctl enable --now gamemoded 2>/dev/null || true

# MangoHUD
mkdir -p ~/.config/MangoHud
cat > ~/.config/MangoHud/MangoHud.conf <<'EOF'
fps_limit=0
gpu_stats=1
cpu_stats=1
ram=1
vram=1
swap=1
frametime=1
arch=1
compiler=1
engine_version=1
vulkan_driver=1
output_folder=.
log_duration=0
toggle_hud=Shift_R+F12
EOF

# Proton-GE auto-update
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo 2>/dev/null
flatpak install -y flathub net.davidotek.pupgui2 2>/dev/null

# Vektor App Launcher
mkdir -p ~/.local/share/applications
cat > ~/.local/share/applications/vektor-optimizer.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Vektor Optimizer
Comment=Optimisation Gaming RAM/CPU/GPU
Exec=konsole -e bash -c 'echo "Nettoyage ZRAM..."; sudo sysctl vm.drop_caches=3; echo "Fait !"; read -p "Entrée pour fermer"'
Icon=preferences-system-performance
Terminal=false
Categories=System;Utility;
EOF

echo "Optimisation terminée ! Redémarrez pour appliquer tous les changements."