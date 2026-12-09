"""Build & verify Ada Research v1.0 public release packages (Quest APK + Windows Desktop/PCVR ZIP).

- Uses an isolated staged mirror (never modifies source project.godot or commits signing secrets).
- Reads release signing credentials from ~/.ada_release_signing/signing.json (outside git).
- Verifies Quest APK with aapt + apksigner (package ID, label, icons, zero forbidden permissions,
  release certificate CN=Ada Research, ZIP integrity, runtime payload closure, zero authoring leaks).
- Packages Windows x86_64 Desktop (+ PCVR launcher) into a clean distribution ZIP.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import time
import zipfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from void_native_slot import acquire_native_slot
from void_trial_runtime import stage_runtime
from quest_runtime_payload import missing_runtime_assets, runtime_study_files, allowed_runtime_assets

GODOT = os.environ.get("GODOT_EXE", str(Path.home() / "Desktop/Godot_v4.6-stable_win64.exe"))
SDK = Path.home() / "AppData/Local/Android/Sdk"
AAPT = SDK / "build-tools/35.0.1/aapt.exe"
APKSIGNER = SDK / "build-tools/35.0.1/lib/apksigner.jar"
SIGNING_JSON = Path.home() / ".ada_release_signing/signing.json"

STAGE_EXCLUDES = {
    ".claude", ".codex", "ada_encyclopedia", "doc", "tools", "output", "outputs",
    "reports_tmp", "tmp", "node_modules", "presentations", "exports", "export",
    "ada_the_research", "adaresearch", "backups", "build", "_archive", "formal",
    "user_capture_test", ".benchmarks", ".cache", ".pytest_cache", ".tmp",
}

FORBIDDEN_PERMS = {
    "android.permission.RECORD_AUDIO",
    "android.permission.MANAGE_EXTERNAL_STORAGE",
    "android.permission.READ_EXTERNAL_STORAGE",
    "android.permission.WRITE_EXTERNAL_STORAGE",
    "android.permission.INTERNET",
}

WINDOWS_README = """ADA RESEARCH — THE VOID TOWER (v1.0 Release Candidate)
======================================================

HOW TO RUN
  - Desktop (Mouse + Keyboard): Double-click  AdaResearch.exe
  - PC VR (OpenXR / Quest Link / SteamVR): Double-click  AdaResearch (PCVR).bat

DESKTOP CONTROLS
  - Mouse             Look / point at 3D menu buttons (Left Click to select)
  - W A S D           Move / strafe
  - Space             Jump
  - E / Left Click    Interact / grab
  - Esc               Menu / release cursor

PRIVACY
  Ada Research runs 100% locally on your machine. It does not use your microphone
  and makes no network requests.

