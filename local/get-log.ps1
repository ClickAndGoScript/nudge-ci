<#
.SYNOPSIS
  Downloads the encrypted log of a run (the latest by default), decrypts and unpacks it.
#>
param(
    [string]$Run,
    [string]$Ci = 'ClickAndGoScript/nudge-ci',
    [string]$Key = (Join-Path $HOME 'nudge-secrets\mac-ci-log.key'),
    [string]$Out = (Join-Path $HOME 'nudge-ci-logs')
)
$ErrorActionPreference = 'Stop'
if (-not $Run) { $Run = gh run list -R $Ci -w check.yml -s completed -L 1 --json databaseId --jq '.[0].databaseId' }
if (-not $Run) { throw 'No finished run.' }
# openssl comes with Git for Windows.
$openssl = (Get-Command openssl -ErrorAction SilentlyContinue).Source
if (-not $openssl) { $openssl = Join-Path (Split-Path (Split-Path (Get-Command git).Source)) 'usr\bin\openssl.exe' }
$folder = Join-Path $Out $Run
if (Test-Path $folder) { Remove-Item -Recurse -Force $folder }
New-Item -ItemType Directory -Force $folder | Out-Null
gh run download $Run -R $Ci -n log -D $folder
if ($LASTEXITCODE) { throw 'No log to download (kept for 3 days).' }
$archive = Join-Path $folder 'report.tar.gz'
& $openssl cms -decrypt -binary -inform DER -in (Join-Path $folder 'log.cms') -inkey $Key -out $archive
if ($LASTEXITCODE) { throw 'Could not decrypt.' }
& "$env:SystemRoot\System32\tar.exe" -xzf $archive -C $folder
Remove-Item $archive, (Join-Path $folder 'log.cms')
Write-Host "Log: $(Join-Path $folder 'build.log')"
