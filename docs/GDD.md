# Oyun Tasarım Belgesi (GDD) — *Mahallede Bir Duman* (Çalışma Adı)

> **Not:** Bu proje başlangıçta internet kafe olarak düşünülmüş, ancak dokunsal etkileşim ve mobil oynanış gücü nedeniyle **2D hikaye odaklı Dönerci → Ocakbaşı simülasyonuna** evrilmiştir.

- **Tür:** 2D Dokunsal Esnaf Simülasyonu & Hikaye Oyunu
- **Motor:** Godot 4.8 (Mobile renderer, GDScript)
- **Hedef Platform:** iOS (iPhone, dokunmatik öncelikli)
- **Görsel İlke:** Sıcak, elle çizilmiş mahalle estetiği. Jenerik AI UI, gereksiz gradient ve aşırı yuvarlak kart kullanılmaz.

---

## 1. Yaratıcı Vizyon & Hook

Oyuncu, babasından/eski bir ustadan kalan tek gözlü, borçlu bir **tavuk döner büfesini** devralır. Amaç yalnızca hızlı sipariş vermek değil; **ateşi kontrol etmek, eti doğru kıvamda kesmek, esnaf kararları almak ve mahallede ayakta kalmaktır.**

**Çekirdek Fark (Hook):**
- **Dokunsal Zanaat:** Sürekli dönen şiş, ayarlanabilir ateş harareti, pişme rengi, kaydırarak kesme, sarma, ızgara basma.
- **Kademeli Büyüme:** Tavuk Döner → **Et Döner (+ Karışık)** → **Ocakbaşı (Adana, Kuşbaşı Şiş)**. *(Not: "Yarım tavuk, yarım et" siparişi yoktur; **karışık** vardır.)*
- **Gerçek Esnaf Gerilimi:** Toptancı pazarlığı, veresiye/borçlanma, belediye zabıtasıyla münakaşa ve **rüşvet ↔ dürüstlük** ikilemleri.
- **Canlı Mahalle Hikayesi:** Karşı sokağa açılan ucuz zincir rakip, dedikoducu mahalleli ve yaptığın seçimleri hatırlayan müdavimler.

---

## 2. Çekirdek Oynanış Döngüsü (Günlük Akış)

1. **Sabah (Hazırlık):**
   - Toptancıyla diyalog / pazarlık / kalite seçimi (gerekirse veresiye).
   - Günlük şiş boyutunu belirleme (küçük / orta / büyük).
   - Bıçak bileme, tezgâh silme, mangal/ocak hazırlığı (ileri aşamada).
2. **Mesai (Hizmet):**
   - Müşteriler gelir, net veya şifreli sipariş verir.
   - Ateş harareti ve şiş dönüşü takip edilir.
   - Pişen kısım kaydırarak kesilir; ekmek/lavaş, sos, malzeme, sarma, içecek tamamlanır.
   - Arada hikaye olayları, zabıta denetimi veya özel müşteri anları girer.
3. **Kapanış (Gün Sonu):**
   - Günlük ciro, malzeme/elektrik/kira/çırak gideri ve borç taksiti hesaplanır.
   - Kalan et/malzeme ziyanı veya ertesi güne devri işlenir.
   - Kısa müşteri tepki özeti ve ertesi günün ipucu gösterilir.

---

## 3. Ana Mekanikler Listesi

### 3.1. Döner Şişi & Pişirme *(Faz 1 — MVP)*
| Mekanik | Oyuncu Eylemi | Sonuç / Risk |
|---|---|---|
| Dönen şiş | Gözlemleme | Her yüz farklı hızda pişer |
| Ateş harareti | Kısık / Orta / Yüksek ayarı | Yüksek ateş hızlı pişirir ama dışı yanıp içi çiğ kalabilir |
| Pişme durumu | Renk ve cızırtı takibi | Çiğ → müşteri laf yapar, iade/itibar kaybı; Yanık → şikâyet |
| Et kesme | Yukarıdan aşağı kaydırma | Doğru hız: ince-çıtır yaprak; acele: kalın/dağınık parça |
| Alt tava | Kesilen eti bekletmeden kullanma | Uzun süre beklerse kurur/soğur |
| Şiş boyutu | Sabah seçim | Küçük biterse satış kaçar; büyük kalırsa ziyan |

### 3.2. Et Döner & Karışık *(Orta Aşama)*
- İkinci şiş eklenir (tavuk hızlı, et ağır/pahalı).
- İki ayrı ateş dengesi yönetilir.
- **"Karışık"** siparişler açılır *(yarım tavuk / yarım et yoktur)*.
- Kaliteli/yağlı et daha yüksek bahşiş getirir ama yanlış pişirme zararı büyüktür.

