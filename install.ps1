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

# Dossiers "dist" de Vencord vers lesquels pointent les Discord installés
function Get-PatchedDistDirs {
    $dirs = @()
    foreach ($stub in Get-DiscordStubs) {
        if ($stub.Length -gt 65536) { continue } # Discord non modifié
        $text = [IO.File]::ReadAllText($stub.FullName)
        $match = [regex]::Match($text, 'require\("(.+?)\\\\patcher\.js"\)')
        if ($match.Success) { $dirs += $match.Groups[1].Value.Replace("\\", "\") }
    }
    $dirs | Select-Object -Unique
}

function Restart-Discord {
    if ($NoRestart) { return }
    Write-Step "Redémarrage de Discord"
    $procs = Get-Process -Name "Discord" -ErrorAction SilentlyContinue
    if ($procs) {
        $procs | Stop-Process -Force
        Start-Sleep -Seconds 2
    }
    $updater = Join-Path $env:LOCALAPPDATA "Discord\Update.exe"
    if (Test-Path $updater) { Start-Process $updater -ArgumentList "--processStart", "Discord.exe" }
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

    Restart-Discord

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
    $target = (Join-Path $Dir "dist").TrimEnd("\")
    foreach ($dist in Get-PatchedDistDirs) {
        if ($dist.TrimEnd("\") -eq $target) { return $true }
    }
    return $false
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

    # Première installation : reprendre les réglages et thèmes du Vencord actuel
    $settingsFile = Join-Path $InstallDir "settings\settings.json"
    if (-not (Test-Path $settingsFile)) {
        foreach ($sub in @("settings", "themes")) {
            $from = Join-Path $VencordDataDir $sub
            if (Test-Path $from) {
                Write-Step "Reprise de tes $sub Vencord"
                New-Item -ItemType Directory -Force -Path (Join-Path $InstallDir $sub) | Out-Null
                Copy-Item -Path (Join-Path $from "*") -Destination (Join-Path $InstallDir $sub) -Recurse -Force
            }
        }
    }

    # Activer le plugin (sans toucher au reste des réglages)
    $enableJs = "const fs=require('fs'),path=require('path');const[f,...names]=process.argv.slice(1);let s={};if(fs.existsSync(f)){try{s=JSON.parse(fs.readFileSync(f,'utf8'))}catch(e){console.error('settings.json illisible, plugin a activer a la main');process.exit(0)}}s.plugins=s.plugins||{};let changed=false;for(const n of names){const e=s.plugins[n]||{};if(e.enabled!==true){e.enabled=true;s.plugins[n]=e;changed=true}}if(changed){fs.mkdirSync(path.dirname(f),{recursive:true});fs.writeFileSync(f,JSON.stringify(s,null,4))}"
    Invoke-Native "node" @("-e", $enableJs, $settingsFile, "WISE - RS Tool") "L'activation du plugin"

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
        } else {
            Restart-Discord
        }
    } finally {
        Pop-Location
    }

    Write-Host ""
    Write-Host "WISE - RS Tool est installé et activé." -ForegroundColor Green
    Write-Host "Les mises à jour du plugin sont proposées dans Discord (bannière en haut)."
    Write-Host "Vencord se met à jour par Paramètres > Vencord > Mises à jour."
}

# ------------------------------------------------------------------

if ($RS) { Install-RS } else { Install-Staff }
