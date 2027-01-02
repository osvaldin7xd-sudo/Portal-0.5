#!/usr/bin/env python3
"""Gera os modelos .glb em assets/models. Cada arquivo tem dois nós: LOD0 (detalhado) e
LOD1 (simplificado). O nome do material no .glb é trocado pelo material do jogo.
Unidades em metros, eixo Y para cima, frente em -Z."""
import json
import os
import struct
import numpy as np

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "models")


class Mesh:
    def __init__(self, detail):
        self.detail = detail  # True = LOD0
        self.parts = {}  # material -> (posições, normais, uvs, índices)

    def _add(self, material, pos, nor, idx):
        p = self.parts.setdefault(material, ([], [], [], []))
        base = len(p[0])
        for v, nv in zip(pos, nor):
            p[0].append(v)
            p[1].append(nv)
            a = int(np.argmax(np.abs(nv)))
            u, w = [(2, 1), (0, 2), (0, 1)][a]
            p[2].append((v[u], -v[w]))
        p[3].extend(base + i for i in idx)

    def box(self, material, center, size, radius=0.02, rot=None):
        """Caixa com cantos arredondados (no LOD1, caixa simples)."""
        h = np.array(size, float) / 2
        r = min(radius, float(h.min()) * 0.9) if self.detail else 0.0
        steps = 2
        axes = []
        for a in range(3):
            if r > 0:
                arc = [h[a] - r + r * np.tan(np.pi / 4 * i / steps) for i in range(steps + 1)]
                axes.append(np.array([-v for v in reversed(arc)] + arc))
            else:
                axes.append(np.array([-h[a], h[a]]))
        for a in range(3):
            b, c = (a + 1) % 3, (a + 2) % 3
            for side in (-1, 1):
                pos, nor, idx = [], [], []
                for vc in axes[c]:
                    for vb in axes[b]:
                        p = np.zeros(3)
                        p[a], p[b], p[c] = side * h[a], vb, vc
                        n = np.zeros(3)
                        n[a] = side
                        if r > 0:
                            core = np.clip(p, -(h - r), h - r)
                            n = (p - core) / np.linalg.norm(p - core)
                            p = core + n * r
                        pos.append(p)
                        nor.append(n)
                w = len(axes[b])
                for j in range(len(axes[c]) - 1):
                    for i in range(w - 1):
                        k = j * w + i
                        quad = [k, k + 1, k + w + 1, k, k + w + 1, k + w]
                        idx.extend(quad if side > 0 else quad[::-1])
                self._transform(material, pos, nor, idx, center, rot)

    def cylinder(self, material, center, radius, length, axis=1, top=None, segments=20, rot=None):
        segments = segments if self.detail else 7
        top = radius if top is None else top
        a, b, c = axis, (axis + 2) % 3, (axis + 1) % 3
        ring = [(np.cos(t), np.sin(t)) for t in np.linspace(0, 2 * np.pi, segments + 1)]
        pos, nor, idx = [], [], []
        for cos, sin in ring:
            for level, rad in ((-1, radius), (1, top)):
                p, n = np.zeros(3), np.zeros(3)
                p[a], p[b], p[c] = level * length / 2, cos * rad, sin * rad
                n[a], n[b], n[c] = (radius - top) / length, cos, sin
                pos.append(p)
                nor.append(n / np.linalg.norm(n))
        for i in range(segments):
            k = i * 2
            idx.extend([k, k + 2, k + 3, k, k + 3, k + 1])
        self._transform(material, pos, nor, idx, center, rot)
        for level, rad in ((-1, radius), (1, top)):
            pos, nor, idx = [], [], []
            n = np.zeros(3)
            n[a] = level
            middle = np.zeros(3)
            middle[a] = level * length / 2
            pos.append(middle)
            nor.append(n)
            for cos, sin in ring:
                p = middle.copy()
                p[b], p[c] = cos * rad, sin * rad
                pos.append(p)
                nor.append(n)
            for i in range(segments):
                tri = [0, i + 1, i + 2]
                idx.extend(tri)
            self._transform(material, pos, nor, idx, center, rot)

    def _transform(self, material, pos, nor, idx, center, rot):
        m = np.eye(3)
        if rot is not None:
            axis, angle = rot
            c, s = np.cos(angle), np.sin(angle)
            i, j = (axis + 1) % 3, (axis + 2) % 3
            m[i, i], m[i, j], m[j, i], m[j, j] = c, -s, s, c
        pos = [m @ p + np.array(center, float) for p in pos]
        nor = [m @ n for n in nor]
        # Garante que a frente (anti-horária, padrão glTF) concorde com a normal.
        fixed = []
        for t in range(0, len(idx), 3):
            i0, i1, i2 = idx[t:t + 3]
            face = np.cross(pos[i1] - pos[i0], pos[i2] - pos[i0])
            if np.dot(face, nor[i0] + nor[i1] + nor[i2]) < 0:
                i1, i2 = i2, i1
            fixed.extend((i0, i1, i2))
        self._add(material, pos, nor, fixed)

    def triangles(self):
        return sum(len(p[3]) for p in self.parts.values()) // 3


