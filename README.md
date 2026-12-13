# Açık Dünya

Gerçek hayat RPG'si: tepeden bakan 3D kamera (GTA 1-2 havası), açık dünya mahalle, kendi karakterin.
Godot 4.3 + GDScript, GL Compatibility (eski telefonlarda da çalışsın diye).

## İndir (her gönderimde otomatik derlenir)
- Android: https://github.com/malisah61/acikdunya/releases/download/son-surum/acikdunya.apk
- Windows: https://github.com/malisah61/acikdunya/releases/download/son-surum/acikdunya.exe
- Linux: https://github.com/malisah61/acikdunya/releases/download/son-surum/acikdunya.x86_64

## Şu an oyunda (v0.2 — açık dünya şehir)
- **Büyük açık harita** (~1,7 × 1,3 km, sınırı orman ve deniz): 60 m'lik parçalar oyuncunun çevresinde arka planda üretilip yüklenir, uzaklaşanlar silinir — yükleme ekranı ve takılma yok
- **Semtler**: Merkez Mahalle (evin, bakkal, fırın, kahvehane, hastane), **Çarşı** (Arnavut kaldırımı, bitişik nizam dükkânlar), **Saat Kulesi Meydanı**, mahalleler, Yeşilköy (bahçeli kiremit çatılı evler), Sanayi Sitesi (oto tamirciler), parklar (çeşme, çay bahçesi), **Sahil — Kordon** (kafeler, balıkçılar, simitçi, vapur iskelesi ve vapur, deniz), orman kenarı
- **Türk sokağı görünümü**: pastel cepheler, beyaz pencere süsleri, panjurlar, kemerli pencereler, **cumbalar**, balkonlar, kat kornişleri, kiremit ve düz damlar (su deposu, merdiven başı, baca); **24 çeşit tabela** (FIRIN, KUYUMCU, BERBER, TERZİ, EMLAKÇI, KIRTASİYE, ECZANE, MANAV, KASAP, PASTANE, LOKANTA, ÇAY OCAĞI, BAKKAL, KAHVEHANE, HASTANE, KAFE, SAATÇİ, AYAKKABICI, BÖREKÇİ, BALIKÇI, OTO TAMİR, MARKET, KUAFÖR, KİTAPÇI), içi görünen **16 çeşit vitrin**, çizgili tenteler, süslü dökme demir sokak lambaları, saksılı ağaçlar, zebra geçitler
- **Detaylı karakterler** (iskeletli, tek çizim): takım elbise + kravat, yelek, hırka, önlük, doktor önlüğü, hastane forması, mont, iş yeleği + baret; etek, uzun etek; başörtüsü, kasket, aşçı şapkası; bıyık, sakal, gözlük, sırt çantası. Yürür, el sallar, oturur
- **Kalabalık**: 34 sakin büyük haritada kaldırımlarda dolaşır (yaya geçitlerinden karşıya geçer), gece ve yağmurda azalır; dükkân önlerinde esnaf "Buyrun!" diye seslenir
- **Hazır ücretsiz (CC0) eşyalar** (KayKit): park etmiş arabalar ve taksiler, banklar, çalılar; bakkalda sebze kasaları ve buzdolabı, kahvehanede yuvarlak masalar ve tabureler, fırında fırınlar ve ekmek kasaları, evde yatak-kanepe-dolap, hastanede yataklar. Kaynaklar: `assets/cc0/LISANSLAR.md`
- **Yeni iş: Fırın** (evin yanında) — taze ekmek al, hamur yoğurup simit diz (Fırın Çırağı → Hamurkâr → Fırın Ustası); Fırıncı Kemal Usta ile dostluk
- **Mini harita** (sağ üst; dokununca büyük şehir haritası), yeni semte girince semt adı
- Karakter oluşturma: isim, ten, saç rengi/modeli (kısa, uzun, kel, başörtüsü, topuz, kıvırcık), üst giysi (gömlek, tişört, ceket, hırka, yelek, mont), renkler, sakal, bıyık, gözlük
- İçine girilen binalar (girince ön cephe, üst katlar ve çatı kalkar): **Ev** (uyu), **Bakkal** (simit + ayran, raf dizme), **Fırın**, **Kahvehane** (çay, garsonluk; tavla oynayan amcalar), **Hastane** (nöbet)
- Meslekler ve kariyer basamakları, telefon menüsü, esnafla dostluk, günlük görevler, yan görevler (teyzenin ekmeği, memurun cüzdanı, işçinin yemeği), mahalle itibarı
- Gece-gündüz (24 dakikada bir gün): gece pencerelerin bir kısmı, vitrinler, tabelalar ve fenerler yanar, lamba altlarında ışık lekesi; yağmur, sis, şimşek
- Sesler: zemine göre adım, kapı, zil, kasa, ortam sesleri, müzik, esnaf ve sakin replikleri
- Otomatik kayıt

