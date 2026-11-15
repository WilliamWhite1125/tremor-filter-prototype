$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $projectRoot

$ghdlCommand = Get-Command ghdl -ErrorAction SilentlyContinue
if ($ghdlCommand) {
    $ghdlExecutable = $ghdlCommand.Source
} else {
    $ghdlCandidates = @(
        'C:\msys64\ucrt64\bin\ghdl.exe',
        'C:\msys64\mingw64\bin\ghdl.exe'
    )
    $ghdlExecutable = $null
    foreach ($candidate in $ghdlCandidates) {
        if (Test-Path -LiteralPath $candidate) {
            $ghdlExecutable = $candidate
            break
        }
    }
}

if (-not $ghdlExecutable) {
    throw 'GHDL was not found. Add its bin directory to PATH or install GHDL.'
}
$env:PATH = "$(Split-Path -Parent $ghdlExecutable);$env:PATH"

$uvCommand = Get-Command uv -ErrorAction SilentlyContinue
if ($uvCommand) {
    $uvExecutable = $uvCommand.Source
} else {
    $uvExecutable = Join-Path $env:USERPROFILE '.local\bin\uv.exe'
}
if (-not (Test-Path -LiteralPath $uvExecutable)) {
    throw 'uv was not found. Install uv or add its executable to PATH.'
}

$venvDirectory = Join-Path $projectRoot '.venv'
$pythonExecutable = Join-Path $venvDirectory 'Scripts\python.exe'
if (-not (Test-Path -LiteralPath $pythonExecutable)) {
    & $uvExecutable venv $venvDirectory
    if ($LASTEXITCODE -ne 0) {
        throw "Creating the Python environment failed with exit code $LASTEXITCODE."
    }
}

& $uvExecutable pip install --python $pythonExecutable -r (Join-Path $projectRoot 'requirements.txt')
if ($LASTEXITCODE -ne 0) {
    throw "Installing Python requirements failed with exit code $LASTEXITCODE."
}

$preprocessor = Join-Path $projectRoot 'sampleInputs\dataIntegration.py'
& $pythonExecutable $preprocessor
if ($LASTEXITCODE -ne 0) {
    throw "Preparing the movement samples failed with exit code $LASTEXITCODE."
}

$sampleFile = Join-Path $projectRoot 'sampleInputs\001_DrinkGlas_RightWrist_Accelerometer_X_int16.txt'
if (-not (Test-Path -LiteralPath $sampleFile)) {
    throw "Expected testbench input was not generated: $sampleFile"
}

$buildDirectory = Join-Path $projectRoot 'build'
New-Item -ItemType Directory -Force -Path $buildDirectory | Out-Null

& $ghdlExecutable -a --std=08 --workdir=build src/tremor_filter.vhd tb/tb_tremor_filter.vhd
if ($LASTEXITCODE -ne 0) {
    throw "GHDL analysis failed with exit code $LASTEXITCODE."
}

& $ghdlExecutable -e --std=08 --workdir=build tb_tremor_filter
if ($LASTEXITCODE -ne 0) {
    throw "GHDL elaboration failed with exit code $LASTEXITCODE."
}

& $ghdlExecutable -r --std=08 --workdir=build tb_tremor_filter --assert-level=error --vcd=build/tb_tremor_filter.vcd
if ($LASTEXITCODE -ne 0) {
    throw "GHDL simulation failed with exit code $LASTEXITCODE."
}

Write-Host 'Simulation complete. Waveform: build\tb_tremor_filter.vcd'
