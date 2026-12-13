"""Lightweight local HTTP server for the Tower Continuum Three.js Truth Studio.

Serves:
  /                     -> tools/tower_continuum_three/
  /vendor/three/        -> ada_encyclopedia/node_modules/three/  (zero CDN dependency!)
  /data/spine.json      -> commons/void/spine.json               (214 floors)
  /data/rooms.json      -> commons/void/rooms.json               (placed works)
  /data/terms.json      -> commons/modular/terms.json            (275 terms / 44 cards / build trees)
  /data/grammar.json    -> commons/modular/grammar.json          (25 operations / 10 kinds / 19 axes)
  /data/ontology.json   -> commons/data/ontological_introduction_table.json (33 concepts + 12 waivers)
  /data/lean_dag.json   -> dynamically parsed live from formal/AdaKnowledgeTree.lean!
"""
import argparse
import http.server
import json
import os
import posixpath
import re
import socketserver
import subprocess
import sys
import urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
THREE_ROOT = os.path.abspath(os.path.join(REPO_ROOT, "..", "ada_encyclopedia", "node_modules", "three"))

DATA_MAP = {
    "/data/spine.json":    os.path.join(REPO_ROOT, "commons", "void", "spine.json"),
    "/data/rooms.json":    os.path.join(REPO_ROOT, "commons", "void", "rooms.json"),
    "/data/terms.json":    os.path.join(REPO_ROOT, "commons", "modular", "terms.json"),
    "/data/grammar.json":  os.path.join(REPO_ROOT, "commons", "modular", "grammar.json"),
    "/data/ontology.json": os.path.join(REPO_ROOT, "commons", "data", "ontological_introduction_table.json"),
}
LEAN_PATH = os.path.join(REPO_ROOT, "formal", "AdaKnowledgeTree.lean")
GRAMMAR_TOOL = os.path.join(REPO_ROOT, "tools", "grammar.py")
_GRAMMAR_CACHE = None


def run_grammar_audit() -> dict:
    """Run tools/grammar.py check live and parse real violations & disagreements."""
    if not os.path.isfile(GRAMMAR_TOOL):
        return {"ok": False, "summary": "tools/grammar.py not found"}
    try:
        res = subprocess.run(
            [sys.executable, GRAMMAR_TOOL, "check"],
            cwd=REPO_ROOT,
            capture_output=True,
            text=True,
            timeout=15,
        )
        out = res.stdout or ""
        lines = [ln.rstrip() for ln in out.splitlines() if ln.strip()]
        summary = lines[0] if lines else "grammar.py check produced no output"
        violations, disagreements, unread = [], [], ""
        section = ""
        for ln in lines[1:]:
            if ln.startswith(("earned:", "spine:", "vocabulary:", "axes:")):
                section = "violations"
                continue
            if ln.startswith("cards that disagree"):
                section = "disagreements"
                continue
            if ln.startswith("expression words the grammar does not read"):
                section = "unread"
                continue
            if section == "violations" and ln.startswith("  ") and not ln.strip().startswith("note:"):
                violations.append(ln.strip())
            elif section == "disagreements" and ln.startswith("  "):
                disagreements.append(ln.strip())
            elif section == "unread" and ln.startswith("  "):
                unread = (unread + " " + ln.strip()).strip()
        return {
            "ok": True,
            "summary": summary,
            "violations": violations,
            "disagreements": disagreements,
            "unread_words": unread,
        }
    except Exception as exc:
        return {"ok": False, "summary": str(exc), "violations": [], "disagreements": [], "unread_words": ""}


def load_repo_patterns() -> dict:
    """Aggregate live pattern & wallpaper configs from commons/patterns/ and commons/pattern_grammar/."""
    out = {"research_configs": None, "pinwheel": None, "mosaics": {}, "meanders": {}, "artifact_count": 0}
    rc_path = os.path.join(REPO_ROOT, "commons", "pattern_grammar", "research_configs.json")
    if os.path.isfile(rc_path):
        with open(rc_path, encoding="utf-8") as f:
            out["research_configs"] = json.load(f)
    pw_path = os.path.join(REPO_ROOT, "commons", "patterns", "pinwheel_truchet.json")
    if os.path.isfile(pw_path):
        with open(pw_path, encoding="utf-8") as f:
            out["pinwheel"] = json.load(f)
    for sub, key in [("mosaics", "mosaics"), ("meanders", "meanders")]:
        sdir = os.path.join(REPO_ROOT, "commons", "patterns", sub)
        if os.path.isdir(sdir):
            for fn in sorted(os.listdir(sdir)):
                if fn.endswith(".json"):
                    try:
                        with open(os.path.join(sdir, fn), encoding="utf-8") as f:
                            out[key][fn[:-5]] = json.load(f)
                    except Exception:
                        pass
    art_root = os.path.join(REPO_ROOT, "commons", "artifacts")
    if os.path.isdir(art_root):
        pats = ("pattern", "tile", "tiling", "wfc", "truchet", "ten_print", "meander", "symmetry", "penrose", "loom", "weaver")
        out["artifact_count"] = sum(1 for d in os.listdir(art_root) if any(k in d.lower() for k in pats))
    return out


