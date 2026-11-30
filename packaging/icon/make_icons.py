"""Makes every app icon from packaging/icon/vector-logo.svg.

To change the logo: replace vector-logo.svg (square, 512 x 512 viewBox, the
background as a <rect> first), then run from the vector folder:

    python packaging/icon/make_icons.py

Needs ImageMagick (`magick`) with SVG support. Writes the Linux, Windows,
Android, macOS, iOS and web icons in place.
"""
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LOGO = ROOT / "packaging/icon/vector-logo.svg"
APP = ROOT / "app"


def svg_parts(svg: str) -> tuple[str, str, str]:
    """(background colour, the <rect> element, everything drawn on top)."""
    body = re.search(r"<svg[^>]*>(.*)</svg>", svg, re.S).group(1)
    rect = re.search(r"<rect[^>]*/>", body).group(0)
    fill = re.search(r'fill="([^"]+)"', rect).group(1)
    return fill, rect, body.replace(rect, "", 1)


def wrap(inner: str) -> str:
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="1024" height="1024">{inner}</svg>'


def render(svg: str, size: int, out: Path, opaque: bool = False) -> None:
    out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile("w", suffix=".svg", delete=False) as f:
        f.write(svg)
    args = ["magick", "-background", "none", "-density", "384", f.name, "-resize", f"{size}x{size}"]
    if opaque:
        args += ["-background", "white", "-alpha", "remove", "-alpha", "off"]
    subprocess.run(args + [f"PNG32:{out}" if not opaque else f"PNG24:{out}"], check=True)
    Path(f.name).unlink()


def main() -> None:
    svg = LOGO.read_text()
    bg, rect, art = svg_parts(svg)
    full = wrap(rect + art)
    square = wrap(f'<rect width="512" height="512" fill="{bg}"/>' + art)
    # Artwork scaled into the middle 80% of a full-bleed square (web "maskable").
    maskable = wrap(f'<rect width="512" height="512" fill="{bg}"/><g transform="translate(51.2 51.2) scale(0.8)">{art}</g>')
    # macOS: the rounded square is 824 of 1024, with a transparent margin.
    mac = wrap(f'<g transform="translate(50 50) scale(0.8046875)">{rect}{art}</g>')
    # Android adaptive foreground: 108 units, the logo square in the middle 72.
    fg = wrap(f'<g transform="translate(85.33 85.33) scale(0.6667)">{art}</g>')

    (ROOT / "packaging/linux/club.vector.vector.svg").write_text(full + "\n")

    with tempfile.TemporaryDirectory() as d:
        sizes = [16, 24, 32, 48, 64, 128, 256]
        pngs = []
        for s in sizes:
            p = Path(d) / f"{s}.png"
            render(full, s, p)
            pngs.append(str(p))
        subprocess.run(["magick", *pngs, str(APP / "windows/runner/resources/app_icon.ico")], check=True)

    res = APP / "android/app/src/main/res"
    for density, legacy in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
        render(full, legacy, res / f"mipmap-{density}/ic_launcher.png")
        render(fg, legacy * 108 // 48, res / f"mipmap-{density}/ic_launcher_foreground.png")
    (res / "mipmap-anydpi-v26").mkdir(exist_ok=True)
    (res / "mipmap-anydpi-v26/ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        "</adaptive-icon>\n")
    (res / "values/ic_launcher_background.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        f'<resources>\n    <color name="ic_launcher_background">{bg}</color>\n</resources>\n')

    for p in (APP / "macos/Runner/Assets.xcassets/AppIcon.appiconset").glob("app_icon_*.png"):
        render(mac, int(p.stem.split("_")[-1]), p)

    for p in (APP / "ios/Runner/Assets.xcassets/AppIcon.appiconset").glob("Icon-App-*.png"):
        m = re.match(r"Icon-App-([\d.]+)x[\d.]+@(\d)x", p.stem)
        render(square, round(float(m.group(1)) * int(m.group(2))), p, opaque=True)  # iOS rejects transparency

    web = APP / "web"
    for s in (192, 512):
        render(full, s, web / f"icons/Icon-{s}.png")
        render(maskable, s, web / f"icons/Icon-maskable-{s}.png")
    render(full, 32, web / "favicon.png")
    print("All icons written from", LOGO.relative_to(ROOT))


if __name__ == "__main__":
    sys.exit(main())
