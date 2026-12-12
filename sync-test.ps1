# sync-test.ps1 — mirror repo -> Forever test install, then verify hashes.
# Run after every edit:  powershell -File .\sync-test.ps1
$ErrorActionPreference = "Stop"
$repo = $PSScriptRoot
$dst  = "C:\Gaming\World of Warcraft\_forever_\Interface\AddOns\Bears-do-they-know-this"

robocopy $repo $dst /E /XD .git .idea /NFL /NDL /NJH /NJS | Out-Null
if ($LASTEXITCODE -ge 8) { throw "robocopy failed with exit code $LASTEXITCODE" }

$bad = 0
Get-ChildItem -Recurse -File $repo | Where-Object {
    $_.FullName -notmatch '\\\.git\\' -and $_.FullName -notmatch '\\\.idea\\'
} | ForEach-Object {
    $rel = $_.FullName.Substring($repo.Length)
    $other = Join-Path $dst $rel
    if (-not (Test-Path $other)) { $bad++; Write-Output "MISSING  $rel" }
    elseif ((Get-FileHash $_.FullName).Hash -ne (Get-FileHash $other).Hash) {
        $bad++; Write-Output "DIFFERS  $rel"
    }
}
if ($bad -gt 0) { throw "$bad file(s) out of sync" }
Write-Output "IN SYNC: repo == test install ($dst)"
