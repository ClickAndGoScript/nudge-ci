<#
.SYNOPSIS
  Starts the macOS checks of a pushed commit of the private repository.
.EXAMPLE
  pwsh local/check.ps1                  # the commit checked out in the current folder
  pwsh local/check.ps1 -Pr 12           # the head of a pull request
  pwsh local/check.ps1 -Ref my-branch   # a branch, tag or SHA on GitHub
#>
param([int]$Pr, [string]$Ref, [string]$Source, [string]$Ci = 'ClickAndGoScript/nudge-ci', [switch]$Watch)
$ErrorActionPreference = 'Stop'
if (-not $Source) {
    $Source = gh repo view --json nameWithOwner --jq .nameWithOwner
    if ($LASTEXITCODE -or $Source -eq $Ci) { throw 'Run from a clone of the private repository, or pass -Source owner/name.' }
}
if ($Pr) { $sha = gh api "repos/$Source/pulls/$Pr" --jq .head.sha }
else {
    if (-not $Ref) { $Ref = git rev-parse HEAD }
    $sha = gh api "repos/$Source/commits/$Ref" --jq .sha
}
if ($LASTEXITCODE -or $sha -notmatch '^[0-9a-f]{40}$') { throw 'Commit not found on GitHub (is it pushed?).' }
gh workflow run check.yml -R $Ci --ref main -f "sha=$sha"
if ($LASTEXITCODE) { throw 'Could not start the run.' }
Write-Host "Started for $sha. https://github.com/$Ci/actions"
if ($Watch) {
    Start-Sleep -Seconds 5   # the new run takes a moment to be listed
    $id = gh run list -R $Ci -w check.yml -L 1 --json databaseId --jq '.[0].databaseId'
    gh run watch $id -R $Ci --exit-status
}
