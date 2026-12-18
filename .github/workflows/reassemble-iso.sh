#!/usr/bin/env bash
# ==============================================================================
# reassemble-iso.sh — Réassembler VektorOS 26.1 Gaming Reassembled depuis les parties
# Usage : ./reassemble-iso.sh <dossier_source> <fichier_sortie.iso>
# ==============================================================================

set -euo pipefail

SOURCE_DIR="${1:-}"
OUTPUT_FILE="${2:-}"

if [ -z "$SOURCE_DIR" ] || [ -z "$OUTPUT_FILE" ]; then
    echo "Usage : $0 <dossier_contenant_les_parts> <fichier_sortie.iso>"
    echo ""
    echo "Exemple : $0 ~/Downloads VektorOS-26.1-Gaming-Reassembled.iso"
    exit 1
fi

if [ ! -d "$SOURCE_DIR" ]; then
    echo "[ERREUR] Dossier source introuvable : $SOURCE_DIR"
    exit 1
fi

echo "================================================================"
echo "  VEKTOROS 26.1 GAMING REASSEMBLED - REASSEMBLAGE ISO"
echo "================================================================"
echo ""

# Trouver les parties (triées par nom)
shopt -s nullglob
parts=("$SOURCE_DIR"/vektoros*.part*)
shopt -u nullglob

if [ ${#parts[@]} -eq 0 ]; then
    echo "[ERREUR] Aucune partie .part trouvée dans $SOURCE_DIR"
    echo "Fichiers attendus : vektoros-26.1-gaming-reassembled-x86_64.iso.00.part, .01.part, etc."
    exit 1
fi

# Trier les parties
IFS=$'\n' parts=($(sort <<<"${parts[*]}"))
unset IFS

echo "Parties détectées (${#parts[@]}) :"
for part in "${parts[@]}"; do
    size=$(du -h "$part" | cut -f1)
    echo "  - $(basename "$part")  ($size)"
done

# Supprimer l'ancien fichier de sortie
if [ -f "$OUTPUT_FILE" ]; then
    echo "Suppression de l'ancien fichier de sortie..."
    rm -f "$OUTPUT_FILE"
fi

# Réassemblage
echo ""
echo "Réassemblage en cours..."
total=0
count=${#parts[@]}
interval=$(( count / 10 + 1 ))

for i in "${!parts[@]}"; do
    part="${parts[$i]}"
    cat "$part" >> "$OUTPUT_FILE"
    size=$(stat -c%s "$part")
    total=$((total + size))
    
    if [ $((i % interval)) -eq 0 ] || [ $i -eq $((count - 1)) ]; then
        pct=$(( (i + 1) * 100 / count ))
        part_mb=$(( size / 1024 / 1024 ))
        echo "  [$pct%] $(basename "$part") ajouté (${part_mb} Mo)"
    fi
done

echo ""
echo "================================================================"
echo "  SUCCÈS ! ISO réassemblée : $OUTPUT_FILE"
total_gb=$(echo "scale=2; $total / 1024 / 1024 / 1024" | bc)
echo "  Taille finale : ${total_gb} Go"
echo "================================================================"
echo ""
echo "Prochaines étapes :"
echo "  1. Gravez l'ISO sur une clé USB avec balenaEtcher, Ventoy ou dd"
echo "  2. Démarrez votre PC sur la clé (F12 / F11 / ESC au boot)"
echo "  3. Profitez de VektorOS 26.1 Gaming Reassembled !"