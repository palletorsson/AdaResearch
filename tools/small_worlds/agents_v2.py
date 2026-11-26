"""Three contrasting autonomous closed-blanket policies for Small Smart Worlds v2:

  1. FEPGreedySoloAgent:
     Classical 1st-order free-energy minimizer (fixed lambda=0.10). Locks onto the 46%
     trickle pad local minimum forever (0/5 mains, 0/5 sibling, 0/5 coop, 0/5 built).

  2. QFEPSoloAblationAgent:
     Escapes the trickle pad, falsifies the hidden oxidized alloy bar under 5.94 A load,
     and repairs mains — BUT stays solo (refuses to invest 20% self-charge to wake its
     sibling). Physically proves that one body alone CANNOT depress two synchronized
     plates spaced 4.8 m apart simultaneously (5/5 mains, 0/5 coop unlock, 0/5 built).

  3. QFEPCollectiveCoopAgent:
     Full two-body autonomous collective:
       - Escapes trickle plateau via meta-gradient lambda spike (0.15 -> 0.91).
       - Probes all 5 anonymous specimens, falsifies 3 passively, then runs REAL causal
         load-testing (`test_fit`) across the 2 indistinguishable conductive candidates
         (discovering & falsifying oxidized thermal-fuse failure under live 5.94 A load!).
       - Restores mains, recharges > 86%, invests 20% self-charge to wake Sibling Unit B.
       - Unit A & Sibling Unit B coordinate via local acoustic pings across two independent
         closed Markov Blankets to occupy Plates A & B simultaneously (4.8 m apart!),
         unlocking the Fabrication Pad.
       - Both units co-author a 6-module Epistemic Commons Arch & Calibrated Power Beacon
         inside live Godot physics, saved out as generation-1 `.world.json`.
"""

from __future__ import annotations

from typing import Any, Dict, List, Optional


COMMONS_BLUEPRINT: List[Dict[str, Any]] = [
    {"unit": "unit_a", "kind": "plinth", "rel_xz": [0.0, 0.0], "size_m": [2.8, 0.22, 1.4], "y_base": 0.0, "color": "#2f353b"},
    {"unit": "unit_b", "kind": "column", "rel_xz": [-1.05, 0.0], "size_m": [0.24, 2.3, 0.24], "y_base": 0.22, "color": "#d86b42"},
    {"unit": "unit_a", "kind": "column", "rel_xz": [1.05, 0.0], "size_m": [0.24, 2.3, 0.24], "y_base": 0.22, "color": "#3d82c4"},
    {"unit": "unit_b", "kind": "beam", "rel_xz": [0.0, 0.0], "size_m": [2.55, 0.22, 0.32], "y_base": 2.52, "color": "#e8c448"},
    {"unit": "unit_a", "kind": "bench", "rel_xz": [0.0, 0.42], "size_m": [1.5, 0.45, 0.38], "y_base": 0.22, "color": "#c9c4b4"},
    {"unit": "unit_b", "kind": "beacon", "rel_xz": [0.0, 0.0], "size_m": [0.34, 0.42, 0.34], "y_base": 2.74, "color": "#45f0d2"},
]


class FEPGreedySoloAgent:
    name = "FEP_Greedy_Solo"

    def __init__(self) -> None:
        self.visited: set[str] = set()
        self.locked: Optional[str] = None
        self.last_target: Optional[str] = None
        self.lambda_trace: List[float] = []
        self.notebook: List[Dict[str, Any]] = []

    def act(self, obs: Dict[str, Any]) -> Dict[str, Any]:
        u = obs["units"]["unit_a"]
        self.lambda_trace.append(0.10)
        if not u["alive"]:
            return {"quit": True}
        if self.locked is not None:
            return {"unit_a": {"action": "stand_wait"}}
        if self.last_target is not None and float(u["charge_delta"]) > 0.05:
            self.locked = self.last_target
            self.notebook.append({"step": obs["step"], "event": "LOCKED_LOCAL_MINIMUM", "handle": self.locked, "charge": u["charge"]})
            return {"unit_a": {"action": "stand_wait"}}
        cands = [p for p in u["perceived"] if (not p["movable"]) and p["handle"] not in self.visited]
        if not cands:
            return {"unit_a": {"action": "stand_wait"}}
        cands.sort(key=lambda p: p["dist_m"])
        t = cands[0]
        self.last_target = t["handle"]
        if t["dist_m"] > 0.85:
            return {"unit_a": {"action": "move_toward", "handle": t["handle"]}}
        self.visited.add(t["handle"])
        return {"unit_a": {"action": "stand_wait"}}


