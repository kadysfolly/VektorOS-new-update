@echo off
chcp 65001 >nul
title VektorOS 26.1 Reassembled - Constructeur d'ISO (Windows via Docker)
echo ====================================================================
echo   VektorOS 26.1 Gaming Reassembled - Creation de la vraie image ISO
echo ====================================================================
echo.
echo Prerequis : Docker Desktop installe et demarre (avec WSL2).
echo Telechargement : https://www.docker.com/products/docker-desktop/
echo.
echo FONCTIONNALITES INCLUSES DANS CETTE VERSION :
echo   - MorrowBrowser + Google Chrome preinstalles
echo   - Theme Liquid Glass / Mica / Acrylic
echo   - Asphalt Legends Unite, Minecraft, GTA V, Fortnite, MotoGP 26
echo   - ZRAM, Proton-GE, Gamemode Ultra, VektorHUD
echo   - ISO auto-decoupee en parties < 2Go pour GitHub
echo.

where docker >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERREUR] Docker n'est pas installe ou pas dans le PATH.
    echo Installez Docker Desktop, ou utilisez la methode GitHub Actions
    echo (poussez ce dossier sur GitHub -> onglet Actions -> Run workflow).
    pause
    exit /b 1
)

if not exist out mkdir out
echo [1/2] Construction de l'environnement de compilation Docker...
docker build -t vektoros-reassembled-builder .
if %errorlevel% neq 0 (
    echo [ERREUR] Echec du build Docker.
    pause
    exit /b 1
)

echo [2/2] Compilation de vektoros-26.1-gaming-reassembled.iso (15-25 min)...
docker run --rm --privileged -v "%cd%\out:/out" vektoros-reassembled-builder
if %errorlevel% neq 0 (
    echo [ERREUR] Echec de la generation de l'ISO.
    pause
    exit /b 1
)

echo.
echo [OK] Votre ISO est prete dans le dossier "out\" !
echo Si l'ISO fait > 2Go, les parties .part00, .part01, etc. sont aussi presentes.
echo Pour reassembler :  cat vektoros*.part > VektorOS-26.1-Gaming-Reassembled.iso   (Linux/Mac)
echo ou PowerShell :     Get-Content -Encoding Byte vektoros*.part | Set-Content -Encoding Byte VektorOS-26.1-Gaming-Reassembled.iso
echo.
echo Gravez l'ISO sur votre cle USB avec Rufus (https://rufus.ie) ou Ventoy.
explorer out
pause