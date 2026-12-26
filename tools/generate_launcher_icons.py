"""Generate BangunTrack launcher icons from the existing BangunTrackLogoPainter geometry.

Source of truth: lib/features/dashboard/presentation/widgets/dashboard_sidebar.dart
(BangunTrackLogoPainter) and lib/app/theme/app_theme.dart (brandAccent/brandDark).

The app mark is drawn on a white background. A dark outline around the white
progress arrow keeps it legible against the white background while preserving
the original white-arrow look over the dark bar chart.
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent

WHITE = (255, 255, 255, 255)
BRAND_ACCENT = (163, 230, 53, 255)  # #A3E635
BRAND_DARK = (18, 43, 34, 255)  # #122B22

# Painter coordinates are normalized to [0, 1]; place the mark centered on white.
MARK_OFFSET = 0.18
MARK_SCALE = 0.64
SUPERSAMPLE = 8

ARROW_POINTS = [(0.20, 0.79), (0.52, 0.57), (0.63, 0.63), (0.86, 0.34)]
ARROW_HEAD = [(0.93, 0.27), (0.77, 0.31), (0.89, 0.43)]


def _quad(p0, p1, p2, steps=24):
    for i in range(1, steps + 1):
        t = i / steps
        u = 1 - t
        yield (
            u * u * p0[0] + 2 * u * t * p1[0] + t * t * p2[0],
            u * u * p0[1] + 2 * u * t * p1[1] + t * t * p2[1],
        )


def _house_points():
    pts = [(0.50, 0.08), (0.92, 0.41), (0.84, 0.41), (0.84, 0.89)]
    pts.extend(_quad((0.84, 0.89), (0.84, 0.93), (0.78, 0.93)))
    pts.append((0.22, 0.93))
    pts.extend(_quad((0.22, 0.93), (0.16, 0.93), (0.16, 0.89)))
    pts.append((0.16, 0.41))
    pts.append((0.08, 0.41))
    return pts


def _map(point, size):
    x = (MARK_OFFSET + MARK_SCALE * point[0]) * size
    y = (MARK_OFFSET + MARK_SCALE * point[1]) * size
    return (x, y)


def _round_stroke(draw, points, width, color, size):
    draw.line(
        [_map(p, size) for p in points],
        fill=color,
        width=max(1, round(width * MARK_SCALE * size)),
        joint="curve",
    )
    radius = width * MARK_SCALE * size / 2
    for p in points:
        x, y = _map(p, size)
        draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=color)


def render_icon(size: int) -> Image.Image:
    hi = size * SUPERSAMPLE
    image = Image.new("RGBA", (hi, hi), WHITE)
    draw = ImageDraw.Draw(image)

    draw.polygon([_map(p, hi) for p in _house_points()], fill=BRAND_ACCENT)

    bar_radius = 1.2 * MARK_SCALE * hi
    for x, y, w, h in [
        (0.27, 0.66, 0.10, 0.18),
        (0.44, 0.56, 0.10, 0.28),
        (0.61, 0.45, 0.10, 0.39),
    ]:
        box = (
            *(_map((x, y), hi)),
            *(_map((x + w, y + h), hi)),
        )
        draw.rounded_rectangle(box, radius=bar_radius, fill=BRAND_DARK)

    # Dark outline first so the white arrow stays visible on the white background.
    _round_stroke(draw, ARROW_POINTS, 0.135, BRAND_DARK, hi)
    draw.polygon([_map(p, hi) for p in ARROW_HEAD], fill=BRAND_DARK)
    _round_stroke(draw, ARROW_POINTS, 0.085, WHITE, hi)
    draw.polygon([_map(p, hi) for p in ARROW_HEAD], fill=WHITE)

    return image.resize((size, size), Image.Resampling.LANCZOS)


def write_svg(path: Path) -> None:
    house = (
        "M 50,8 L 92,41 L 84,41 L 84,89 Q 84,93 78,93 L 22,93 "
        "Q 16,93 16,89 L 16,41 L 8,41 Z"
    )
    arrow = " ".join(f"{x * 100:.2f},{y * 100:.2f}" for x, y in ARROW_POINTS)
    head = " ".join(f"{x * 100:.2f},{y * 100:.2f}" for x, y in ARROW_HEAD)
    bars = "\n".join(
        f'      <rect x="{x * 100:.2f}" y="{y * 100:.2f}" width="{w * 100:.2f}" '
        f'height="{h * 100:.2f}" rx="1.20"/>'
        for x, y, w, h in [
            (0.27, 0.66, 0.10, 0.18),
            (0.44, 0.56, 0.10, 0.28),
            (0.61, 0.45, 0.10, 0.39),
        ]
    )
    path.write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" width="100" height="100">\n'
        f'  <!-- Ikon aplikasi BangunTrack: logo BangunTrack di atas latar putih -->\n'
        f'  <rect width="100" height="100" fill="#FFFFFF"/>\n'
        f'  <g transform="translate({MARK_OFFSET * 100:.0f} {MARK_OFFSET * 100:.0f}) '
        f'scale({MARK_SCALE:.2f})">\n'
        f'    <path d="{house}" fill="#A3E635"/>\n'
        f'    <g fill="#122B22">\n{bars}\n    </g>\n'
        f'    <polyline points="{arrow}" fill="none" stroke="#122B22" stroke-width="13.5" '
        f'stroke-linecap="round" stroke-linejoin="round"/>\n'
        f'    <path d="M {head.split()[0]} L {head.split()[1]} L {head.split()[2]} Z" '
        f'fill="#122B22" stroke="#122B22" stroke-width="4" stroke-linejoin="round"/>\n'
        f'    <polyline points="{arrow}" fill="none" stroke="#FFFFFF" stroke-width="8.5" '
        f'stroke-linecap="round" stroke-linejoin="round"/>\n'
        f'    <path d="M {head.split()[0]} L {head.split()[1]} L {head.split()[2]} Z" '
        f'fill="#FFFFFF"/>\n'
        f'  </g>\n'
        f'</svg>\n',
        encoding="utf-8",
    )


def main() -> None:
    write_svg(ROOT / "assets" / "icons" / "banguntrack_launcher.svg")

    targets: list[tuple[Path, int]] = []

    # Android legacy launcher icons referenced by AndroidManifest (ic_launcher).
    for bucket, size in [
        ("mipmap-mdpi", 48),
        ("mipmap-hdpi", 72),
        ("mipmap-xhdpi", 96),
        ("mipmap-xxhdpi", 144),
        ("mipmap-xxxhdpi", 192),
    ]:
        targets.append((ROOT / "android" / "app" / "src" / "main" / "res" / bucket / "ic_launcher.png", size))

    # iOS AppIcon.appiconset entries.
    ios_dir = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    for filename, size in [
        ("Icon-App-20x20@1x.png", 20),
        ("Icon-App-20x20@2x.png", 40),
        ("Icon-App-20x20@3x.png", 60),
        ("Icon-App-29x29@1x.png", 29),
        ("Icon-App-29x29@2x.png", 58),
        ("Icon-App-29x29@3x.png", 87),
        ("Icon-App-40x40@1x.png", 40),
        ("Icon-App-40x40@2x.png", 80),
        ("Icon-App-40x40@3x.png", 120),
        ("Icon-App-60x60@2x.png", 120),
        ("Icon-App-60x60@3x.png", 180),
        ("Icon-App-76x76@1x.png", 76),
        ("Icon-App-76x76@2x.png", 152),
        ("Icon-App-83.5x83.5@2x.png", 167),
        ("Icon-App-1024x1024@1x.png", 1024),
    ]:
        targets.append((ios_dir / filename, size))

    # Web icons and favicon.
    web_icons = ROOT / "web" / "icons"
    for filename, size in [
        ("Icon-192.png", 192),
        ("Icon-512.png", 512),
        ("Icon-maskable-192.png", 192),
        ("Icon-maskable-512.png", 512),
    ]:
        targets.append((web_icons / filename, size))
    targets.append((ROOT / "web" / "favicon.png", 32))

    # macOS app icon set.
    macos_dir = ROOT / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    for size in [16, 32, 64, 128, 256, 512, 1024]:
        targets.append((macos_dir / f"app_icon_{size}.png", size))

    # Windows app icon (.ico containing multiple sizes).
    windows_ico = ROOT / "windows" / "runner" / "resources" / "app_icon.ico"

    cache: dict[int, Image.Image] = {}
    for path, size in targets:
        if size not in cache:
            cache[size] = render_icon(size)
        cache[size].save(path, format="PNG")
        print(f"wrote {path.relative_to(ROOT)} ({size}x{size})")

    ico_sizes = [16, 24, 32, 48, 64, 128, 256]
    ico_images = [render_icon(size) for size in ico_sizes]
    ico_images[-1].save(
        windows_ico,
        format="ICO",
        sizes=[(size, size) for size in ico_sizes],
        append_images=ico_images[:-1],
    )
    print(f"wrote {windows_ico.relative_to(ROOT)} (multi-size ICO)")


if __name__ == "__main__":
    main()
