"""Fresh-install verification for the exported standalone AdaResearch.exe (Windows Desktop).

Launches the exported release binary directly with a brand-new empty APPDATA directory
(zero existing user:// saves, zero PC bridges, zero VR flags) to verify:
  1. Double-click default boots cleanly into Desktop mode (no OpenXR crash / no VR wake).
  2. Window title is "Ada Research".
  3. Process stays healthy & renders non-black frames (verified by real window capture PNG).
"""
import ctypes
from ctypes import wintypes
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time
import numpy as np
from PIL import Image, ImageGrab

ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "build/release"
RECEIPT_PATH = OUT_DIR / "release-receipt.json"
SHOT_OUT = OUT_DIR / "fresh-install-windows-menu.png"

user32 = ctypes.windll.user32
gdi32 = ctypes.windll.gdi32
EnumWindows = user32.EnumWindows
EnumWindowsProc = ctypes.WINFUNCTYPE(ctypes.c_bool, wintypes.HWND, wintypes.LPARAM)
GetWindowThreadProcessId = user32.GetWindowThreadProcessId
IsWindowVisible = user32.IsWindowVisible
GetWindowTextW = user32.GetWindowTextW
GetWindowTextLengthW = user32.GetWindowTextLengthW
GetClientRect = user32.GetClientRect
ClientToScreen = user32.ClientToScreen
SetForegroundWindow = user32.SetForegroundWindow
ShowWindow = user32.ShowWindow
PrintWindow = user32.PrintWindow


class BITMAPINFOHEADER(ctypes.Structure):
    _fields_ = [
        ("biSize", wintypes.DWORD), ("biWidth", wintypes.LONG), ("biHeight", wintypes.LONG),
        ("biPlanes", wintypes.WORD), ("biBitCount", wintypes.WORD), ("biCompression", wintypes.DWORD),
        ("biSizeImage", wintypes.DWORD), ("biXPelsPerMeter", wintypes.LONG), ("biYPelsPerMeter", wintypes.LONG),
        ("biClrUsed", wintypes.DWORD), ("biClrImportant", wintypes.DWORD),
    ]


def grab_window_printwindow(hwnd) -> Image.Image:
    rc = wintypes.RECT()
    GetClientRect(hwnd, ctypes.byref(rc))
    w, h = rc.right, rc.bottom
    hwnd_dc = user32.GetDC(hwnd)
    mem_dc = gdi32.CreateCompatibleDC(hwnd_dc)
    bmp = gdi32.CreateCompatibleBitmap(hwnd_dc, w, h)
    old = gdi32.SelectObject(mem_dc, bmp)
    # PW_CLIENTONLY (1) | PW_RENDERFULLCONTENT (2) = 3
    ok = PrintWindow(hwnd, mem_dc, 3)
    if not ok:
        ok = PrintWindow(hwnd, mem_dc, 2)
    bmi = BITMAPINFOHEADER()
    bmi.biSize = ctypes.sizeof(BITMAPINFOHEADER)
    bmi.biWidth = w
    bmi.biHeight = -h
    bmi.biPlanes = 1
    bmi.biBitCount = 32
    bmi.biCompression = 0
    buf = ctypes.create_string_buffer(w * h * 4)
    gdi32.GetDIBits(mem_dc, bmp, 0, h, buf, ctypes.byref(bmi), 0)
    gdi32.SelectObject(mem_dc, old)
    gdi32.DeleteObject(bmp)
    gdi32.DeleteDC(mem_dc)
    user32.ReleaseDC(hwnd, hwnd_dc)
    im = Image.frombuffer("RGBA", (w, h), buf, "raw", "BGRA", 0, 1).convert("RGB")
    return im


def find_pid_window(pid: int):
    found = []

    def cb(hwnd, _lp):
        if not IsWindowVisible(hwnd):
            return True
        wpid = wintypes.DWORD()
        GetWindowThreadProcessId(hwnd, ctypes.byref(wpid))
        if wpid.value == pid:
            n = GetWindowTextLengthW(hwnd)
            buf = ctypes.create_unicode_buffer(n + 1)
            GetWindowTextW(hwnd, buf, n + 1)
            rc = wintypes.RECT()
            GetClientRect(hwnd, ctypes.byref(rc))
            if rc.right > 200 and rc.bottom > 200:
                found.append((hwnd, buf.value, rc.right, rc.bottom))
        return True

    EnumWindows(EnumWindowsProc(cb), 0)
    return found[0] if found else None


