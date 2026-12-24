# Teknik Mimari ve Yol Haritası — Godot 4.8 (iOS)

## 1. Mevcut Proje Durumu
- Godot projesi: [project.godot](file:///d:/Projeler/internet_kafe/internet-kafe/project.godot) (`Godot 4.8`, `Mobile` renderer, boş proje).
- Kod yazımı henüz başlamadı; önce tasarım omurgası kilitleniyor.

---

## 2. Önerilen Klasör Yapısı

```text
internet-kafe/
├── assets/
│   ├── art/            # Karakterler, döner şişi, tezgâh, malzemeler, mekan
│   ├── audio/          # Cızırtı, bıçak, zil, diyalog sesi, ambiyans
│   └── fonts/
├── data/               # Koddan bağımsız veri tanımları
│   ├── characters/
│   ├── dialogues/
│   ├── events/
│   ├── menu_items/
│   └── upgrades/
├── scenes/
│   ├── main/           # MainMenu, GameRoot
│   ├── gameplay/       # Counter, DonerSpit, Grill, PrepBoard, CustomerQueue
│   └── ui/             # HUD, DialogueBox, DailyReport, SupplierModal, InspectorModal
├── scripts/
│   ├── core/           # GameState, DayCycleManager, SaveManager, EventBus
│   ├── systems/        # DonerCookSystem, OrderSystem, EconomyManager, DebtManager
│   └── narrative/      # DialogueManager, RelationshipManager, StoryFlags
└── tests/              # Basit birim/kayıt testleri
```

---

## 3. Çekirdek Modüller (Düşük Bağlılık, Signal Tabanlı)

- **`EventBus` (Autoload):** Modüller arası olay iletimi (`order_completed`, `meat_burned`, `debt_due`, `inspection_triggered`).
- **`GameState` (Autoload):** Aktif gün, para, borç, itibar, açılan ekipmanlar (tavuk → et → ocakbaşı).
- **`DayCycleManager`:** `MORNING → SERVICE → CLOSING` durum makinesi.
- **`DonerCookSystem`:** Dönüş açısı, bölge bazlı pişme (`raw`, `juicy`, `crispy`, `burned`), ateş seviyesi (`low`, `medium`, `high`), kesme hızı → dilim kalitesi.
- **`OrderSystem`:** Sipariş üretimi, malzeme kontrolü, "karışık" desteği (*yarım tavuk / yarım et yasak kuralı*).
- **`EconomyManager` & `DebtManager`:** Gelir/gider, toptancı fiyatı/kalitesi, veresiye/vade/güven hesabı.
- **`DialogueManager` & `RelationshipManager`:** Koşullu diyalog, seçimler, `trust_level`, `bribe_history`, müşteri hafızası.
- **`SaveManager`:** Sürümlü JSON kayıt (`save_version`), eksik alanlara güvenli varsayılan, yarım yazılmaya karşı geçici dosyaya yazıp taşıma (atomic write).

---

## 4. iOS & CI/CD Notu ([github_action.md](file:///d:/Projeler/internet_kafe/.agents/skills/github_action.md) Uyarlaması)

Mevcut [github_action.md](file:///d:/Projeler/internet_kafe/.agents/skills/github_action.md) rehberi **Expo / React Native** için yazılmıştır. **Public → Derle → Private** stratejisi aynı kalacak, ancak workflow adımları **Godot 4.8 iOS export** pipeline'ına uyarlanacaktır:
1. `macos-latest` runner'da Godot 4.8 headless + iOS export template'leri.
2. Godot projesini Xcode projesine export etme.
3. `xcodebuild` ile unsigned `.ipa` paketleme ve artifact yükleme.
4. `if: always()` ile `secrets.REPO_ADMIN_TOKEN` üzerinden repoyu otomatik `private` yapma.

*Not: Gerçek bir başarılı GitHub Actions build alınana kadar iOS derlemesinin çalıştığı varsayılmayacaktır.*

---

## 5. Varlık (Asset) Öncelik Listesi (MVP İçin)
- **Döner Şişi (Tavuk):** Dönüş illüzyonu veren katmanlı sprite + pişme renk maskesi.
- **Bıçak & Ekmek/Lavaş:** Kesme ve sarma animasyonu için sade 2D görseller.
- **Tezgâh & Malzemeler:** Patates, turşu, domates, soğan, yeşillik, sos şişeleri, ayran/şalgam.
- **İlk Karakter Portreleri:** Rıza Usta, Cemil Bey, Müzeyyen Teyze, Arda, Selma Abla, Kemal Dayı.
- **Sesler:** Cızırtı (ateş seviyesine göre), bıçak kesme, tost basma, zil, kasa sesi.
- *Başlangıçta dürüstçe etiketlenmiş placeholder görseller kullanılacak, son aşamada nihai çizimlerle değiştirilecektir.*

---

## 6. Geliştirme Yol Haritası

- **Faz 1 — Ön Üretim (Tamamlanıyor):** GDD, hikaye/karakterler, ilk 5 gün, mimari.
- **Faz 2 — Teknik Temel:** Klasör yapısı, `EventBus`, `GameState`, `DayCycleManager`, `SaveManager`, boş çalışır sahne.
- **Faz 3 — İlk Oynanabilir Prototip (MVP):** Sadece **Tavuk Döner** — dönen şiş, ateş ayarı, pişme rengi, kaydırarak kesme, lavaş/malzeme/sarma, müşteri tepkisi, 1 tam gün.
- **Faz 4 — Esnaf Sistemleri:** Toptancı diyaloğu & pazarlık, veresiye/borç, zabıta denetimi & dürüstlük/münakaşa/rüşvet, temizlik & bıçak bileme.
- **Faz 5 — Büyüme & Ocakbaşı:** Et döner (+ karışık), ardından ocakbaşı (Adana, kuşbaşı şiş, köz/alev, düşürme riski) ve çırak.
- **Faz 6 — Hikaye & İçerik:** 12 karakterin tam yayları, ilk 30 günlük olay akışı, yemek yazarı ve rakip finali.
- **Faz 7 — Görsel/Ses Cilası & Dengeleme:** Nihai çizimler, ses tasarımı, ekonomi ve mobil performans testi.
- **Faz 8 — iOS Yayın / CI Pipeline:** GitHub Actions Godot iOS `.ipa` workflow'u, dokunmatik/ekran oranı doğrulaması.
