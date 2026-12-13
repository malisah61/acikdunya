#!/usr/bin/env python3
"""3D'de kullanılan dokuların .import ayarlarını yazar: VRAM sıkıştırma + mipmap (telefonda az bellek, uzakta titreme yok).
Çalıştır: python3 araclar/doku_ice_aktar.py   (sonra godot --headless --import)"""
import glob
import os

KOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VRAM = ["assets/sehir/atlas_bina.png", "assets/sehir/maske_bina.png", "assets/sehir/zemin_atlas.png"] + \
    sorted(p[len(KOK) + 1:] for p in glob.glob(os.path.join(KOK, "assets/uretilen/doku_*.png")))
KAYIPSIZ_MIP = ["assets/sehir/isik_havuzu.png"] + sorted(p[len(KOK) + 1:] for p in glob.glob(os.path.join(KOK, "assets/cc0/*/*.png")))

SABLON = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode={mod}
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
"""
for liste, mod in ((VRAM, 2), (KAYIPSIZ_MIP, 0)):
    for p in liste:
        tam = os.path.join(KOK, p)
        if not os.path.exists(tam):
            continue
        with open(tam + ".import", "w") as f:
            f.write(SABLON.format(mod=mod))
        print("ayar:", p, "VRAM" if mod == 2 else "kayıpsız+mipmap")
