import json
from importlib.metadata import version
from pathlib import Path

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from pykalman import KalmanFilter


INPUT_FILE = Path(__file__).with_name("001_DrinkGlas_RightWrist.txt")
RESULTS_FILE = Path(__file__).with_name("kalmanTesting_results.csv")
PARAMETERS_FILE = Path(__file__).with_name("kalmanTesting_parameters.json")
PLOT_FILE = Path(__file__).with_name("kalmanTesting_comparison.png")

CHANNELS = ["Accelerometer_X", "Accelerometer_Y", "Accelerometer_Z"]
UNITS = ["g", "g", "g"]
EM_ITERATIONS = 5
EM_VARIABLES = [
    "transition_matrices",
    "observation_matrices",
    "transition_covariance",
    "observation_covariance",
    "transition_offsets",
    "observation_offsets",
    "initial_state_mean",
    "initial_state_covariance",
]
SAMPLING_RATE_HZ = 100


def column_vector(values: np.ndarray) -> list[list[float]]:
    return np.asarray(values, dtype=np.float64).reshape(-1, 1).tolist()


def matrix(values: np.ndarray) -> list[list[float]]:
    return np.asarray(values, dtype=np.float64).tolist()


def main() -> None:
    data = pd.read_csv(
        INPUT_FILE,
        header=None,
        names=[
            "Time",
            "Accelerometer_X",
            "Accelerometer_Y",
            "Accelerometer_Z",
            "Gyroscope_X",
            "Gyroscope_Y",
            "Gyroscope_Z",
        ],
    )
    measurements = data[CHANNELS].to_numpy(dtype=np.float64)
    if measurements.size == 0 or not np.isfinite(measurements).all():
        raise ValueError(f"{INPUT_FILE} has no valid accelerometer measurements")

    kf = KalmanFilter(
        initial_state_mean=measurements[0],
        n_dim_obs=len(CHANNELS),
        n_dim_state=len(CHANNELS),
        em_vars=EM_VARIABLES,
    )
    kf = kf.em(measurements, n_iter=EM_ITERATIONS, em_vars=EM_VARIABLES)
    filtered_means, _ = kf.filter(measurements)
    smoothed_means, _ = kf.smooth(measurements)
    observation_matrix = np.asarray(kf.observation_matrices)
    observation_offset = np.asarray(kf.observation_offsets).reshape(-1)
    filtered_outputs = filtered_means @ observation_matrix.T + observation_offset
    smoothed_outputs = smoothed_means @ observation_matrix.T + observation_offset

    results = pd.DataFrame({"Time_s": data["Time"]})
    for index, (channel, unit) in enumerate(zip(CHANNELS, UNITS)):
        results[f"{channel}_input_{unit}"] = measurements[:, index]
        results[f"{channel}_filtered_{unit}"] = filtered_outputs[:, index]
        results[f"{channel}_smoothed_{unit}"] = smoothed_outputs[:, index]
    results.to_csv(RESULTS_FILE, index=False)

    parameters = {
        "model": "linear Gaussian state-space model",
        "source_file": INPUT_FILE.name,
        "channels": CHANNELS,
        "units": UNITS,
        "sampling_rate_hz": SAMPLING_RATE_HZ,
        "pykalman_version": version("pykalman"),
        "em_iterations": EM_ITERATIONS,
        "em_variables": EM_VARIABLES,
        "state_equation": "x[k] = A @ x[k-1] + b + w[k], w[k] ~ N(0, Q)",
        "observation_equation": "z[k] = H @ x[k] + c + v[k], v[k] ~ N(0, R)",
        "parameters": {
            "transition_matrices_A": matrix(kf.transition_matrices),
            "observation_matrices_H": matrix(kf.observation_matrices),
            "transition_covariance_Q": matrix(kf.transition_covariance),
            "observation_covariance_R": matrix(kf.observation_covariance),
            "transition_offsets_b": column_vector(kf.transition_offsets),
            "observation_offsets_c": column_vector(kf.observation_offsets),
            "initial_state_mean": column_vector(kf.initial_state_mean),
            "initial_state_covariance": matrix(kf.initial_state_covariance),
        },
        "output_notes": {
            "filtered": "Forward, causal state estimate; exported observation estimate is H @ state + c.",
            "smoothed": "Uses the full observation sequence; exported observation estimate is H @ state + c.",
            "json_shapes": "Matrices are row-major nested arrays; vectors are column arrays.",
        },
    }
    PARAMETERS_FILE.write_text(json.dumps(parameters, indent=2), encoding="utf-8")

    figure, axes = plt.subplots(len(CHANNELS), 1, figsize=(12, 9), sharex=True)
    for index, (axis, channel, unit) in enumerate(zip(axes, CHANNELS, UNITS)):
        axis.plot(
            data["Time"],
            measurements[:, index],
            label=f"Input {channel}",
            linewidth=0.8,
        )
        axis.plot(
            data["Time"],
            filtered_outputs[:, index],
            label="Kalman filtered",
            linewidth=0.9,
        )
        axis.plot(
            data["Time"],
            smoothed_outputs[:, index],
            label="Kalman smoothed",
            linewidth=0.9,
        )
        axis.set_ylabel(f"{channel}\n({unit})")
        axis.grid(True, alpha=0.3)
        axis.legend(loc="upper right")
    axes[-1].set_xlabel("Time (s)")
    figure.suptitle("PADS observation 001 - input vs Kalman estimates")
    figure.tight_layout()
    figure.savefig(PLOT_FILE, dpi=150)

    print(f"Results CSV: {RESULTS_FILE}")
    print(f"Comparison plot: {PLOT_FILE}")
    print(f"MATLAB-ready parameters: {PARAMETERS_FILE}")
    print(json.dumps(parameters, indent=2))
    if plt.get_backend().lower() == "agg":
        print("Matplotlib is non-interactive; open the saved comparison plot to view it.")
    else:
        plt.show()
    plt.close(figure)


if __name__ == "__main__":
    main()