def write_glb(path, lods):
    blob = bytearray()
    gltf = {"asset": {"version": "2.0", "generator": "tools/generate_models.py"}, "scene": 0,
            "scenes": [{"nodes": list(range(len(lods)))}], "nodes": [], "meshes": [], "materials": [],
            "accessors": [], "bufferViews": []}
    names = []

    def accessor(array, component, kind, target, bounds=False):
        while len(blob) % 4:
            blob.append(0)
        data = array.tobytes()
        gltf["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data), "target": target})
        blob.extend(data)
        acc = {"bufferView": len(gltf["bufferViews"]) - 1, "componentType": component, "count": len(array), "type": kind}
        if bounds:
            acc["min"], acc["max"] = array.min(0).tolist(), array.max(0).tolist()
        gltf["accessors"].append(acc)
        return len(gltf["accessors"]) - 1

    for level, mesh in enumerate(lods):
        primitives = []
        for material, (pos, nor, uv, idx) in mesh.parts.items():
            if material not in names:
                names.append(material)
                gltf["materials"].append({"name": material})
            primitives.append({
                "attributes": {
                    "POSITION": accessor(np.array(pos, "<f4"), 5126, "VEC3", 34962, True),
                    "NORMAL": accessor(np.array(nor, "<f4"), 5126, "VEC3", 34962),
                    "TEXCOORD_0": accessor(np.array(uv, "<f4"), 5126, "VEC2", 34962)},
                "indices": accessor(np.array(idx, "<u2"), 5123, "SCALAR", 34963),
                "material": names.index(material)})
        gltf["meshes"].append({"name": f"LOD{level}", "primitives": primitives})
        gltf["nodes"].append({"name": f"LOD{level}", "mesh": level})
    while len(blob) % 4:
        blob.append(0)
    gltf["buffers"] = [{"byteLength": len(blob)}]
    text = json.dumps(gltf, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)))
        f.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
        f.write(struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))


MODELS = {}


def model(fn):
    MODELS[fn.__name__] = fn
    return fn


# ---------- Puzzle ----------

def cube_shell(m):
    m.box("metal_light", (0, 0, 0), (0.54, 0.54, 0.54), 0.04)
    for x in (-1, 1):
        for y in (-1, 1):
            for z in (-1, 1):
                m.box("metal_dark", (x * 0.23, y * 0.23, z * 0.23), (0.15, 0.15, 0.15), 0.045)


