# Açık Dünya — çalışma kuralları

- Kullanıcı (Mehmet Ali) ile her zaman **Türkçe** konuş; raporlar Türkçe.
- Motor: Godot 4.3 + GDScript, `gl_compatibility`. Sahne neredeyse tamamen koddan kurulur (`betikler/`).
- Görsel hedef (kullanıcı kararı, 13 Aralık 2026): kullanıcının paylaştığı "çay ocağı" oyunu gibi **canlı, detaylı Türk sokağı** —
  pastel cepheler, beyaz süslemeler, cumbalar, panjurlar, tabelalı dükkânlar, çizgili tenteler, süslü lambalar, Arnavut kaldırımı;
  karakterlerin kıyafetleri detaylı (takım, yelek, önlük, başörtüsü, hırka, bıyık, gözlük...).

## Dünya (açık dünya, büyük harita)
- `betikler/sehir/harita.gd`: 60 m'lik parçalar ve semtler (merkez mahalle, çarşı, saat kulesi meydanı, mahalle, Yeşilköy, sanayi,
  park, sahil/kordon, deniz, orman kenarı). Yollar 60'ın katlarında, 10 m; kaldırım 5–8 m; cepheler yol ortasından 8 m.
- `betikler/sehir/parca.gd`: bir parçayı SAF fonksiyonla üretir (WorkerThreadPool'da çalışır). **Arka plan işinde sahne ağacına,
  autoload'lara (Oyun, Ses) ve lambdalara dokunma**; sadece dizi üret.
- `betikler/sehir/akis.gd`: oyuncunun çevresinde 5x5 parça tutar, uzaklaşanı siler; sahneye ekleme kare başına ≤ 3 ms adımlarla,
  silme kare başına bir parça. Gece ışıkları (en yakın 12 lamba) gölgelendiriciye verilir — **sokak lambası için gerçek ışık yok**.
- `betikler/dunya.gd`: merkez mahalle (4 parça): içine girilen binalar (ev, bakkal, fırın, kahvehane, hastane), park, otopark.
  Kapılar +Z (güney, kameraya doğru) bakar. İçeri girince `ic_mekan.gd` binanın "Ust" mesh'ini (ön cephe, üst katlar, çatı) gizler.
- `betikler/sehir/bina_yapici.gd`: cephe üretici (atlas karoları + korniş, cumba, balkon, tabela, tente, çatı).
  `sokak_esyasi.gd`: lamba, ağaç, saksı, çeşme, saat kulesi, simit tezgâhı, durak, çay seti, raf, tavla.
- Birleşik mesh: bir parçanın binaları + eşyaları TEK çizim (atlas gölgelendiricisi), zemin TEK çizim (zemin atlası), KayKit eşyaları paket başına tek çizim.
- Kamera 50° eğik, kuzeye bakar; oyuncu ile kamera arasındaki duvar/çatı gölgelendiricide delinir, kameraya çok yakın yüzeyler silinir.
- Çarpışma: dünya = 1, oyuncu = 2; bölgeler (Area3D) yalnız 2'yi dinler. Her yerde y=0 zemin düzlemi var (parça gelmeden düşülmez).

## Görseller ve malzemeler
- Cephe/zemin atlası: `python3 araclar/atlas_uret.py` → `assets/sehir/` + `betikler/sehir/atlas_harita.gd` (karo adları).
  Yeni karo/tabela/vitrin eklemek için bu betiği genişlet, sonra `python3 araclar/doku_ice_aktar.py` (VRAM sıkıştırma + mipmap ayarları).
- Sprite Atölye: `assets/siparis*.json` → atölyenin **Sipariş** iş akışı → `assets/uretilen/`. Yeni dokular gelince `atlas_uret.py`'yi
  çalıştır (zemin atlası `assets/uretilen/doku_*.png`'den yapılır). Kod, görsel yoksa düz renge düşmeli.
- **Ücretsiz/telifsiz hazır malzeme (kullanıcı kararı, 13 Aralık):** iş senaryoları için gereken eşyalar (mobilya, mutfak, araç, sokak
  eşyası, hastane, fırın...) CC0 paketlerden alınabilir: KayKit (GitHub: KayKit-Game-Assets), Kenney, Quaternius, Poly Haven, ambientCG.
  Yalnız **CC0** (ticari kullanım serbest). Sadece kullanılan modeller `assets/cc0/<paket>/`'e kopyalanır, her ekleme
  `assets/cc0/LISANSLAR.md`'ye yazılır. Modeller `betikler/sehir/kaynaklar.gd` → `KAYKIT` tablosuna (ad, paket, dosya, ölçek) eklenir.
- Karakterler `betikler/karakter.gd`: iskeletli tek mesh (tek çizim). Yeni meslek/kıyafet → `esnaf_gorunum()` / `sakin_gorunum()`.
- `assets/ben/` kullanıcının kişisel fotoğrafı içindir; pakete girmez (export_presets dışlıyor), başka yere kopyalanmaz.

## Performans (telefonda kasma olmasın — her gece kontrol)
- Bütçe: kare başına ≤ 16.6 ms, çizim çağrısı ≲ 80, sahne ekleme adımı ≤ 3 ms, yeni gerçek ışık yok (iç mekân ışıkları hariç).
- Ölçüm: `godot --headless -- --performans` → şehri koşarak dolaşır, "PERFORMANS ..." satırlarını ve "PERFORMANS TAMAM" yazar.
  33 ms üstü kare ≤ 2 olmalı; yeni özellik bunu bozarsa kodu iyileştir (görsel kaliteyi düşürerek değil).
- Ekran görüntüsü: `xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -- --onizleme=/tmp/onizleme`
  (bu ortamda Godot yoksa github.com/godotengine/godot/releases'tan 4.3-stable indir).
- Paket boyutu: APK ≤ 150 MB.
- Her gönderim `Derle` iş akışını çalıştırır (duman testi + performans turu); betik hatasında derleme durur.
  Gönderdikten sonra `gh run list -L 2` ile sonucu kontrol et.
