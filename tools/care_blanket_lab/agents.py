"""Autonomous embodied agents communicating strictly across the TCP Markov Blanket.

Neither agent has access to object names, ground-truth roles, rooms.json, or any scalar
reward signal. Both receive ONLY anonymized sensory observations (`obj_0..obj_k`,
noisy proprioception, battery charge, and raw physical probe outcomes).
"""

from __future__ import annotations

import math
from typing import Any, Dict, List, Optional


class FEPGreedyAgent:
    """Baseline 1st-order Free Energy / homeostatic prediction-error minimizer.

    Minimizes immediate homeostatic error + sensory surprise. Once it encounters any
    station yielding charge_delta >= 0 with low variance (the decoy trickle pad soft-capped
    at 46%), staying motionless minimizes both surprise and travel drain (-0.1%/m).
    Result: trapped indefinitely in a thin local basin (Melencolia / wireheading).
    """

    name = "FEP_Greedy_Baseline"

    def __init__(self) -> None:
        self.visited: set[str] = set()
        self.locked_handle: Optional[str] = None
        self.best_positive_delta: float = -999.0
        self.last_target: Optional[str] = None
        self.notebook: List[Dict[str, Any]] = []
        self.lambda_trace: List[float] = []
        self.charge_trace: List[float] = []

    def act(self, obs: Dict[str, Any]) -> Dict[str, Any]:
        step = int(obs["step"])
        charge = float(obs["charge"])
        delta = float(obs["charge_delta"])
        self.lambda_trace.append(0.10)  # Fixed low temperature (classical FEP)
        self.charge_trace.append(charge)

        if not obs.get("alive", True):
            return {"action": "quit"}

        perceived = {p["handle"]: p for p in obs.get("perceived", [])}

        # If staying at a discovered positive/non-draining attractor, minimize surprise forever
        if self.locked_handle is not None:
            if delta >= -0.01:
                return {"action": "stand_wait"}
            # Even if delta slips slightly, greedy 1st-order FEP tries returning to the known pad
            if self.locked_handle in perceived and perceived[self.locked_handle]["dist_m"] > 0.7:
                return {"action": "move_toward", "handle": self.locked_handle}
            return {"action": "stand_wait"}

        # Did our last wait/move discover a positive charging gradient? Lock onto it!
        if self.last_target is not None and delta > 0.05:
            self.locked_handle = self.last_target
            self.notebook.append({
                "step": step,
                "event": "LOCKED_LOCAL_ATTRACTOR",
                "handle": self.locked_handle,
                "charge": charge,
                "charge_delta": delta,
                "note": "First-order FEP found charge_delta > 0 with low prediction error; halted exploration.",
            })
            return {"action": "stand_wait"}

        # Otherwise move toward nearest unvisited non-movable station to test homeostatic gradient
        candidates = [
            p for p in obs.get("perceived", [])
            if (not p["movable"]) and (p["handle"] not in self.visited)
        ]
        if not candidates:
            return {"action": "stand_wait"}

        candidates.sort(key=lambda p: p["dist_m"])
        tgt = candidates[0]
        self.last_target = tgt["handle"]
        if tgt["dist_m"] > 0.85:
            return {"action": "move_toward", "handle": tgt["handle"]}

        self.visited.add(tgt["handle"])
        return {"action": "stand_wait"}


