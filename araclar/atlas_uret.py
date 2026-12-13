#!/usr/bin/env python3
"""Açık Dünya — şehir dokularını koddan üretir (telifsiz, projeye ait).

Çıktılar (assets/sehir/):
  atlas_bina.png   2048x2048 cephe atlası: pencereler, cumba, kapılar, 16 dükkân vitrini,
                   24 tabela, tente, kiremit, düz dam, süs/ahşap/metal parçaları
  maske_bina.png   aynı yerleşim; R = binanın duvar rengiyle boyanır, G = gece yanar (cam/vitrin),
                   B = ikinci renk (panjur, tente, kapı) ile boyanır
  doku_arnavut.png Arnavut kaldırımı (dikişsiz), doku_tas_kaldirim.png kaldırım taşı (dikişsiz),
  isik_havuzu.png  gece lamba altındaki ışık lekesi
  betikler/sehir/atlas_harita.gd  karoların UV dikdörtgenleri (GDScript sabiti)

Çalıştır:  python3 araclar/atlas_uret.py
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

KOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CIKTI = os.path.join(KOK, "assets", "sehir")
YAZI_TIPI = "/usr/share/fonts/truetype/google-fonts/ofl/bitter/Bitter[wght].ttf"
YAZI_TIPI2 = "/usr/share/fonts/truetype/google-fonts/ofl/archivoblack/ArchivoBlack-Regular.ttf"

K = 2                      # çizim ölçeği (2x çizilip küçültülür → kenar yumuşatma)
ATLAS = 2048
HUCRE = 256
S = HUCRE * K              # çalışma ölçeğinde hücre boyu (512)

rnd = random.Random(61)

renk = Image.new("RGB", (ATLAS * K, ATLAS * K), (0, 0, 0))
maske = Image.new("RGB", (ATLAS * K, ATLAS * K), (0, 0, 0))
cr = ImageDraw.Draw(renk)
cm = ImageDraw.Draw(maske)
KAROLAR = {}


def karo_kaydet(ad, x, y, w, h):
    """x,y,w,h son atlas pikselinde."""
    KAROLAR[ad] = (x, y, w, h)


# ---------------------------------------------------------------- yardımcılar
def kutu(d, x0, y0, x1, y1, c):
    d.rectangle([min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1)], fill=c)


def sinir(d, x0, y0, x1, y1, c, w):
    d.rectangle([x0, y0, x1, y1], outline=c, width=w)


def m_kutu(x0, y0, x1, y1, r=0, g=0, b=0):
    cm.rectangle([min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1)], fill=(r, g, b))


def golge_serit(x0, y0, x1, y1, guc=0.25):
    """Aşağı doğru kararan yumuşak gölge (renk görüntüsünde çarpma)."""
    h = max(1, y1 - y0)
    bolge = renk.crop((x0, y0, x1, y1))
    a = np.asarray(bolge).astype(np.float32)
    t = np.linspace(1.0 - guc, 1.0, h, dtype=np.float32)[:, None, None]
    a = (a * t).clip(0, 255).astype(np.uint8)
    renk.paste(Image.fromarray(a), (x0, y0))


def gurultu(x0, y0, x1, y1, guc=6, olcek=1):
    bolge = renk.crop((x0, y0, x1, y1))
    a = np.asarray(bolge).astype(np.int16)
    h, w = a.shape[:2]
    n = np.random.default_rng(x0 * 7 + y0).integers(-guc, guc + 1, size=(h // olcek + 1, w // olcek + 1, 1))
    n = np.repeat(np.repeat(n, olcek, 0), olcek, 1)[:h, :w]
    a = (a + n).clip(0, 255).astype(np.uint8)
    renk.paste(Image.fromarray(a), (x0, y0))


def siva(x0, y0, x1, y1, taban=(226, 220, 210)):
    """Boyanabilir sıva: açık gri-krem, hafif doku. Maske R=255."""
    kutu(cr, x0, y0, x1, y1, taban)
    gurultu(x0, y0, x1, y1, 5, 2)
    m_kutu(x0, y0, x1, y1, r=255)


SUS = (250, 247, 238)          # beyaz-krem süsleme
SUS_GOLGE = (205, 196, 182)
CAM_UST = (64, 86, 110)
CAM_ALT = (36, 50, 68)


def sus_kutu(x0, y0, x1, y1, golge=True):
    kutu(cr, x0, y0, x1, y1, SUS)
    m_kutu(x0, y0, x1, y1)
    # alt kenarda ince gölge, üst kenarda ışık
    kutu(cr, x0, y1 - max(2, (y1 - y0) // 6), x1, y1, SUS_GOLGE)
    kutu(cr, x0, y0, x1, y0 + max(1, (y1 - y0) // 10), (255, 255, 252))
    if golge:
        golge_serit(x0, y1 + 1, x1, min(y1 + 14, renk.height - 1), 0.30)


def cam(x0, y0, x1, y1, perde=None, isik=True, ayna=True):
    """Pencere camı: degrade, yansıma, isteğe bağlı perde. Maske G=255 (gece yanar)."""
    h = max(1, y1 - y0)
    for i in range(h):
        t = i / h
        c = tuple(int(CAM_UST[k] * (1 - t) + CAM_ALT[k] * t) for k in range(3))
        cr.line([x0, y0 + i, x1, y0 + i], fill=c)
    if perde:
        pw = (x1 - x0) // 4
        for (a, b) in ((x0, x0 + pw), (x1 - pw, x1)):
            kutu(cr, a, y0, b, y1, perde)
            for k in range(a + 6, b, 12):
                cr.line([k, y0, k, y1], fill=tuple(max(0, v - 18) for v in perde), width=2)
        # tül
        tul = tuple(min(255, v + 10) for v in (215, 215, 210))
        bolge = renk.crop((x0 + pw, y0, x1 - pw, y1))
        a = np.asarray(bolge).astype(np.float32)
        a = a * 0.55 + np.array(tul, np.float32) * 0.45
        renk.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (x0 + pw, y0))
    if ayna:
        # çapraz yansıma şeridi
        poly = [(x0 + (x1 - x0) * 0.15, y0), (x0 + (x1 - x0) * 0.42, y0), (x0 + (x1 - x0) * 0.05, y1), (x0 - (x1 - x0) * 0.2, y1)]
        katman = Image.new("L", renk.size, 0)
        ImageDraw.Draw(katman).polygon(poly, fill=60)
        katman = katman.crop((x0, y0, x1, y1))
        bolge = renk.crop((x0, y0, x1, y1))
        beyaz = Image.new("RGB", bolge.size, (190, 215, 235))
        renk.paste(Image.composite(beyaz, bolge, katman), (x0, y0))
    m_kutu(x0, y0, x1, y1, g=255 if isik else 0)


def kayitli_cizim(fonk):
    return fonk


def hucre(col, row):
    return col * S, row * S


# ---------------------------------------------------------------- pencere karoları
def pencere_cercevesi(x0, y0, x1, y1, kalinlik=16, kayit=True):
    sus_kutu(x0 - kalinlik, y0 - kalinlik, x1 + kalinlik, y0, golge=False)
    sus_kutu(x0 - kalinlik, y0, x0, y1)
    sus_kutu(x1, y0, x1 + kalinlik, y1)
    # kayıt (ara kayıt) çıtaları
    if kayit:
        mx = (x0 + x1) // 2
        kutu(cr, mx - 4, y0, mx + 4, y1, SUS)
        m_kutu(mx - 4, y0, mx + 4, y1)
        my = y0 + (y1 - y0) // 3
        kutu(cr, x0, my - 4, x1, my + 4, SUS)
        m_kutu(x0, my - 4, x1, my + 4)


def denizlik(x0, x1, y, cikinti=14):
    sus_kutu(x0 - cikinti, y, x1 + cikinti, y + 18)
    # konsollar
    for bx in (x0 + 4, x1 - 22):
        kutu(cr, bx, y + 18, bx + 18, y + 34, SUS_GOLGE)
        m_kutu(bx, y + 18, bx + 18, y + 34)


def panjur(x0, y0, x1, y1):
    """Ahşap panjur; ikinci renkle boyanır (maske B)."""
    kutu(cr, x0, y0, x1, y1, (225, 225, 220))
    sinir(cr, x0, y0, x1, y1, (150, 150, 145), 4)
    for y in range(y0 + 12, y1 - 6, 14):
        cr.line([x0 + 6, y, x1 - 6, y], fill=(170, 170, 165), width=4)
        cr.line([x0 + 6, y + 4, x1 - 6, y + 4], fill=(245, 245, 240), width=2)
    m_kutu(x0, y0, x1, y1, b=255)


def ucgen_alinlik(x0, x1, y_alt, yukseklik):
    mx = (x0 + x1) / 2
    cr.polygon([(x0, y_alt), (x1, y_alt), (mx, y_alt - yukseklik)], fill=SUS)
    cm.polygon([(x0, y_alt), (x1, y_alt), (mx, y_alt - yukseklik)], fill=(0, 0, 0))
    ic = 14
    cr.polygon([(x0 + ic * 2, y_alt - 6), (x1 - ic * 2, y_alt - 6), (mx, y_alt - yukseklik + ic)], fill=(232, 226, 214))
    kutu(cr, x0 - 6, y_alt - 4, x1 + 6, y_alt + 10, SUS)
    m_kutu(x0 - 6, y_alt - 4, x1 + 6, y_alt + 10)
    golge_serit(int(x0), y_alt + 11, int(x1), y_alt + 24, 0.25)


def pencere_a(col, row, perde=(220, 205, 180)):
    """Panjurlu, üçgen alınlıklı klasik pencere."""
    X, Y = hucre(col, row)
    siva(X, Y, X + S, Y + S)
    x0, x1 = X + 150, X + 362
    y0, y1 = Y + 140, Y + 392
    cam(x0, y0, x1, y1, perde)
    pencere_cercevesi(x0, y0, x1, y1)
    panjur(x0 - 92, y0 - 8, x0 - 18, y1 + 4)
    panjur(x1 + 18, y0 - 8, x1 + 92, y1 + 4)
    denizlik(x0 - 16, x1 + 16, y1)
    ucgen_alinlik(x0 - 40, x1 + 40, y0 - 18, 72)


def pencere_b(col, row, perde=(235, 230, 220)):
    """Kemerli Osmanlı penceresi, kilit taşı."""
    X, Y = hucre(col, row)
    siva(X, Y, X + S, Y + S)
    x0, x1 = X + 160, X + 352
    y0, y1 = Y + 150, Y + 392
    r = (x1 - x0) // 2
    mx = (x0 + x1) // 2
    # kemer çerçevesi
    cr.pieslice([x0 - 22, y0 - r - 22, x1 + 22, y0 + r + 22], 180, 360, fill=SUS)
    cm.pieslice([x0 - 22, y0 - r - 22, x1 + 22, y0 + r + 22], 180, 360, fill=(0, 0, 0))
    kutu(cr, x0 - 22, y0, x1 + 22, y1, SUS)
    m_kutu(x0 - 22, y0, x1 + 22, y1)
    # cam (dikdörtgen + yarım daire)
    cam(x0, y0, x1, y1, perde)
    katman = Image.new("L", renk.size, 0)
    ImageDraw.Draw(katman).pieslice([x0, y0 - r, x1, y0 + r], 180, 360, fill=255)
    cam_ust = Image.new("RGB", renk.size, CAM_UST)
    renk.paste(cam_ust, (0, 0), katman)
    cm.pieslice([x0, y0 - r, x1, y0 + r], 180, 360, fill=(0, 255, 0))
    # kemer içi ışın çıtaları
    for a in range(200, 360, 40):
        ax = mx + math.cos(math.radians(a)) * r
        ay = y0 + math.sin(math.radians(a)) * r
        cr.line([mx, y0, ax, ay], fill=SUS, width=6)
    kutu(cr, x0, y0 - 4, x1, y0 + 4, SUS)
    kutu(cr, mx - 4, y0, mx + 4, y1, SUS)
    # kilit taşı
    cr.polygon([(mx - 20, y0 - r - 26), (mx + 20, y0 - r - 26), (mx + 13, y0 - r + 10), (mx - 13, y0 - r + 10)], fill=(255, 252, 245))
    denizlik(x0 - 26, x1 + 26, y1)


def pencere_c(col, row):
    """İkiz pencere, ortak çerçeve ve yatay korniş."""
    X, Y = hucre(col, row)
    siva(X, Y, X + S, Y + S)
    for i, (x0, x1) in enumerate(((X + 110, X + 240), (X + 272, X + 402))):
        cam(x0, Y + 150, x1, Y + 392, [(225, 215, 195), (200, 120, 110)][i % 2])
        pencere_cercevesi(x0, Y + 150, x1, Y + 392, 14)
    sus_kutu(X + 84, Y + 108, X + 428, Y + 136)
    denizlik(X + 96, X + 416, Y + 392)


def demir_korkuluk(x0, y0, x1, y1):
    kutu(cr, x0, y0, x1, y0 + 8, (40, 40, 44))
    kutu(cr, x0, y1 - 8, x1, y1, (40, 40, 44))
    for x in range(x0 + 8, x1 - 4, 22):
        cr.line([x, y0, x, y1], fill=(45, 45, 50), width=5)
    for x in range(x0 + 19, x1 - 10, 44):
        cr.ellipse([x - 10, (y0 + y1) // 2 - 12, x + 10, (y0 + y1) // 2 + 12], outline=(45, 45, 50), width=4)
    m_kutu(x0, y0, x1, y1)


def pencere_d(col, row):
    """Fransız balkonlu boy penceresi (demir korkuluk)."""
    X, Y = hucre(col, row)
    siva(X, Y, X + S, Y + S)
    x0, x1 = X + 168, X + 344
    y0, y1 = Y + 110, Y + 452
    cam(x0, y0, x1, y1, (230, 225, 215))
    pencere_cercevesi(x0, y0, x1, y1, 16)
    sus_kutu(x0 - 40, y0 - 44, x1 + 40, y0 - 18)
    demir_korkuluk(x0 - 30, Y + 360, x1 + 30, Y + 452)
    sus_kutu(x0 - 44, Y + 452, x1 + 44, Y + 470)


def pencere_e(col, row):
    """Modern apartman penceresi: alüminyum doğrama, panjur kutusu."""
    X, Y = hucre(col, row)
    siva(X, Y, X + S, Y + S, (236, 233, 228))
    x0, x1 = X + 120, X + 392
    y0, y1 = Y + 170, Y + 380
    kutu(cr, x0 - 6, y0 - 46, x1 + 6, y0, (205, 205, 200))
    m_kutu(x0 - 6, y0 - 46, x1 + 6, y0, b=200)
    for yy in range(y0 - 40, y0 - 4, 8):
        cr.line([x0, yy, x1, yy], fill=(185, 185, 180), width=2)
    cam(x0, y0, x1, y1, (210, 210, 205))
    sinir(cr, x0, y0, x1, y1, (225, 225, 228), 12)
    kutu(cr, (x0 + x1) // 2 - 6, y0, (x0 + x1) // 2 + 6, y1, (225, 225, 228))
    m_kutu((x0 + x1) // 2 - 6, y0, (x0 + x1) // 2 + 6, y1)
    sus_kutu(x0 - 12, y1, x1 + 12, y1 + 16)


def pencere_f(col, row):
    """Saksılı (çiçekli) pencere."""
    X, Y = hucre(col, row)
    siva(X, Y, X + S, Y + S)
    x0, x1 = X + 156, X + 356
    y0, y1 = Y + 140, Y + 372
    cam(x0, y0, x1, y1, (240, 235, 225))
    pencere_cercevesi(x0, y0, x1, y1)
    panjur(x0 - 86, y0 - 6, x0 - 18, y1 + 4)
    panjur(x1 + 18, y0 - 6, x1 + 86, y1 + 4)
    sus_kutu(x0 - 30, y0 - 44, x1 + 30, y0 - 18)
    # saksı kutusu ve çiçekler
    kutu(cr, x0 - 16, y1 + 6, x1 + 16, y1 + 50, (150, 85, 55))
    m_kutu(x0 - 16, y1 + 6, x1 + 16, y1 + 50)
    for i in range(14):
        cx = x0 - 6 + i * ((x1 - x0 + 12) / 13)
        cy = y1 + rnd.randint(-4, 8)
        cr.ellipse([cx - 13, cy - 12, cx + 13, cy + 12], fill=(60 + rnd.randint(0, 30), 130 + rnd.randint(0, 40), 60))
        cm.ellipse([cx - 13, cy - 12, cx + 13, cy + 12], fill=(0, 0, 0))
    for i in range(16):
        cx = x0 - 4 + rnd.random() * (x1 - x0 + 8)
        cy = y1 - 6 + rnd.random() * 14
        c = rnd.choice([(220, 40, 50), (240, 90, 120), (250, 200, 60), (230, 70, 60)])
        cr.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=c)
        cm.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=(0, 0, 0))


def pencere_g(col, row):
    """Uzun pencere, süslü lento ve pilastr."""
    X, Y = hucre(col, row)
    siva(X, Y, X + S, Y + S)
    x0, x1 = X + 176, X + 336
    y0, y1 = Y + 128, Y + 400
    cam(x0, y0, x1, y1, (200, 70, 70))
    pencere_cercevesi(x0, y0, x1, y1, 18)
    # süslü lento: kademeli korniş
    sus_kutu(x0 - 50, y0 - 60, x1 + 50, y0 - 40)
    sus_kutu(x0 - 36, y0 - 40, x1 + 36, y0 - 20)
    cr.ellipse([(x0 + x1) // 2 - 22, y0 - 102, (x0 + x1) // 2 + 22, y0 - 58], fill=SUS, outline=SUS_GOLGE, width=4)
    cm.ellipse([(x0 + x1) // 2 - 22, y0 - 102, (x0 + x1) // 2 + 22, y0 - 58], fill=(0, 0, 0))
    denizlik(x0 - 24, x1 + 24, y1)
    for px in (X + 18, X + S - 46):
        sus_kutu(px, Y, px + 28, Y + S, golge=False)


def duvar_madalyon(col, row):
    X, Y = hucre(col, row)
    siva(X, Y, X + S, Y + S)
    mx, my = X + S // 2, Y + 250
    cr.ellipse([mx - 70, my - 70, mx + 70, my + 70], fill=SUS, outline=SUS_GOLGE, width=8)
    cr.ellipse([mx - 46, my - 46, mx + 46, my + 46], fill=(235, 228, 214), outline=SUS_GOLGE, width=4)
    cm.ellipse([mx - 70, my - 70, mx + 70, my + 70], fill=(0, 0, 0))
    for a in range(0, 360, 45):
        ax, ay = mx + math.cos(math.radians(a)) * 30, my + math.sin(math.radians(a)) * 30
        cr.ellipse([ax - 7, ay - 7, ax + 7, ay + 7], fill=SUS_GOLGE)


def pencere_h(col, row):
    """Cumba penceresi: ahşap çerçeve (ikinci renk)."""
    X, Y = hucre(col, row)
    kutu(cr, X, Y, X + S, Y + S, (232, 226, 212))
    m_kutu(X, Y, X + S, Y + S, b=170)
    for x in range(X, X + S, 34):
        cr.line([x, Y, x, Y + S], fill=(214, 206, 190), width=3)
    x0, x1 = X + 70, X + 442
    y0, y1 = Y + 110, Y + 380
    cam(x0, y0, x1, y1, (225, 215, 195))
    for xx in (x0 + (x1 - x0) // 3, x0 + 2 * (x1 - x0) // 3):
        kutu(cr, xx - 8, y0, xx + 8, y1, (250, 246, 236))
        m_kutu(xx - 8, y0, xx + 8, y1)
    sinir(cr, x0 - 14, y0 - 14, x1 + 14, y1 + 14, (250, 246, 236), 18)
    cm.rectangle([x0 - 14, y0 - 14, x1 + 14, y1 + 14], outline=(0, 0, 0), width=18)
    kutu(cr, X, Y + 420, X + S, Y + 440, (200, 190, 172))


def cumba_panel(col, row):
    """Cumba altı/ara ahşap panel (ikinci renk), kabartmalı çerçeveler."""
    X, Y = hucre(col, row)
    kutu(cr, X, Y, X + S, Y + S, (232, 226, 212))
    m_kutu(X, Y, X + S, Y + S, b=170)
    for i in range(3):
        x0 = X + 24 + i * 162
        sinir(cr, x0, Y + 60, x0 + 140, Y + 452, (250, 246, 236), 14)
        sinir(cr, x0 + 26, Y + 100, x0 + 114, Y + 412, (205, 196, 180), 6)
        m_kutu(x0, Y + 60, x0 + 140, Y + 74)


def duvar_duz(col, row):
    X, Y = hucre(col, row)
    siva(X, Y, X + S, Y + S)
    # ince kat çizgisi
    kutu(cr, X, Y + S - 16, X + S, Y + S, (224, 218, 208))


def zemin_pencere(col, row):
    """Zemin kat penceresi, demir parmaklık."""
    X, Y = hucre(col, row)
    siva(X, Y, X + S, Y + S)
    x0, x1 = X + 150, X + 362
    y0, y1 = Y + 150, Y + 380
    cam(x0, y0, x1, y1, (225, 220, 210))
    pencere_cercevesi(x0, y0, x1, y1, 14, kayit=False)
    for x in range(x0 + 10, x1, 26):
        cr.line([x, y0 - 6, x, y1 + 6], fill=(38, 38, 42), width=6)
    for y in (y0 + 40, y1 - 40):
        cr.line([x0 - 4, y, x1 + 4, y], fill=(38, 38, 42), width=6)
    m_kutu(x0 - 10, y0 - 10, x1 + 10, y1 + 10, g=0)
    denizlik(x0 - 12, x1 + 12, y1)
    # kaide (taş)
    kutu(cr, X, Y + 450, X + S, Y + S, (188, 178, 162))
    m_kutu(X, Y + 450, X + S, Y + S)


def kapi_apartman(col, row):
    X, Y = hucre(col, row)
    siva(X, Y, X + S, Y + S)
    x0, x1 = X + 130, X + 382
    y0, y1 = Y + 120, Y + S
    # taş söve
    kutu(cr, x0 - 34, y0 - 40, x1 + 34, y1, (215, 205, 190))
    m_kutu(x0 - 34, y0 - 40, x1 + 34, y1)
    # vasistas (üst cam)
    cam(x0, y0, x1, y0 + 70, None)
    for xx in range(x0 + 42, x1, 42):
        cr.line([xx, y0, xx, y0 + 70], fill=(60, 60, 60), width=5)
    # çift kanat ahşap kapı (ikinci renk)
    for (a, b) in ((x0, (x0 + x1) // 2 - 3), ((x0 + x1) // 2 + 3, x1)):
        kutu(cr, a, y0 + 76, b, y1, (200, 196, 190))
        m_kutu(a, y0 + 76, b, y1, b=255)
        sinir(cr, a + 16, y0 + 100, b - 16, y0 + 250, (150, 146, 140), 6)
        sinir(cr, a + 16, y0 + 272, b - 16, y1 - 20, (150, 146, 140), 6)
        cam(a + 30, y0 + 114, b - 30, y0 + 236, None)
    cr.ellipse([(x0 + x1) // 2 - 24, y0 + 280, (x0 + x1) // 2 - 10, y0 + 294], fill=(200, 170, 60))
    # numara levhası
    kutu(cr, x1 + 44, y0 + 40, x1 + 96, y0 + 80, (30, 70, 150))
    m_kutu(x1 + 44, y0 + 40, x1 + 96, y0 + 80)
    cr.text((x1 + 56, y0 + 44), "12", fill=(255, 255, 255), font=ImageFont.truetype(YAZI_TIPI2, 26))
    # basamak
    kutu(cr, x0 - 50, Y + S - 22, x1 + 50, Y + S, (170, 165, 158))
    m_kutu(x0 - 50, Y + S - 22, x1 + 50, Y + S)


def kepenk(x0, y0, x1, y1, renk_=(185, 188, 190)):
    kutu(cr, x0, y0, x1, y1, renk_)
    for y in range(y0, y1, 14):
        cr.line([x0, y, x1, y], fill=tuple(v - 40 for v in renk_), width=3)
        cr.line([x0, y + 3, x1, y + 3], fill=tuple(min(255, v + 25) for v in renk_), width=2)
    m_kutu(x0, y0, x1, y1)


def kapi_garaj(col, row):
    X, Y = hucre(col, row)
    siva(X, Y, X + S, Y + S, (226, 222, 214))
    kepenk(X + 40, Y + 110, X + 472, Y + S, (170, 175, 180))
    kutu(cr, X + 30, Y + 80, X + 482, Y + 112, (120, 125, 130))
    m_kutu(X + 30, Y + 80, X + 482, Y + 112)


def kapi_kepenk(col, row):
    """Kapalı dükkân kepengi (gece)."""
    X, Y = hucre(col, row)
    siva(X, Y, X + S, Y + S)
    kepenk(X + 20, Y + 60, X + 492, Y + S - 10)
    kutu(cr, X + 10, Y + 30, X + 502, Y + 62, (140, 145, 150))
    m_kutu(X + 10, Y + 30, X + 502, Y + 62)


def pencere_sanayi(col, row):
    X, Y = hucre(col, row)
    siva(X, Y, X + S, Y + S, (220, 218, 212))
    x0, x1, y0, y1 = X + 60, X + 452, Y + 140, Y + 340
    cam(x0, y0, x1, y1, None)
    for xx in range(x0, x1, 56):
        kutu(cr, xx - 3, y0, xx + 3, y1, (90, 95, 100))
    for yy in range(y0, y1, 50):
        kutu(cr, x0, yy - 3, x1, yy + 3, (90, 95, 100))
    sinir(cr, x0, y0, x1, y1, (90, 95, 100), 8)
    m_kutu(x0, y0, x1, y0 + 4)


# ---------------------------------------------------------------- dükkân vitrinleri
def vitrin_taban(X, Y, cerceve=(70, 52, 38), kapi_sag=True):
    """Zemin kat dükkân cephesi: çerçeve, büyük vitrin camı (iç boş), kapı.
    Döndürür: (vitrin iç dikdörtgeni)."""
    siva(X, Y, X + S, Y + S)
    kutu(cr, X + 6, Y + 40, X + S - 6, Y + S, cerceve)
    m_kutu(X + 6, Y + 40, X + S - 6, Y + S, b=110)
    # kapı
    if kapi_sag:
        kx0, kx1, vx0, vx1 = X + 350, X + 490, X + 26, X + 330
    else:
        kx0, kx1, vx0, vx1 = X + 22, X + 162, X + 182, X + 486
    # vitrin içi (arka duvar)
    ic = (vx0, Y + 64, vx1, Y + 440)
    kutu(cr, *ic, (236, 226, 205))
    # kapı camı
    kutu(cr, kx0, Y + 64, kx1, Y + S - 8, (90, 70, 52))
    cam(kx0 + 16, Y + 84, kx1 - 16, Y + 380, None)
    cr.rectangle([kx1 - 34, Y + 300, kx1 - 24, Y + 360], fill=(200, 180, 90))
    # vitrin altı kaide
    kutu(cr, vx0, Y + 440, vx1, Y + S - 8, (120, 92, 66))
    m_kutu(vx0, Y + 440, vx1, Y + S - 8, b=110)
    return ic


def vitrin_cam_kapla(ic):
    """İç çizim bitince cam etkisi: hafif mavi ton + yansıma, maske G (gece yanar)."""
    x0, y0, x1, y1 = ic
    bolge = renk.crop(ic)
    a = np.asarray(bolge).astype(np.float32)
    a = a * 0.82 + np.array([150, 175, 200], np.float32) * 0.18
    renk.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (x0, y0))
    katman = Image.new("L", (x1 - x0, y1 - y0), 0)
    w, h = x1 - x0, y1 - y0
    ImageDraw.Draw(katman).polygon([(w * 0.2, 0), (w * 0.38, 0), (w * 0.08, h), (-w * 0.1, h)], fill=55)
    ImageDraw.Draw(katman).polygon([(w * 0.55, 0), (w * 0.6, 0), (w * 0.4, h), (w * 0.35, h)], fill=35)
    bolge = renk.crop(ic)
    renk.paste(Image.composite(Image.new("RGB", bolge.size, (235, 245, 255)), bolge, katman), (x0, y0))
    m_kutu(x0, y0, x1, y1, g=255)
    sinir(cr, x0, y0, x1, y1, (60, 45, 34), 8)


def raf(x0, x1, y, renk_=(150, 110, 75)):
    kutu(cr, x0, y, x1, y + 10, renk_)
    kutu(cr, x0, y + 10, x1, y + 14, tuple(v - 40 for v in renk_))


def urunler(x0, x1, y, renkler, w=(16, 26), h=(30, 48), aralik=4):
    x = x0 + 4
    while x < x1 - 10:
        ww = rnd.randint(*w)
        hh = rnd.randint(*h)
        c = rnd.choice(renkler)
        kutu(cr, x, y - hh, min(x + ww, x1 - 4), y, c)
        kutu(cr, x, y - hh, min(x + ww, x1 - 4), y - hh + 5, tuple(min(255, v + 40) for v in c))
        x += ww + aralik


def vitrin(ad, col, row):
    X, Y = hucre(col, row)
    cerceve = {"kuyumcu": (40, 40, 44), "eczane": (230, 232, 230), "berber": (40, 60, 110),
               "kasap": (150, 30, 30), "pastane": (200, 120, 150), "kafe": (40, 40, 40)}.get(ad, (70, 52, 38))
    ic = vitrin_taban(X, Y, cerceve, kapi_sag=(col % 2 == 0))
    x0, y0, x1, y1 = ic
    if ad == "firin":
        kutu(cr, x0, y0, x1, y1, (225, 200, 160))
        for k, yy in enumerate((y0 + 110, y0 + 210, y0 + 310)):
            raf(x0 + 10, x1 - 10, yy)
            x = x0 + 20
            while x < x1 - 40:
                if k == 0:   # simitler
                    cr.ellipse([x, yy - 40, x + 44, yy - 4], fill=(180, 110, 50))
                    cr.ellipse([x + 14, yy - 30, x + 30, yy - 14], fill=(225, 200, 160))
                    x += 50
                else:        # ekmekler
                    cr.rounded_rectangle([x, yy - 44, x + 70, yy - 2], 20, fill=(200, 140, 70))
                    for s in range(3):
                        cr.line([x + 14 + s * 18, yy - 40, x + 24 + s * 18, yy - 8], fill=(235, 190, 120), width=4)
                    x += 78
        kutu(cr, x0, y1 - 40, x1, y1, (160, 120, 80))
    elif ad == "kuyumcu":
        kutu(cr, x0, y0, x1, y1, (30, 28, 36))
        for yy in (y0 + 90, y0 + 190, y0 + 290):
            kutu(cr, x0 + 14, yy, x1 - 14, yy + 60, (110, 20, 40))
            x = x0 + 30
            while x < x1 - 30:
                cr.ellipse([x, yy + 12, x + 26, yy + 38], outline=(240, 200, 70), width=5)
                cr.ellipse([x + 32, yy + 18, x + 46, yy + 32], fill=(250, 220, 90))
                x += 60
        for i in range(6):
            cr.line([x0 + 30 + i * 50, y0 + 10, x0 + 40 + i * 50, y0 + 60], fill=(255, 240, 180), width=2)
    elif ad == "berber":
        kutu(cr, x0, y0, x1, y1, (230, 236, 240))
        kutu(cr, x0 + 30, y0 + 30, x1 - 30, y0 + 180, (170, 200, 215))   # ayna
        sinir(cr, x0 + 30, y0 + 30, x1 - 30, y0 + 180, (200, 170, 80), 8)
        for cx in (x0 + 80, x0 + 220):
            cr.rounded_rectangle([cx - 46, y0 + 190, cx + 46, y0 + 300], 18, fill=(150, 25, 30))
            kutu(cr, cx - 10, y0 + 300, cx + 10, y0 + 350, (150, 150, 155))
            kutu(cr, cx - 40, y0 + 350, cx + 40, y0 + 362, (120, 120, 125))
        for i in range(9):   # yer karoları
            for j in range(2):
                if (i + j) % 2 == 0:
                    kutu(cr, x0 + i * 34, y1 - 70 + j * 35, x0 + i * 34 + 34, y1 - 35 + j * 35, (40, 40, 40))
    elif ad == "terzi":
        kutu(cr, x0, y0, x1, y1, (232, 222, 205))
        for k, yy in enumerate((y0 + 120, y0 + 230)):
            raf(x0 + 10, x1 - 10, yy)
            x = x0 + 18
            while x < x1 - 30:
                c = rnd.choice([(150, 30, 40), (40, 60, 120), (60, 110, 70), (200, 170, 60), (90, 60, 120), (30, 30, 30)])
                kutu(cr, x, yy - 80, x + 24, yy, c)
                kutu(cr, x + 18, yy - 80, x + 24, yy, tuple(max(0, v - 50) for v in c))
                x += 28
        # manken
        mx = x1 - 70
        cr.ellipse([mx - 20, y0 + 150, mx + 20, y0 + 190], fill=(220, 200, 180))
        cr.polygon([(mx - 46, y0 + 196), (mx + 46, y0 + 196), (mx + 36, y0 + 300), (mx - 36, y0 + 300)], fill=(40, 50, 80))
        kutu(cr, mx - 4, y0 + 300, mx + 4, y1 - 10, (60, 60, 60))
    elif ad == "emlakci":
        kutu(cr, x0, y0, x1, y1, (225, 230, 236))
        for i in range(3):
            for j in range(2):
                px, py = x0 + 20 + i * 98, y0 + 30 + j * 170
                kutu(cr, px, py, px + 86, py + 150, (255, 255, 255))
                sinir(cr, px, py, px + 86, py + 150, (30, 80, 160), 4)
                cr.polygon([(px + 14, py + 70), (px + 43, py + 40), (px + 72, py + 70)], fill=(180, 60, 50))
                kutu(cr, px + 20, py + 70, px + 66, py + 108, (230, 210, 170))
                kutu(cr, px + 36, py + 84, px + 50, py + 108, (110, 80, 60))
                kutu(cr, px + 8, py + 118, px + 78, py + 138, (220, 40, 40) if (i + j) % 2 else (40, 120, 60))
    elif ad == "kirtasiye":
        kutu(cr, x0, y0, x1, y1, (238, 236, 228))
        for yy in (y0 + 110, y0 + 220, y0 + 330):
            raf(x0 + 8, x1 - 8, yy, (200, 200, 205))
            urunler(x0 + 8, x1 - 8, yy, [(230, 60, 60), (50, 120, 220), (250, 200, 40), (60, 170, 90), (250, 130, 40), (150, 80, 190)], (12, 20), (50, 80), 3)
    elif ad == "eczane":
        kutu(cr, x0, y0, x1, y1, (245, 248, 246))
        for yy in (y0 + 110, y0 + 200, y0 + 290, y0 + 380):
            raf(x0 + 8, x1 - 8, yy, (210, 215, 215))
            urunler(x0 + 8, x1 - 8, yy, [(255, 255, 255), (230, 240, 250), (60, 150, 220), (230, 80, 80), (80, 180, 120)], (18, 30), (26, 44), 3)
        # yeşil haç
        mx, my = (x0 + x1) // 2, y0 + 50
        kutu(cr, mx - 40, my - 14, mx + 40, my + 14, (30, 170, 70))
        kutu(cr, mx - 14, my - 40, mx + 14, my + 40, (30, 170, 70))
    elif ad == "manav":
        kutu(cr, x0, y0, x1, y1, (225, 215, 190))
        for yy in (y0 + 150, y0 + 260, y0 + 370):
            x = x0 + 10
            while x < x1 - 60:
                kasa = (170, 120, 70)
                kutu(cr, x, yy - 50, x + 70, yy, kasa)
                c = rnd.choice([(220, 40, 40), (250, 150, 30), (240, 210, 50), (90, 170, 50), (130, 40, 90), (200, 60, 40)])
                for f in range(8):
                    fx = x + 8 + (f % 4) * 15
                    fy = yy - 56 + (f // 4) * 12
                    cr.ellipse([fx, fy, fx + 18, fy + 18], fill=c)
                x += 76
    elif ad == "kasap":
        kutu(cr, x0, y0, x1, y1, (245, 245, 245))
        for i in range(10):
            for j in range(10):
                if (i + j) % 2:
                    kutu(cr, x0 + i * 32, y0 + j * 38, x0 + i * 32 + 32, y0 + j * 38 + 38, (232, 232, 236))
        kutu(cr, x0 + 10, y0 + 40, x1 - 10, y0 + 50, (150, 150, 155))
        for i in range(6):
            hx = x0 + 30 + i * 48
            cr.line([hx + 12, y0 + 50, hx + 12, y0 + 80], fill=(120, 120, 125), width=4)
            cr.ellipse([hx, y0 + 80, hx + 30, y0 + 170], fill=(170, 40, 45))
            cr.ellipse([hx + 6, y0 + 100, hx + 22, y0 + 140], fill=(235, 220, 210))
        kutu(cr, x0 + 10, y0 + 280, x1 - 10, y1 - 10, (220, 225, 230))
        for i in range(5):
            cr.ellipse([x0 + 30 + i * 55, y0 + 290, x0 + 70 + i * 55, y0 + 320], fill=(190, 50, 55))
    elif ad == "pastane":
        kutu(cr, x0, y0, x1, y1, (250, 232, 236))
        for yy in (y0 + 140, y0 + 260, y0 + 380):
            raf(x0 + 8, x1 - 8, yy, (230, 230, 235))
            x = x0 + 20
            while x < x1 - 50:
                c = rnd.choice([(250, 240, 230), (110, 60, 40), (240, 150, 170), (250, 220, 120)])
                cr.rounded_rectangle([x, yy - 50, x + 56, yy], 10, fill=c)
                kutu(cr, x, yy - 36, x + 56, yy - 30, (250, 250, 250))
                cr.ellipse([x + 22, yy - 64, x + 34, yy - 52], fill=(220, 30, 40))
                x += 66
    elif ad == "lokanta":
        kutu(cr, x0, y0, x1, y1, (232, 214, 190))
        for cx in (x0 + 80, x0 + 220):
            cr.ellipse([cx - 60, y0 + 230, cx + 60, y0 + 270], fill=(230, 60, 60))
            for i in range(-50, 60, 20):
                cr.line([cx + i, y0 + 232, cx + i + 4, y0 + 268], fill=(250, 250, 250), width=6)
            kutu(cr, cx - 6, y0 + 270, cx + 6, y1 - 20, (90, 60, 40))
        kutu(cr, x0 + 20, y0 + 30, x1 - 20, y0 + 130, (120, 80, 50))
        cr.text((x0 + 40, y0 + 52), "GÜNÜN MENÜSÜ", fill=(250, 240, 210), font=ImageFont.truetype(YAZI_TIPI2, 26))
    elif ad == "cay_ocagi":
        kutu(cr, x0, y0, x1, y1, (215, 190, 150))
        raf(x0 + 8, x1 - 8, y0 + 150, (120, 80, 50))
        x = x0 + 20
        while x < x1 - 20:   # ince belli çay bardakları
            cr.polygon([(x, y0 + 100), (x + 20, y0 + 100), (x + 15, y0 + 125), (x + 20, y0 + 150), (x, y0 + 150), (x + 5, y0 + 125)], fill=(180, 60, 30))
            x += 30
        # semaver / çaydanlık
        mx = (x0 + x1) // 2
        cr.ellipse([mx - 70, y0 + 230, mx + 70, y0 + 360], fill=(190, 110, 50))
        cr.ellipse([mx - 46, y0 + 180, mx + 46, y0 + 250], fill=(205, 130, 60))
        kutu(cr, mx - 80, y0 + 360, mx + 80, y0 + 380, (80, 80, 85))
        cr.ellipse([mx - 26, y0 + 260, mx + 26, y0 + 300], fill=(230, 170, 90))
    elif ad == "bakkal":
        kutu(cr, x0, y0, x1, y1, (236, 230, 214))
        for yy in (y0 + 100, y0 + 190, y0 + 280, y0 + 370):
            raf(x0 + 8, x1 - 8, yy)
            urunler(x0 + 8, x1 - 8, yy, [(220, 40, 40), (40, 110, 210), (250, 200, 40), (60, 170, 80), (250, 250, 250), (240, 120, 30), (120, 60, 30)], (16, 28), (28, 56), 3)
    elif ad == "kafe":
        kutu(cr, x0, y0, x1, y1, (70, 55, 45))
        kutu(cr, x0 + 20, y0 + 30, x1 - 20, y0 + 120, (30, 30, 30))
        cr.text((x0 + 50, y0 + 52), "KAHVE • TATLI", fill=(240, 230, 210), font=ImageFont.truetype(YAZI_TIPI2, 28))
        for cx in (x0 + 70, x0 + 180, x0 + 270):
            cr.ellipse([cx - 40, y0 + 250, cx + 40, y0 + 270], fill=(200, 160, 110))
            kutu(cr, cx - 4, y0 + 270, cx + 4, y1 - 20, (30, 30, 30))
        for i in range(8):
            lx = x0 + 20 + i * 40
            cr.line([lx, y0, lx, y0 + 20], fill=(30, 30, 30), width=2)
            cr.ellipse([lx - 8, y0 + 20, lx + 8, y0 + 36], fill=(255, 220, 140))
    elif ad == "saatci":
        kutu(cr, x0, y0, x1, y1, (60, 50, 45))
        for i in range(3):
            for j in range(3):
                cx, cy = x0 + 60 + i * 100, y0 + 70 + j * 120
                cr.ellipse([cx - 38, cy - 38, cx + 38, cy + 38], fill=(240, 235, 220), outline=(200, 170, 80), width=6)
                cr.line([cx, cy, cx, cy - 24], fill=(30, 30, 30), width=4)
                cr.line([cx, cy, cx + 18, cy + 6], fill=(30, 30, 30), width=4)
    elif ad == "ayakkabici":
        kutu(cr, x0, y0, x1, y1, (238, 232, 222))
        for yy in (y0 + 130, y0 + 250, y0 + 370):
            raf(x0 + 8, x1 - 8, yy, (200, 195, 190))
            x = x0 + 16
            while x < x1 - 60:
                c = rnd.choice([(30, 30, 30), (110, 60, 30), (180, 30, 40), (240, 240, 240), (40, 60, 120)])
                cr.polygon([(x, yy), (x, yy - 30), (x + 20, yy - 34), (x + 30, yy - 16), (x + 56, yy - 12), (x + 60, yy)], fill=c)
                x += 70
    vitrin_cam_kapla(ic)


# ---------------------------------------------------------------- tabelalar
TABELALAR = [
    ("firin", "FIRIN", (250, 238, 210), (120, 60, 30), "ekmek"),
    ("kuyumcu", "KUYUMCU", (245, 200, 50), (30, 70, 40), "yuzuk"),
    ("berber", "BERBER", (250, 250, 250), (25, 45, 100), "makas"),
    ("terzi", "TERZİ", (200, 30, 40), (255, 255, 255), "makas"),
    ("emlakci", "EMLAKÇI", (30, 80, 160), (255, 255, 255), "ev"),
    ("kirtasiye", "KIRTASİYE", (40, 110, 200), (255, 230, 60), "kalem"),
    ("eczane", "ECZANE", (250, 250, 250), (200, 30, 40), "hac"),
    ("manav", "MANAV", (40, 130, 60), (255, 255, 255), "elma"),
    ("kasap", "KASAP", (160, 25, 30), (255, 255, 255), ""),
    ("pastane", "PASTANE", (240, 160, 180), (110, 40, 60), "pasta"),
    ("lokanta", "LOKANTA", (120, 60, 30), (255, 235, 200), "tabak"),
    ("cay_ocagi", "ÇAY OCAĞI", (180, 40, 30), (255, 235, 200), "cay"),
    ("bakkal", "BAKKAL", (250, 245, 230), (30, 90, 160), ""),
    ("kahvehane", "KAHVEHANE", (110, 60, 35), (255, 230, 190), "cay"),
    ("hastane", "HASTANE", (250, 250, 250), (200, 30, 40), "hac"),
    ("kafe", "KAFE", (35, 35, 35), (240, 220, 180), "fincan"),
    ("saatci", "SAATÇİ", (30, 50, 70), (240, 210, 120), "saat"),
    ("ayakkabici", "AYAKKABICI", (90, 50, 30), (255, 240, 220), ""),
    ("borekci", "BÖREKÇİ", (240, 200, 120), (120, 50, 20), ""),
    ("balikci", "BALIKÇI", (30, 100, 170), (255, 255, 255), "balik"),
    ("oto_tamir", "OTO TAMİR", (240, 200, 40), (30, 30, 30), ""),
    ("market", "MARKET", (220, 40, 40), (255, 255, 255), ""),
    ("kuafor", "KUAFÖR", (200, 80, 150), (255, 255, 255), "makas"),
    ("kitapci", "KİTAPÇI", (60, 90, 60), (250, 235, 200), "kitap"),
]


def ikon(ad, cx, cy, r, c):
    if ad == "ekmek":
        cr.rounded_rectangle([cx - r, cy - r * 0.55, cx + r, cy + r * 0.55], int(r * 0.5), fill=(200, 140, 70))
        for s in range(3):
            cr.line([cx - r * 0.5 + s * r * 0.5, cy - r * 0.4, cx - r * 0.3 + s * r * 0.5, cy + r * 0.4], fill=(240, 200, 130), width=5)
    elif ad == "yuzuk":
        cr.ellipse([cx - r * 0.8, cy - r * 0.5, cx + r * 0.8, cy + r], outline=c, width=10)
        cr.polygon([(cx, cy - r), (cx - r * 0.35, cy - r * 0.5), (cx + r * 0.35, cy - r * 0.5)], fill=(120, 200, 240))
    elif ad == "makas":
        cr.line([cx - r, cy - r, cx + r * 0.6, cy + r * 0.3], fill=c, width=9)
        cr.line([cx - r, cy + r, cx + r * 0.6, cy - r * 0.3], fill=c, width=9)
        cr.ellipse([cx + r * 0.4, cy - r * 0.8, cx + r * 1.1, cy - r * 0.1], outline=c, width=7)
        cr.ellipse([cx + r * 0.4, cy + r * 0.1, cx + r * 1.1, cy + r * 0.8], outline=c, width=7)
    elif ad == "ev":
        cr.polygon([(cx - r, cy), (cx, cy - r), (cx + r, cy)], fill=c)
        kutu(cr, cx - r * 0.7, cy, cx + r * 0.7, cy + r * 0.9, c)
    elif ad == "kalem":
        cr.polygon([(cx - r, cy + r), (cx - r * 0.7, cy + r * 0.4), (cx + r * 0.7, cy - r), (cx + r, cy - r * 0.7), (cx - r * 0.4, cy + r * 0.7)], fill=c)
    elif ad == "hac":
        kutu(cr, cx - r, cy - r * 0.33, cx + r, cy + r * 0.33, c)
        kutu(cr, cx - r * 0.33, cy - r, cx + r * 0.33, cy + r, c)
    elif ad == "elma":
        cr.ellipse([cx - r, cy - r * 0.8, cx + r, cy + r], fill=(220, 40, 40))
        cr.line([cx, cy - r * 0.8, cx + r * 0.2, cy - r * 1.2], fill=(80, 50, 20), width=6)
    elif ad == "pasta":
        kutu(cr, cx - r, cy - r * 0.2, cx + r, cy + r * 0.8, (250, 240, 235))
        kutu(cr, cx - r, cy - r * 0.2, cx + r, cy, (240, 120, 150))
        cr.ellipse([cx - r * 0.2, cy - r * 0.7, cx + r * 0.2, cy - r * 0.3], fill=(220, 30, 40))
    elif ad == "tabak":
        cr.ellipse([cx - r, cy - r * 0.5, cx + r, cy + r * 0.5], fill=(250, 250, 250), outline=c, width=5)
    elif ad == "cay":
        cr.polygon([(cx - r * 0.45, cy - r), (cx + r * 0.45, cy - r), (cx + r * 0.25, cy), (cx + r * 0.45, cy + r * 0.8), (cx - r * 0.45, cy + r * 0.8), (cx - r * 0.25, cy)], fill=(190, 60, 30), outline=c, width=3)
        cr.ellipse([cx - r * 0.8, cy + r * 0.7, cx + r * 0.8, cy + r], fill=c)
    elif ad == "fincan":
        cr.rounded_rectangle([cx - r * 0.7, cy - r * 0.5, cx + r * 0.5, cy + r * 0.6], 8, fill=c)
        cr.ellipse([cx + r * 0.35, cy - r * 0.3, cx + r * 0.95, cy + r * 0.3], outline=c, width=6)
    elif ad == "saat":
        cr.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(250, 245, 230), outline=c, width=6)
        cr.line([cx, cy, cx, cy - r * 0.6], fill=(30, 30, 30), width=5)
        cr.line([cx, cy, cx + r * 0.45, cy + r * 0.2], fill=(30, 30, 30), width=5)
    elif ad == "balik":
        cr.ellipse([cx - r, cy - r * 0.45, cx + r * 0.6, cy + r * 0.45], fill=c)
        cr.polygon([(cx + r * 0.5, cy), (cx + r, cy - r * 0.45), (cx + r, cy + r * 0.45)], fill=c)
    elif ad == "kitap":
        kutu(cr, cx - r, cy - r * 0.7, cx - 3, cy + r * 0.7, c)
        kutu(cr, cx + 3, cy - r * 0.7, cx + r, cy + r * 0.7, c)


def tabela(i, ad, yazi, zemin, yazi_renk, ikon_ad):
    W, H = 512 * K, 128 * K
    col, sat = i % 4, i // 4
    X = col * W
    Y = 4 * S + sat * H
    kutu(cr, X, Y, X + W, Y + H, zemin)
    m_kutu(X, Y, X + W, Y + H, g=80)
    sinir(cr, X + 6, Y + 6, X + W - 6, Y + H - 6, tuple(max(0, v - 60) for v in zemin), 10)
    sinir(cr, X + 20, Y + 20, X + W - 20, Y + H - 20, yazi_renk, 4)
    boy = 120
    font = ImageFont.truetype(YAZI_TIPI, boy)
    try:
        font.set_variation_by_name("Black")
    except Exception:
        pass
    ikon_w = 150 if ikon_ad else 0
    while True:
        bb = cr.textbbox((0, 0), yazi, font=font)
        if bb[2] - bb[0] <= W - 110 - ikon_w or boy < 40:
            break
        boy -= 6
        font = ImageFont.truetype(YAZI_TIPI, boy)
        try:
            font.set_variation_by_name("Black")
        except Exception:
            pass
    bb = cr.textbbox((0, 0), yazi, font=font)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    bas = X + (W - (tw + ikon_w)) // 2
    tx = bas + ikon_w - bb[0]
    ty = Y + (H - th) // 2 - bb[1]
    cr.text((tx + 4, ty + 5), yazi, fill=tuple(max(0, v - 80) for v in zemin), font=font)
    cr.text((tx, ty), yazi, fill=yazi_renk, font=font)
    if ikon_ad:
        ikon(ikon_ad, bas + ikon_w // 2 - 14, Y + H // 2, 42, yazi_renk)
    karo_kaydet("tabela_" + ad, X // K, Y // K, W // K, H // K)


# ---------------------------------------------------------------- çeşitli
def tente(col, row):
    """Çizgili tente: renkli çizgiler ikinci renkle boyanır."""
    X, Y = hucre(col, row)
    for i in range(8):
        x0 = X + i * 64
        if i % 2 == 0:
            kutu(cr, x0, Y, x0 + 64, Y + S, (235, 235, 235))
            m_kutu(x0, Y, x0 + 64, Y + S, b=255)
        else:
            kutu(cr, x0, Y, x0 + 64, Y + S, (250, 248, 240))
            m_kutu(x0, Y, x0 + 64, Y + S)
    golge_serit(X, Y + S - 70, X + S, Y + S, 0.3)
    gurultu(X, Y, X + S, Y + S, 4, 2)


def kiremit(col, row):
    X, Y = hucre(col, row)
    gec = Image.new("RGB", (S, S), (170, 78, 52))
    gd = ImageDraw.Draw(gec)
    for j in range(-40, S + 40, 40):
        kaydir = 24 if (j // 40) % 2 else 0
        for i in range(-48, S + 48, 48):
            x = i + kaydir
            c = (184 + rnd.randint(-14, 14), 86 + rnd.randint(-10, 10), 56 + rnd.randint(-8, 8))
            gd.chord([x, j - 10, x + 48, j + 44], 0, 180, fill=c)
            gd.arc([x, j - 10, x + 48, j + 44], 0, 180, fill=(120, 50, 35), width=3)
    renk.paste(gec, (X, Y))
    m_kutu(X, Y, X + S, Y + S)


def dam_duz(col, row):
    X, Y = hucre(col, row)
    kutu(cr, X, Y, X + S, Y + S, (150, 148, 142))
    gurultu(X, Y, X + S, Y + S, 14, 1)
    for i in range(0, S, 128):
        cr.line([X + i, Y, X + i, Y + S], fill=(130, 128, 122), width=3)
        cr.line([X, Y + i, X + S, Y + i], fill=(130, 128, 122), width=3)
    m_kutu(X, Y, X + S, Y + S)


def parcalar(col, row):
    """Düz renk yamaları (süs, boyanır sıva, ahşap, metal; taş, cam, beyaz, siyah)."""
    X, Y = hucre(col, row)
    h = S // 2
    yamalar = [
        ("sus", SUS, (0, 0, 0)), ("sus_renkli", (240, 235, 226), (255, 0, 0)),
        ("ahsap", (150, 104, 66), (0, 0, 0)), ("metal", (40, 42, 46), (0, 0, 0)),
    ]
    for k, (ad, c, m) in enumerate(yamalar):
        x0, y0 = X + (k % 2) * h, Y + (k // 2) * h
        kutu(cr, x0, y0, x0 + h, y0 + h, c)
        m_kutu(x0, y0, x0 + h, y0 + h, *m)
        if ad == "ahsap":
            for yy in range(y0 + 10, y0 + h, 22):
                cr.line([x0, yy, x0 + h, yy], fill=(118, 80, 50), width=3)
        karo_kaydet(ad, x0 // K + 8, y0 // K + 8, h // K - 16, h // K - 16)


def parcalar2(col, row):
    X, Y = hucre(col, row)
    h = S // 2
    yamalar = [
        ("tas", (196, 188, 174), (0, 0, 0)), ("cam_duz", (60, 80, 100), (0, 255, 0)),
        ("beyaz", (245, 245, 242), (0, 0, 0)), ("siyah", (25, 25, 28), (0, 0, 0)),
    ]
    for k, (ad, c, m) in enumerate(yamalar):
        x0, y0 = X + (k % 2) * h, Y + (k // 2) * h
        kutu(cr, x0, y0, x0 + h, y0 + h, c)
        m_kutu(x0, y0, x0 + h, y0 + h, *m)
        if ad == "tas":
            gurultu(x0, y0, x0 + h, y0 + h, 8, 2)
        karo_kaydet(ad, x0 // K + 8, y0 // K + 8, h // K - 16, h // K - 16)


def doga_yamalari(col, row):
    """Ağaç yaprağı (boyanır), gövde, su, toprak."""
    X, Y = hucre(col, row)
    h = S // 2
    # yaprak: açık gri-yeşil benekler (köşe rengiyle yeşile boyanır)
    x0, y0 = X, Y
    kutu(cr, x0, y0, x0 + h, y0 + h, (205, 215, 200))
    for _ in range(260):
        cx, cy = x0 + rnd.random() * h, y0 + rnd.random() * h
        r = rnd.uniform(5, 16)
        v = rnd.randint(150, 250)
        cr.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(v - 10, v, v - 25))
    m_kutu(x0, y0, x0 + h, y0 + h, r=255)
    karo_kaydet("yaprak", x0 // K + 8, y0 // K + 8, h // K - 16, h // K - 16)
    # gövde (ağaç kabuğu)
    x0, y0 = X + h, Y
    kutu(cr, x0, y0, x0 + h, y0 + h, (105, 78, 55))
    for i in range(0, h, 9):
        cr.line([x0 + i + rnd.randint(-3, 3), y0, x0 + i + rnd.randint(-3, 3), y0 + h], fill=(80, 58, 40), width=3)
    m_kutu(x0, y0, x0 + h, y0 + h)
    karo_kaydet("govde", x0 // K + 8, y0 // K + 8, h // K - 16, h // K - 16)
    # su (havuz, çeşme)
    x0, y0 = X, Y + h
    kutu(cr, x0, y0, x0 + h, y0 + h, (70, 140, 175))
    for _ in range(40):
        cx, cy = x0 + rnd.random() * h, y0 + rnd.random() * h
        cr.line([cx, cy, cx + rnd.uniform(10, 30), cy], fill=(150, 205, 225), width=3)
    m_kutu(x0, y0, x0 + h, y0 + h)
    karo_kaydet("su", x0 // K + 8, y0 // K + 8, h // K - 16, h // K - 16)
    # toprak (saksı, park yolu)
    x0, y0 = X + h, Y + h
    kutu(cr, x0, y0, x0 + h, y0 + h, (120, 92, 65))
    gurultu(x0, y0, x0 + h, y0 + h, 14, 3)
    m_kutu(x0, y0, x0 + h, y0 + h)
    karo_kaydet("toprak", x0 // K + 8, y0 // K + 8, h // K - 16, h // K - 16)


def korkuluk(col, row):
    X, Y = hucre(col, row)
    siva(X, Y, X + S, Y + S)
    m_kutu(X, Y, X + S, Y + S)
    kutu(cr, X, Y, X + S, Y + S, (232, 228, 220))
    demir_korkuluk(X, Y + 300, X + S, Y + S - 20)
    kutu(cr, X, Y + S - 24, X + S, Y + S, (210, 204, 194))
    # üst kısım: saat kulesi kadranı (karo: saat_yuzu)
    cx, cy, r = X + 140, Y + 140, 118
    kutu(cr, X + 10, Y + 10, X + 270, Y + 270, (232, 222, 200))
    cr.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(60, 50, 40))
    cr.ellipse([cx - r + 12, cy - r + 12, cx + r - 12, cy + r - 12], fill=(250, 245, 228))
    for k in range(12):
        a = math.radians(k * 30)
        x0, y0 = cx + math.sin(a) * (r - 22), cy - math.cos(a) * (r - 22)
        x1, y1 = cx + math.sin(a) * (r - 40), cy - math.cos(a) * (r - 40)
        cr.line([x0, y0, x1, y1], fill=(40, 35, 30), width=8 if k % 3 == 0 else 4)
    cr.line([cx, cy, cx + 34, cy - 52], fill=(30, 25, 20), width=10)
    cr.line([cx, cy, cx - 2, cy + 74], fill=(30, 25, 20), width=7)
    cr.ellipse([cx - 9, cy - 9, cx + 9, cy + 9], fill=(180, 140, 60))
    cm.rectangle([X + 10, Y + 10, X + 270, Y + 270], fill=(0, 90, 0))
    karo_kaydet("saat_yuzu", (X + 10) // K, (Y + 10) // K, 260 // K, 260 // K)


def tugla(col, row):
    X, Y = hucre(col, row)
    kutu(cr, X, Y, X + S, Y + S, (205, 200, 190))
    for j in range(0, S, 32):
        kaydir = 32 if (j // 32) % 2 else 0
        for i in range(-64, S, 64):
            c = (160 + rnd.randint(-18, 18), 82 + rnd.randint(-12, 12), 60 + rnd.randint(-10, 10))
            kutu(cr, X + i + kaydir + 3, Y + j + 3, X + i + kaydir + 61, Y + j + 29, c)
    m_kutu(X, Y, X + S, Y + S)


# ---------------------------------------------------------------- yerleşim
SIRA0 = [("pencere_a", pencere_a), ("pencere_b", pencere_b), ("pencere_c", pencere_c), ("pencere_d", pencere_d),
         ("pencere_e", pencere_e), ("pencere_f", pencere_f), ("pencere_g", pencere_g), ("duvar_madalyon", duvar_madalyon)]
SIRA1 = [("pencere_cumba", pencere_h), ("cumba_panel", cumba_panel), ("duvar_duz", duvar_duz), ("zemin_pencere", zemin_pencere),
         ("kapi_apartman", kapi_apartman), ("kapi_garaj", kapi_garaj), ("doga", None), ("pencere_sanayi", pencere_sanayi)]
VITRINLER = ["firin", "kuyumcu", "berber", "terzi", "emlakci", "kirtasiye", "eczane", "manav",
             "kasap", "pastane", "lokanta", "cay_ocagi", "bakkal", "kafe", "saatci", "ayakkabici"]

for i, (ad, f) in enumerate(SIRA0):
    f(i, 0)
    karo_kaydet(ad, i * HUCRE, 0, HUCRE, HUCRE)
for i, (ad, f) in enumerate(SIRA1):
    if f is None:
        doga_yamalari(i, 1)
        continue
    f(i, 1)
    karo_kaydet(ad, i * HUCRE, HUCRE, HUCRE, HUCRE)
for i, ad in enumerate(VITRINLER):
    vitrin(ad, i % 8, 2 + i // 8)
    karo_kaydet("vitrin_" + ad, (i % 8) * HUCRE, (2 + i // 8) * HUCRE, HUCRE, HUCRE)
for i, t in enumerate(TABELALAR):
    tabela(i, *t)
# satır 7: tente, kiremit, düz dam, parçalar, korkuluk, tuğla
tente(0, 7); karo_kaydet("tente", 0, 7 * HUCRE, HUCRE, HUCRE)
kiremit(1, 7); karo_kaydet("kiremit", HUCRE, 7 * HUCRE, HUCRE, HUCRE)
dam_duz(2, 7); karo_kaydet("dam_duz", 2 * HUCRE, 7 * HUCRE, HUCRE, HUCRE)
parcalar(3, 7)
parcalar2(4, 7)
korkuluk(5, 7); karo_kaydet("korkuluk", 5 * HUCRE, 7 * HUCRE, HUCRE, HUCRE)
tugla(6, 7); karo_kaydet("tugla", 6 * HUCRE, 7 * HUCRE, HUCRE, HUCRE)
pencere_a(7, 7, (190, 70, 60)); karo_kaydet("pencere_a2", 7 * HUCRE, 7 * HUCRE, HUCRE, HUCRE)

os.makedirs(CIKTI, exist_ok=True)
renk_son = renk.resize((ATLAS, ATLAS), Image.LANCZOS)
maske_son = maske.resize((ATLAS // 2, ATLAS // 2), Image.BILINEAR)
renk_son.save(os.path.join(CIKTI, "atlas_bina.png"))
maske_son.save(os.path.join(CIKTI, "maske_bina.png"))


# ---------------------------------------------------------------- zemin dokuları (dikişsiz)
def dikissiz_tas(boy, tas_say, renk_aralik, derz, tohum, yuvarlak=0.75):
    """Voronoi taşlar: dikişsiz (taşlar sarar)."""
    r = np.random.default_rng(tohum)
    pts = r.random((tas_say, 2)) * boy
    yy, xx = np.mgrid[0:boy, 0:boy].astype(np.float32)
    en1 = np.full((boy, boy), 1e9, np.float32)
    en2 = np.full((boy, boy), 1e9, np.float32)
    idx = np.zeros((boy, boy), np.int32)
    for i, (px, py) in enumerate(pts):
        for ox in (-boy, 0, boy):
            for oy in (-boy, 0, boy):
                d = (xx - px - ox) ** 2 + (yy - py - oy) ** 2
                kucuk = d < en1
                en2 = np.where(kucuk, en1, np.minimum(en2, d))
                idx = np.where(kucuk, i, idx)
                en1 = np.where(kucuk, d, en1)
    kenar = np.sqrt(en2) - np.sqrt(en1)
    taban = r.integers(renk_aralik[0][0], renk_aralik[1][0] + 1, tas_say).astype(np.float32)
    sicak = r.integers(-5, 12, tas_say).astype(np.float32)
    renkler = np.stack([taban + sicak, taban + sicak * 0.4, taban - sicak * 0.5], axis=1)
    img = renkler[idx]
    # taş kabarıklığı: merkeze yakın açık, kenara koyu
    kab = np.clip(kenar / (derz * 3.0), 0, 1)[..., None]
    img = img * (0.72 + 0.28 * kab ** yuvarlak)
    derz_m = (kenar < derz)[..., None]
    img = np.where(derz_m, np.array([92, 88, 82], np.float32), img)
    n = r.integers(-8, 9, size=(boy, boy, 1))
    img = (img + n).clip(0, 255).astype(np.uint8)
    return Image.fromarray(img, "RGB")


KAYNAK = os.path.join(CIKTI, "kaynak")   # .gdignore: Godot içe aktarmaz, sadece atlas girdisi
os.makedirs(KAYNAK, exist_ok=True)
dikissiz_tas(512, 170, ((116, 110, 104), (140, 134, 126)), 2.6, 7).filter(ImageFilter.SMOOTH).save(os.path.join(KAYNAK, "doku_arnavut.png"))


def tas_kaldirim(boy=512):
    img = Image.new("RGB", (boy, boy), (150, 145, 138))
    d = ImageDraw.Draw(img)
    r = random.Random(5)
    adim = boy // 8
    for j in range(8):
        for i in range(8):
            c = 168 + r.randint(-10, 8)
            d.rectangle([i * adim + 3, j * adim + 3, i * adim + adim - 3, j * adim + adim - 3], fill=(c, c - 5, c - 12))
            d.line([i * adim + 3, j * adim + 3, i * adim + adim - 3, j * adim + 3], fill=(c + 18, c + 14, c + 8), width=2)
    a = np.asarray(img).astype(np.int16)
    a = (a + np.random.default_rng(3).integers(-7, 8, size=a.shape[:2] + (1,))).clip(0, 255).astype(np.uint8)
    return Image.fromarray(a)


tas_kaldirim().save(os.path.join(KAYNAK, "doku_tas_kaldirim.png"))

# ---------------------------------------------------------------- zemin atlası (4x4 hücre, her biri 512 px; 16 px sarmalı kenar)
def kum(boy=512):
    r = np.random.default_rng(11)
    a = np.zeros((boy, boy, 3), np.float32) + np.array([222, 200, 160], np.float32)
    n = r.normal(0, 9, (boy // 4, boy // 4))
    n = np.kron(n, np.ones((4, 4)))
    a += n[..., None]
    a += r.normal(0, 6, (boy, boy, 1))
    yy = np.arange(boy)[:, None]
    a += (np.sin(yy / boy * TAU_ * 6) * 5)[..., None] if False else 0
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


TAU_ = 2 * math.pi


def toprak(boy=512):
    r = np.random.default_rng(12)
    a = np.zeros((boy, boy, 3), np.float32) + np.array([128, 98, 70], np.float32)
    for olcek in (64, 16, 4):
        n = r.normal(0, 10, (boy // olcek, boy // olcek))
        a += np.kron(n, np.ones((olcek, olcek)))[..., None]
    img = Image.fromarray(a.clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))
    d = ImageDraw.Draw(img)
    rr = random.Random(4)
    for _ in range(120):
        x, y = rr.random() * boy, rr.random() * boy
        c = rr.randint(150, 185)
        d.ellipse([x - 3, y - 2, x + 3, y + 2], fill=(c, c - 10, c - 25))
    return img


def beton(boy=512):
    r = np.random.default_rng(13)
    a = np.zeros((boy, boy, 3), np.float32) + 168
    a += r.normal(0, 6, (boy, boy, 1))
    img = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    for i in (0, boy // 2):
        d.line([i, 0, i, boy], fill=(135, 135, 135), width=3)
        d.line([0, i, boy, i], fill=(135, 135, 135), width=3)
    return img


def karo_doku(boy=512):
    """Meydan taşı: büyük açık bej kareler, aralarda koyu derz, köşelerde küçük koyu kare."""
    img = Image.new("RGB", (boy, boy), (110, 100, 90))
    d = ImageDraw.Draw(img)
    r = random.Random(9)
    a = boy // 4
    for j in range(4):
        for i in range(4):
            v = 168 + r.randint(-12, 10)
            d.rectangle([i * a + 3, j * a + 3, i * a + a - 3, j * a + a - 3], fill=(v, v - 10, v - 24))
            d.rectangle([i * a - 9, j * a - 9, i * a + 9, j * a + 9], fill=(120, 72, 58))
    a2 = np.asarray(img).astype(np.int16)
    a2 = (a2 + np.random.default_rng(8).integers(-6, 7, size=a2.shape[:2] + (1,))).clip(0, 255).astype(np.uint8)
    return Image.fromarray(a2)


def zemin_atlasi():
    kaynaklar = [
        os.path.join(KOK, "assets/uretilen/doku_asfalt.png"),
        os.path.join(KAYNAK, "doku_arnavut.png"),
        os.path.join(KAYNAK, "doku_tas_kaldirim.png"),
        os.path.join(KOK, "assets/uretilen/doku_cimen.png"),
        os.path.join(KOK, "assets/uretilen/doku_parke.png"),
        os.path.join(KOK, "assets/uretilen/doku_kaldirim.png"),
        kum(), toprak(), beton(), karo_doku(),
    ]
    atlas = Image.new("RGB", (2048, 2048), (128, 128, 128))
    for i, k in enumerate(kaynaklar):
        if isinstance(k, str):
            if not os.path.exists(k):
                img = Image.new("RGB", (480, 480), (128, 128, 128))
            else:
                img = Image.open(k).convert("RGB")
        else:
            img = k
        img = img.resize((480, 480), Image.LANCZOS)
        hucre_ = Image.new("RGB", (512, 512))
        for ox in (-480, 0, 480):
            for oy in (-480, 0, 480):
                hucre_.paste(img, (16 + ox, 16 + oy))
        atlas.paste(hucre_, ((i % 4) * 512, (i // 4) * 512))
    atlas.save(os.path.join(CIKTI, "zemin_atlas.png"))


zemin_atlasi()

# lamba ışık lekesi
b = 128
yy, xx = np.mgrid[0:b, 0:b].astype(np.float32)
d = np.sqrt((xx - b / 2 + 0.5) ** 2 + (yy - b / 2 + 0.5) ** 2) / (b / 2)
a = np.clip(1.0 - d, 0, 1) ** 1.8
leke = np.zeros((b, b, 4), np.uint8)
leke[..., 0] = 255
leke[..., 1] = 214
leke[..., 2] = 150
leke[..., 3] = (a * 255).astype(np.uint8)
Image.fromarray(leke, "RGBA").save(os.path.join(CIKTI, "isik_havuzu.png"))

# ---------------------------------------------------------------- GDScript sabiti
satirlar = ["extends RefCounted",
            "## Bu dosya araclar/atlas_uret.py tarafından üretilir — elle düzenleme.",
            "## Karo adı -> atlas içindeki dikdörtgen (piksel: x, y, genişlik, yükseklik). Atlas %d px." % ATLAS,
            "",
            "const BOY := %d" % ATLAS,
            "const KARO := {"]
for ad, (x, y, w, h) in sorted(KAROLAR.items()):
    satirlar.append('\t"%s": Rect2(%d, %d, %d, %d),' % (ad, x, y, w, h))
satirlar.append("}")
satirlar.append("const VITRINLER := %s" % ("[" + ", ".join('"%s"' % v for v in VITRINLER) + "]"))
satirlar.append("const TABELALAR := %s" % ("[" + ", ".join('"%s"' % t[0] for t in TABELALAR) + "]"))
satirlar.append("## Zemin atlası (zemin_atlas.png) hücre sırası")
satirlar.append('const ZEMIN := {"asfalt": 0, "arnavut": 1, "tas": 2, "cimen": 3, "parke": 4, "kaldirim": 5, "kum": 6, "toprak": 7, "beton": 8, "karo": 9}')
yol = os.path.join(KOK, "betikler", "sehir", "atlas_harita.gd")
os.makedirs(os.path.dirname(yol), exist_ok=True)
with open(yol, "w", encoding="utf-8") as f:
    f.write("\n".join(satirlar) + "\n")
print("atlas:", len(KAROLAR), "karo ->", CIKTI)
