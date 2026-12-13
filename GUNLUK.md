# Geliştirme günlüğü

## 2026-12-14 (gece çalışması)
- **Trafik** (`betikler/trafik.gd`): 9 araçlık havuz (sedan, hatchback, stationwagon, taksi — KayKit CC0). Sağ şeritte gider, kavşakta Bezier eğriyle döner (düz gitmeyi biraz daha sever), Arnavut kaldırımlı sokakta yavaşlar. Önünde oyuncu, yaya ya da araç varsa durur; oyuncu yolu 2,5 sn'den uzun kapatırsa korna çalar; 5 sn sıkışırsa yaya/araca aldırmadan yavaşça geçer. Görüş dışında doğar/havuza döner; içerideyken 3, gece 3 araç. Araç başına tek çizim, gölge yalnız 40 m içinde.
- **Sahil** (`betikler/sahil_canli.gd`): iskeledeki vapur artık gelip gidiyor (İstanbul vapuru gibi çift başlı, dönmeden açılır), kalkışta/yanaşırken düdük; kamaralara cam şeritleri, can simitleri, bayrak. Kordonda süzülen 7 martı (tek MultiMesh) ve ara ara martı sesi. Oyuncu sahilden uzaksa uyur.
- **Görünüm** (birleşik mesh, ek çizim yok): pencere önü çiçeklikleri, pencere altı klimalar, balkonlarda saksılar / çamaşır ipleri / uydu çanakları, düz damlarda çanaklar; dükkân önlerinde manav tezgâhı (meyve-sebze kasaları), fırın/börekçi/pastane önünde ekmek-simit tezgâhı, kafe/çay ocağı önünde mermer masa + tabureler + çay, berber direği, kapı yanında çiçek saksıları. Dükkânlı binada tabela bandına bir şey konmaz.
- **Yeni iş: Berber** (bakkalın doğusundaki apartmanın zemini, `dunya.gd`): Berber Cemil Usta; "Saç tıraşı ol" (60 TL, ahbapta 50) saç modelini sırayla değiştirir (Kısa → Uzun → Kel → Topuz → Kıvırcık), enerji +6; "Müşteri tıraşla" mesaisi (3 saat; Berber Çırağı 120 → Kalfa 170 → Berber Ustası 230 TL). Günlük görevlere tıraş ve çıraklık eklendi. Berber koltuğu ve aynalı tezgâh koddan (CC0 berber koltuğu bulunamadı: aramada yalnız ücretli/telifli modeller çıktı), bekleme koltukları KayKit.
- **Performans**: iç mekânların eşyaları, esnafı ve eylem halkaları oyuncu dışarıdayken (ve duvar delinemeyecekken) gizleniyor → ev önü 99→91, bakkal 107→103 çizim. Önce: ort. 6,90 ms, en kötü 7,33 ms; sonra: ort. 6,90 ms, en kötü 7,24 ms, 33 ms üstü kare yok; parça üretimi 4,3 → 6,1 ms (arka planda, ayrıntılar arttı). Üçgen en çok 248 bin (trafik kavşağı).
- **Sesler** (8): sentez — korna, martı, vapur düdüğü, çarşı uğultusu, sahil (dalga + martı), uzak trafik (semte göre ortam katmanı: `Ses.semt`); Speko (gpt-4o-mini-tts, ash) — Berber Cemil selam ve teşekkür.
- **Görseller** (Sprite Atölye, 2 tur): ikon_kitap, ikon_makas (berber eylemlerinde), ikon_taksi (2. turda düzeltilmiş tarifle; taksi şoförlüğü için hazır).
- Not: Actions artefaktları bu oturumdan indirilemiyor (blob alanı ağ engelinde); çıktılar atölyenin `deneme-sonuclari` dalından alındı.
- **Sıradaki**: taksi şoförlüğü (araç kullanma; trafik hazır), terzi (kıyafet al), otobüs ve durakta bekleyenler, çizim çağrısını ≲ 80'e indirmek (karakter gölgeleri, iç KayKit paketlerini birleştirmek).