https://adaresearch.org  ·  Free Public Commons Edition
"""


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(4 * 1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def run_cmd(cmd, cwd=None, timeout=1800, env=None, log_path: Path | None = None):
    if log_path is not None:
        with log_path.open("w", encoding="utf-8") as lf:
            p = subprocess.run(
                [str(x) for x in cmd], cwd=cwd, env=env, timeout=timeout,
                stdout=lf, stderr=subprocess.STDOUT,
                creationflags=subprocess.CREATE_NO_WINDOW,
            )
        return p.returncode, log_path.read_text(encoding="utf-8", errors="replace")
    p = subprocess.run(
        [str(x) for x in cmd], cwd=cwd, env=env, timeout=timeout,
        capture_output=True, text=True, encoding="utf-8", errors="replace",
        creationflags=subprocess.CREATE_NO_WINDOW,
    )
    return p.returncode, p.stdout + p.stderr


def prepare_release_stage(out_dir: Path, signing: dict | None, disable_openxr_default: bool = False):
    rooms_snapshot = (ROOT / "commons/void/rooms.json").read_bytes()
    json.loads(rooms_snapshot)
    snapshot_path = out_dir / "rooms-snapshot.json"
    snapshot_path.write_bytes(rooms_snapshot)

    stage = stage_runtime(exclude_names=STAGE_EXCLUDES)
    study_files = runtime_study_files(ROOT)
    for rel in study_files:
        target = stage / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ROOT / rel, target)

    cache = ROOT / ".godot/editor/filesystem_cache10"
    if cache.exists():
        (stage / ".godot/editor").mkdir(exist_ok=True)
        shutil.copy2(cache, stage / ".godot/editor/filesystem_cache10")

    # Release project.godot: public display name, no mic input, explicit bus layout path
    cfg = (ROOT / "project.godot").read_text(encoding="utf-8")
    cfg = re.sub(r'^config/name="[^"]+"$', 'config/name="Ada Research"', cfg, count=1, flags=re.M)
    cfg = re.sub(r'^driver/enable_input=true$', "driver/enable_input=false", cfg, count=1, flags=re.M)
    if disable_openxr_default:
        # Prevent Godot C++ (register_types.cpp) from popping a blocking "OpenXR failed" ALERT!
        # dialog when a Windows user double-clicks AdaResearch.exe with no headset plugged in.
        # AdaResearch (PCVR).bat passes --xr-mode on -- --vr to explicitly enable OpenXR.
        cfg = re.sub(r'^openxr/enabled=true$', "openxr/enabled=false", cfg, count=1, flags=re.M)
    cfg = cfg.replace(
        'buses/default_bus_layout="uid://xebfboh7qcpk"',
        'buses/default_bus_layout="res://default_bus_layout.tres"',
    )
    (stage / "project.godot").write_text(cfg, encoding="utf-8")

    # Staged export_presets.cfg: keep doc/* open for runtime_study_files closure, inject release keystore only in temp stage
    presets = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
    def strip_doc_excl(m):
        items = [x for x in m.group(1).split(",") if x not in {"doc/*", "doc/**"}]
        return 'exclude_filter="' + ",".join(items) + '"'
    presets = re.sub(r'^exclude_filter="(.*)"$', strip_doc_excl, presets, flags=re.M)

    if signing is not None:
        ks_path = Path(signing["keystore"]).as_posix()
        ks_user = signing["alias"]
        ks_pass = signing["password"]
        for key, val in [
            ("keystore/release", ks_path),
            ("keystore/release_user", ks_user),
            ("keystore/release_password", ks_pass),
        ]:
            if re.search(rf"^{re.escape(key)}=", presets, re.M):
                presets = re.sub(rf'^{re.escape(key)}=.*$', f'{key}="{val}"', presets, count=1, flags=re.M)
            else:
                # Insert right under [preset.0.options]
                presets = presets.replace(
                    "[preset.0.options]\n",
                    f'[preset.0.options]\n{key}="{val}"\n',
                    1,
                )
    (stage / "export_presets.cfg").write_text(presets, encoding="utf-8")
    return stage, snapshot_path, study_files


def verify_quest_apk(apk: Path, version_code: int, version_name: str, study_files: list[str], rooms_sha: str, out_dir: Path) -> dict:
    assert apk.is_file() and apk.stat().st_size > 10_000_000, f"Invalid APK: {apk}"
    res = {
        "apk": str(apk),
        "bytes": apk.stat().st_size,
        "mb": round(apk.stat().st_size / (1024 * 1024), 2),
        "sha256": sha256_file(apk),
    }
    with zipfile.ZipFile(apk) as z:
        assert z.testzip() is None, "APK ZIP CRC failed!"
        res["zip_integrity_passed"] = True
        names = z.namelist()
        runtime = json.loads((ROOT / "addons/quest_game_export/runtime-trial-files.json").read_text(encoding="utf-8"))["runtime"]
        missing = missing_runtime_assets(z, runtime + study_files)
        res["missing_runtime_assets"] = missing
        res["runtime_payload_passed"] = len(missing) == 0
        allowed_studies = allowed_runtime_assets(study_files)
        leaks = [
            n for n in names
            if (n.startswith(("assets/ada_run/", "assets/doc/", "assets/tools/", "assets/commons/testing/", "assets/presentations/", "assets/exports/", "assets/formal/"))
                or (n.startswith("assets/commons/maps/") and "/images/" in n)
                or "/evidence/" in n or "/screenshots/" in n)
            and n not in allowed_studies
        ]
        res["authoring_leaks"] = leaks
        assert not leaks, f"Authoring leaks in APK: {leaks[:10]}"
        assert not missing, f"Missing runtime assets: {missing[:10]}"
        assert "assets/commons/void/rooms.json" in names
        rooms_bytes = z.read("assets/commons/void/rooms.json")
        res["packaged_floors"] = len(json.loads(rooms_bytes)["floors"])
        res["packaged_rooms_sha256"] = hashlib.sha256(rooms_bytes).hexdigest()
        assert res["packaged_rooms_sha256"] == rooms_sha

    rc, badging = run_cmd([AAPT, "dump", "badging", apk])
    assert rc == 0, badging
    (out_dir / "quest-badging.txt").write_text(badging, encoding="utf-8")
    m_pkg = re.search(r"^package: name='([^']+)' versionCode='(\d+)' versionName='([^']+)'", badging, re.M)
    assert m_pkg, badging[:400]
    res["package"] = m_pkg.group(1)
    res["version_code"] = int(m_pkg.group(2))
    res["version_name"] = m_pkg.group(3)
    m_lbl = re.search(r"^application-label:'([^']+)'", badging, re.M)
    res["application_label"] = m_lbl.group(1) if m_lbl else ""
    assert res["package"] == "org.adaresearch.voidtower", res
    assert res["version_code"] == version_code and res["version_name"] == version_name, res
    assert res["application_label"] == "Ada Research", res

    rc, perm_out = run_cmd([AAPT, "dump", "permissions", apk])
    assert rc == 0, perm_out
    perms = sorted(set(re.findall(r"uses-permission: name='([^']+)'", perm_out)))
    res["permissions"] = perms
    bad_perms = sorted(set(perms) & FORBIDDEN_PERMS)
    res["forbidden_permissions_found"] = bad_perms
    assert not bad_perms, f"Forbidden permissions still present in APK: {bad_perms}"

    rc, sig_out = run_cmd(["java", "-jar", APKSIGNER, "verify", "--print-certs", apk])
    assert rc == 0, sig_out
    (out_dir / "quest-signature.txt").write_text(sig_out, encoding="utf-8")
    res["signature_verified"] = True
    res["signer_dn"] = next((l.strip() for l in sig_out.splitlines() if "certificate DN:" in l), "")
    assert "CN=Ada Research" in res["signer_dn"], f"Not signed with release cert: {sig_out}"
    return res


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=ROOT / "build/release")
    parser.add_argument("--only", choices=["all", "quest", "windows"], default="all")
    args = parser.parse_args()

    out_dir = args.out.resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    presets_raw = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
    ver_code = int(re.search(r"^version/code=(\d+)$", presets_raw, re.M).group(1))
    ver_name = re.search(r'^version/name="([^"]+)"$', presets_raw, re.M).group(1)

    signing = None
    if args.only in ("all", "quest"):
        assert SIGNING_JSON.is_file(), f"Missing release signing config: {SIGNING_JSON}"
        signing = json.loads(SIGNING_JSON.read_text(encoding="utf-8"))
        assert Path(signing["keystore"]).is_file(), f"Missing keystore: {signing['keystore']}"

    slot = acquire_native_slot("Ada Research v1.0 release build", timeout=1800)
    t_all = time.time()
    stage, snapshot_path, study_files = prepare_release_stage(out_dir, signing, disable_openxr_default=False)
    rooms_sha = sha256_file(snapshot_path)

    export_env = os.environ.copy()
    export_env["ADA_QUEST_ROOMS_SNAPSHOT"] = str(snapshot_path)
    if signing is not None:
        export_env["GODOT_ANDROID_KEYSTORE_RELEASE_PATH"] = Path(signing["keystore"]).as_posix()
        export_env["GODOT_ANDROID_KEYSTORE_RELEASE_USER"] = signing["alias"]
        export_env["GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD"] = signing["password"]

    receipt_path = out_dir / "release-receipt.json"
    receipt = json.loads(receipt_path.read_text(encoding="utf-8")) if receipt_path.is_file() else {}
    receipt.update({
        "version_code": ver_code,
        "version_name": ver_name,
        "built_at": time.strftime("%Y-%m-%dT%H:%M:%S"),
        "stage": str(stage),
    })

    try:
        # 1. Build & verify Windows Desktop (+ PCVR launcher) release
        if args.only in ("all", "windows"):
            t0 = time.time()
            # Disable default C++ OpenXR auto-init for Windows Desktop double-click (PCVR bat passes --xr-mode on)
            proj_txt = (stage / "project.godot").read_text(encoding="utf-8")
            (stage / "project.godot").write_text(
                re.sub(r'^openxr/enabled=true$', "openxr/enabled=false", proj_txt, count=1, flags=re.M),
                encoding="utf-8",
            )
            win_dir = out_dir / f"AdaResearch-{ver_name}-Windows"
            if win_dir.exists():
                shutil.rmtree(win_dir)
            win_dir.mkdir(parents=True)
            win_exe = win_dir / "AdaResearch.exe"
            print(f"[1/2] Exporting Windows Desktop release -> {win_exe}...", flush=True)
            rc, log_txt = run_cmd(
                [GODOT, "--headless", "--xr-mode", "off", "--path", stage,
                 "--export-release", "AdaResearchWindows", win_exe, "--", "--no-bridges"],
                cwd=ROOT, env=export_env, log_path=out_dir / "windows-export.log",
            )
            # Restore openxr/enabled=true before Quest export
            (stage / "project.godot").write_text(proj_txt, encoding="utf-8")
            assert win_exe.is_file() and (win_dir / "AdaResearch.pck").is_file(), f"Windows export failed (rc={rc}):\n{log_txt[-3000:]}"
            assert rc in (0, 3221225477), f"Windows export rc={rc}:\n{log_txt[-3000:]}"

            (win_dir / "AdaResearch (PCVR).bat").write_text(
                '@echo off\r\nstart "" "%~dp0AdaResearch.exe" --xr-mode on -- --vr\r\n', encoding="ascii"
            )
            (win_dir / "README.txt").write_text(WINDOWS_README, encoding="utf-8")

            win_zip = out_dir / f"AdaResearch-{ver_name}-Windows.zip"
            if win_zip.exists():
                win_zip.unlink()
            with zipfile.ZipFile(win_zip, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
                for fp in sorted(win_dir.rglob("*")):
                    if fp.is_file():
                        zf.write(fp, fp.relative_to(out_dir))
            receipt["windows"] = {
                "dir": str(win_dir),
                "exe": str(win_exe),
                "exe_mb": round(win_exe.stat().st_size / (1024 * 1024), 2),
                "pck_mb": round((win_dir / "AdaResearch.pck").stat().st_size / (1024 * 1024), 2),
                "zip": str(win_zip),
                "zip_mb": round(win_zip.stat().st_size / (1024 * 1024), 2),
                "zip_sha256": sha256_file(win_zip),
                "elapsed_s": round(time.time() - t0, 1),
            }
            print(f"  [DONE] Windows release: EXE={receipt['windows']['exe_mb']} MiB, PCK={receipt['windows']['pck_mb']} MiB, ZIP={receipt['windows']['zip_mb']} MiB in {receipt['windows']['elapsed_s']}s", flush=True)

        # 2. Build & verify Quest Android release APK
        if args.only in ("all", "quest"):
            t0 = time.time()
            apk = out_dir / f"AdaResearch-{ver_name}-Quest-v{ver_code}.apk"
            if apk.exists():
                apk.unlink()
            print(f"[2/2] Exporting Quest Android release APK -> {apk}...", flush=True)
            rc, log_txt = run_cmd(
                [GODOT, "--headless", "--xr-mode", "off", "--path", stage,
                 "--export-release", "adaresearchonexy", apk, "--", "--no-bridges"],
                cwd=ROOT, env=export_env, log_path=out_dir / "quest-export.log",
            )
            assert apk.is_file(), f"Quest export failed (rc={rc}):\n{log_txt[-4000:]}"
            assert rc in (0, 3221225477), f"Quest export rc={rc}:\n{log_txt[-4000:]}"
            qres = verify_quest_apk(apk, ver_code, ver_name, study_files, rooms_sha, out_dir)
            qres["elapsed_s"] = round(time.time() - t0, 1)
            receipt["quest"] = qres
            print(f"  [DONE] Quest release APK: {qres['mb']} MiB, pkg={qres['package']}, perms={qres['permissions']}, signer={qres['signer_dn']} in {qres['elapsed_s']}s", flush=True)
    finally:
        # Remove staged copy containing temporary signing credentials immediately!
        (stage / "export_presets.cfg").unlink(missing_ok=True)
        # Keep stage cleanup safe (junctions must use rmdir, not rmtree on older Python, so only unlink temp preset)

    receipt["total_elapsed_s"] = round(time.time() - t_all, 1)
    receipt_path = out_dir / "release-receipt.json"
    receipt_path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    print("\n=== RELEASE BUILD RECEIPT ===", flush=True)
    print(json.dumps(receipt, indent=2), flush=True)


if __name__ == "__main__":
    main()
