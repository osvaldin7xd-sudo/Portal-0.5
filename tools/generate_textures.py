#!/usr/bin/env python3
"""Gera as texturas PBR (cor, normal, rugosidade) em assets/textures. Todas se repetem sem emenda."""
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
rng = np.random.default_rng(7)


def noise(n, scale, stretch=(1.0, 1.0)):
    """Ruído periódico: filtra ruído branco no domínio da frequência."""
    fy = np.fft.fftfreq(n)[:, None] * n * stretch[1]
    fx = np.fft.fftfreq(n)[None, :] * n * stretch[0]
    spectrum = np.fft.fft2(rng.standard_normal((n, n))) * np.exp(-(fx**2 + fy**2) / (2 * scale**2))
    out = np.real(np.fft.ifft2(spectrum))
    return (out - out.mean()) / (out.std() + 1e-9)


def fractal(n, base=4):
    return sum(noise(n, base * 2**i) / 2**i for i in range(5)) / 1.6


def seams(n, cells_x, cells_y, width, offset=False):
    """0 no meio do painel, 1 na junta."""
    y, x = np.mgrid[0:n, 0:n].astype(float)
    cw, ch = n / cells_x, n / cells_y
    if offset:
        x = x + (np.floor(y / ch) % 2) * cw / 2
    dx = np.minimum(x % cw, cw - x % cw)
    dy = np.minimum(y % ch, ch - y % ch)
    return np.clip(1.0 - np.minimum(dx, dy) / width, 0, 1)


def bolts(n, cells, inset, radius):
    y, x = np.mgrid[0:n, 0:n].astype(float)
    cell = n / cells
    u, v = x % cell, y % cell
    du = np.minimum(np.abs(u - inset), np.abs(u - (cell - inset)))
    dv = np.minimum(np.abs(v - inset), np.abs(v - (cell - inset)))
    return np.clip(1.0 - np.hypot(du, dv) / radius, 0, 1) ** 0.5


def save(name, color, height, rough, strength=2.0):
    n = height.shape[0]
    albedo = np.clip(color, 0, 255).astype(np.uint8)
    Image.fromarray(albedo, "RGB").save(f"{OUT}/{name}_albedo.png", optimize=True)
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    normal = np.dstack((-dx, dy, np.ones((n, n))))
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    Image.fromarray(((normal * 0.5 + 0.5) * 255).astype(np.uint8), "RGB").save(f"{OUT}/{name}_normal.png", optimize=True)
    Image.fromarray((np.clip(rough, 0, 1) * 255).astype(np.uint8), "L").save(f"{OUT}/{name}_rough.png", optimize=True)
    write_import(f"{name}_albedo")
    write_import(f"{name}_normal", True)
    write_import(f"{name}_rough")


def write_import(name, normal=False):
    """Configuração de importação: compressão para celular (ETC2/ASTC) e mipmaps."""
    path = f"{OUT}/{name}.png.import"
    if os.path.exists(path):
        return
    with open(path, "w") as f:
        f.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
                f'compress/mode=2\nmipmaps/generate=true\ncompress/normal_map={1 if normal else 2}\n'
                'detect_3d/compress_to=0\n')


def tint(base, variation):
    return np.array(base, float)[None, None, :] + variation[:, :, None]


