# Tremor Filter Prototype

A small VHDL-2008 project scaffold for developing and simulating a tremor filter with GHDL.

## Folder layout

```text
.
|-- src/          Synthesizable VHDL design files
|-- tb/           Simulation testbenches
|-- templates/    Reusable RTL and testbench file templates
|-- scripts/      Simulation and development scripts
`-- build/        Generated GHDL work files and waveforms (git-ignored)
```

## Requirements

- GHDL with VHDL-2008 support
- uv for managing the Python environment and dependencies
- PowerShell (Windows PowerShell 5.1 or PowerShell 7)

## Run the simulation

Run from the repository root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_simulation.ps1
```

The script creates or updates `.venv`, installs the requirements, prepares and
plots the sample observation, then analyzes and runs the testbench. It writes a
waveform to `build\tb_tremor_filter.vcd`. A passing simulation prints
`tb_tremor_filter: PASS`.

To inspect the waveform, open the VCD file with a waveform viewer such as GTKWave.

## Prepare a movement observation

The sample in `sampleInputs` contains six floating-point sensor axes. The helper
plots all six channels and converts `Accelerometer_X` to signed 16-bit integers
at 10,000 counts per g, which fits the RTL's single `sample_in` port. The
simulation script performs this preparation automatically. To regenerate only
the plot and testbench input manually:

```powershell
$env:PATH = "$env:USERPROFILE\.local\bin;$env:PATH"
uv pip install --python .venv\Scripts\python.exe -r requirements.txt
.\.venv\Scripts\python.exe .\sampleInputs\dataIntegration.py
```

This writes a PNG visualization and a headerless, one-sample-per-line integer
file in `sampleInputs`, plus an overlay of the raw signal and the current RTL
output. The RTL is still an unfiltered pass-through placeholder: it has a
100-sample warm-up and then outputs the previous sample. The VHDL testbench
replays one integer every 10 ms (100 Hz); the input's time column is for
plotting and is not sent to the RTL.

## Run the Kalman analysis

After the Python requirements are installed, run:

```powershell
.\.venv\Scripts\python.exe .\sampleInputs\kalmanTesting.py
```

The script saves input, forward-filtered, and smoothed accelerometer values to
`sampleInputs\kalmanTesting_results.csv`, writes the learned state-space
parameters to `sampleInputs\kalmanTesting_parameters.json`, and saves and
displays a comparison plot. The plotted/saved estimates are mapped back into
observation space using the learned observation matrix and offset. The
forward-filtered output is causal; the smoothed output uses future samples and
is for offline analysis.

## Start a new VHDL module

1. Copy `templates\rtl_module.vhd.template` to `src\<module_name>.vhd`.
2. Copy `templates\tb_module.vhd.template` to `tb\tb_<module_name>.vhd`.
3. Replace the `MODULE_NAME` and `TB_MODULE_NAME` identifiers and adapt the ports and assertions.
4. Add both files to the analyze command in `scripts\run_simulation.ps1` (RTL first, then its testbench).

The `tremor_filter` design is an intentionally simple registered pass-through starter, not a tremor-filter algorithm. Replace its sample-processing behavior with the desired filter while retaining or adapting the interface and testbench.