## Kontroller
- PC: WASD / oklar yürü, Shift koş, E eylem, fare tekerleği yakınlaş
- Telefon: sol alt joystick (sonuna kadar itince koşar), sağ alt eylem ve +/− düğmeleri

## Görseller nereden geliyor
- **Şehir cepheleri, tabelalar, vitrinler, zemin**: `araclar/atlas_uret.py` koddan çizer (telifsiz) → `assets/sehir/`. Zemin atlasına Sprite Atölye dokuları (asfalt, çimen, parke, kaldırım) girer.
- **Hazır 3D eşyalar**: CC0 (kamu malı) KayKit paketleri → `assets/cc0/` (lisanslar: `assets/cc0/LISANSLAR.md`). Yalnız CC0 eklenir.
- **Karakterler, lambalar, ağaçlar, saat kulesi, vapur, çay seti**: koddan.
- **Portreler, ikonlar, dokular**: Sprite Atölye (aşağıda).

## Sprite Atölye bağlantısı
Oyunun görselleri [Sprite Atölye](https://github.com/malisah61/sprite-atolye)'den gelir. Oyun, `assets/uretilen/` altında bulduğu her görseli kendiliğinden kullanır, yoksa düz renklerle çalışır.

| Dosya | Ne | Oyunda nerede |
|---|---|---|
| `assets/siparis.json` | portre, ikonlar ve 10 karakterin boydan görünümü (`kisi_*`) | sol üst panel, eylem düğmesi, esnafla konuşunca kişi kartı |
| `assets/siparis_ses.json` | oyunun ses listesi (efekt, ortam, müzik, replik) → `assets/ses/<tur>/<ad>.ogg` | `betikler/ses.gd` (autoload `Ses`), dosya yoksa sessiz |
| `assets/siparis_doku.json` | dikişsiz dokular (çimen, asfalt, kaldırım, sıva, parke, çatı, yaprak) | tüm dünya |

Sipariş vermek için: bu depoda Actions → **Atölyeye sipariş ver** (ya da `assets/siparis.json` değişince kendiliğinden başlar).

**Atölye tokenı (bir kere):** GitHub → Settings → Developer settings → Fine-grained tokens → Generate new token →
Repository access: yalnız `malisah61/sprite-atolye` → Permissions: **Actions: Read and write** → oluştur.
Sonra bu depoda Settings → Secrets and variables → Actions → New repository secret: ad `ATOLYE_TOKEN`, değer token.

**Karakterler:** `kisi_*` siparişleri önden, T-pozda, boydan çizim üretir (`assets/uretilen/karakterler/`). Bunlar şimdi kişi kartında görünür; sonraki adımda atölyenin 3D hattıyla (görsel → 3D → iskelet) oyundaki modellere dönüşecek. Sadece karakterler için: `sadece` alanına `kisi_oyuncu,kisi_bakkal_hasan,...` yaz.

**Kendi yüzün:** `assets/ben/foto.png` olarak önden net bir fotoğraf yükle, sonra siparişi `sadece: oyuncu_portre` ile çalıştır. Fotoğraf oyun paketine girmez.

## Telefon performansı notları
- Şehir 60 m'lik parçalar halinde **arka plan iş parçacığında** üretilir; sahneye kare başına en fazla ~3 ms'lik adımlarla eklenir, silme kare başına bir parça.
- Bir parçanın tüm binaları ve sokak eşyaları **tek çizim** (atlas dokulu birleşik mesh), zemini tek çizim, KayKit eşyaları paket başına tek çizim. Ekranda ~75–150 çizim çağrısı.
- Sokak lambaları gerçek ışık değil: en yakın 12 lambanın ışık lekesi gölgelendiricide hesaplanır. Pencerelerin gece yanması da gölgelendiricide.
- Oyuncu ile kamera arasına giren duvar ve çatılar gölgelendiricide delinir (oyuncu hep görünür).
- Karakterler iskeletli tek mesh; uzaktaki sakinler canlandırılmaz ve gölge çizmez.
- Ölçüm: `godot --headless -- --performans` (Derle iş akışında her gönderimde çalışır, sonuç iş özetinde). Son ölçüm (GitHub derleme makinesi, 13 Aralık): 26.729 kare, ort. 6,9 ms/kare, en kötü 7,4 ms, **33 ms üstü kare yok**; parça üretimi arka planda ort. 4,9 ms, sahneye ekleme adımı ort. 0,2 ms (en çok 1,1 ms).
- 14 Aralık gecesi (trafik, vapur, martılar, cephe ayrıntıları, berber eklendikten sonra; bulut makinesi): ort. 6,9 ms/kare, en kötü 7,2 ms, 33 ms üstü kare yok; parça üretimi arka planda ort. 6,1 ms; sahneye ekleme ort. 0,24 ms (en çok 1,5 ms). Önizleme sahnelerinde 49–103 çizim çağrısı (önce 58–107), üçgen ≤ 248 bin. İç mekânlar oyuncu dışarıdayken gizlenir; araçlar paylaşılan mesh, gölge yalnız 40 m içinde; martılar tek MultiMesh.

## Yol haritası
1. Atölyeden 3D karakter (görsel → 3D → iskelet) ve fotoğraftan sana benzeyen oyuncu modeli
   - [x] 9 karakterin önden boydan görünümü (atölyeden, `assets/uretilen/karakterler/`)
   - [ ] Görselleri atölyenin 3D hattıyla (önce dükkân sahipleri: Hasan, Rıza, Dr. Selin, Ayşe — duran karakterler, iskelet gerekmez) (TripoSR → model.glb) modele çevirip kutu karakterlerin yerine koymak
   - [ ] Oyuncu: `assets/ben/foto.png` yüklenince portre ve görünüm
2. Yeni bölgeler ve parça parça yüklenen büyük harita
   - [x] Çarşı, saat kulesi meydanı, mahalleler, Yeşilköy, sanayi, parklar, sahil-kordon-iskele, deniz, orman kenarı
   - [x] Arka planda üretilen parçalar, mini harita ve büyük şehir haritası
   - [x] Trafik: havuzdan arabalar ve taksiler (sağ şerit, kavşakta dönüş, oyuncu/yaya/araç önündeyse durur, korna)
   - [x] Sahil: iskeleye gelip giden çift başlı vapur (düdük), süzülen martılar
   - [ ] Tramvay, otobüs; durakta bekleyenler
   - [ ] Çizim çağrısı her sahnede ≲ 80 (14 Aralık: bakkal 103, kahvehane 94, berber 94, fırın 93, ev önü 91)
   - [ ] Çarşıdaki dükkânların bir kısmına girilebilsin (berber: saç değiştir, kuyumcu, terzi: kıyafet al)
3. Meslekler ve mini oyunlar (acil nöbeti, taksi, esnaflık), kariyer basamakları
   - [x] Kariyer basamakları (hastane, bakkal) ve bakkalda mesai
   - [x] Kahvehanede garsonluk
   - [x] Fırında mesai, fırından ekmek (CC0 fırın, hamur masası, ekmek kasaları)
   - [ ] Taksi şoförlüğü
   - [ ] İş başında küçük mini oyunlar (acil nöbetinde hasta sırası, rafları doğru dizme)
4. Ev kiralama/satın alma, eşyalar, araba kullanma
5. Komşularla ilişki, yan görevler, telefon menüsü
   - [x] Telefon menüsü (temel: durum, meslekler, ipucu) ve sakinlerin selamlaşması
   - [x] Esnafla dostluk puanı (indirim, bahşiş)
   - [x] Günlük görevler (telefonda), mahalle itibarı, ilk yan görev (teyzenin ekmeği)
   - [x] Memurun kayıp cüzdanı, işçinin yemeği (sesli istek ve teşekkür)
   - [ ] Öğrencinin dersi, sakinlerle kişisel dostluk (adlı sakinler)
6. Hava durumu, mevsimler, sesler
   - [x] Dikişsiz dokular (asfalt, çimen, kaldırım, parke, sıva, yaprak); çatı ve ekmek ikonu yeniden sipariş bekliyor
   - [x] Ses yöneticisi, efektler, zemine göre adım, gündüz/gece ortam, NPC replikleri, ses ayarı
   - [x] Kahvehane ve hastane iç ortam sesi, mahalle ve gece müziği (koddan sentez: `araclar/ses_sentez.py`)
   - [ ] Uzaktan kısa ezan (sentezle olmaz; atölye ses sekmesi ya da lisanslı gerçek kayıt bekliyor)
   - [ ] Sprite Atölye ses sekmesinden üretim (hazır olunca sentez seslerin yerine)
   - [x] Daha çok replik (öğrenci, memur, işçi, kadın; teşekkür ve terfi tepkileri)
   - [x] Yağmur ortam sesi ve gök gürültüsü (sentez)
   - [ ] Görev/terfi seslerinin atölyeden daha iyisi
   - [x] Yağmur (damlalar, sis, şimşek, şemsiyeli sakinler)
   - [ ] Islak zemin parlaması ve su birikintileri, rüzgâr, kar; mevsimler