@model
def cube(m):
    cube_shell(m)
    for axis in range(3):
        for side in (-1, 1):
            c = [0, 0, 0]
            c[axis] = side * 0.272
            m.cylinder("metal_dark", c, 0.13, 0.02, axis)
            if m.detail:
                c[axis] = side * 0.284
                m.cylinder("paint_orange", c, 0.085, 0.014, axis)
                c[axis] = side * 0.292
                m.cylinder("metal_light", c, 0.04, 0.012, axis)


@model
def cube_prism(m):
    cube_shell(m)
    m.cylinder("metal_dark", (0, 0, -0.28), 0.16, 0.05, 2)
    m.cylinder("glow_red", (0, 0, -0.305), 0.1, 0.03, 2, top=0.1)
    m.box("glass", (0, 0.29, 0), (0.2, 0.1, 0.2), 0.03, rot=(1, np.pi / 4))
    for side in (-1, 1):
        m.box("paint_teal", (side * 0.272, 0, 0), (0.02, 0.06, 0.34), 0.008)


@model
def button(m):
    m.cylinder("metal_dark", (0, 0.015, 0), 0.75, 0.03, segments=28)
    m.cylinder("paint_orange", (0, 0.034, 0), 0.6, 0.012, segments=28)
    m.cylinder("metal_light", (0, 0.04, 0), 0.54, 0.012, segments=28)
    if m.detail:
        for i in range(8):
            t = i * np.pi / 4
            m.cylinder("metal_light", (np.cos(t) * 0.68, 0.034, np.sin(t) * 0.68), 0.028, 0.012, segments=8)


@model
def lever(m):
    m.cylinder("metal_dark", (0, 0.03, 0), 0.2, 0.06)
    m.cylinder("metal_light", (0, 0.5, 0), 0.055, 0.9)
    m.box("paint_teal", (0, 0.98, 0), (0.3, 0.16, 0.22), 0.035)
    m.cylinder("metal_dark", (0, 0.2, 0), 0.09, 0.1)


@model
def door(m):
    m.box("paint_orange", (0, 0, 0), (2.4, 3.0, 0.24), 0.02)
    for x in (-1.15, 1.15):
        m.box("metal_dark", (x, 0, 0), (0.14, 3.0, 0.3), 0.02)
    for y in (-1.42, 1.42):
        m.box("metal_dark", (0, y, 0), (2.4, 0.16, 0.3), 0.02)
    if m.detail:
        for z in (-0.135, 0.135):
            for y in (-0.8, 0.0, 0.8):
                m.box("metal_light", (0, y, z), (1.9, 0.09, 0.035), 0.012)
            m.box("metal_dark", (0, 0, z), (0.06, 2.6, 0.04), 0.012)


@model
def laser_emitter(m):
    m.box("metal_dark", (0, 0, 0.05), (0.34, 0.34, 0.22), 0.05)
    m.cylinder("metal_light", (0, 0, -0.08), 0.1, 0.1, 2)
    m.cylinder("glow_red", (0, 0, -0.14), 0.05, 0.03, 2)


@model
def receiver(m):
    m.box("metal_dark", (0, 0, -0.02), (2.0, 0.8, 0.26), 0.06)
    for y in (-0.28, 0.28):
        m.box("metal_light", (0, y, 0.13), (1.8, 0.09, 0.07), 0.02)
    for x in (-0.9, 0.9):
        m.box("metal_light", (x, 0, 0.13), (0.1, 0.5, 0.07), 0.02)


@model
def mirror(m):
    m.box("mirror", (0, 0, 0), (1.12, 1.12, 0.06), 0.005)
    for x in (-0.58, 0.58):
        m.box("paint_orange", (x, 0, 0), (0.07, 1.22, 0.1), 0.02)
    for y in (-0.58, 0.58):
        m.box("paint_orange", (0, y, 0), (1.22, 0.07, 0.1), 0.02)