def parse_lean_dag() -> dict:
    """Parse real kernel-checked facts directly from formal/AdaKnowledgeTree.lean."""
    if not os.path.isfile(LEAN_PATH):
        return {"ok": False, "error": "AdaKnowledgeTree.lean not found"}
    txt = open(LEAN_PATH, encoding="utf-8").read()

    # 1. Extract strictly the 14 kernel-proved givens inside `## The givens`
    givens = []
    m_gv = re.search(r"/-! ## The givens(.*?)-/", txt, re.S)
    gv_block = m_gv.group(1) if m_gv else ""
    for m in re.finditer(r"^\s+(\d+)\s+(\S+)\s+\(first used on floor (\d+),\s*([^)]+)\)", gv_block, re.M):
        givens.append({
            "id": int(m.group(1)),
            "name": m.group(2),
            "floor": int(m.group(3)),
            "map": m.group(4).strip(),
        })

    # 2. Extract aloneByHand
    alone = []
    m_alone = re.search(r"def aloneByHand\s*:\s*List Nat\s*:=\s*\[([^\]]+)\]", txt, re.S)
    if m_alone:
        alone = [int(x) for x in re.findall(r"\d+", m_alone.group(1))]

    # 3. Extract tracksByHand
    tracks = []
    m_tr = re.search(r"def tracksByHand\s*:\s*List \(Nat × List Nat\)\s*:=\s*\[(.*?)\n\]", txt, re.S)
    if m_tr:
        for line in m_tr.group(1).splitlines():
            mt = re.search(r"\((\d+),\s*\[([^\]]+)\]\).*?--\s*(\S+)", line)
            if mt:
                tracks.append({
                    "floor": int(mt.group(1)),
                    "chain": [int(x) for x in re.findall(r"\d+", mt.group(2))],
                    "map": mt.group(3),
                })

    # 4. Extract user:// action-state leavings
    leavings = []
    m_lv = re.search(r"/-! ## What an action leaves behind(.*?)-/", txt, re.S)
    if m_lv:
        cur = None
        for line in m_lv.group(1).splitlines():
            m0 = re.match(r"\s+(\d+)\s+(user://\S+)\s+left on floor (\d+),\s*(\S+)", line)
            if m0:
                cur = {
                    "id": int(m0.group(1)),
                    "file": m0.group(2),
                    "left_floor": int(m0.group(3)),
                    "left_map": m0.group(4),
                    "found_on": [],
                }
                leavings.append(cur)
            elif cur is not None:
                m1 = re.match(r"\s+found on floor (\d+),\s*([^,]+),\s*(.*)", line)
                if m1:
                    cur["found_on"].append({
                        "floor": int(m1.group(1)),
                        "map": m1.group(2).strip(),
                        "how": m1.group(3).strip(),
                    })

    # 5. Extract worksTree breaks (LATE / UNPLACED)
    works_anomalies = []
    m_wt = re.search(r"/-! ## The authored tree of works(.*?)-/", txt, re.S)
    if m_wt:
        cat = "ANOMALY"
        for line in m_wt.group(1).splitlines():
            if line.strip().startswith("LATE:"):
                cat = "LATE"
            elif line.strip().startswith("UNPLACED:"):
                cat = "UNPLACED"
            mw = re.match(r"\s+(\d+)\s+(\S+)\s+\(([^)]+)\)", line)
            if mw:
                works_anomalies.append({
                    "category": cat,
                    "id": int(mw.group(1)),
                    "name": mw.group(2),
                    "detail": mw.group(3),
                })

    return {
        "ok": True,
        "source": "formal/AdaKnowledgeTree.lean",
        "total_halls": 214,
        "givens": givens,
        "alone_count": len(alone),
        "alone_floors": alone,
        "linked_count": len(tracks),
        "tracks": tracks,
        "leavings": leavings,
        "works_anomalies": works_anomalies,
        "order_anomaly": "Floor 212 (Primitives_Prefab_Library, level 2) stands below Floor 211 (Playground_PrincipalPlaces, level 10).",
        "missing_grammar_op": "fold(faces, hinge, angle) and sweep(profile, path) are now formalized in commons/modular/grammar.json alongside the curvature axis (fold / tile / bend).",
        "grammar_audit": run_grammar_audit(),
    }


class ContinuumHandler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {
        **http.server.SimpleHTTPRequestHandler.extensions_map,
        ".js": "application/javascript; charset=utf-8",
        ".mjs": "application/javascript; charset=utf-8",
        ".json": "application/json; charset=utf-8",
        ".css": "text/css; charset=utf-8",
        ".html": "text/html; charset=utf-8",
        ".svg": "image/svg+xml",
    }

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def do_GET(self):
        parsed = urllib.parse.urlsplit(self.path).path
        norm = posixpath.normpath(urllib.parse.unquote(parsed))
        if norm == "/data/lean_dag.json":
            payload = json.dumps(parse_lean_dag(), ensure_ascii=False).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(payload)))
            self.end_headers()
            self.wfile.write(payload)
            return
        if norm == "/data/patterns.json":
            payload = json.dumps(load_repo_patterns(), ensure_ascii=False).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(payload)))
            self.end_headers()
            self.wfile.write(payload)
            return
        super().do_GET()

    def translate_path(self, path: str) -> str:
        parsed = urllib.parse.urlsplit(path).path
        norm = posixpath.normpath(urllib.parse.unquote(parsed))
        if norm in DATA_MAP:
            return DATA_MAP[norm]
        if norm.startswith("/vendor/three/"):
            rel = norm[len("/vendor/three/"):].lstrip("/")
            return os.path.normpath(os.path.join(THREE_ROOT, rel))
        rel = norm.lstrip("/")
        if rel == "":
            rel = "index.html"
        return os.path.normpath(os.path.join(HERE, rel))

    def log_message(self, fmt, *args):
        pass


class ReusableTCPServer(socketserver.ThreadingTCPServer):
    allow_reuse_address = True


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--port", type=int, default=4180)
    args = parser.parse_args()
    with ReusableTCPServer(("127.0.0.1", args.port), ContinuumHandler) as httpd:
        print(f"TOWER_CONTINUUM_THREE listening on http://127.0.0.1:{args.port}/", flush=True)
        httpd.serve_forever()


if __name__ == "__main__":
    main()
