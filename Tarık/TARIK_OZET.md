# Mastermind Projesi — Member 3 (Tarık) Çalışma ve Sunum Özeti

Bu doküman, projede **Member 3 (Tarık)** olarak geliştirdiğin tüm modülleri, donanım mantığını, test sonuçlarını, ekip içi bağlantı noktalarını ve sunumda anlatacağın başlıkları özetler.

---

## 1. Benim Görevim Ne?

Mastermind oyununda **FSM kontrolcüsü** sadece ne zaman ne yapılacağına karar verir; gerçek hesaplamalar ve kart üzerindeki kullanıcı etkileşimi (butonlar, LED'ler, 7-segment ekran) **Datapath + I/O** tarafında yapılır.

Member 3 olarak senin sorumluluğun:
1. **`match_logic.v`** — Gizli kod ile tahmin arasındaki **exact** ve **partial** eşleşme sayısını hesaplamak.
2. **`feedback_regs.v`** — `exact` / `partial` sonuçlarını saklamak, FSM'e `exact_four` sinyalini üretmek ve 16 LED'i süren **feedback register**'ı yönetmek.
3. **`debounce.v` + `edge_detect.v`** — Basys 3 butonlarındaki kontak sıçramasını temizleyip her basışta **tam 1 clock'luk tek darbe** üretmek.
4. **`seg7_driver.v`** — 4 haneli 7-segment ekranı (~1.5 kHz) tarayıp 0–7 rakamlarını sürmek.
5. **`datapath_diagram.drawio`** — Tüm sistemin Datapath + Controller blok diyagramı.

---

## 2. Modül Modül Donanım Mantığı (Sunumda Anlatılacaklar)

### A. `match_logic.v` (Kombinasyonel Devre)
- **Girişler:** `code[11:0]` (4 × 3-bit, rakamları **tekrarsız** 0–7) ve `guess[11:0]` (4 × 3-bit, rakamları **tekrarlı olabilir**).
- **Exact Match:** Aynı pozisyondaki 4 karşılaştırıcının toplamı:
  - `e_i = (c_i == g_i)` → `exact = e3 + e2 + e1 + e0` (0..4, 3-bit).
- **Partial Match:** Gizli kodda tekrarlı rakam olmadığı için, her kod rakamının tahminde **en az bir kez** geçip geçmediğine bakılır (16 karşılaştırıcı + OR):
  - `m_i = (c_i == g3) | (c_i == g2) | (c_i == g1) | (c_i == g0)`
  - `common = m3 + m2 + m1 + m0`
  - **`partial = common - exact`**
- **Hocanın sorabileceği kritik soru: "Tahminde aynı rakam 4 kez girilirse (ör. `1111`) neden fazla saymıyor?"**
  - *Cevap:* Çünkü döngüyü tahmin üzerinden değil **gizli kodun tekrarsız rakamları** üzerinden kuruyoruz ve her satırda **OR** kullanıyoruz. Kod `1234`, tahmin `1111` iken `c3 = 1` satırının OR sonucu yine `1` olur (`common = 1`, `exact = 1`, `partial = 0`). Ayrıca `e_i = 1` ise `m_i` de mutlaka `1` olduğundan `common >= exact` her zaman sağlanır, çıkarma asla negatife düşmez.

| Senaryo | Kod | Tahmin | Exact | Common | Partial |
|---|---|---|:---:|:---:|:---:|
| Perfect guess | `1234` | `1234` | 4 | 4 | 0 |
| All wrong | `1234` | `5677` | 0 | 0 | 0 |
| Only partial | `1234` | `4321` | 0 | 4 | 4 |
| Mixed | `1234` | `1326` | 1 | 3 | 2 |
| Repeated guess | `1234` | `1111` | 1 | 1 | 0 |

---

### B. `feedback_regs.v` (Register'lar ve LED Bar)
- FSM'den gelen kontrol sinyallerine göre çalışır:
  - `GEN_CODE` (`fb_clr = 1`): Tüm register'lar ve LED'ler sıfırlanır.
  - `CHECK_EXACT` (`exact_load = 1`): `exact` değeri `exact_reg`'e kaydedilir; `exact_four = (exact_reg == 3'd4)` üretilip FSM'e gönderilir.
  - `CHECK_PARTIAL` (`partial_load = 1`): `partial` değeri `partial_reg`'e kaydedilir.
  - `SHOW_FEEDBACK` (`fb_load = 1`): 16-bit `leds` register'ı güncellenir ve oyuncu bir sonraki tahmini girerken ekranda sabit kalır.
- **Basys 3 LED Haritası (Thermometer / Bar kodlama):**
  - `LD3–LD0`: Exact sayısı kadar LED yanar (0–4 LED)
  - `LD7–LD4`: Partial sayısı kadar LED yanar (0–4 LED)
  - `LD15–LD8`: Kullanılan deneme sayısı kadar LED yanar (0–8 LED)
- **Entegrasyon Notu (Member 2 & 4 için):** `SHOW_FEEDBACK` durumunda `fb_load` ve `attempt_inc` aynı clock'ta aktif olur. `attempt_cnt` sayaç çıkışı o clock kenarından önce `0..7` olduğu için `feedback_regs` içinde `attempt_cnt + 1` (`1..8`) kullanılarak 1. tahminde 1 LED, 8. tahminde 8 LED yanması garanti edilir.

---

### C. `debounce.v` ve `edge_detect.v` (Buton Koşullandırma)
- Mekanik butonlara basıldığında kontaklar birkaç milisaniye boyunca 0–1 arasında sıçrar (bounce). Doğrudan FSM'e bağlansa tek basışta birden fazla tahmin gönderilmiş olur.
- **`debounce.v`:**
  1. Asenkron buton girişini **2 flip-flop senkronizatör** ile 100 MHz clock'a senkronize eder (metastability koruması).
  2. Giriş `CNT_MAX` clock boyunca kesintisiz sabit kalmadan çıkışı değiştirmez.
  3. `CNT_MAX` bir **`parameter`** olarak yazılmıştır: Basys 3'te `1_000_000` (~10 ms), simülasyonda `5` (hızlı test için).
- **`edge_detect.v`:**
  - Temizlenen sinyali 1 clock geciktirip `pulse_out = sig_in & ~sig_d` ile yükselen kenarda **tam 1 clock'luk darbe** üretir. Oyuncu butona uzun süre basılı tutsa bile FSM'e sadece 1 darbe gider.

---

### D. `seg7_driver.v` (4 Haneli 7-Segment Sürücüsü)
- Basys 3 üzerindeki 7-segment display **Common Anode (Active-Low)** yapıdadır: `an[3:0]` ve `seg[6:0]` sinyalleri **`0` iken yanar, `1` iken söner**.
- 4 hanenin segment bacakları ortak olduğu için **zaman bölmeli çoğullama (time-division multiplexing)** yapılır:
  - `REFRESH_BITS` parametresi kartta `18` (~1.5 kHz hane tarama hızı → gözle titreme görülmez), simülasyonda `4` yapılır.
  - Her adımda sadece 1 anot aktif (`0`) edilir ve o haneye ait 3-bit rakam (0–7) 7-segment koduna (`{g,f,e,d,c,b,a}`) çevrilir.
- `blank` girişi ile `WIN` durumunda ekran kolayca yanıp söndürülebilir.

---

## 3. Doğrulama / Test Özeti

Her modül kendi **self-checking testbench**'i ile Vivado Behavioral Simulation'da doğrulandı:

| Modül | Testbench | Doğrulananlar | Sonuç |
|---|---|---|---|
| `match_logic.v` | `tb_match.v` | PDF Bölüm 8'deki tüm senaryolar + bağımsız iki geçişli referans modelle **10.000 rastgele test** | ALL TESTS PASSED (0 hata) |
| `feedback_regs.v` | `tb_feedback_regs.v` | FSM sırası (`exact_load` → `partial_load` → `fb_load`), `exact_four`, INPUT sırasında LED tutma, `fb_clr` sıfırlama | ALL TESTS PASSED (0 hata) |
| `debounce.v` + `edge_detect.v` | `tb_button.v` | Kısa parazit reddi, sıçramalı basış + uzun basılı tutmada **tek 1-clock darbe**, sıçramalı bırakma, ikinci basış | ALL TESTS PASSED (0 hata) |
| `seg7_driver.v` | `tb_seg7_driver.v` | 4 hanenin sırayla taranması, 0–7 tüm rakamların active-low kodları ve `blank` modu | ALL TESTS PASSED (0 hata) |

---

## 4. Ekip Arkadaşlarına Teslim (Handoff)

- **Muhammet Necati (Member 4)'ye verilecek dosyalar:**
  - `match_logic.v`, `feedback_regs.v`, `debounce.v`, `edge_detect.v`, `seg7_driver.v`
  - Testbench'ler: `tb_match.v`, `tb_feedback_regs.v`, `tb_button.v`, `tb_seg7_driver.v`
- **Diyagram (`datapath_diagram.drawio`):**
  - `draw.io` (veya [app.diagrams.net](https://app.diagrams.net)) ile açıp **File → Export as → PNG** diyerek sunum slaytına ekleyebilirsin.
- **Sunum Slayt Önerisi (Member 3 bölümü — 4-5 slayt):**
  1. **Datapath Blok Diyagramı** (`datapath_diagram.drawio` PNG'si)
  2. **Match Logic** (4×4 matris fikri, `partial = common - exact` formülü, neden tekrarlı tahminde çalıştığı + 5 örnek tablo)
  3. **Feedback Register ve LED Bar** (`exact_four` + Basys 3 LED dağılımı)
  4. **Buton Koşullandırma ve 7-Segment Sürücüsü** (2-FF sync + debounce + edge detect + active-low multiplexing)
  5. **Birim Test Sonuçları** (Vivado waveform ekran görüntüsü + 10.000 rastgele test sonucu)
