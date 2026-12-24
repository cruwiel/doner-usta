# Dünya, Hikaye ve Karakter İncili — *Mahallede Bir Duman*

## 1. Dünya & Merkezi Hikaye

### Mekân: Çınaraltı Mahallesi
Eski esnaf dükkânlarının hâlâ ayakta kalmaya çalıştığı, akşamları çay ocaklarının ve maç seslerinin karıştığı sıcak bir mahalle.

### Açılış
Oyuncu, eski bir usta olan (babası/ustası) **Hüseyin Usta**'nın bıraktığı tek gözlü köşe büfesini devralır. Dükkânda yalnızca:
- Tek bir **tavuk döner şişi**,
- Eski ama dengeli bir **döner bıçağı**,
- Sayfalarında eski müdavimlerin veresiyeleri ve yarım notları bulunan **yıpranmış bir defter** vardır.

### Merkezi Çatışma
Karşı sokağa gösterişli, ucuz ve agresif kampanya yapan yeni bir zincir (**HızlıDöner Express**) açılır. Mahalledeki bazı esnaflar kepenk indirmiştir.
- **Ana Soru:** *Kaliteyi koruyup mahallenin gerçek tadı olarak mı ayakta kalacaksın, yoksa kısa yoldan (ucuz et, borç çevirme, rüşvet) mı hayatta kalmaya çalışacaksın?*

### 3 Perdelik İlerleme
1. **Perde 1 — Tek Şiş, Ayakta Kalma (Tavuk Döner):** Büfeyi temizle, ilk veresiye defterini aç, Rıza Usta ile anlaş, ilk zabıta sınavını ver.
2. **Perde 2 — İsim Yapma (Et Döner + Karışık):** Rakip fiyat kırar, toptancı maliyet krizi çıkar, maç günü yoğunluğu yaşanır, mahallede "en iyi döner kimde?" konuşulmaya başlar.
3. **Perde 3 — Ustalık (Ocakbaşı: Adana & Şiş):** Dükkân büyür, kritik denetim ve yemek eleştirmeni gelir; biriktirdiğin itibar, borç disiplini ve ahlaki seçimler (dürüstlük vs rüşvet) final tonunu belirler.

---

## 2. Çekirdek Karakter Kadrosu (12 Özgün Karakter)

| # | İsim | Rol | Görsel / Tavır | İlişki & Hafıza Kancası |
|---|---|---|---|---|
| 1 | **Rıza Usta** | Kasap / Toptancı | Geniş omuz, lekeli önlük, kalın kaş; sert ama sözünün eri | Eski ustanın arkadaşı. Borcunu ödersen mal ayırtır; geciktirirsen soğur. |
| 2 | **Cemil Bey** | Belediye Zabıtası | Ütülü üniforma, not defteri, ciddi bakış | Kuralcı ama gözü açık. Münakaşada inatçı; rüşvet verirsen anlık yumuşar ama ileride koz/gerilim biriktirir. |
| 3 | **Melih** | Rakip İşletmeci (*HızlıDöner*) | Parlak ceket, abartılı gülümseme, telefon elinde | Mahallenin değerini sadece ciro sanır. Şikâyet oyunları çevirip zabıtayı üstüne salabilir. |
| 4 | **Müzeyyen Teyze** | Mahallenin Gözü | Örgü şal, file torba, hızlı konuşma | Dedikodu = erken uyarı! *"Zabıta sokağın başında, tabureyi çek"* gibi istihbarat verir. |
| 5 | **Arda** | Üniversite Öğrencisi | Sırt çantası, kulaklık, yorgun göz | Az parayla gelir; öğrenciye iyi davranırsan ileride arkadaşlarını (maç günü) getirir. |
| 6 | **Selma Abla** | Gece Vardiyalı Hemşire | Pratik mont, sakin ve nazik ses | Hep *"çıtır olsun, soğansız"* ister. Sabırlıdır ama çiğ ete asla tahammülü yoktur. |
| 7 | **Kemal Dayı** | Emekli İşçi | Eski kasket, baston, gururlu duruş | Bazen *"yaz deftere"* der. Onu kırmazsan ileride mahalle toplantısında seni savunur. |
| 8 | **Turgay** | Taksici | Direksiyon eldiveni, aceleci ama esprili | Sabrı kısadır; sıcak ve hızlı verirsen iyi bahşiş + mahalle haberi bırakır. |
| 9 | **Emre** | Aday Çırak | Önüne büyük gelen tişört, sakar ama istekli | İleri aşamada işe alınır. Eğittikçe hızlanır; yanlış yaparsa üstlenmen veya uyarman gerekir. |
| 10 | **Derya** | Yerel Yemek Yazarı | Defter/kamera, sade şık giyim, dikkatli bakış | Önce sıradan müşteri gibi gizli gelir. Pişirme kaliten ve hijyenin inceleme yazısını belirler. |
| 11 | **Kadir** | Eski Mahalle Esnafı | Yorgun yüz, sade gömlek, çaycı/bakkal | Rakip yüzünden zorlanmıştır. Hikaye boyunca küçük esnaf dayanışmasını temsil eder. |
| 12 | **Neco** | Mahallenin Fırlama Genci | Şapka, hızlı konuşma, pazarlıkçı | Sürekli *"abi az daha et at"* der. Bazen ucuza kaçma/gri yol fikirleri getirir. |

