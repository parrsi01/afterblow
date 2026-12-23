"""Turns a render into pixel art: hard edges, a dark line round every form, few colours."""
import numpy as np


def to_srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)


def shifted(a, dx, dy, fill=0):
    out = np.full_like(a, fill)
    h, w = a.shape[:2]
    ys, yd = (slice(0, h - dy), slice(dy, h)) if dy >= 0 else (slice(-dy, h), slice(0, h + dy))
    xs, xd = (slice(0, w - dx), slice(dx, w)) if dx >= 0 else (slice(-dx, w), slice(0, w + dx))
    out[yd, xd] = a[ys, xs]
    return out


AROUND = ((1, 0), (-1, 0), (0, 1), (0, -1))


def grade(rgb, contrast=1.06, saturation=1.12, lift=0.0):
    """A little more punch, in display colours."""
    grey = rgb @ np.array([0.299, 0.587, 0.114])
    rgb = grey[..., None] + (rgb - grey[..., None]) * saturation
    return np.clip((rgb - 0.5) * contrast + 0.5 + lift, 0, 1)


def flatten(passes, name="Combined"):
    """Straight colours in display space and coverage, from a premultiplied render."""
    c = passes[name]
    a = c[..., 3]
    return to_srgb(c[..., :3] / np.maximum(a, 1e-4)[..., None]), a


def recolored(passes):
    """The same picture in the second colour set: light stays, the surface colours change."""
    c = passes["Combined"]
    own, alt = passes["own"][..., :3], passes["alt"][..., :3]
    a = np.maximum(c[..., 3:], 1e-4)
    light = c[..., :3] / np.maximum(own, 0.02 * a)
    change = np.abs(own - alt).max(-1, keepdims=True) / a
    grey = c[..., :3].max(-1, keepdims=True) - (own * light).max(-1, keepdims=True)
    # White highlights on a coloured surface belong to the light, not to the cloth.
    white = np.clip(c[..., :3].min(-1, keepdims=True) - own.min(-1, keepdims=True) * 1.6, 0, None)
    body = np.clip(c[..., :3] - white, 0, None)
    shade = body.sum(-1, keepdims=True) / np.maximum(own.sum(-1, keepdims=True), 0.02 * a)
    other = alt * shade + white
    t = np.clip(change * 12, 0, 1)
    rgb = c[..., :3] * (1 - t) + other * t
    return to_srgb(rgb / a)


def lines(rgb, alpha, depth, near=1.6, inner=0.5, line=(0.075, 0.045, 0.12), keep=0.30, cut=0.5):
    """Hard edges, inner lines where one part passes in front of another, and an outline."""
    solid = alpha > cut
    d = np.where(solid, depth, 1e6)
    behind = np.zeros(solid.shape, bool)
    for dx, dy in AROUND:
        # A real step in depth, not a surface that merely slopes away.
        beside, beyond, before = shifted(d, dx, dy, 1e6), shifted(d, 2 * dx, 2 * dy, 1e6), shifted(d, -dx, -dy, 1e6)
        slope = np.maximum(np.where(before < 1e5, np.abs(before - d), 0), np.where(beyond < 1e5, np.abs(beside - beyond), 0))
        behind |= solid & (beside < d - near - np.minimum(slope * 1.5, 6))
    out = np.zeros((*solid.shape, 4), np.float32)
    dark = np.array(line)
    shaded = rgb * inner + dark * (1 - inner) * 0.5
    out[..., :3] = np.where(behind[..., None], shaded, rgb)
    out[..., 3] = solid
    # Outline: every empty pixel that touches the figure, tinted by what it touches.
    total, count = np.zeros_like(rgb), np.zeros(solid.shape)
    for dx, dy in AROUND:
        s = shifted(solid, dx, dy, False)
        c = shifted(rgb, dx, dy, 0)
        total += c * s[..., None]
        count += s
    edge = ~solid & (count > 0)
    tint = total / np.maximum(count, 1)[..., None]
    out[edge, :3] = (tint * keep * 0.55 + dark * (1 - keep))[edge]
    out[edge, 3] = 1
    return out