def grab_client_image(hwnd):
    try:
        rc = wintypes.RECT()
        GetClientRect(hwnd, ctypes.byref(rc))
        pt = wintypes.POINT(0, 0)
        ClientToScreen(hwnd, ctypes.byref(pt))
        box = (pt.x, pt.y, pt.x + rc.right, pt.y + rc.bottom)
        return ImageGrab.grab(bbox=box)
    except OSError:
        return grab_window_printwindow(hwnd)


def get_window_title(hwnd) -> str:
    n = GetWindowTextLengthW(hwnd)
    buf = ctypes.create_unicode_buffer(n + 1)
    GetWindowTextW(hwnd, buf, n + 1)
    return buf.value


def main():
    ctypes.windll.shcore.SetProcessDpiAwareness(2)
    receipt = json.loads(RECEIPT_PATH.read_text(encoding="utf-8"))
    exe = Path(receipt["windows"]["exe"])
    assert exe.is_file(), f"Missing exported exe: {exe}"

    tmp_app = tempfile.mkdtemp(prefix="ada-fresh-win-")
    env = os.environ.copy()
    env["APPDATA"] = tmp_app
    env["LOCALAPPDATA"] = tmp_app
    log_path = OUT_DIR / "fresh-install-windows.log"
    # Launch the REAL standalone release EXE with zero --desktop / --xr-mode flags!
    proc = subprocess.Popen(
        [str(exe), "--windowed", "--resolution", "1440x810", "--position", "120,80", "--log-file", str(log_path)],
        cwd=exe.parent,
        env=env,
    )
    try:
        win = None
        deadline = time.time() + 25.0
        while time.time() < deadline:
            assert proc.poll() is None, f"Standalone EXE exited early with code {proc.returncode}"
            win = find_pid_window(proc.pid)
            if win:
                break
            time.sleep(0.3)
        assert win is not None, "Window never appeared for standalone AdaResearch.exe"
        hwnd, title, cw, ch = win
        ShowWindow(hwnd, 9)  # SW_RESTORE
        SetForegroundWindow(hwnd)

        # Wait for cold Vulkan shader cache compilation + VRStaging/MainMenu3D boot (title -> "Ada Research")
        boot_deadline = time.time() + 40.0
        while time.time() < boot_deadline:
            assert proc.poll() is None, f"Standalone EXE crashed during boot (rc={proc.returncode})"
            title = get_window_title(hwnd)
            if "ALERT" in title.upper():
                break
            if "Ada Research" in title:
                break
            time.sleep(0.5)

        # Let MainMenu3D render particles, 3D buttons, and AboutDisplay cleanly
        time.sleep(6.0)
        assert proc.poll() is None, f"Standalone EXE crashed after menu boot (rc={proc.returncode})"
        title = get_window_title(hwnd)
        rc = wintypes.RECT()
        GetClientRect(hwnd, ctypes.byref(rc))
        cw, ch = rc.right, rc.bottom

        im = grab_client_image(hwnd)
        im.save(SHOT_OUT)
        arr = np.asarray(im, dtype=np.float32)
        mean_luma = float(arr.mean())
        std_luma = float(arr.std())
    finally:
        if proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=8)
            except subprocess.TimeoutExpired:
                proc.kill()
        time.sleep(0.5)

    created_dirs = [p.relative_to(tmp_app).as_posix() for p in Path(tmp_app).rglob("*") if p.is_dir()]
    import shutil
    shutil.rmtree(tmp_app, ignore_errors=True)

    result = {
        "exe": str(exe),
        "window_title": title,
        "client_size": [cw, ch],
        "screenshot": str(SHOT_OUT),
        "mean_luma": round(mean_luma, 2),
        "std_luma": round(std_luma, 2),
        "fresh_userdata_dirs": created_dirs[:10],
        "passed": (mean_luma > 3.0 and std_luma > 8.0 and "Ada Research" in title),
    }
    (OUT_DIR / "windows-fresh-boot.json").write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(result, indent=2))
    assert result["passed"], f"Fresh boot check failed: {result}"


if __name__ == "__main__":
    main()