### Ortak Karakter Hafıza Bayrakları (Örnek)
Her karakter için kodda basit, deterministik bayraklar tutulur:
- `trust_level` (güven / ilişki puanı)
- `owes_money` / `tab_open` (veresiye durumu)
- `served_raw_count` / `served_burned_count` (pişirme hatası hafızası)
- `bribe_history` (özellikle Cemil ve Müzeyyen dedikodusu için)
- `last_choice_tag` (önceki diyalog seçimi)

---

## 3. İlk 5 Günün Olay & Diyalog Akışı

### **Gün 1 — "İlk Ateş"** *(Öğretici & Tanışma)*
- **Sabah:** Rıza Usta dükkâna uğrar, küçük tavuk şişi bırakır.
  - *"Hüseyin'in emaneti bu. İlk şiş benden vadeli, ama yarın unutma."*
- **Mesai:** Basit siparişler (Arda ve Selma Abla). Ateş harareti, dönüş, kaydırarak kesme, lavaş sarma öğretilir.
  - *Pişmeden kesilirse (Selma Abla):* *"Oğlum bu tavuk hâlâ soğuk, ocağı biraz daha yak da öyle kes."*
- **Olay:** Müzeyyen Teyze gelir, karşı dükkânı işaret eder:
  - *"Karşıdaki parlak tabelalı yer yarın açılıyor, elini çabuk tut."*
- **Kapanış:** İlk küçük kâr + eski defterin ilk sayfası açılır.

### **Gün 2 — "Eski Defter"** *(Borç & Veresiye Tanıtımı)*
- **Sabah:** Rıza Usta'yla ilk kalite seçimi:
  - Seçenek A: **Ucuz tavuk** (kâr yüksek, yağlı/yanma riski fazla).
  - Seçenek B: **İyi tavuk** (maliyet yüksek, müşteri memnuniyeti yüksek).
- **Mesai:** Kemal Dayı gelir, çekinerek konuşur:
  - *"Emekli yatmadı evladım, bu sefer deftere yazabilir misin?"*
  - *Seçim:* **Yaz deftere** (güven +) vs **Olmaz dayı, nakit lazım** (nakit +, mahalle soğukluğu).
- **Olay:** Turgay (taksici) acele sipariş verir — hız testi.
- **Kapanış:** Küçük bir borç hatırlatması.

### **Gün 3 — "İlk Denetim"** *(Zabıta & Rüşvet İkilemi)*
- **Sabah:** Müzeyyen Teyze fısıldar: *"Bugün Cemil dolaşıyor, tezgâhı silmeden kepenk açma."*
- **Mesai:** Zabıta **Cemil Bey** habersiz gelir, yağlı tezgâh veya dışarıdaki tabureye bakar.
  - *Seçenek A — Sakin & Dürüst:* "Haklısın memur bey, hemen topluyorum." (Tezgâh temizse uyarı; kirliyse küçük ceza.)
  - *Seçenek B — Münakaşa:* "Karşıdaki koca tabela sokağı kapladı, bana mı takıldın?" (Gerilim yükselir; ceza büyüyebilir ama inatçı itibar.)
  - *Seçenek C — Rüşvet:* "Gel bir dürüm sarayım, üstü de çay parası olsun…"
    - Anlık sonuç: Cemil kısa duraksar; kabul ederse dosya kapanır **ama** `bribe_count += 1` ve ileride daha büyük risk doğar. Reddederse ağır ceza + güven çöküşü.
- **Kapanış:** Günlük rapor + seçimin kısa sonucu.

### **Gün 4 — "Karşıdan Koku Geliyor"** *(Rakip Baskısı)*
- **Sabah:** Melih (HızlıDöner) alaycı şekilde kapıdan bakar:
  - *"Usta hâlâ tek şişle mi uğraşıyorsun? İstersen sana biraz sos göndereyim."*
- **Mesai:** Müşterilerin bazıları fiyat sorar; Arda *"karşıda daha ucuz ama buranın tadı başka"* der.
- **Olay:** Öğleden sonra yoğun dalga; ocak hararetini iyi yönetmezsen et ya biter ya yanar.
- **Kapanış:** Rıza Usta'dan haber: *"İkinci şiş için para biriktirmeye başla, et döner zamanı geliyor."*

### **Gün 5 — "Mahallenin Sınavı"** *(İlk Hafta Finali)*
- **Sabah:** Küçük bir **borç vadesi** + **toptancı fiyat seçimi** (istersen yeniden veresiye isteyebilirsin).
- **Mesai:** Akşam küçük bir **mahalle maçı yoğunluğu** (peş peşe sipariş, yüksek sabır baskısı).
- **Olay:** Gizli **Derya** ilk kez sessizce gelip sade bir dürüm alır (oyuncu kim olduğunu henüz bilmez; sadece not aldığını görür).
- **Kapanış:** İlk hafta özeti, Rıza Usta güven durumu ve **Et Döner hedefi** ekrana gelir.

---

> **Not:** Tüm diyaloglar koddan bağımsız veri dosyalarında (`data/dialogues/*.json` veya `.tres`) tutulacak; yeni gün ve olay eklemek kod yazmadan mümkün olacak.