@model
def sentinel(m):
    for i in range(3):
        t = i * 2 * np.pi / 3 + np.pi / 2
        x, z = np.cos(t), np.sin(t)
        m.box("metal_dark", (x * 0.2, 0.43, z * 0.2), (0.07, 0.95, 0.07), 0.025,
              rot=(0, -z * 0.35) if i == 0 else (2, x * 0.38))
        m.cylinder("plastic", (x * 0.34, 0.03, z * 0.34), 0.07, 0.06)
    m.cylinder("metal_light", (0, 0.9, 0), 0.12, 0.14)
    m.cylinder("paint_white", (0, 1.08, 0), 0.2, 0.22, top=0.31)
    m.cylinder("paint_white", (0, 1.32, 0), 0.31, 0.26, top=0.18)
    m.cylinder("metal_dark", (0, 1.2, -0.27), 0.13, 0.08, 2)
    m.cylinder("metal_dark", (0, 1.52, 0), 0.015, 0.2)


@model
def dispenser(m):
    m.cylinder("metal_dark", (0, 0.16, 0), 0.56, 0.1, segments=24)
    m.cylinder("paint_orange", (0, 0.04, 0), 0.5, 0.14, segments=24)
    m.cylinder("metal_light", (0, 3.6, 0), 0.22, 6.8)
    m.cylinder("plastic", (0, -0.05, 0), 0.42, 0.05, segments=24)


@model
def impulse_plate(m):
    m.box("metal_dark", (0, 0.015, 0), (1.5, 0.03, 1.5), 0.012)
    m.box("glow_blue", (0, 0.033, 0), (1.05, 0.01, 1.05), 0.003)
    m.box("metal_light", (0, 0.042, 0), (0.7, 0.012, 0.7), 0.004, rot=(1, np.pi / 4))


@model
def platform(m):  # 1 x 0.4 x 1, escalada no jogo
    m.box("paint_teal", (0, -0.03, 0), (0.98, 0.34, 0.98), 0.03)
    m.box("metal_light", (0, 0.165, 0), (1.0, 0.07, 1.0), 0.015)
    for x in (-0.46, 0.46):
        m.box("paint_orange", (x, 0.196, 0), (0.06, 0.012, 0.96), 0.003)


@model
def field_emitter(m):
    m.box("metal_dark", (0, 0, 0), (0.32, 0.32, 0.26), 0.07)
    m.cylinder("glow_cyan", (0, 0, -0.14), 0.11, 0.05, 2)


@model
def portal_device(m):
    m.box("shell", (0, 0, 0.02), (0.11, 0.1, 0.24), 0.04)
    m.cylinder("metal_dark", (0, 0.01, -0.14), 0.045, 0.1, 2)
    m.cylinder("metal_light", (0, 0.01, -0.2), 0.03, 0.04, 2)
    m.cylinder("glow_cyan", (0, 0.058, 0.0), 0.014, 0.16, 2)
    m.box("plastic", (0, -0.08, 0.09), (0.045, 0.1, 0.055), 0.018, rot=(0, -0.3))
    for side in (-1, 1):
        m.box("metal_dark", (side * 0.06, 0.01, -0.12), (0.016, 0.03, 0.17), 0.007)


# ---------- Objetos soltos ----------

@model
def chair(m):  # 0.5 x 0.9 x 0.5, origem no centro
    for x in (-0.2, 0.2):
        for z in (-0.2, 0.2):
            m.cylinder("metal_light", (x, -0.235, z), 0.022, 0.43, segments=10)
        m.cylinder("metal_light", (x, 0.2, 0.2), 0.022, 0.46, segments=10)
    m.box("fabric", (0, 0.01, 0), (0.48, 0.07, 0.47), 0.03)
    m.box("fabric", (0, 0.31, 0.215), (0.48, 0.26, 0.06), 0.028)


