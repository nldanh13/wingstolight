"""Xóa đường ráp trên da rồng: hai mảnh UV cạnh nhau lệch màu làm da có mảng tam giác sẫm hoặc nhạt.

Mỗi đỉnh của mỗi mảnh UV được cộng một lượng màu nhỏ sao cho hai bên đường ráp bằng nhau, còn trong lòng mảnh thì lượng ấy đổi
thật êm, nên nét vẽ giữ nguyên. Chỗ hai bên khác hẳn nhau (viền bụng, sừng, mắt) là ranh giới vẽ thật, gần như không bị kéo.
Chạy cuối cùng, sau blend_colors.py, chạy lại không hại gì.
Chạy: python tools/art/heal_seams.py DRG_026 [DRG_029 ...], bỏ trống là mọi loài.
"""
import io
import json
import struct
import sys

import numpy as np
from PIL import Image

import fit_lids
from deepen_skin import blur, spread
from fit_lids import DRAGONS, KINDS, WIDTH

APART = 34.0  # Lệch màu quá chừng này thì coi dần là ranh giới vẽ thật.
SMOOTH = 0.12  # Càng lớn, lượng bù càng trải rộng vào trong mảnh.
KEEP = 0.004  # Kéo lượng bù về 0 ở nơi xa đường ráp.
ROUNDS = 3
# Vài loài có tam giác bị tô nhầm màu tối ngay trong mảnh; mỗi hộp (x, y, z) chứa một chỗ, kèm độ sáng dưới mức nào là nhầm.
WRONG = {"DRG_029": (((0.345, 0.2, 0.1), (0.7, 0.5, 0.38), 112.0), ((-0.36, 0.25, 0.34), (-0.25, 0.37, 0.46), 100.0))}
NEAR = 0.035  # Lấy màu thay từ da quanh đó trong tầm này.
ALONG = (0.1, 0.3, 0.5, 0.7, 0.9)


def heal(name: str) -> None:
    path = DRAGONS / (name + ".glb")
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20 + size])
    data = bytearray(raw[28 + size:])

    def read(index: int) -> np.ndarray:
        item = doc["accessors"][index]
        start = doc["bufferViews"][item["bufferView"]].get("byteOffset", 0) + item.get("byteOffset", 0)
        return np.frombuffer(data, KINDS[item["componentType"]], item["count"] * WIDTH[item["type"]], start).reshape(-1, WIDTH[item["type"]])

    look = doc["materials"][0]["pbrMetallicRoughness"]
    picture = doc["images"][doc["textures"][look["baseColorTexture"]["index"]]["source"]]
    view = doc["bufferViews"][picture["bufferView"]]
    start = view.get("byteOffset", 0)
    paint = np.array(Image.open(io.BytesIO(bytes(data[start:start + view["byteLength"]]))).convert("RGB")).astype(np.float32)
    spots, uv, corners = fit_lids.body(doc, read, 0)
    place = np.round(spots * 2000).astype(int)
    _, first, knot = np.unique(np.column_stack((place, np.round(uv * 8192).astype(int))), axis=0, return_index=True, return_inverse=True)
    spot = np.unique(place, axis=0, return_inverse=True)[1].ravel()[first]
    knot = knot.ravel()
    faces = knot[corners]
    where, flat = spots[first], uv[first]
    lines = seams(spot, flat, faces, paint, where)
    before = gap(lines)
    for _ in range(ROUNDS):
        shift = level(lines, faces, where)
        added, used = spread(shift[knot].astype(np.float32), uv, corners, paint.shape[0])
        paint = np.clip(paint + added * used[:, :, None], 0, 255)
        lines = seams(spot, flat, faces, paint, where)
    if name in WRONG:
        for box in WRONG[name]:
            patch(paint, spots, uv, corners, *box)
    out = io.BytesIO()
    Image.fromarray(paint.round().astype(np.uint8)).save(out, "PNG")
    picture["mimeType"] = "image/png"
    fit_lids.write(path, doc, data, {picture["bufferView"]: out.getvalue()})
    print(name, "độ lệch ở đường ráp %.1f, còn %.1f" % (before, gap(lines)))


