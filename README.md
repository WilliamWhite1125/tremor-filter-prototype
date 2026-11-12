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
- PowerShell (Windows PowerShell 5.1 or PowerShell 7)

Check that GHDL is available in `PATH`:

```powershell
ghdl --version
```

## Run the simulation

From the repository root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_simulation.ps1
```

The script analyzes and elaborates the RTL and testbench, runs the testbench with assertions enabled, and writes a waveform to `build\tb_tremor_filter.vcd`. A passing simulation prints `tb_tremor_filter: PASS`.

To inspect the waveform, open the VCD file with a waveform viewer such as GTKWave.

## Start a new VHDL module

1. Copy `templates\rtl_module.vhd.template` to `src\<module_name>.vhd`.
2. Copy `templates\tb_module.vhd.template` to `tb\tb_<module_name>.vhd`.
3. Replace the `MODULE_NAME` and `TB_MODULE_NAME` identifiers and adapt the ports and assertions.
4. Add both files to the analyze command in `scripts\run_simulation.ps1` (RTL first, then its testbench).

The `tremor_filter` design is an intentionally simple registered pass-through starter, not a tremor-filter algorithm. Replace its sample-processing behavior with the desired filter while retaining or adapting the interface and testbench.
