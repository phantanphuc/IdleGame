"""Build the demo combat atlas offline. Requires Pillow, NumPy, and OpenCV."""

from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ASSETS = Path(__file__).resolve().parents[1] / "assets" / "prototype"
CELL = (128, 112)
PIVOT = (64, 95)
STEPS = 3
GRID_X, GRID_Y = np.meshgrid(
    np.arange(CELL[0], dtype=np.float32), np.arange(CELL[1], dtype=np.float32)
)


def load(name):
    with Image.open(ASSETS / name) as image:
        return image.convert("RGBA")


def place(image, box, pivot, source_extent):
    crop = image.crop(box)
    scale = 62 / source_extent
    sprite = crop.resize(
        (round(crop.width * scale), round(crop.height * scale)), Image.Resampling.LANCZOS
    )
    x = round(PIVOT[0] - (pivot[0] - box[0]) * scale)
    y = round(PIVOT[1] - (pivot[1] - box[1]) * scale)
    cell = Image.new("RGBA", CELL)
    cell.paste(sprite, (x, y))
    return cell


def regular(image, cols, rows, row, frames, foot):
    width, height = image.width / cols, image.height / rows
    top = round(row * height)
    return [
        place(
            image,
            (round(i * width), top, round((i + 1) * width), round((row + 1) * height)),
            ((i + 0.5) * width, top + foot),
            height,
        )
        for i in frames
    ]


def irregular(image, xs, ys, row, frames, foot, extent, pivots=None):
    return [
        place(
            image,
            (xs[i], ys[row], xs[i + 1], ys[row + 1]),
            (pivots[i] if pivots else (xs[i] + xs[i + 1]) / 2, foot),
            extent,
        )
        for i in frames
    ]


def premultiplied(image):
    rgba = np.asarray(image, dtype=np.float32) / 255
    rgba[:, :, :3] *= rgba[:, :, 3:4]
    return rgba


def luminance(rgba):
    gray = cv2.cvtColor(rgba[:, :, :3], cv2.COLOR_RGB2GRAY)
    return np.uint8(np.clip(gray * 0.72 + rgba[:, :, 3] * 0.28, 0, 1) * 255)


def warp(rgba, flow, distance):
    return cv2.remap(
        rgba, GRID_X - flow[:, :, 0] * distance, GRID_Y - flow[:, :, 1] * distance,
        cv2.INTER_NEAREST, borderMode=cv2.BORDER_CONSTANT,
    )


def inbetweens(left, right):
    a, b = premultiplied(left), premultiplied(right)
    a_gray, b_gray = luminance(a), luminance(b)
    flow = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM)
    forward = flow.calc(a_gray, b_gray, None)
    reverse = flow.calc(b_gray, a_gray, None)
    for step in range(1, STEPS):
        t = step / STEPS
        wa, wb = warp(a, forward, t), warp(b, reverse, 1 - t)
        alpha_a, alpha_b = wa[:, :, 3:4], wb[:, :, 3:4]
        alpha = alpha_a * (1 - t) + alpha_b * t
        # Sharpen the silhouette so unmatched motion cannot leave a faint second pose.
        # Use the better supported warp's color rather than averaging crisp pixel edges.
        color_a = alpha_a * (1 - t) >= alpha_b * t
        source = np.where(color_a, wa, wb)
        strength = source[:, :, 3:4]
        rgb = np.divide(source[:, :, :3], strength, out=np.zeros_like(source[:, :, :3]), where=strength > 0)
        silhouette = np.clip((alpha - 0.28) * 2.15, 0, 1)
        yield Image.fromarray(np.uint8(np.concatenate((rgb, silhouette), axis=2) * 255 + 0.5))


def expand(poses, loop):
    frames = []
    for left, right in zip(poses, poses[1:] + (poses[:1] if loop else [])):
        frames.append(left)
        frames.extend(inbetweens(left, right))
    if not loop:
        frames.append(poses[-1])
    return frames


def clips():
    hero_run = load("hero-run-draft.png")
    hero_attack = load("hero-attacks-draft.png")
    hero_fall = load("hero-defeat.png")
    reserve = load("reserve-hero-motion.png")
    enemy_run = load("enemy-run.png")
    enemy_attack = load("enemy-motion-draft.png")
    enemy_fall = load("enemy-defeat.png")
    runs, attacks, falls = [], [], []
    for row in range(5):
        runs.append(regular(hero_run, 5, 5, row, range(5), [231, 218, 212, 203, 196][row]))
        attacks.append(regular(hero_attack, 5, 5, row, range(5), [222, 220, 213, 205, 196][row]))
        falls.append(irregular(
            hero_fall, [0, 324, [645, 650, 636, 642, 631][row], 971],
            [0, 324, 648, 955, 1265, 1619], row, range(3),
            [302, 614, 920, 1236, 1536][row], 324, [162, 486, 809],
        ))
    for hero in range(2):
        row = hero * 2
        foot = [230, 217][hero]
        runs.append(regular(reserve, 6, 4, row, range(6), [237, 223][hero]))
        attacks.append(regular(reserve, 6, 4, row + 1, [0, 1, 2, 0], foot))
        falls.append(regular(reserve, 6, 4, row + 1, [3, 4, 5], foot))
    for row in range(4):
        runs.append(irregular(
            enemy_run, list(range(0, 1537, 256)), [0, 245, 500, 740, 1024],
            row, range(6), [207, 466, 706, 980][row], 256,
        ))
        attacks.append(irregular(
            enemy_attack, [0, 384, 768, 1152, 1536], [0, 245, 500, 730, 1024],
            row, [0, 2, 3, 0], [215, 473, 706, 982][row], 256,
        ))
        falls.append(irregular(
            enemy_fall, [0, 420, 840, 1330], [0, 280, 565, 825, 1182],
            row, range(3), [258, 548, 805, 1140][row],
            312 if row == 3 else 304, [215, 635, 1070],
        ))
    return runs, attacks, falls


def main():
    cv2.setNumThreads(1)
    groups = clips()
    atlas = Image.new("RGBA", (CELL[0] * 18, CELL[1] * 33))
    for group, clips_in_group in enumerate(groups):
        for unit, poses in enumerate(clips_in_group):
            row = group * 11 + unit
            frames = expand(poses, loop=group == 0)
            for column, frame in enumerate(frames):
                bounds = frame.getchannel("A").getbbox()
                if (not bounds or min(bounds[:2]) <= 0 or
                        bounds[2] >= CELL[0] or bounds[3] >= CELL[1]):
                    raise ValueError(f"Frame {row},{column} is empty or reaches its cell edge")
                atlas.paste(frame, (column * CELL[0], row * CELL[1]))
    atlas.save(ASSETS / "combat-motion.webp", lossless=True, method=5)


if __name__ == "__main__":
    main()
