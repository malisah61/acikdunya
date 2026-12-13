# Hazır 3D modeller — kaynaklar ve lisanslar

Bu klasördeki her şey **CC0 (kamu malı)**: ticari kullanım serbest, atıf zorunlu değil (Google Play dahil).
Yeni bir paket eklenirse buraya satır eklenir; CC0 olmayan (ör. CC-BY, "kişisel kullanım") hiçbir şey eklenmez.

| Klasör | Paket | Yazar | Kaynak | Lisans | Oyunda nerede |
|---|---|---|---|---|---|
| `kaykit_sehir/` | KayKit — City Builder Bits 1.0 (seçilmiş 13 model: 5 araba, bank, çalı, çöp konteyneri, yangın musluğu, koli, trafik lambası) | Kay Lousberg | https://github.com/KayKit-Game-Assets/KayKit-City-Builder-Bits-1.0 | CC0 1.0 (`kaykit_sehir/LICENSE.txt`) | Sokakta park etmiş arabalar ve taksiler, otopark, banklar, çalılar, sanayi kolileri |
| `kaykit_mobilya/` | KayKit — Furniture Bits 1.0 (24 model: yatak, kanepe, koltuk, masa, sandalye, raf, dolap, lambader, halı, tablo, kitap, kaktüs) | Kay Lousberg | https://github.com/KayKit-Game-Assets/KayKit-Furniture-Bits-1.0 | CC0 1.0 (`kaykit_mobilya/LICENSE.txt`) | Evin içi, hastane yatakları ve dolapları |
| `kaykit_restoran/` | KayKit — Restaurant Bits 1.0 (36 model: mutfak tezgâhı, fırın, ocak, buzdolabı, sebze kasaları, ekmek kasası, kavanozlar, yuvarlak masa, sandalye, tabure, tabak, tencere) | Kay Lousberg | https://github.com/KayKit-Game-Assets/KayKit-Restaurant-Bits-1.0 | CC0 1.0 (`kaykit_restoran/LICENSE.txt`) | Bakkal (kasalar, tezgâh, buzdolabı), kahvehane (masa, tabure, tezgâh), fırın (fırın, hamur masası, ekmek kasaları), sahil kafeleri, park çay bahçesi |

Dokular 1024 → 512 px küçültüldü (renk paleti dokusu; görüntü aynı, bellek 4 kat az).

## Koddan üretilenler (projeye ait, telifsiz)
- `assets/sehir/atlas_bina.png`, `maske_bina.png`, `zemin_atlas.png`, `isik_havuzu.png` — `araclar/atlas_uret.py` (cepheler, pencereler, cumba, 16 vitrin, 24 tabela, tente, kiremit, Arnavut kaldırımı, kum, toprak, beton, meydan taşı). Tabela yazı tipleri: Bitter ve Archivo Black (SIL Open Font License; yazılar dokuya çizildi, yazı tipi dosyası pakete girmez).
- Zemin atlasındaki asfalt, çimen, parke ve kaldırım dokuları Sprite Atölye'den (`assets/uretilen/doku_*.png`).
- Karakterler (`betikler/karakter.gd`), sokak lambası, ağaçlar, saat kulesi, çeşme, simit tezgâhı, vapur iskelesi, çay seti, tavla — koddan.
