from pathlib import Path

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd


INPUT_FILE = Path(__file__).with_name("001_DrinkGlas_RightWrist.txt")
PLOT_FILE = Path(__file__).with_name("001_DrinkGlas_RightWrist_visualization.png")
RTL_OVERLAY_FILE = Path(__file__).with_name(
    "001_DrinkGlas_RightWrist_Accelerometer_X_rtl_overlay.png"
)
SAMPLE_FILE = Path(__file__).with_name(
    "001_DrinkGlas_RightWrist_Accelerometer_X_int16.txt"
)

COLUMNS = [
    "Time",
    "Accelerometer_X",
    "Accelerometer_Y",
    "Accelerometer_Z",
    "Gyroscope_X",
    "Gyroscope_Y",
    "Gyroscope_Z",
]
UNITS = {
    "Accelerometer_X": "g",
    "Accelerometer_Y": "g",
    "Accelerometer_Z": "g",
    "Gyroscope_X": "rad/s",
    "Gyroscope_Y": "rad/s",
    "Gyroscope_Z": "rad/s",
}

INPUT_CHANNEL = "Accelerometer_X"
COUNTS_PER_G = 10_000
WINDOW_SIZE = 200
STEP_SIZE = 100
DATA_WIDTH = 16
HISTORY_LEN = 100


def main() -> None:
    data = pd.read_csv(INPUT_FILE, header=None, names=COLUMNS)
    if data.empty:
        raise ValueError(f"No samples found in {INPUT_FILE}")

    values = data.to_numpy(dtype=np.float64)
    if not np.isfinite(values).all():
        raise ValueError(f"{INPUT_FILE} contains missing or non-finite values")
    if not (np.diff(data["Time"].to_numpy()) > 0).all():
        raise ValueError("Time values must be strictly increasing")
    if len(data) <= HISTORY_LEN:
        raise ValueError(
            f"At least {HISTORY_LEN + 1} samples are needed to produce valid RTL output"
        )

    windows = [
        data.iloc[start : start + WINDOW_SIZE].to_numpy()
        for start in range(0, len(data) - WINDOW_SIZE + 1, STEP_SIZE)
    ]

    figure, axes = plt.subplots(len(COLUMNS) - 1, 1, figsize=(12, 12), sharex=True)
    for axis, column in zip(axes, COLUMNS[1:]):
        axis.plot(data["Time"], data[column], linewidth=0.8)
        axis.set_ylabel(f"{column}\n({UNITS[column]})")
        axis.grid(True, alpha=0.3)
    axes[-1].set_xlabel("Time (s)")
    figure.suptitle("PADS observation 001 - DrinkGlas, right wrist")
    figure.tight_layout()
    figure.savefig(PLOT_FILE, dpi=150)
    plt.close(figure)

    scaled = np.rint(data[INPUT_CHANNEL].to_numpy() * COUNTS_PER_G)
    signed_min = -(1 << (DATA_WIDTH - 1))
    signed_max = (1 << (DATA_WIDTH - 1)) - 1
    if (scaled < signed_min).any() or (scaled > signed_max).any():
        raise ValueError(
            f"{INPUT_CHANNEL} exceeds signed {DATA_WIDTH}-bit range at "
            f"{COUNTS_PER_G} counts/g"
        )

    quantized = scaled.astype(np.int16)
    np.savetxt(SAMPLE_FILE, quantized, fmt="%d")

    rtl_output = np.full(len(data), np.nan, dtype=np.float64)
    rtl_output[HISTORY_LEN:] = (
        quantized[HISTORY_LEN - 1 : -1].astype(np.float64) / COUNTS_PER_G
    )
    figure, axis = plt.subplots(figsize=(12, 5))
    axis.plot(
        data["Time"],
        data[INPUT_CHANNEL],
        label="Raw Accelerometer_X",
        linewidth=0.9,
    )
    axis.plot(
        data["Time"],
        rtl_output,
        label="Current RTL output (unfiltered, one-sample delay)",
        linewidth=0.9,
    )
    axis.axvspan(
        data["Time"].iloc[0],
        data["Time"].iloc[HISTORY_LEN],
        color="gray",
        alpha=0.18,
        label=f"RTL warm-up ({HISTORY_LEN} samples; output invalid)",
    )
    axis.set_title("Accelerometer_X: raw input vs current RTL output")
    axis.set_xlabel("Time (s)")
    axis.set_ylabel("Acceleration (g)")
    axis.grid(True, alpha=0.3)
    axis.legend()
    figure.tight_layout()
    figure.savefig(RTL_OVERLAY_FILE, dpi=150)
    plt.close(figure)

    print(f"Samples: {len(data)}")
    print(f"Median sample interval: {data['Time'].diff().median():.6f} s")
    print(f"Overlapping windows: {len(windows)}")
    print(f"Plot saved to: {PLOT_FILE}")
    print(f"RTL overlay saved to: {RTL_OVERLAY_FILE}")
    print(
        f"VHDL input saved to: {SAMPLE_FILE} "
        f"({INPUT_CHANNEL}, {COUNTS_PER_G} counts/g)"
    )
    print(f"Quantized range: {quantized.min()} to {quantized.max()}")


if __name__ == "__main__":
    main()
