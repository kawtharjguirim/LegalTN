param(
    [ValidateRange(1, 65535)]
    [int]$Port = 8000,
    [ValidateSet("bm25", "hybride")]
    [string]$Moteur = "bm25"
)

$ErrorActionPreference = "Stop"
# Python du projet : venv Silver, sinon .venv local, sinon Python du PATH.
$Cache = if ($env:LEGALTN_CACHE) { $env:LEGALTN_CACHE } else { "D:\LegalTN-cache" }
if ($Moteur -eq "hybride") {
    . (Join-Path $PSScriptRoot "env_silver.ps1")
    $env:HF_HUB_OFFLINE = "1"
}

$CandidatsPython = @(
    (Join-Path $Cache "venv\Scripts\python.exe"),
    (Join-Path $PSScriptRoot ".venv\Scripts\python.exe"),
    (Join-Path $PSScriptRoot ".venv_new\Scripts\python.exe")
)
$CommandePython = Get-Command python -CommandType Application -ErrorAction SilentlyContinue
if ($CommandePython) {
    $CandidatsPython += $CommandePython.Source
}

$PythonProjet = $null
foreach ($Candidat in ($CandidatsPython | Select-Object -Unique)) {
    if (-not (Test-Path -LiteralPath $Candidat -PathType Leaf)) {
        continue
    }

    try {
        $SortiePython = & $Candidat -c "import sys; print(sys.executable)" 2>&1
        $CodePython = $LASTEXITCODE
    }
    catch {
        Write-Warning "Interpréteur Python ignoré, impossible à lancer : $Candidat ($($_.Exception.Message))"
        continue
    }

    if ($CodePython -eq 0) {
        $PythonProjet = $Candidat
        Write-Host "Python utilisé : $($SortiePython -join ' ')"
        break
    }

    Write-Warning "Interpréteur Python ignoré (code $CodePython) : $Candidat — $($SortiePython -join ' ')"
}
if (-not $PythonProjet) {
    throw "Aucun Python fonctionnel trouvé. Installez Python ou configurez LEGALTN_CACHE."
}

Push-Location $PSScriptRoot
try {
    $ApiPython = Join-Path -Path $PSScriptRoot -ChildPath "api.py"
    & $PythonProjet -X utf8 -B $ApiPython --port $Port --moteur $Moteur
    $CodeSortie = $LASTEXITCODE
}
finally {
    Pop-Location
}
exit $CodeSortie