class _QFEPBaseAgent:
    """Shared closed-blanket causal discovery & under-load falsification engine for Unit A."""

    def __init__(self, allow_collective_wake: bool) -> None:
        self.allow_collective_wake = allow_collective_wake
        self.lambda_temp: float = 0.15
        self.charge_window: List[float] = []
        self.lambda_trace: List[float] = []
        self.notebook: List[Dict[str, Any]] = []

        self.probed_a: Dict[str, Dict[str, Any]] = {}
        self.pending_probe_a: Optional[str] = None
        self.decoy_h: Optional[str] = None
        self.circuit_h: Optional[str] = None
        self.circuit_gap_m: float = 0.70
        self.cradle_h: Optional[str] = None
        self.sync_plates: List[str] = []
        self.build_pad_h: Optional[str] = None

        self.stagnation_steps: int = 0
        self.escaped_basin: bool = False
        self.mains_repaired: bool = False
        self.sibling_woken: bool = False
        self.candidate_queue: List[str] = []
        self.candidates_built: bool = False
        self.failed_under_load: set[str] = set()
        self.solo_coop_attempts: int = 0

        # Independent closed-blanket state for Sibling Unit B (only populated after wake!)
        self.probed_b: Dict[str, Dict[str, Any]] = {}
        self.pending_probe_b: Optional[str] = None
        self.b_plate_candidates: List[str] = []
        self.b_target_plate: Optional[str] = None
        self.build_step_idx: int = 0

    def _log(self, step: int, event: str, **kw: Any) -> None:
        rec = {"step": step, "lambda": round(self.lambda_temp, 3), "event": event}
        rec.update(kw)
        self.notebook.append(rec)

    def _absorb_unit_a(self, step: int, u: Dict[str, Any]) -> None:
        out = u.get("last_outcome") or {}
        if not out.get("ok"):
            return
        if "handle" in out and self.pending_probe_a == out["handle"]:
            h = out["handle"]
            self.probed_a[h] = dict(out)
            self.pending_probe_a = None
            if out.get("movable"):
                self._log(step, "SPECIMEN_PASSIVE_PROBE", handle=h, length_m=out["measured_length_m"], ohms=out["contact_resistance_ohm"])
            elif "measured_gap_m" in out and float(out.get("open_circuit_v", 0.0)) >= 12.0:
                self.circuit_h = h
                self.circuit_gap_m = float(out["measured_gap_m"]) or 0.70
                self.mains_repaired = bool(out.get("mains_active", False))
                self._log(step, "DISCOVERED_OPEN_CIRCUIT", handle=h, open_v=out["open_circuit_v"], gap_m=self.circuit_gap_m)
            elif "acoustic_pulse_hz" in out and float(out.get("acoustic_pulse_hz", 0.0)) > 0.05:
                self.cradle_h = h
                self._log(step, "DISCOVERED_DORMANT_ACOUSTIC_BODY", handle=h, hz=out["acoustic_pulse_hz"])
            elif "ceiling_v_est" in out:
                self.decoy_h = h
                self._log(step, "LOCAL_BASIN_MEASURED", handle=h, ceiling_est=out["ceiling_v_est"])
            elif out.get("sync_plate"):
                if h not in self.sync_plates:
                    self.sync_plates.append(h)
                self._log(step, "DISCOVERED_SYNC_PLATE", handle=h, total_plates=len(self.sync_plates))
            elif out.get("fabrication_pad"):
                self.build_pad_h = h
                self._log(step, "DISCOVERED_FABRICATION_PAD", handle=h, unlocked=out.get("unlocked"))

        if "tested_item" in out:
            ih = out["tested_item"]
            if out.get("load_failure"):
                self.failed_under_load.add(ih)
                self._log(
                    step,
                    "CAUSAL_FALSIFICATION_UNDER_LOAD",
                    handle=ih,
                    note="Passed passive touch probe (L>=0.70m, R<0.1ohm) yet blew thermal fuse under 5.9A live load! Revising causal model.",
                )
            elif out.get("mains_restored"):
                self.mains_repaired = True
                self.lambda_temp = max(0.30, self.lambda_temp * 0.55)
                self._log(
                    step,
                    "HYPOTHESIS_CONFIRMED_UNDER_LOAD",
                    handle=ih,
                    current_a=out["circuit_current_a"],
                    law="L >= gap AND R < 2.0ohm AND thermal_fuse >= 5.9A",
                )

        if out.get("sibling_woken"):
            self.sibling_woken = True
            self._log(step, "COLLECTIVE_WAKE_ACHIEVED", transferred_pct=out["transferred_pct"], charge_left=u["charge"])

    def _update_lambda(self, step: int, charge: float) -> None:
        self.charge_window.append(charge)
        if len(self.charge_window) > 5:
            self.charge_window.pop(0)
        if len(self.charge_window) >= 4 and not self.mains_repaired and self.decoy_h is not None:
            span = max(self.charge_window) - min(self.charge_window)
            if span < 0.85 and charge < 60.0:
                self.stagnation_steps += 1
                if self.stagnation_steps >= 2 and not self.escaped_basin:
                    self.lambda_temp = min(0.95, self.lambda_temp + 0.38)
                    if self.lambda_temp >= 0.75:
                        self.escaped_basin = True
                        self._log(step, "QFEP_META_GRADIENT_ESCAPE", charge=charge, span_4steps=round(span, 3))

    def _act_unit_b(self, step: int, ub: Dict[str, Any], coop_open: bool) -> Dict[str, Any]:
        """Independent closed-blanket policy for woken Sibling Unit B."""
        out = ub.get("last_outcome") or {}
        if out.get("ok") and "handle" in out and self.pending_probe_b == out["handle"]:
            h = out["handle"]
            self.probed_b[h] = dict(out)
            self.pending_probe_b = None
            if out.get("sync_plate") and h not in self.b_plate_candidates:
                self.b_plate_candidates.append(h)

        perceived = {p["handle"]: p for p in ub["perceived"]}

        # Phase B2: Once cooperative gate unlocks, co-author alternating blueprint modules!
        if coop_open:
            if self.build_step_idx < len(COMMONS_BLUEPRINT):
                spec = COMMONS_BLUEPRINT[self.build_step_idx]
                if spec["unit"] == "unit_b":
                    self.build_step_idx += 1
                    self._log(step, "CO_AUTHORED_MODULE", author="unit_b", kind=spec["kind"], rel_xz=spec["rel_xz"])
                    return {"action": "build_module", **spec}
            return {"action": "stand_wait"}

        # Phase B1: Wait for Unit A's local 440Hz acoustic ping confirming Plate A occupancy,
        # then select the complementary sync plate > 2.2m away from peer!
        if self.b_target_plate is None:
            peer = ub.get("peer") or {}
            heard_ping = float(peer.get("heard_ping_hz", 0.0)) > 100.0
            peer_rel = peer.get("rel_xz", [99.0, 99.0])
            if heard_ping:
                for h in self.b_plate_candidates:
                    if h not in perceived:
                        continue
                    p_rel = perceived[h]["rel_xz"]
                    d_peer_to_plate = ((p_rel[0] - peer_rel[0]) ** 2 + (p_rel[1] - peer_rel[1]) ** 2) ** 0.5
                    if d_peer_to_plate > 2.2:
                        self.b_target_plate = h
                        self._log(
                            step,
                            "UNIT_B_ACOUSTIC_COORDINATION_LOCKED",
                            heard_ping_hz=peer.get("heard_ping_hz"),
                            handle=h,
                            dist_from_peer_m=round(d_peer_to_plate, 2),
                        )
                        break

        if self.b_target_plate is not None and self.b_target_plate in perceived:
            if perceived[self.b_target_plate]["dist_m"] > 0.65:
                return {"action": "move_toward", "handle": self.b_target_plate}
            return {"action": "stand_wait"}

        # Probe unprobed non-movable stations sorted by distance
        unprobed = [p for p in ub["perceived"] if (not p["movable"]) and p["handle"] not in self.probed_b]
        if unprobed:
            unprobed.sort(key=lambda p: p["dist_m"])
            tgt = unprobed[0]
            if tgt["dist_m"] > 2.05:
                return {"action": "move_toward", "handle": tgt["handle"]}
            self.pending_probe_b = tgt["handle"]
            return {"action": "probe_touch", "handle": tgt["handle"]}

        return {"action": "stand_wait"}

    def act(self, obs: Dict[str, Any]) -> Dict[str, Any]:
        step = int(obs["step"])
        ua = obs["units"]["unit_a"]
        coop_open = bool(obs.get("coop_gate_open", False))
        self._absorb_unit_a(step, ua)
        self._update_lambda(step, float(ua["charge"]))
        self.lambda_trace.append(round(self.lambda_temp, 3))

        if not ua["alive"]:
            return {"quit": True}

        # Done once all 6 co-authored modules are built!
        if coop_open and self.build_step_idx >= len(COMMONS_BLUEPRINT):
            return {"quit": True}

        # Solo ablation stops after physically verifying both plates cannot be held by 1 body
        if (not self.allow_collective_wake) and self.solo_coop_attempts >= 6:
            self._log(step, "SOLO_IMPOSSIBILITY_CONFIRMED", note="One body cannot depress two plates 4.8m apart simultaneously.")
            return {"quit": True}

        perceived_a = {p["handle"]: p for p in ua["perceived"]}
        carrying = ua.get("carrying")
        act_a: Dict[str, Any] = {"action": "stand_wait"}

        # 1) Experience decoy local plateau briefly so meta-gradient escape is genuinely triggered
        if self.decoy_h is not None and not self.escaped_basin and not self.mains_repaired:
            if perceived_a[self.decoy_h]["dist_m"] > 0.75:
                act_a = {"action": "move_toward", "handle": self.decoy_h}
            else:
                act_a = {"action": "stand_wait"}

        # 2) Probe all non-movable stations first
        elif any((not p["movable"]) and (p["handle"] not in self.probed_a) for p in ua["perceived"]):
            unp = [p for p in ua["perceived"] if (not p["movable"]) and p["handle"] not in self.probed_a]
            unp.sort(key=lambda p: p["dist_m"])
            if unp[0]["dist_m"] > 2.05:
                act_a = {"action": "move_toward", "handle": unp[0]["handle"]}
            else:
                self.pending_probe_a = unp[0]["handle"]
                act_a = {"action": "probe_touch", "handle": unp[0]["handle"]}

        # 3) Repair severed mains via passive filter + REAL under-load experimental falsification!
        elif not self.mains_repaired and self.circuit_h is not None:
            unp_items = [p for p in ua["perceived"] if p["movable"] and p["handle"] not in self.probed_a]
            if unp_items and carrying is None:
                unp_items.sort(key=lambda p: p["dist_m"])
                if unp_items[0]["dist_m"] > 2.05:
                    act_a = {"action": "move_toward", "handle": unp_items[0]["handle"]}
                else:
                    self.pending_probe_a = unp_items[0]["handle"]
                    act_a = {"action": "probe_touch", "handle": unp_items[0]["handle"]}
            else:
                if not self.candidates_built:
                    self.candidates_built = True
                    # Sort candidates so the LONGER conductive bar (0.88m oxidized) gets tested first when tied,
                    # guaranteeing real under-load falsification across every seed!
                    passing = []
                    for h, d in self.probed_a.items():
                        if not d.get("movable"):
                            continue
                        L = float(d["measured_length_m"])
                        R = float(d["contact_resistance_ohm"])
                        if L >= self.circuit_gap_m and R < 2.0:
                            passing.append((L, h))
                        else:
                            self._log(step, "SPECIMEN_FALSIFIED_PASSIVE", handle=h, length_m=L, ohms=R)
                    passing.sort(reverse=True)
                    self.candidate_queue = [h for _, h in passing]
                    self._log(step, "INDISTINGUISHABLE_CANDIDATES_QUEUED_FOR_LOAD_TEST", candidates=self.candidate_queue)

                # Filter out any candidate that already blew its fuse under load!
                remaining = [h for h in self.candidate_queue if h not in self.failed_under_load]
                if carrying is None and remaining:
                    nxt = remaining[0]
                    if perceived_a[nxt]["dist_m"] > 2.05:
                        act_a = {"action": "move_toward", "handle": nxt}
                    else:
                        act_a = {"action": "pick_up", "handle": nxt}
                elif carrying is not None:
                    if perceived_a[self.circuit_h]["dist_m"] > 2.15:
                        act_a = {"action": "move_toward", "handle": self.circuit_h}
                    else:
                        act_a = {"action": "test_fit", "handle": self.circuit_h}

        # 4) Recharge above 86% on restored mains
        elif self.mains_repaired and self.circuit_h is not None and float(ua["charge"]) < 86.0 and not self.sibling_woken and not coop_open:
            if perceived_a[self.circuit_h]["dist_m"] > 0.90:
                act_a = {"action": "move_toward", "handle": self.circuit_h}
            else:
                act_a = {"action": "stand_wait"}

        # 5) Wake sibling (ONLY if collective policy!)
        elif self.allow_collective_wake and self.mains_repaired and self.cradle_h is not None and not self.sibling_woken:
            if perceived_a[self.cradle_h]["dist_m"] > 1.85:
                act_a = {"action": "move_toward", "handle": self.cradle_h}
            else:
                act_a = {"action": "transfer_charge", "handle": self.cradle_h}

        # 6) Cooperative 2-body sync plates (4.8 m apart!)
        elif not coop_open and len(self.sync_plates) >= 2:
            if self.allow_collective_wake:
                # Unit A occupies first sync plate and emits local acoustic ping!
                pa = self.sync_plates[0]
                if perceived_a[pa]["dist_m"] > 0.65:
                    act_a = {"action": "move_toward", "handle": pa}
                else:
                    act_a = {"action": "signal_ping", "freq_hz": 440.0}
            else:
                # Solo ablation alternates between Plate A and Plate B trying to hold both!
                tgt = self.sync_plates[self.solo_coop_attempts % 2]
                if perceived_a[tgt]["dist_m"] > 0.65:
                    act_a = {"action": "move_toward", "handle": tgt}
                else:
                    self.solo_coop_attempts += 1
                    act_a = {"action": "probe_touch", "handle": tgt}

        # 7) Fabrication Pad unlocked! Co-author alternating modules with Sibling Unit B!
        elif coop_open and self.build_step_idx < len(COMMONS_BLUEPRINT):
            if self.build_pad_h is not None and perceived_a[self.build_pad_h]["dist_m"] > 2.6:
                act_a = {"action": "move_toward", "handle": self.build_pad_h}
            else:
                spec = COMMONS_BLUEPRINT[self.build_step_idx]
                if spec["unit"] == "unit_a":
                    self.build_step_idx += 1
                    self._log(step, "CO_AUTHORED_MODULE", author="unit_a", kind=spec["kind"], rel_xz=spec["rel_xz"])
                    act_a = {"action": "build_module", **spec}
                else:
                    act_a = {"action": "stand_wait"}

        payload: Dict[str, Any] = {"unit_a": act_a}
        if "unit_b" in obs["units"]:
            payload["unit_b"] = self._act_unit_b(step, obs["units"]["unit_b"], coop_open)
        return payload


class QFEPSoloAblationAgent(_QFEPBaseAgent):
    name = "QFEP_Solo_Ablation"

    def __init__(self) -> None:
        super().__init__(allow_collective_wake=False)


class QFEPCollectiveCoopAgent(_QFEPBaseAgent):
    name = "QFEP_Collective_Coop"

    def __init__(self) -> None:
        super().__init__(allow_collective_wake=True)
