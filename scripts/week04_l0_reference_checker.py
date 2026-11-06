#!/usr/bin/env python3
"""Independent L0 numerical reference checks (Python stdlib only).

This runs no MATLAB function and reads no UAV data. ALL fixture inputs are
ASSUMED synthetic inputs; the physical constant c is exact by SI definition.
The checks supply an independent numerical oracle for the MATLAB tests.
"""
import json
import math
from pathlib import Path

C_M_S = 299_792_458
REFERENCE_LOSS_DB = {
    "L0-900-1km": 91.532633410670,
    "L0-5735-1km": 107.618451666629,
}


def fspl_reference(distance_m: float, frequency_hz: float) -> float:
    """Independent wavelength-ratio form of ITU-R P.525-5 Annex 2.3."""
    wavelength_m = C_M_S / frequency_hz
    return 20.0 * math.log10((4.0 * math.pi * distance_m) / wavelength_m)


def close(actual: float, expected: float, label: str, tolerance: float = 1e-8) -> None:
    if not math.isclose(actual, expected, abs_tol=tolerance, rel_tol=0.0):
        raise AssertionError(f"{label}: got {actual}, expected {expected} (+/- {tolerance})")


def budget_from_assumed_inputs(p: dict) -> dict:
    required = (
        "distance_m", "frequency_Hz", "txPower_dBm", "txFeedLoss_dB",
        "txGain_dBi", "rxGain_dBi", "rxFeedLoss_dB", "otherLoss_dB",
    )
    missing = [key for key in required if key not in p]
    if missing:
        raise ValueError(f"Required synthetic inputs absent: {missing}")
    if p["distance_m"] <= 0 or p["frequency_Hz"] <= 0:
        raise ValueError("Distance/frequency must be positive")
    for k in ("txFeedLoss_dB", "rxFeedLoss_dB", "otherLoss_dB"):
        if p[k] < 0:
            raise ValueError(f"Negative loss magnitude: {k}")
    loss = fspl_reference(p["distance_m"], p["frequency_Hz"])
    eirp = p["txPower_dBm"] - p["txFeedLoss_dB"] + p["txGain_dBi"]
    received = eirp - loss + p["rxGain_dBi"] - p["rxFeedLoss_dB"] - p["otherLoss_dB"]
    return {"fspl_dB": loss, "eirp_dBm": eirp, "rxPower_dBm": received}


def main() -> None:
    manifest_path = Path(__file__).resolve().parents[1] / "config" / "week04_l0_synthetic_cases.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    assert manifest["provenance"] == "ASSUMED"
    assert manifest["model"] == "IDEAL_FREE_SPACE_UNCALIBRATED"
    cases = manifest["scenarios"]
    assert len(cases) == 2
    results = {}
    for case in cases:
        name = case["id"]
        assert name in REFERENCE_LOSS_DB, f"Unreviewed reference scenario: {name}"
        assert case["parameter_provenance"] == "ASSUMED"
        p = case["parameters"]
        assert "receiverThreshold_dBm" not in p, "Unknown threshold must be omitted"
        out = budget_from_assumed_inputs(p)
        close(out["fspl_dB"], REFERENCE_LOSS_DB[name], f"{name}: high-precision loss")
        close(out["rxPower_dBm"], 20.0-REFERENCE_LOSS_DB[name], f"{name}: isotropic received")
        results[name] = out
        print(f"PASS {name}: FSPL={out['fspl_dB']:.9f} dB, Prx={out['rxPower_dBm']:.9f} dBm (ASSUMED)")

    p = cases[0]["parameters"]
    base = budget_from_assumed_inputs(p)
    doubled_range = budget_from_assumed_inputs({**p, "distance_m": 2.0*p["distance_m"]})
    doubled_frequency = budget_from_assumed_inputs({**p, "frequency_Hz": 2.0*p["frequency_Hz"]})
    scale = 20.0*math.log10(2.0)
    close(doubled_range["fspl_dB"]-base["fspl_dB"], scale, "range doubling")
    close(doubled_frequency["fspl_dB"]-base["fspl_dB"], scale, "frequency doubling")
    feed = budget_from_assumed_inputs({**p, "txFeedLoss_dB": p["txFeedLoss_dB"] + 1.0})
    gain = budget_from_assumed_inputs({**p, "rxGain_dBi": p["rxGain_dBi"] + 1.0})
    close(feed["rxPower_dBm"]-base["rxPower_dBm"], -1.0, "feed-loss sign")
    close(gain["rxPower_dBm"]-base["rxPower_dBm"], +1.0, "antenna-gain sign")
    close(results["L0-5735-1km"]["fspl_dB"]-results["L0-900-1km"]["fspl_dB"],
          20.0*math.log10(5735.0/900.0), "separate carrier losses")
    close(fspl_reference(1000.0, 1e9), 92.4, "P.525 rounded 1GHz/1km", tolerance=0.06)
    print("PASS scaling/sign/separate-carrier/rounded-standard checks")
    print("REFERENCE_ONLY: These checks do NOT execute MATLAB and are NOT hardware validation.")


if __name__ == "__main__":
    main()