def main():
    os.makedirs(OUT, exist_ok=True)
    n = 512
    # Concreto com poros e manchas.
    grain, blot = fractal(n, 24), fractal(n, 3)
    pores = np.clip(noise(n, 90) - 2.1, 0, 1)
    save("concrete", tint((142, 142, 138), grain * 7 + blot * 9 - pores * 45), grain * 0.15 - pores * 1.5, 0.85 + grain * 0.04)
    # Piso: placas de 1 m (2 x 2 por textura) com rejunte e desgaste.
    joint = seams(n, 2, 2, 5)
    wear = np.clip(fractal(n, 5), -2, 2)
    save("floor", tint((104, 106, 110), fractal(n, 30) * 6 + wear * 9 - joint * 48), -joint * 3 + grain * 0.12, 0.62 + wear * 0.1 + joint * 0.3)
    # Parede: painéis metálicos pintados com juntas e parafusos.
    joint, screw = seams(n, 2, 2, 4), bolts(n, 2, 22, 7)
    streak = noise(n, 40, (1.0, 9.0))
    save("wall", tint((92, 104, 122), fractal(n, 4) * 7 + streak * 2.5 - joint * 45 + screw * 40), -joint * 3 + screw * 2.5 + grain * 0.05,
         0.48 + fractal(n, 8) * 0.07 + joint * 0.3 - screw * 0.15)
    # Painel claro, que aceita fendas: placas brancas foscas.
    joint = seams(n, 2, 2, 3)
    save("portal_panel", tint((218, 219, 214), fractal(n, 6) * 5 + fractal(n, 40) * 2.5 - joint * 55), -joint * 2 + grain * 0.07,
         0.78 + grain * 0.03)
    # Teto: placas acústicas perfuradas.
    y, x = np.mgrid[0:n, 0:n]
    holes = ((x % 32 - 16) ** 2 + (y % 32 - 16) ** 2 < 12).astype(float)
    joint = seams(n, 2, 2, 5)
    save("ceiling", tint((132, 136, 142), grain * 4 - holes * 50 - joint * 40), -holes - joint * 2, 0.9 + grain * 0.02)
    n = 256
    # Metal escovado.
    brush = noise(n, 60, (9.0, 1.0))
    save("metal", tint((168, 172, 178), brush * 9 + fractal(n, 4) * 6), brush * 0.12, 0.34 + brush * 0.05 + fractal(n, 6) * 0.06)
    # Tinta com textura de "casca de laranja" (recebe a cor no material).
    peel = noise(n, 38)
    chips = np.clip(noise(n, 16) - 2.3, 0, 1)
    save("paint", tint((228, 228, 228), peel * 3 + fractal(n, 5) * 6 - chips * 90), peel * 0.18 - chips, 0.45 + peel * 0.03 + chips * 0.3)
    # Madeira: veios longos.
    warp = noise(n, 3) * 0.9
    y, x = np.mgrid[0:n, 0:n]
    rings = np.sin((y / n * 14 + warp * 0.35) * 2 * np.pi)
    fiber = noise(n, 50, (10.0, 1.0))
    wood = np.array((150, 104, 66), float)[None, None, :] + (rings * 14 + fiber * 9)[:, :, None] * np.array((1.0, 0.75, 0.5))
    save("wood", wood, fiber * 0.18 + rings * 0.15, 0.55 + fiber * 0.05)
    # Tecido trançado.
    y, x = np.mgrid[0:n, 0:n]
    weave = np.sin(x * np.pi / 3) * np.sin(y * np.pi / 3)
    save("fabric", tint((66, 82, 104), weave * 13 + grain[:n, :n] * 6), weave * 0.7, np.full((n, n), 0.95))
    # Plástico granulado.
    fine = noise(n, 70)
    save("plastic", tint((48, 50, 55), fine * 3), fine * 0.15, 0.5 + fine * 0.04)
    # Tela de monitor: linhas de "texto" verdes e um gráfico.
    screen = np.zeros((n, n, 3)) + np.array((8, 24, 28))
    for row in range(18, 150, 14):
        col = 16
        while col < 220:
            w = int(rng.integers(8, 34))
            screen[row:row + 6, col:min(col + w, 240)] = (70, 220, 170)
            col += w + 8
            if rng.random() < 0.18:
                break
    wave = (200 + 22 * np.sin(np.arange(16, 240) / 13.0) + noise(n, 30)[0, 16:240] * 5).astype(int)
    for i, h in enumerate(wave):
        screen[h - 1:h + 2, 16 + i] = (90, 190, 255)
    screen[::3] *= 0.75
    save("screen", screen, np.zeros((n, n)), np.full((n, n), 0.15))


if __name__ == "__main__":
    main()
    print("texturas em", os.path.normpath(OUT))
