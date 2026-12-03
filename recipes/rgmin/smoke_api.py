"""Installed Python API smoke for the nanobind package."""

from importlib.metadata import version

import numpy as np

import rgmin


def f_and_grad(x: np.ndarray) -> tuple[float, np.ndarray]:
    value = 0.5 * float(x @ x)
    return value, np.array(x, dtype=np.float64, copy=True)


def main() -> None:
    installed = version("rgmin")
    if rgmin.__version__ != installed or rgmin._core.__version__ != installed:
        raise SystemExit(
            f"version mismatch package={installed} "
            f"module={rgmin.__version__} core={rgmin._core.__version__}"
        )
    # Same steepest-descent check as examples/minimize_quadratic.py.
    x0 = np.array([1.0, -2.0, 0.5, 0.25], dtype=np.float64)
    report, _x = rgmin.minimize(
        f_and_grad, x0.copy(), method="sd", maxiter=50, gtol=1e-12
    )
    if report.grad_norm >= 1e-6:
        raise SystemExit(f"grad_norm {report.grad_norm}")
    print(f"python API smoke {installed}")


if __name__ == "__main__":
    main()
