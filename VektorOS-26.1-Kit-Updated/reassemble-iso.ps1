<# 
.SYNOPSIS
    Réassemble l'ISO VektorOS 26.1 Gaming Reassembled depuis les parties GitHub (.part00, .part01, etc.)

.DESCRIPTION
    Ce script PowerShell recombine les fichiers .part découpés par l'action GitHub
    pour reformer l'ISO bootable complète VektorOS-26.1-Gaming-Reassembled.iso

.EXAMPLE
    .\reassemble-iso.ps1 -SourceDir "C:\Downloads" -OutputFile "C:\VektorOS-26.1-Gaming-Reassembled.iso"

.NOTES
    Fonctionne sur Windows 10/11 PowerShell 5.1+
    Pour Linux/Mac :  cat vektoros*.part > VektorOS-26.1-Gaming-Reassembled.iso
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$SourceDir,
    
    [Parameter(Mandatory=$true)]
    [string]$OutputFile
)

Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "  VEKTOROS 26.1 GAMING REASSEMBLED - REASSEMBLAGE ISO" -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host ""

# Rechercher les parties
$parts = Get-ChildItem -Path $SourceDir -Filter "vektoros*.part*" | Sort-Object Name

if ($parts.Count -eq 0) {
    Write-Host "[ERREUR] Aucune partie .part trouvée dans $SourceDir" -ForegroundColor Red
    Write-Host "Fichiers attendus : vektoros-26.1-gaming-reassembled-x86_64.iso.00.part, .01.part, etc." -ForegroundColor Yellow
    exit 1
}

Write-Host "Parties détectées ($($parts.Count)) :" -ForegroundColor Green
$parts | ForEach-Object { Write-Host "  - $($_.Name)  ($([math]::Round($_.Length/1GB,2)) Go)" }

# Supprimer l'ancien fichier de sortie
if (Test-Path $OutputFile) {
    Write-Host "Suppression de l'ancien fichier de sortie..." -ForegroundColor Yellow
    Remove-Item $OutputFile -Force
}

# Réassemblage
Write-Host ""
Write-Host "Réassemblage en cours..." -ForegroundColor Cyan
$totalBytes = 0
$progressInterval = [math]::Max(1, [math]::Floor($parts.Count / 10))

for ($i = 0; $i -lt $parts.Count; $i++) {
    $part = $parts[$i]
    $bytes = [System.IO.File]::ReadAllBytes($part.FullName)
    [System.IO.File]::AppendAllBytes($OutputFile, $bytes)
    $totalBytes += $bytes.Length
    
    if ($i % $progressInterval -eq 0 -or $i -eq $parts.Count - 1) {
        $pct = [math]::Round(($i + 1) / $parts.Count * 100)
        Write-Host "  [$pct%] $($part.Name) ajouté ($([math]::Round($bytes.Length/1MB,1)) Mo)"
    }
}

Write-Host ""
Write-Host "================================================================" -ForegroundColor Green
Write-Host "  SUCCÈS ! ISO réassemblée : $OutputFile" -ForegroundColor Green
Write-Host "  Taille finale : $([math]::Round($totalBytes/1GB,2)) Go" -ForegroundColor Green
Write-Host "================================================================" -ForegroundColor Green
Write-Host ""
Write-Host "Prochaines étapes :" -ForegroundColor Cyan
Write-Host "  1. Gravez l'ISO sur une clé USB avec Rufus (https://rufus.ie) ou Ventoy"
Write-Host "  2. Démarrez votre PC sur la clé (F12 / F11 / ESC au boot)"
Write-Host "  3. Profitez de VektorOS 26.1 Gaming Reassembled !" -ForegroundColor Cyan