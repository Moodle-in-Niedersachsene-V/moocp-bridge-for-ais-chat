# Baut das Plugin zu einem fertigen Plugin-Ordner, unter Windows; unter Linux
# und macOS tut bauen.sh dasselbe.
#
#   powershell -ExecutionPolicy Bypass -File bauen.ps1 [-Ziel <Zielordner>]
#
# Vorgabe für den Zielordner ist build\ais. Ist er nicht leer und enthält keine
# plugin.json, bricht das Skript ab, ohne etwas zu ändern.
#
# Gespeichert als UTF-8 mit BOM: Windows PowerShell 5.1 liest eine Datei ohne
# BOM in der Codepage des Systems und zeigte die Umlaute falsch an.

param(
    [string]$Ziel = (Join-Path $PSScriptRoot 'build\ais'),
    [string]$Dart = 'dart'
)

$ErrorActionPreference = 'Stop'

$beschreibung = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'plugin.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$programm = [string]$beschreibung.program
if (-not $programm) {
    Write-Error 'plugin.json nennt kein program.'
}
if (Test-Path -LiteralPath $Ziel -PathType Leaf) {
    Write-Error "Der Zielordner ist eine Datei: $Ziel"
}
if ((Test-Path -LiteralPath $Ziel -PathType Container) -and
    (Get-ChildItem -LiteralPath $Ziel -Force | Select-Object -First 1) -and
    -not (Test-Path -LiteralPath (Join-Path $Ziel 'plugin.json') -PathType Leaf)) {
    Write-Error "Der Zielordner ist nicht leer und kein Plugin-Ordner: $Ziel"
}
$Ziel = (New-Item -ItemType Directory -Force -Path $Ziel).FullName

# Erst übersetzen, dann ersetzen: Schlägt das Übersetzen fehl, bleibt der
# Zielordner, wie er war.
$neu = Join-Path $Ziel "$programm.neu"
Push-Location $PSScriptRoot
try {
    & $Dart pub get --enforce-lockfile
    if ($LASTEXITCODE -ne 0) {
        Write-Error "dart pub get ist mit Exit-Code $LASTEXITCODE gescheitert."
    }
    & $Dart compile exe 'bin\ais.dart' -o $neu
    if ($LASTEXITCODE -ne 0) {
        Write-Error "dart compile exe ist mit Exit-Code $LASTEXITCODE gescheitert."
    }
}
finally {
    Pop-Location
}
foreach ($alt in @('skills', 'plugin.json', 'LICENSE', $programm)) {
    $pfad = Join-Path $Ziel $alt
    if (Test-Path -LiteralPath $pfad) {
        Remove-Item -LiteralPath $pfad -Recurse -Force
    }
}
Move-Item -LiteralPath $neu -Destination (Join-Path $Ziel $programm)
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'plugin.json') -Destination $Ziel
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'LICENSE') -Destination $Ziel
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'skills') -Destination (Join-Path $Ziel 'skills') -Recurse
Write-Host "Das Plugin liegt fertig in $Ziel"