## 2026-12-13 (gündüz, kullanıcı isteği: "çay ocağı oyunu gibi görünsün, harita büyük olsun, kasmasın")
- **Açık dünya**: tek mahalle (200×200 m) yerine ~1,7 × 1,3 km'lik şehir. 60 m'lik parçalar `betikler/sehir/parca.gd` ile arka planda (WorkerThreadPool) üretilir, `akis.gd` oyuncunun çevresinde 5×5 parçayı tutar; sahneye ekleme kare başına ≤ 3 ms adımlarla, silme kare başına bir parça. Semtler: merkez mahalle, çarşı, saat kulesi meydanı, mahalleler, Yeşilköy, sanayi, park, sahil-kordon (iskele + vapur), deniz, orman kenarı.
- **Görünüm**: `araclar/atlas_uret.py` ile koddan cephe atlası (7 pencere tipi, cumba, kapılar, 16 vitrin, 24 tabela, tente, kiremit, düz dam, korkuluk, saat kadranı) ve zemin atlası (Arnavut kaldırımı, taş kaldırım, kum, toprak, beton, meydan taşı + Sprite Atölye asfalt/çimen/parke/kaldırım). Bina gölgelendiricisi duvarı bina rengiyle, panjur/tente/kapıyı ikinci renkle boyar; gece pencerelerin bir kısmı, vitrin ve tabelalar yanar; oyuncuyu örten duvar/çatı delinir. Kamera 55° → 50° (cepheler görünsün).
- **Karakterler**: `karakter.gd` baştan: iskeletli tek mesh; takım+kravat, yelek, hırka, önlük, doktor önlüğü, forma, mont, iş yeleği+baret, etek, başörtüsü, kasket, aşçı şapkası, bıyık, sakal, gözlük, çanta. Yürüme, el sallama, bekleme, oturma pozları. Karakter ekranına üst giysi, bıyık, gözlük eklendi.
- **Kalabalık**: `kalabalik.gd` 34 sakini büyük haritanın kaldırım ağında dolaştırır (yaya geçitleri), uzaklaşanı görüş dışından geri getirir; gece/yağmurda azalır. `esnaf.gd`: dükkân önlerinde havuzdan esnaf ("Buyrun!").
- **CC0 malzemeler**: KayKit City/Furniture/Restaurant Bits (GitHub, CC0) → `assets/cc0/` (73 model, lisans `assets/cc0/LISANSLAR.md`). Arabalar/taksiler/banklar sokaklarda; bakkal, kahvehane, fırın, ev ve hastanenin içleri bunlarla döşendi.
- **Yeni iş: Fırın** (evin doğusunda): taze ekmek (15 TL), fırın mesaisi (Fırın Çırağı → Hamurkâr → Fırın Ustası), Fırıncı Kemal ile dostluk; teyzenin ekmeği fırından da alınabilir. Yeni günlük görevler: fırın, ekmek, "çarşıya ya da sahile git".
- **Arayüz**: mini harita (dokununca büyük şehir haritası), semt adı.
- **Performans**: sokak lambaları gerçek ışık değil (en yakın 12 lambanın ışığı gölgelendiricide), gölge tek kademe 55 m, uzak sakinler gölgesiz ve canlandırmasız. `-- --performans` turu (GitHub derleme makinesi): 26.729 kare, ort. 6,9 ms, en kötü 7,4 ms, 33 ms üstü kare yok; parça üretimi ort. 4,9 ms (arka plan), sahneye ekleme adımı ort. 0,2 ms. APK 56 MB. Önizleme sahnelerinde 57–104 çizim çağrısı (bakkal 104, ev önü 94, kahvehane içi 93, fırın içi 91, çarşı gece 86 → hedef ≲ 80'in üstünde). Derle iş akışı her gönderimde turu çalıştırıp sonucu özete yazar.
- **Deneme modları**: `-- --performans`, `-- --onizleme=klasor` (9 ekran görüntüsü).
- Gece görevi yeniden açıldı (yeni yönle).
- **Sıradaki**: (1) 80'in üstündeki sahnelerde çizim çağrısını düşür (iç mekân KayKit eşyalarını tek çizime birleştir, karakter gölgelerini azalt); (2) ölçümler derleme makinesinde, gerçek telefonda kare süresi henüz ölçülmedi; (3) yol haritasındaki trafik / girilebilen çarşı dükkânları.

## 2026-11-25 (gece çalışması)
- Yeni: meslek/kariyer sistemi (`Oyun.MESLEKLER`). Hastane nöbeti artık Stajyer → Hemşire → Asistan Doktor → Uzman Doktor basamaklı (400 → 800 TL). Bakkalda "Rafları diz" mesaisi (4 saat, Çırak → Tezgâhtar → Kalfa). İş sayıları kayda yazılır.
- Yeni: Telefon menüsü (sağ alttaki "Telefon" düğmesi): saat, para, meslekler, terfiye kalan iş, ipucu. Açıkken oyun durur.
- İyileştirme (performans): 48 sokak lambasının direk ve başlıkları MultiMesh'e taşındı (~96 çizim çağrısı az); gece sadece oyuncuya en yakın 8 lambanın ışığı yanıyor, başlıklar parlıyor.
- İyileştirme (hissiyat): sakinler yanından geçince durup sana dönüp selam veriyor; acıkınca/yorulunca bir kere uyarı mesajı ve kırmızı yanıp sönen çubuk.
- Görseller: Sprite Atölye siparişi verilemedi — bu gece oturumun `sprite-atolye` deposuna erişimi yoktu ve bu depodaki `ATOLYE_TOKEN` secret'ı tanımlı değil ("Atölyeye sipariş ver" iş akışı bu yüzden hata verdi). `assets/ben/foto.png` de henüz yok.

## 2026-11-25 (gündüz, elle başlatılan tur)
- Görseller: yine sipariş verilemedi — oturumun `sprite-atolye` deposuna erişimi yok, `ATOLYE_TOKEN` hâlâ tanımlı değil. Doku siparişleri (`siparis_doku.json`, 7 doku, hepsi `"doku": true`) hazır bekliyor; `siparis.py` eki atölyeye erişim gelince yapılacak.
- Yeni: Kahvehanede garsonluk (3 saat; Çaycı Çırağı → Garson → Ocakbaşı Ustası, 110 → 200 TL).

## 2026-11-25 (gece çalışması, 2. tur) — sesler
- Yeni: `betikler/ses.gd` (autoload `Ses`). Efekt havuzu (6 düz + 6 konumlu), replik oynatıcı (kişi başına 25 sn'de bir), gündüz/gece ortam sesi (içeride kısılır, yumuşak geçiş), müzik katmanı (dosya gelince çalar), ses düzeyleri `user://ayarlar.json`'a yazılır. Dosya yoksa sessiz.
- Sesler bağlandı: zemine göre adım (asfalt/kaldırım/otopark, çim, bina içi), bina kapısı, bakkal zili, kasa (alışveriş ve maaş), simit yeme, çay kaşığı, düğme tıklaması, bildirim. Esnaf bölgesine girince selam repliği; hastaneye girince Hemşire Ayşe karşılıyor; uzun saçlı bazı sakinler "teyze" olarak sesli selam veriyor.
- Yeni: Esnafla dostluk (Tanıdık → Ahbap 5 → Dost 15): ahbapta simit 20 TL / çay 8 TL, dostta mesaide %10 bahşiş. Telefonda "Dostlar" bölümü ve ses ayarı kaydırıcıları. Kayda yazılır.
- Ses dosyaları (17, ~0,6 MB): 10 efekt + 2 ortam koddan sentez; 5 Türkçe replik Speko (gpt-4o-mini-tts). Liste: `assets/siparis_ses.json`, lisanslar: `assets/ses/LISANSLAR.md`. CC0 siteleri ağ engeline takıldı.
- Görseller: yine sipariş verilemedi — `ATOLYE_TOKEN` secret'ı tanımlı değil ve oturumun `sprite-atolye` deposuna erişimi yok. `assets/ben/foto.png` yok.

## 2026-11-25 (gece çalışması, 3. tur)
- Yeni: **Günlük görevler** (`Oyun.GOREV_HAVUZU`): her gün 3 görev, ödüllü; hepsi bitince +50 TL. Telefonda "Bugünün görevleri" (yazı kaydırılabilir oldu). Kayda yazılır.
- Yeni: **Yan görev — teyzenin ekmeği** ve **mahalle itibarı** (Yeni gelen → Mahallenin gözdesi).
- İyileştirme: sakinlerin tipi var (teyze, kadın, öğrenci, memur, işçi) — her biri kendi cümlesi ve sesiyle selam verir. Mesaj süresi satır sayısına göre uzuyor.
- Sesler (14 yeni): Speko ile 7 replik (öğrenci, memur, işçi, kadın selamı; Hasan ve Rıza teşekkürü; Dr. Selin terfi tebriği); koddan sentez (`araclar/ses_sentez.py`): kahvehane ve hastane iç ortamı, mahalle ve gece müziği, uyku, görev tamam, terfi fanfarı. İç mekâna girince o binanın ortam sesi açılıyor, müzik kısılıyor. Ezan: sentezle saygılı olmayacağı için atlandı.
- Atölye: `siparis/siparis.py`'ye `"doku": true` → `tileable=true, auto=false` eki gönderildi. Bu oturumun atölyeye erişimi var; karakter ve ikon siparişi verildi.
- Görseller (Sprite Atölye, 3 tur): 9 karakter görünümü seçildi (`assets/uretilen/karakterler/`: bakkal Hasan, kahveci Rıza, Dr. Selin, hemşire Ayşe, teyze, öğrenci, memur, işçi, kadın), ikonlar: çay, nöbet, yatak, simit, raf (bakkal mesaisi), tepsi (garsonluk), telefon. Hemşire (anime çıkmıştı), kadın (iki kişi) ve simit (çörek gibi) tarifleri düzeltilip 2. turda yenilendi. Ekmek ikonu kötü çıktı, tarifi düzeltildi.
- Dokular (ilk kez, dikişsiz): asfalt, çimen, kaldırım, parke, sıva, yaprak — 512 px. Çatı beyaz lekeli çıktı, tarifi düzeltildi; şimdilik düz renk.
- `assets/ben/foto.png` hâlâ yok: `kisi_oyuncu` ve `oyuncu_portre` atlandı.

## 2026-11-26 (gece çalışması)
- Yeni: **Hava durumu — yağmur.** Saatte %10 ihtimalle 1-3 saatlik yağmur: damlalar (CPU parçacık, 450 adet, kamerayı izler; içeride kapanır), kapalı gök, hafif sis, ara ara şimşek + gök gürültüsü. Dışarıda ıslanınca yorulma ×1,3. Sakinlerin %70'i şemsiye açıp hızlanıyor, şemsiyesizler evine koşuyor; yağmura özel selam sözleri. Kahvehaneye girince Rıza Usta "Yağmur dinene kadar bir çay içeriz" diyor. Hava kayda yazılır; telefonda hava ve kalan süre.
- Yeni yan görevler: **memurun kayıp cüzdanı** (parkta parlayan cüzdanı bul, memura ver: +80 TL, itibar +2) ve **işçinin yemeği** (alışverişte ona da simit + ayran al, götür: +50 TL). Teyzenin ekmeği artık sesli istek ve teşekkür.
- İyileştirme: sol üst panelde hava ikonu ve etkin yan görev satırı (ikonuyla); özel söz varken sakinin olağan selam repliği üst üste binmiyor.
- Duman testi artık ikinci kez `-- --yagmur --cuzdan` ile yağmur ve cüzdan açıkken çalışıyor.
- Sesler (10): sentez (`araclar/ses_sentez.py yagmur,gok_gurultusu,cuzdan_bul`): yağmur ortamı (dikişsiz 30 sn), gök gürültüsü, cüzdan bulma; Speko (gpt-4o-mini-tts): memur cüzdan isteği/teşekkür (echo), işçi yemek isteği/teşekkür (onyx), teyze ekmek isteği/teşekkür (shimmer), Rıza yağmur daveti (ash). Toplam ses 2,5 MB.
- Görseller (Sprite Atölye, 2 sipariş turu): ikon_cuzdan, ikon_ekmek (yeniden), ikon_hava_gunes, ikon_hava_yagmur, ikon_sefertasi (iki aday da çoklu çıktı → tek sefertası kırpıldı), doku_cati (düzeltilmiş tarif, dikişsiz, 2×2 döşemede dikiş yok).
- 3D karakter: denenemedi — GPU'suz `uc_boyut.yml` (TripoSR) iş akışını tetikleme izni bu oturumda verilmedi (görev yalnız siparis/uret akışlarını kullanıyor); `"hat": "komando"` ise Komando'ya özel iskelet dosyaları istiyor.
- `asistan/gercekci-karakterler` dalında karakter tariflerini fotogerçekçiye çeviren birleştirilmemiş değişiklikler var; main'e alınmadı (kullanıcı kararı bekliyor).
- `assets/ben/foto.png` hâlâ yok: `kisi_oyuncu` ve `oyuncu_portre` atlandı.
