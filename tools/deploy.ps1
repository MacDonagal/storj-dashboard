<#
.SYNOPSIS
  Déploie / met à jour storj-dashboard sur le serveur Docker.

.DESCRIPTION
  1. Empaquette web/, nginx/, docker-compose.yml, .env.example et README.md (jamais .env).
  2. Copie l'archive sur le serveur (scp) et l'extrait dans le dossier de la stack.
  3. Remet les droits (755 dossiers / 644 fichiers), sinon nginx renvoie une erreur 500.
  4. Recrée le conteneur et vérifie que la page répond (HTTP 200).

.EXAMPLE
  .\tools\deploy.ps1 -Target cyril@192.168.0.150

.EXAMPLE
  # Une fois pour toutes dans la session :
  $env:STORJ_DEPLOY_TARGET = "cyril@192.168.0.150"
  .\tools\deploy.ps1
#>
param(
    [string]$Target    = $env:STORJ_DEPLOY_TARGET,
    [string]$RemoteDir = "/opt/stacks/storj-dashboard",
    [int]$Port         = 8099
)

$ErrorActionPreference = "Stop"

if (-not $Target) {
    throw "Indique le serveur : -Target user@192.168.0.150 (ou la variable STORJ_DEPLOY_TARGET)."
}

$root    = Split-Path -Parent $PSScriptRoot
$archive = Join-Path ([IO.Path]::GetTempPath()) "storj-dashboard.tar"
$files   = @("web", "nginx", "docker-compose.yml", ".env.example", "README.md")

Write-Host "==> Paquet des fichiers" -ForegroundColor Cyan
Push-Location $root
try {
    tar -cf $archive @files
    if ($LASTEXITCODE -ne 0) { throw "tar a échoué." }
} finally { Pop-Location }

Write-Host "==> Copie vers $Target" -ForegroundColor Cyan
scp $archive "${Target}:/tmp/storj-dashboard.tar"
if ($LASTEXITCODE -ne 0) { throw "scp a échoué." }

Write-Host "==> Extraction, droits et redémarrage" -ForegroundColor Cyan
$remote = @"
set -e
mkdir -p '$RemoteDir'
tar -xf /tmp/storj-dashboard.tar -C '$RemoteDir'
rm -f /tmp/storj-dashboard.tar
cd '$RemoteDir'
find . -type d -exec chmod 755 {} +
find . -type f -exec chmod 644 {} +
docker compose up -d --force-recreate
sleep 2
code=`$(curl -s -o /dev/null -w '%{http_code}' http://localhost:$Port/ || true)
echo "HTTP `$code"
[ "`$code" = "200" ] || { docker logs storj-dashboard --tail 20; exit 1; }
"@
# Fins de ligne Unix, sinon bash s'étouffe sur les \r.
$remote -replace "`r", "" | ssh $Target "bash -s"
if ($LASTEXITCODE -ne 0) { throw "Le déploiement a échoué (voir les logs ci-dessus)." }

Remove-Item $archive -ErrorAction SilentlyContinue
$hostOnly = ($Target -split "@")[-1]
Write-Host "==> OK : http://${hostOnly}:$Port" -ForegroundColor Green
