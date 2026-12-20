<#
    Installation / réinstallation des outils WISE pour Discord (Vencord).

    Staff (WISE - Staff Tool) — rien à installer d'autre que Vencord :
        irm https://raw.githubusercontent.com/wise-tool/wise-staff-tool/main/install.ps1 | iex

    RS (WISE - RS Tool, dépôt privé) — installe Git et Node.js si besoin :
        & ([scriptblock]::Create((irm https://raw.githubusercontent.com/wise-tool/wise-staff-tool/main/install.ps1))) -RS
#>

param(
    # Installe WISE - RS Tool (compilé sur ce PC) au lieu de WISE - Staff Tool
    [switch]$RS,
    # RS : dossier où Vencord est compilé
    [string]$InstallDir = (Join-Path $env:USERPROFILE "WISE-Vencord"),
    # Dossier des données de Vencord (réglages, version installée)
    [string]$VencordDataDir = (Join-Path $env:APPDATA "Vencord"),
    # Ne pas modifier Discord (tests)
    [switch]$NoInject,
    # Ne pas redémarrer Discord à la fin
    [switch]$NoRestart
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$StaffRepo = "wise-tool/wise-staff-tool"
$RsRepo = "wise-tool/wise-rs-tool"
$VencordRepo = "https://github.com/Vendicated/Vencord.git"
$DistFiles = @("patcher.js", "preload.js", "renderer.js", "renderer.css")

function Write-Step([string]$Message) {
    Write-Host ""
    Write-Host "==> $Message" -ForegroundColor Cyan
}

function Invoke-Native([string]$Exe, [string[]]$Arguments, [string]$What) {
    # Git et npm écrivent leur progression sur la sortie d'erreur : on ne juge que le code de retour
    $previous = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    & $Exe @Arguments
    $code = $LASTEXITCODE
    $ErrorActionPreference = $previous
    if ($code -ne 0) { throw "$What a échoué (code $code)." }
}

# Fichiers app.asar des installations de Discord (stable, PTB, Canary)
function Get-DiscordStubs {
    Get-ChildItem -Path (Join-Path $env:LOCALAPPDATA "Discord*\app-*\resources\app.asar") -ErrorAction SilentlyContinue |
        Sort-Object FullName
}

# Discord branchés sur Vencord : Name (Discord, DiscordPTB, DiscordCanary) et Dist (dossier "dist" chargé)
function Get-PatchedDiscords {
    foreach ($stub in Get-DiscordStubs) {
        if ($stub.Length -gt 65536) { continue } # Discord non modifié
        $text = [IO.File]::ReadAllText($stub.FullName)
        $match = [regex]::Match($text, 'require\("(.+?)\\\\patcher\.js"\)')
        if (-not $match.Success) { continue }
        [pscustomobject]@{
            Name = $stub.Directory.Parent.Parent.Name
            Dist = $match.Groups[1].Value.Replace("\\", "\").TrimEnd("\")
        }
    }
}

function Get-PatchedDistDirs {
    Get-PatchedDiscords | Select-Object -ExpandProperty Dist -Unique
}

# Ferme les Discord branchés sur ces dossiers "dist" et renvoie ceux à rouvrir
function Stop-Discord([string[]]$DistDirs) {
    if ($NoRestart) { return }
    Write-Step "Redémarrage de Discord"
    $names = @(Get-PatchedDiscords | Where-Object { $DistDirs -contains $_.Dist } | Select-Object -ExpandProperty Name -Unique)
    $running = @($names | Where-Object { Get-Process -Name $_ -ErrorAction SilentlyContinue })
    if ($running.Count -eq 0) { return $names | Select-Object -First 1 }
    Get-Process -Name $running -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    $running
}

# Ouvre Discord comme le fait son raccourci
function Start-Discord([string[]]$Names) {
    foreach ($name in $Names) {
        $dir = Join-Path $env:LOCALAPPDATA $name
        $launcher = @("$name.exe", "Update.exe") | ForEach-Object { Join-Path $dir $_ } | Where-Object { Test-Path $_ } | Select-Object -First 1
        if ($launcher) { Start-Process $launcher -ArgumentList "--processStart", "$name.exe" }
    }
}

# ------------------------------------------------------------------ Staff

function Install-Staff {
    if (-not (Get-DiscordStubs)) { throw "Discord (application de bureau) est introuvable sur ce PC." }

    $distDirs = @(Get-PatchedDistDirs)
    if ($distDirs.Count -eq 0) {
        Write-Step "Vencord n'est pas installé : lancement de l'installateur officiel"
        Write-Host "Choisis ton Discord dans la liste puis valide avec Entrée."
        $cli = Join-Path $env:TEMP "VencordInstallerCli.exe"
        Invoke-WebRequest "https://github.com/Vencord/Installer/releases/latest/download/VencordInstallerCli.exe" -OutFile $cli -UseBasicParsing
        Invoke-Native $cli @("--install") "L'installation de Vencord"
        $distDirs = @(Get-PatchedDistDirs)
        if ($distDirs.Count -eq 0) { throw "Vencord ne semble pas installé. Relance ce script." }
    }

    foreach ($dist in $distDirs) {
        if (Test-Path (Join-Path $dist "..\package.json")) {
            throw "Ce Discord utilise une version de Vencord compilée sur ce PC ($dist). Utilise l'installation RS (-RS) ou réinstalle Vencord avec l'installateur officiel."
        }
    }

    Write-Step "Téléchargement de la dernière version WISE - Staff Tool"
    $tmp = Join-Path $env:TEMP "wise-staff-tool"
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    foreach ($file in $DistFiles) {
        Invoke-WebRequest "https://github.com/$StaffRepo/releases/latest/download/$file" -OutFile (Join-Path $tmp $file) -UseBasicParsing
    }

    foreach ($dist in $distDirs) {
        Write-Step "Installation dans $dist"
        $backup = "$dist-officiel"
        if (-not (Test-Path $backup)) { Copy-Item -Path $dist -Destination $backup -Recurse }
        foreach ($file in $DistFiles) { Copy-Item -Path (Join-Path $tmp $file) -Destination (Join-Path $dist $file) -Force }
    }

    Start-Discord @(Stop-Discord $distDirs)

    Write-Host ""
    Write-Host "WISE - Staff Tool est installé et activé." -ForegroundColor Green
    Write-Host "Les mises à jour arrivent par Vencord (Paramètres > Vencord > Mises à jour)."
    Write-Host "Si tu réinstalles Vencord avec l'installateur officiel, relance cette commande."
}

# ------------------------------------------------------------------ RS

function Install-Tool([string]$Command, [string]$WingetId, [string]$Label) {
    if (Get-Command $Command -ErrorAction SilentlyContinue) { return }
    if (-not (Get-Command "winget" -ErrorAction SilentlyContinue)) {
        throw "$Label n'est pas installé et winget est indisponible. Installe $Label puis relance ce script."
    }
    Write-Step "Installation de $Label"
    Invoke-Native "winget" @("install", "--id", $WingetId, "-e", "--silent", "--accept-package-agreements", "--accept-source-agreements") "L'installation de $Label"
    $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
    if (-not (Get-Command $Command -ErrorAction SilentlyContinue)) {
        throw "$Label vient d'être installé : ferme cette fenêtre, ouvre un nouveau PowerShell et relance la commande."
    }
}

function Test-PatchedTo([string]$Dir) {
    return @(Get-PatchedDistDirs) -contains (Join-Path $Dir "dist")
}

# Active un plugin dans les réglages de Vencord, sans toucher au reste
function Enable-Plugin([string]$SettingsFile, [string]$Name) {
    $enableJs = "const fs=require('fs'),path=require('path');const[f,...names]=process.argv.slice(1);let s={};if(fs.existsSync(f)){try{s=JSON.parse(fs.readFileSync(f,'utf8'))}catch(e){console.error('settings.json illisible, plugin a activer a la main');process.exit(0)}}s.plugins=s.plugins||{};let changed=false;for(const n of names){const e=s.plugins[n]||{};if(e.enabled!==true){e.enabled=true;s.plugins[n]=e;changed=true}}if(changed){fs.mkdirSync(path.dirname(f),{recursive:true});fs.writeFileSync(f,JSON.stringify(s,null,4))}"
    Invoke-Native "node" @("-e", $enableJs, $SettingsFile, $Name) "L'activation du plugin"
}

function Install-RS {
    Install-Tool "git" "Git.Git" "Git"
    Install-Tool "node" "OpenJS.NodeJS.LTS" "Node.js"
    $nodeVersion = [version]((& node -v).Trim().TrimStart("v"))
    if ($nodeVersion -lt [version]"22.18.0") { throw "Node.js $nodeVersion est trop ancien (22.18 minimum). Mets-le à jour : winget upgrade OpenJS.NodeJS.LTS" }

    if (Test-Path (Join-Path $InstallDir ".git")) {
        Write-Step "Mise à jour de Vencord"
        Invoke-Native "git" @("-C", $InstallDir, "pull", "--ff-only") "La mise à jour de Vencord"
    } else {
        Write-Step "Téléchargement de Vencord dans $InstallDir"
        Invoke-Native "git" @("clone", $VencordRepo, $InstallDir) "Le téléchargement de Vencord"
    }

    $pluginDir = Join-Path $InstallDir "src\userplugins\wiseRsTool"
    if (Test-Path (Join-Path $pluginDir ".git")) {
        Write-Step "Mise à jour de WISE - RS Tool"
        Invoke-Native "git" @("-C", $pluginDir, "pull", "--ff-only") "La mise à jour de WISE - RS Tool"
    } else {
        Write-Step "Téléchargement de WISE - RS Tool (dépôt privé)"
        Write-Host "Si une fenêtre de connexion GitHub s'ouvre, connecte-toi avec le compte qui a accès au dépôt."
        Invoke-Native "git" @("clone", "https://github.com/$RsRepo.git", $pluginDir) "Le téléchargement de WISE - RS Tool"
    }

    Write-Step "Compilation (une à deux minutes)"
    Push-Location $InstallDir
    try {
        $packageManager = (Get-Content "package.json" -Raw | ConvertFrom-Json).packageManager
        Invoke-Native "npx" @("--yes", $packageManager, "install", "--frozen-lockfile") "L'installation des dépendances"
        Invoke-Native "node" @("scripts/build/build.mjs") "La compilation"

        if (-not $NoInject -and -not (Test-PatchedTo $InstallDir)) {
            Write-Step "Branchement de Discord sur cette version"
            Write-Host "Choisis ton Discord dans la liste puis valide avec Entrée."
            Invoke-Native "node" @("scripts/runInstaller.mjs", "--", "--install") "Le branchement de Discord"
            Start-Sleep -Seconds 3 # laisse s'ouvrir le Discord relancé par l'installateur
        }
    } finally {
        Pop-Location
    }

    # L'installateur relance Discord avec VENCORD_USER_DATA_DIR : cette session lit les réglages de $InstallDir\settings.
    # Ouvert normalement, Discord lit $VencordDataDir\settings : on y active le plugin, Discord fermé (sinon Vencord
    # pourrait réécrire le fichier), puis on le rouvre normalement.
    $discords = @(Stop-Discord @(Join-Path $InstallDir "dist"))
    Enable-Plugin (Join-Path $VencordDataDir "settings\settings.json") "WISE - RS Tool"
    Start-Discord $discords

    Write-Host ""
    Write-Host "WISE - RS Tool est installé et activé." -ForegroundColor Green
    Write-Host "Les mises à jour du plugin sont proposées dans Discord (bannière en haut)."
    Write-Host "Vencord se met à jour par Paramètres > Vencord > Mises à jour."
}

# ------------------------------------------------------------------

if ($RS) { Install-RS } else { Install-Staff }
