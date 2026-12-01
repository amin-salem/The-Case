"""Builds app/assets/kikoja/index.html (one self-contained page) from src.html + fonts.css + plan.py + portraits.
Run from the repo root:  python3 tools/kikoja_page/build.py"""
import base64, json, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
# server/tools/kikoja/faces.json is the one list: `default` is the portrait of each person (puzzles 1-4, and any puzzle without
# `faces`), the group pools are the portraits a puzzle's `faces` may name. The page embeds each of them once.
FACES = json.loads((ROOT / "server/tools/kikoja/faces.json").read_text(encoding="utf-8"))

def portraits() -> list[str]:
    return list(dict.fromkeys([*FACES["default"].values(), *(f for g in FACES["groups"] for f in g["pool"])]))

def data_uri(name: str) -> str:
    raw = (ROOT / "app/assets/portraits" / f"{name}.webp").read_bytes()
    return "data:image/webp;base64," + base64.b64encode(raw).decode()

def plan(house: str) -> str:
    return subprocess.run([sys.executable, str(HERE / "plan.py"), house], check=True, capture_output=True, text=True).stdout.strip()

def js(s: str) -> str:
    return json.dumps(s, ensure_ascii=False)

def main() -> None:
    src = (HERE / "src.html").read_text(encoding="utf-8")
    imgs = "{" + ",".join(f"{name}:{js(data_uri(name))}" for name in portraits()) + "}"
    plans = "{" + ",".join(f"{h}:{js(plan(h))}" for h in ("qolhak", "kashan")) + "}"
    out = (src.replace("/*__FONTS__*/", (HERE / "fonts.css").read_text()).replace("/*__IMG__*/", imgs).replace("/*__PLANS__*/", plans).replace("/*__FACE__*/", json.dumps(FACES["default"])))
    dest = ROOT / "app/assets/kikoja/index.html"
    dest.write_text(out, encoding="utf-8")
    print(dest, len(out) // 1024, "KB")

main()
