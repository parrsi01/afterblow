# topng.py <folder> <scale> [names...] : turn the preview .rgba files into enlarged PNGs
import sys, pathlib
import numpy as np
from PIL import Image
folder = pathlib.Path(sys.argv[1]); scale = int(sys.argv[2])
names = sys.argv[3:]
for f in folder.glob('*.rgba'):
    if names and f.stem not in names: continue
    raw = f.read_bytes(); nl = raw.index(b'\n')
    w, h = map(int, raw[:nl].split())
    a = np.frombuffer(raw[nl+1:], dtype=np.uint8).reshape(h, w, 4)
    img = Image.fromarray(a, 'RGBA').resize((w*scale, h*scale), Image.NEAREST)
    img.save(folder / (f.stem + '.png'))
    print(f.stem, w*scale, h*scale)
