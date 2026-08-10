# SmartSensorFilterIP

Configurable VHDL IP Core for real-time sensor data conditioning: moving-average filter + spike detection.

## Overview

SmartSensorFilterIP is a synthesizable FPGA IP core designed to clean up noisy sensor signals in real time.  
It combines a configurable moving-average filter with a spike detection unit to reject abnormal samples and mark data validity.

Main features:
- Moving-average filter with configurable number of taps ($N$ from 2 to 64)
- Spike detection based on difference between raw input and filtered output
- Configurable threshold, window length and spike limit
- `Data_out` (filtered data) and `Data_valid` (data validity flag)
- Simple register interface for run-time configuration

## Architecture

The IP core consists of three main VHDL modules:

- `moveAverage`: configurable moving-average filter with optional feedback
- `spikeDetection`: detects spikes and counts them in a sliding window
- `SmartSensorFilterIP` (top-level): connects the filter and spike detector and exposes the external interface

Two operating modes:
- **ADC_MODE** ($W_R = '0'$, $EN = '1'$)  
  Live sensor data processing. `Data_out` carries the filtered value, `Data_valid` shows whether the data is valid.
- **CFG_MODE** ($W_R = '1'$, $EN = '0'$)  
  Configuration mode. Internal registers (`threshold`, `window`, `spike_limit`, `tap_sel`, …) are accessed via `CMD` and `Data_in`.

## Files and Directory Structure

Suggested structure:
```text
src/
  moveAverage.vhd
  spikeDetection.vhd
  SmartSensorFilterIP.vhd

tb/
  tb_SmartSensorFilterIP.vhd

docs/
  block_diagram.png
  simulation_waveforms.png

- `src/`: synthesizable VHDL source files (IP core)
- `tb/`: ModelSim/Vivado testbench files
- `docs/`: block diagrams and simulation screenshots

## Simulation & Usage

1. Add the VHDL files from `src/` to your FPGA project (Vivado, Quartus, etc.).
2. Instantiate `SmartSensorFilterIP` in your top-level design.
3. Use **CFG_MODE** to set:
   - `threshold`
   - `window`
   - `spike_limit`
   - `tap_sel` (number of taps for moving average)
4. Switch to **ADC_MODE** and feed your ADC samples to `Data_in`.
5. Monitor:
   - `Data_out` for filtered sensor data
   - `Data_valid` to decide whether to trust the output

For simulation:
- Use the provided testbench `tb_SmartSensorFilterIP.vhd`
- Run the simulation in ModelSim or Vivado and inspect the waveforms (`Data_out`, `Data_valid`, `move_avg_out`, `data_invalid`, …)

## Future Work

Possible extensions:
- More advanced digital filters (FIR/IIR)
- Frequency-domain processing (FFT)
- Lightweight machine-learning blocks (e.g. perceptron accelerator)
- Integration in larger sensor-processing pipelines

## License

This project is open-source.  
(You can add a separate `LICENSE` file, e.g. MIT License.)


همین رو فعلاً بذار، بعد که فایل‌های واقعی رو آپلود کردی، بخش‌های `Files and Directory Structure` و `Simulation & Usage` رو می‌تونیم دقیق‌تر و مطابق اسم‌فایل‌هات تنظیم کنیم. هر وقت خواستی بگه تا ورژن فارسی‌تر یا مختصرترش رو هم برات بنویسم.