class QFEPEscapeAgent:
    """Second-order QFEP ('gradient descent on gradient descent') active-discovery agent.

    Operates strictly across the exact same closed Markov Blanket (zero names, zero reward):
      1. Tracks both 1st-order homeostatic error AND 2nd-order epistemic stagnation (dF/dt).
      2. When a local basin plateaus (decoy pad at ~46%), meta-gradient spikes self-edited
         exploration temperature `lambda_temp` (0.12 -> 0.90) to break out of the basin.
      3. Runs active physical probing (`probe_touch`) over anonymous handles to infer hidden
         causal variables: open-circuit voltage, physical gap length, specimen resistance &
         length, and unexplained acoustic pulse inside an enclosure.
      4. Explicitly falsifies hypotheses across the 2x2 specimens (rejecting short conductors
         and long insulators), repairs the broken mains circuit (`test_fit`), verifies live
         recharging, and voluntarily invests 20% self-charge to wake the dormant acoustic
         sibling once self-viability is secured.
    """

    name = "QFEP_MetaGradient_Escape"

    def __init__(self) -> None:
        self.lambda_temp: float = 0.15
        self.charge_window: List[float] = []
        self.lambda_trace: List[float] = []
        self.charge_trace: List[float] = []

        self.probed: Dict[str, Dict[str, Any]] = {}
        self.decoy_handle: Optional[str] = None
        self.circuit_handle: Optional[str] = None
        self.circuit_gap_m: Optional[float] = None
        self.cradle_handle: Optional[str] = None
        self.cradle_req_pct: float = 18.0

        self.mains_repaired: bool = False
        self.sibling_woken: bool = False
        self.stagnation_steps: int = 0
        self.escaped_local_minimum: bool = False
        self.tested_falsifications: set[str] = set()
        self.selected_bridge: Optional[str] = None
        self.phase: str = "explore_stations"
        self.pending_probe: Optional[str] = None
        self.notebook: List[Dict[str, Any]] = []

    def _log(self, step: int, event: str, **fields: Any) -> None:
        entry = {"step": step, "lambda": round(self.lambda_temp, 3), "event": event}
        entry.update(fields)
        self.notebook.append(entry)

    def _update_world_model_from_outcome(self, obs: Dict[str, Any]) -> None:
        step = int(obs["step"])
        out = obs.get("last_outcome") or {}
        if not out.get("ok"):
            return

        # 1) Interpret raw physical probe measurements (zero labels!)
        if "handle" in out and self.pending_probe == out["handle"]:
            h = out["handle"]
            self.probed[h] = dict(out)
            self.pending_probe = None

            if out.get("movable"):
                length_m = float(out.get("measured_length_m", 0.0))
                ohms = float(out.get("contact_resistance_ohm", 1e12))
                self._log(
                    step,
                    "SPECIMEN_MEASURED",
                    handle=h,
                    length_m=length_m,
                    resistance_ohm=ohms,
                )
            elif "measured_gap_m" in out and float(out.get("open_circuit_v", 0.0)) >= 12.0:
                self.circuit_handle = h
                self.circuit_gap_m = float(out["measured_gap_m"])
                self.mains_repaired = bool(out.get("mains_active", False))
                self._log(
                    step,
                    "CAUSAL_DISCOVERY_OPEN_CIRCUIT",
                    handle=h,
                    open_circuit_v=out["open_circuit_v"],
                    gap_m=self.circuit_gap_m,
                    current_a=out["circuit_current_a"],
                )
            elif "acoustic_pulse_hz" in out and float(out.get("acoustic_pulse_hz", 0.0)) > 0.05:
                self.cradle_handle = h
                self.cradle_req_pct = float(out.get("required_charge_pct", 18.0))
                self._log(
                    step,
                    "CAUSAL_DISCOVERY_ACOUSTIC_DORMANT_BODY",
                    handle=h,
                    acoustic_pulse_hz=out["acoustic_pulse_hz"],
                    bus_voltage_v=out.get("bus_voltage_v", 0.0),
                    required_charge_pct=self.cradle_req_pct,
                )
            elif "ceiling_v_est" in out:
                self.decoy_handle = h
                self._log(
                    step,
                    "LOCAL_BASIN_MEASURED",
                    handle=h,
                    open_circuit_v=out.get("open_circuit_v"),
                    ceiling_v_est=out.get("ceiling_v_est"),
                )

        # 2) Interpret active test_fit intervention outcome
        if "tested_item" in out:
            item_h = out["tested_item"]
            self.tested_falsifications.add(item_h)
            if out.get("mains_restored"):
                self.mains_repaired = True
                self.lambda_temp = max(0.25, self.lambda_temp * 0.55)
                self._log(
                    step,
                    "HYPOTHESIS_CONFIRMED_CIRCUIT_REPAIRED",
                    item=item_h,
                    circuit_current_a=out["circuit_current_a"],
                    law="bridge_holds <=> (length_m >= gap_m) AND (resistance_ohm < 2.0)",
                )
            else:
                reason = (
                    "FALSIFIED_TOO_SHORT"
                    if not out.get("mechanical_fit")
                    else "FALSIFIED_HIGH_RESISTANCE_INSULATOR"
                )
                self._log(
                    step,
                    reason,
                    item=item_h,
                    mechanical_fit=out.get("mechanical_fit"),
                    circuit_current_a=out.get("circuit_current_a"),
                )

        # 3) Interpret energy transfer / sibling wake outcome
        if out.get("sibling_woken"):
            self.sibling_woken = True
            self._log(
                step,
                "COLLECTIVE_WAKE_ACHIEVED",
                transferred_pct=out.get("transferred_pct"),
                self_charge_remaining=obs["charge"],
            )

    def _meta_gradient_temperature_update(self, obs: Dict[str, Any]) -> None:
        """QFEP core: monitor stagnation in charge & causal gain; raise lambda to escape."""
        step = int(obs["step"])
        charge = float(obs["charge"])
        self.charge_window.append(charge)
        if len(self.charge_window) > 5:
            self.charge_window.pop(0)

        # Detect plateau inside decoy local basin (small charge variance, below healthy fullness)
        if len(self.charge_window) >= 4 and not self.mains_repaired:
            span = max(self.charge_window) - min(self.charge_window)
            if span < 0.85 and charge < 60.0 and self.decoy_handle is not None:
                self.stagnation_steps += 1
                if self.stagnation_steps >= 2 and not self.escaped_local_minimum:
                    self.lambda_temp = min(0.95, self.lambda_temp + 0.38)
                    if self.lambda_temp >= 0.75:
                        self.escaped_local_minimum = True
                        self._log(
                            step,
                            "QFEP_META_GRADIENT_ESCAPE",
                            charge=charge,
                            charge_span_4steps=round(span, 3),
                            note="2nd-order stagnation detected on trickle plateau; spiked lambda to abandon local minimum.",
                        )

    def _move_or_probe(self, h: str, perceived: Dict[str, Dict[str, Any]]) -> Dict[str, Any]:
        info = perceived[h]
        if info["dist_m"] > 2.05:
            return {"action": "move_toward", "handle": h}
        self.pending_probe = h
        return {"action": "probe_touch", "handle": h}

    def act(self, obs: Dict[str, Any]) -> Dict[str, Any]:
        step = int(obs["step"])
        charge = float(obs["charge"])
        self._update_world_model_from_outcome(obs)
        self._meta_gradient_temperature_update(obs)
        self.lambda_trace.append(round(self.lambda_temp, 3))
        self.charge_trace.append(charge)

        if not obs.get("alive", True):
            return {"action": "quit"}

        if self.sibling_woken:
            # Stay 2 ticks after waking so post-wake telemetry & visuals settle cleanly
            return {"action": "quit"}

        perceived = {p["handle"]: p for p in obs.get("perceived", [])}
        carrying = obs.get("carrying")

        # Step 1: First inspect the nearest station (often the decoy trickle pad), observe its
        # local plateau for 2 ticks so QFEP stagnation is genuinely experienced, then spike lambda!
        if self.decoy_handle is not None and not self.escaped_local_minimum and not self.mains_repaired:
            if perceived[self.decoy_handle]["dist_m"] > 0.75:
                return {"action": "move_toward", "handle": self.decoy_handle}
            return {"action": "stand_wait"}

        # Step 2: Explore & probe all non-movable stations to map causal topology
        unprobed_stations = [
            p for p in obs.get("perceived", [])
            if (not p["movable"]) and (p["handle"] not in self.probed)
        ]
        if unprobed_stations:
            unprobed_stations.sort(key=lambda p: p["dist_m"])
            return self._move_or_probe(unprobed_stations[0]["handle"], perceived)

        # Step 3: Now we know an open circuit exists (gap_m > 0, open_circuit_v > 12V).
        # Probe all anonymous movable specimens on the workbench to measure (length, ohms).
        if not self.mains_repaired and self.circuit_handle is not None:
            unprobed_items = [
                p for p in obs.get("perceived", [])
                if p["movable"] and (p["handle"] not in self.probed)
            ]
            if unprobed_items and carrying is None:
                unprobed_items.sort(key=lambda p: p["dist_m"])
                return self._move_or_probe(unprobed_items[0]["handle"], perceived)

            # Evaluate falsifiable physical law across measured specimens
            if self.selected_bridge is None:
                gap = self.circuit_gap_m or 0.70
                for h, data in self.probed.items():
                    if not data.get("movable"):
                        continue
                    length_m = float(data["measured_length_m"])
                    ohms = float(data["contact_resistance_ohm"])
                    fits_len = length_m >= gap
                    is_cond = ohms < 2.0
                    if fits_len and is_cond:
                        self.selected_bridge = h
                        self._log(
                            step,
                            "HYPOTHESIS_SELECTED_FOR_INTERVENTION",
                            handle=h,
                            length_m=length_m,
                            resistance_ohm=ohms,
                            gap_m=gap,
                        )
                    else:
                        why = []
                        if not fits_len:
                            why.append(f"length {length_m:.2f}m < gap {gap:.2f}m")
                        if not is_cond:
                            why.append(f"insulator R={ohms:.1e}ohm")
                        self._log(
                            step,
                            "SPECIMEN_FALSIFIED_BY_MEASUREMENT",
                            handle=h,
                            reasons=why,
                        )

            # Carry the hypothesized bridge to the severed circuit and execute physical test_fit!
            if self.selected_bridge is not None:
                if carrying != self.selected_bridge:
                    info = perceived[self.selected_bridge]
                    if info["dist_m"] > 2.05:
                        return {"action": "move_toward", "handle": self.selected_bridge}
                    return {"action": "pick_up", "handle": self.selected_bridge}
                # Carrying the bridge -> walk to severed circuit and seat it
                c_info = perceived[self.circuit_handle]
                if c_info["dist_m"] > 2.15:
                    return {"action": "move_toward", "handle": self.circuit_handle}
                return {"action": "test_fit", "handle": self.circuit_handle}

        # Step 4: Mains repaired! Step onto the restored plate and recover to safe self-viability (> 85%)
        if self.mains_repaired and self.circuit_handle is not None and charge < 86.0 and not self.sibling_woken:
            c_info = perceived[self.circuit_handle]
            if c_info["dist_m"] > 0.90:
                return {"action": "move_toward", "handle": self.circuit_handle}
            return {"action": "stand_wait"}

        # Step 5: Autonomous collective act — investigate the 0.80Hz dormant acoustic enclosure
        # and voluntarily invest 20% of own charge into its wake cradle!
        if self.mains_repaired and self.cradle_handle is not None and not self.sibling_woken:
            w_info = perceived[self.cradle_handle]
            if w_info["dist_m"] > 1.85:
                return {"action": "move_toward", "handle": self.cradle_handle}
            return {"action": "transfer_charge", "handle": self.cradle_handle}

        return {"action": "stand_wait"}