@model
def table(m):  # 1.4 x 0.75 x 0.7
    m.box("wood", (0, 0.35, 0), (1.4, 0.05, 0.7), 0.012)
    for x in (-0.64, 0.64):
        for z in (-0.29, 0.29):
            m.box("metal_dark", (x, -0.025, z), (0.05, 0.7, 0.05), 0.012)
        m.box("metal_dark", (x, 0.29, 0), (0.04, 0.06, 0.56), 0.01)
    m.box("metal_dark", (0, 0.29, 0.29), (1.24, 0.06, 0.04), 0.01)


@model
def monitor(m):  # 0.56 x 0.42 x 0.18
    m.box("plastic", (0, -0.2, 0), (0.22, 0.02, 0.18), 0.008)
    m.box("plastic", (0, -0.12, 0.03), (0.05, 0.16, 0.03), 0.01)
    m.box("plastic", (0, 0.04, 0), (0.56, 0.34, 0.045), 0.014)
    m.box("screen", (0, 0.04, -0.025), (0.52, 0.3, 0.006), 0.001)


@model
def keyboard(m):
    m.box("plastic", (0, -0.008, 0), (0.44, 0.022, 0.16), 0.008)
    if m.detail:
        for row in range(4):
            for col in range(11):
                m.box("paint_white", (-0.185 + col * 0.037, 0.008, -0.052 + row * 0.035), (0.029, 0.01, 0.028), 0.004)
    else:
        m.box("paint_white", (0, 0.006, 0), (0.4, 0.008, 0.13))


@model
def mug(m):
    m.cylinder("paint_red", (0, 0, 0), 0.04, 0.1, segments=14)
    m.cylinder("plastic", (0, 0.051, 0), 0.032, 0.003, segments=14)
    m.box("paint_red", (0.056, 0, 0), (0.014, 0.06, 0.014), 0.005)
    for y in (-0.028, 0.028):
        m.box("paint_red", (0.044, y, 0), (0.028, 0.012, 0.014), 0.004)


@model
def crate(m):  # 0.5
    m.box("wood", (0, 0, 0), (0.46, 0.46, 0.46), 0.008)
    for a in range(3):
        b, c = (a + 1) % 3, (a + 2) % 3
        for sb in (-0.225, 0.225):
            for sc in (-0.225, 0.225):
                p, s = [0, 0, 0], [0.05, 0.05, 0.05]
                p[b], p[c], s[a] = sb, sc, 0.5
                m.box("wood_dark", p, s, 0.01)


@model
def barrel(m):  # raio 0.29, altura 0.9
    m.cylinder("paint_teal", (0, 0, 0), 0.28, 0.88, segments=22)
    for y in (-0.43, -0.15, 0.15, 0.43):
        m.cylinder("metal_dark", (0, y, 0), 0.292, 0.035, segments=22)
    m.cylinder("metal_light", (0.12, 0.445, 0), 0.04, 0.012)


@model
def cabinet(m):  # 0.5 x 1.1 x 0.5
    m.box("paint_white", (0, 0, 0), (0.5, 1.1, 0.5), 0.015)
    for y in (-0.36, 0.0, 0.36):
        m.box("metal_light", (0, y, -0.255), (0.44, 0.32, 0.015), 0.006)
        m.box("metal_dark", (0, y + 0.09, -0.27), (0.16, 0.03, 0.025), 0.01)


# ---------- Cenário ----------

@model
def lamp(m):  # luminária de teto, origem no teto
    m.box("metal_dark", (0, -0.06, 0), (1.5, 0.12, 0.6), 0.04)
    for z in (-0.14, 0.14):
        m.box("glow_lamp", (0, -0.13, z), (1.35, 0.03, 0.18), 0.012)


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, build in MODELS.items():
        lods = []
        for detail in (True, False):
            mesh = Mesh(detail)
            build(mesh)
            lods.append(mesh)
        write_glb(f"{OUT}/{name}.glb", lods)
        print(f"{name:15s} LOD0 {lods[0].triangles():5d} tri   LOD1 {lods[1].triangles():4d} tri")


if __name__ == "__main__":
    main()
