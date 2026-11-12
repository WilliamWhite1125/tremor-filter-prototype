$ErrorActionPreference = 'Stop'

if (-not (Get-Command ghdl -ErrorAction SilentlyContinue)) {
    Write-Error 'GHDL was not found in PATH. Install GHDL and reopen PowerShell.'
    exit 1
}

$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $projectRoot

$buildDirectory = Join-Path $projectRoot 'build'
New-Item -ItemType Directory -Force -Path $buildDirectory | Out-Null

& ghdl -a --std=08 --workdir=build src/tremor_filter.vhd tb/tb_tremor_filter.vhd
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

& ghdl -e --std=08 --workdir=build tb_tremor_filter
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

& ghdl -r --std=08 --workdir=build tb_tremor_filter --assert-level=error --vcd=build/tb_tremor_filter.vcd
exit $LASTEXITCODE