### 3.3. Ocakbaşı: Adana & Şiş *(İleri Aşama)*
- **Köz harareti:** Yağ damlayınca alev yükselir → şişi çekme veya kontrol.
- **Yelpaze:** Sönen kömürü canlandırma.
- **Şiş çevirme:** Bir yüzü yanmadan zamanında döndürme.
- **Adana düşürme riski:** Çok erken/sert çevirmede kıyma mangala dökülür.
- **Köz sebze:** Biber, domates, soğanı kenarda eşzamanlı pişirme.

### 3.4. Lavaş, Ekmek, Malzeme & Servis
- Ekmek, tombik, lavaş (dürüm), porsiyon tabak seçimi.
- Ekmeği döner yağına/salçasına bandırma (lezzet bonusu).
- Tost/ızgara basma (zamanlama — unutulursa yanar).
- Malzemeler: patates, turşu, domates, soğan, yeşillik, acı sos, ketçap/mayonez, sumak.
- Dürüm sarma (kaydırma — gevşek sarılırsa açılır), ikiye bölme, paket, içecek (ayran, şalgam, kola).

### 3.5. Esnaf, Ekonomi & Gri Alan Sistemleri
- **Toptancı ile Diyalog & Pazarlık:** Ucuz/yağlı vs kaliteli et; ilişki arttıkça fiyat avantajı ve özel mal.
- **Borçlanma (Veresiye & Kredi):** Acil malzeme veya büyütme için borç. Zamanında ödeme = güven; gecikme = suratsızlık, mal kesme, hikaye gerilimi.
- **Belediye Zabıtası & Denetim:** Hijyen, duman, taşan tabure, ruhsat kontrolü.
  - **Seçenekler:** *Dürüst & sakin savunma*, *Sert tartışma / münakaşa*, *Rüşvet teklifi*.
  - **Rüşvetin Sonucu:** Anlık cezadan/kapatmadan kurtarabilir ama **dedikodu riski, vicdan/itibar etkisi, ikinci seferde daha yüksek beklenti veya büyük patlama** yaratır.
- **Tezgâh Temizliği & Bıçak Bileme:** Yağ/kırıntı birikince hijyen düşer; kör bıçak kesimi zorlaştırır.
- **Yardımcı Çırak (İleri Aşama):** Temizlik/içecek/paket desteği; maaşlıdır, başlangıçta hata yapabilir.
- **Günlük Olaylar:** Maç günü izdihamı, yağmurlu sakin gün, yemek eleştirmeni, rakip indirimi, zabıta baskını.

---

## 4. MDA Özeti

| Sistem | Mekanik | Dinamik | Duygusal Deneyim (Estetik) |
|---|---|---|---|
| Döner pişirme & kesme | Ateş + dönüş + kaydırma | Hız vs kalite gerilimi | Ustalık, dokunsal tatmin |
| Müşteri tepkisi | Çiğ/yanık kontrolü + hafıza | Müdavim bağları ve mizah | Aidiyet, sıcaklık, gülümseme |
| Toptancı & borç | Pazarlık, veresiye, vade | Nakit akışı baskısı | Gerçek esnaf gerilimi |
| Zabıta & rüşvet | Denetim + ahlaki seçim | Kısa vadeli kazanç vs uzun vadeli risk | Merak, sonuç ağırlığı |
| Dükkân evrimi | Tavuk → Et → Ocakbaşı | Yeni eşiklerde ustalık tazeleme | Başarı, sahiplenme |

---

## 5. Ekonomi Prensipleri (Taslak — Dengeleme Faz 7'de)

- **Gelir:** Döner/ocak satışları, içecek, kaliteli pişirme/doğru sipariş bahşişi.
- **Gider:** Günlük et/tavuk/lavaş/sebze, tüp/elektrik/kömür, kira, çırak maaşı, borç taksiti, cezalar/rüşvet.
- **Tasarım Kuralı:** İlk 3 günde oyuncu iflasa sürüklenmemeli; ama kötü pişirme + gecikmiş borç somut baskı kurmalı.
- **Sayısal dengeleme** prototip oynandıktan sonra `data/` tabloları üzerinden test edilerek kesinleşecek (şu an uydurma rakam yazılmamıştır).

---

## 6. Mobil UX/UI İlkeleri (iPhone)

- Alt/orta bölge tek elle erişime uygun büyük dokunma hedefleri.
- Kesme ve sarma jestleri net görsel/işitsel geri bildirimle desteklenir (cızırtı, buhar, bıçak sesi).
- Koyu/parlak karmaşasından uzak, sıcak ve yüksek kontrastlı okunabilir tipografi.
- `gemini.md` uyumu: gereksiz kart yığını, yapay gradient ve şişirilmiş menü yok.
