# AETHERIA 3D: Kayıp Fenerlerin Labirenti (Godot 4.3+ Mobile 3D)

**`pro-mobile-game-studio`**, **`ac2-movement-and-feel`** ve **`oyun-kalitesi`** standartlarıyla sıfırdan **Godot 4.3+ (Mobile Renderer)** altyapısıyla kurulmuş 3D karanlık fantezi labirent oyunu.

## Özellikler
- **Yüklediğin Lira Karakteri (`assets/models/characters/Hero_Lira.glb`):** 360° Mixamo iskeletli (`idle` / `walk` / `run`) insan yürüyüşü + `LiraDresser` ile kemiklere (`BoneAttachment3D`) bağlı kobalt kapüşon, altın şerit, yüz/saç, pelerin, turkuaz iksir kesesi ve elinde parlayan kehribar Ruh Feneri (`OmniLight3D`).
- **AC II 3-Katmanlı Hareket Sistemi:** Gizli Yürüyüş (`🤫 GİZLİ` / `CTRL`), Koşu, Yüksek Profil Sprint (`⚡ SPRINT` / `SHIFT`) ve hasarsızlık pencereli Takla (`✦ TAKLA` / `SPACE`).
- **🔥 Fener Parlaması & ⚡ Yakın Kaçış:** Yakındaki Gölge Bekçilerini 3D şok dalgasıyla sersemlet (`🔥 PARLA` / `Q`), bekçilerin dibinden takla ile sıyrılıp `+150 YAKIN KAÇIŞ!` bonusu kazan.
- **🛒 Mabed Yükseltmeleri & Kalıcı Kayıt:** `user://aetheria_save_v2.json` ile Aether bankası, 4 kalıcı yükseltme (*Fener Alevi*, *Çevik Çizmeler*, *Gölge Pelerini*, *Ruh Zırhı*), en yüksek skor ve canlı parlaklık/ses/titreşim ayarları kaydedilir.
- **Mobil 60 FPS Mühendislik:** 60 Hz sabit fizik adımı (`_physics_process`), 72 ön-tahsisli `ParticlePool3D`, sıfır-dosya prosedürel `AudioStreamWAV` ses sentezi + `Input.vibrate_handheld` titreşim, sol başparmak sanal analog joystick ve canlı mini harita.

## Godot 4.3+ ile Nasıl Açılır?
1. [Godot Engine 4.3 veya 4.4](https://godotengine.org/download) sürümünü açın.
2. **Import** (İçe Aktar) butonuna tıklayın ve bu klasördeki `project.godot` dosyasını seçin.
3. Proje açıldığında **F5** (Play) tuşuna basarak doğrudan oynayabilirsiniz (Android APK veya Web HTML5 çıktısı için `Project > Export` kullanabilirsiniz).