def seams(spot, flat, faces, paint, where):
    """Mỗi đường ráp: bốn đỉnh (a, b ở mảnh này, a, b ở mảnh kia), độ lệch màu và chiều dài."""
    size = paint.shape[0]
    found: dict[tuple[int, int], list] = {}
    for face in faces:
        middle = flat[face].mean(0)
        for k in range(3):
            a, b = face[k], face[(k + 1) % 3]
            if spot[a] > spot[b]:
                a, b = b, a
            line = np.array([flat[a] * (1 - s) + flat[b] * s for s in ALONG])
            line += (middle - line) * 0.12
            pixel = np.clip((line * size).astype(int), 0, size - 1)
            found.setdefault((spot[a], spot[b]), []).append((a, b, paint[pixel[:, 1], pixel[:, 0]].mean(0)))
    out = []
    for sides in found.values():
        if len(sides) == 2 and (sides[0][0] != sides[1][0] or sides[0][1] != sides[1][1]):
            (a, b, one), (c, d, two) = sides
            out.append((a, b, c, d, two - one, np.linalg.norm(where[a] - where[b])))
    return out


def patch(paint, spots, uv, corners, low, high, dark: float) -> None:
    """Tô lại các điểm tối nhầm bằng màu da lành gần nó nhất trên thân."""
    # Có chỗ hai tam giác dùng chung một mẩu ảnh; mẩu ấy phải tính cho tam giác nằm trong hộp, nên xếp nó lên trước.
    middle = spots[corners].mean(1)
    inside = (middle > low).all(1) & (middle < high).all(1)
    baked, used = spread(spots.astype(np.float32), uv, corners[np.argsort(~inside, kind="stable")], paint.shape[0])
    zone = used & (baked > low).all(2) & (baked < high).all(2)
    light = paint @ np.array((0.299, 0.587, 0.114), np.float32)
    wrong = zone & (light < dark)
    wrong = zone & (blur(wrong.astype(np.float32), used, 1.0) > 0.12)
    wide = used & ~wrong & (light >= dark) & (paint[:, :, 1] > paint[:, :, 0] + 8) & (baked > np.array(low) - NEAR * 2).all(2) & (baked < np.array(high) + NEAR * 2).all(2)
    points, colors = baked[wide], paint[wide]
    fresh = np.empty((int(wrong.sum()), 3), np.float32)
    for i, spot in enumerate(baked[wrong]):
        apart = ((points - spot) ** 2).sum(1)
        weight = np.exp(-apart / (2 * max(NEAR ** 2 / 9, apart.min())))
        fresh[i] = (colors * weight[:, None]).sum(0) / weight.sum()
    paint[wrong] = fresh


def level(lines, faces, where):
    """Lượng màu cộng vào từng đỉnh, giải một lần cho cả con (gradient liên hợp)."""
    count = len(where)
    a, b, c, d = (np.array([line[i] for line in lines]) for i in range(4))
    apart = np.array([line[4] for line in lines])
    weight = np.array([line[5] for line in lines]) / (1 + (np.linalg.norm(apart, axis=1) / APART) ** 4)
    size = np.linalg.norm(where[faces] - where[np.roll(faces, 1, 1)], axis=2)
    one = np.concatenate((a, b, faces.ravel()))
    two = np.concatenate((c, d, np.roll(faces, 1, 1).ravel()))
    stiff = np.concatenate((weight, weight, SMOOTH * size.ravel()))
    right = np.zeros((count, 3))
    for p, q in ((a, c), (b, d)):
        np.add.at(right, p, weight[:, None] * apart)
        np.add.at(right, q, -weight[:, None] * apart)
    keep = KEEP * size.mean()
    whole = np.bincount(one, stiff, count) + np.bincount(two, stiff, count) + keep

    def times(x: np.ndarray) -> np.ndarray:
        flow = stiff * (x[one] - x[two])
        return np.bincount(one, flow, count) - np.bincount(two, flow, count) + keep * x

    out = np.zeros((count, 3))
    for k in range(3):
        rest = right[:, k].copy()
        step = rest / whole
        power = rest @ step
        for _ in range(3000):
            pushed = times(step)
            reach = power / max(step @ pushed, 1e-30)
            out[:, k] += reach * step
            rest -= reach * pushed
            if np.abs(rest).max() < 1e-7 * max(np.abs(right[:, k]).max(), 1e-9):
                break
            eased = rest / whole
            fresh = rest @ eased
            step = eased + fresh / power * step
            power = fresh
    return out


def gap(lines) -> float:
    apart = np.array([np.linalg.norm(line[4]) for line in lines])
    length = np.array([line[5] for line in lines])
    near = apart < APART * 1.5
    return float((apart * length)[near].sum() / length[near].sum())


if __name__ == "__main__":
    for dragon in sys.argv[1:] or sorted(path.stem for path in DRAGONS.glob("DRG_*.glb")):
        heal(dragon)
