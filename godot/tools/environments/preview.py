"""Anteprima veloce di una mappa, senza Godot: python3 preview.py id [uscita.jpg]"""
import sys, json, numpy as np
from PIL import Image
R = __file__.rsplit('/tools/', 1)[0] + '/assets/environments'; i = sys.argv[1]
A, B = [np.asarray(Image.open(f'{R}/levels/{i}/{n}.webp')).astype(np.float32) / 255 for n in ('map_a', 'map_b')]
su = A[..., 0:1] > .5; p = (A[..., 1:2] ** 2) * 60; d = (A[..., 0:1] - .5) * 128; T = np.exp(-p * np.array([.32, .085, .05]))
fondo = np.array([.80, .76, .62]) * (1 - .55 * A[..., 3:]) ; mare = fondo * T + np.array([.05, .26, .38]) * (1 - T); mare += B[..., 3:] * .4
t = np.array([.42, .48, .27]) * np.ones_like(mare); s = np.clip((14 - d) / 5, 0, 1); t = t * (1 - s) + np.array([.86, .79, .64]) * s; t = t * (1 - A[..., 3:]) + np.array([.5, .5, .47]) * A[..., 3:]; t = t * (1 - B[..., 3:]) + np.array([.62, .54, .42]) * B[..., 3:]
t = t * (1 - A[..., 2:3]) + np.array([.16, .30, .13]) * A[..., 2:3]; n = B[..., :2] * 2 - 1; l = (n @ np.array([-.48, .58]) + np.sqrt(np.clip(1 - (n ** 2).sum(-1), 0, 1)) * .66) / .66; t = t * np.clip(l, .2, 1.5)[..., None] * B[..., 2:3] * 1.12
o = np.where(su, t, mare); im = Image.fromarray((np.clip(o, 0, 1) * 255).astype(np.uint8)); w = Image.new('RGB', (512 * 4, 1024)); [w.paste(im.crop((0, 4096 - 1024 * (k + 1), 512, 4096 - 1024 * k)), (512 * k, 0)) for k in range(4)]
w.save(sys.argv[2] if len(sys.argv) > 2 else f'/tmp/{i}.jpg', quality=88)
