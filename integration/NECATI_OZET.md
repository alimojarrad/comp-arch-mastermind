# Mastermind Projesi — Member 4 (Muhammet Necati) Özet ve Sunum Notları

Ayrıntılı teknik doküman: `INTEGRATION.md`. Bu dosya sunuma hazırlanmak için kısa özet.

## 1. Benim görevim

Diğer üç kişinin modüllerini birleştirip **çalışan tek bir oyun** yapmak ve bunu test etmek:

1. **`datapath.v`** — Sena'nın (LFSR, distinct checker, register'lar, sayaç) ve Tarık'ın (match logic, feedback register'ları) modüllerini tek blokta birleştirir.
2. **`mastermind_top.v`** — Kartın pinlerine bağlanan üst modül: butonlar → debounce → edge detect → FSM ↔ datapath → LED'ler ve 7-segment.
3. **`basys3.xdc`** — Basys 3 pin ataması (Digilent'in resmi XDC dosyasından).
4. **`tb_mastermind.v`** — Bütün oyunu kartın pinleri üzerinden oynayan, kendi kendini kontrol eden testbench.
5. Waveform görselleri, Vivado build script'i, kart demo kontrol listesi.

## 2. Sunumda anlatılacak tasarım kararları

- **Ekran ne gösteriyor?** IDLE: anahtarlar + 4 nokta yanık ("hazır"). Oyun sırasında: girilen tahmin. WIN: kod yanıp söner. LOSE: gizli kod gösterilir.
- **Power-on reset:** FPGA açılınca bütün flip-flop'lar 0 olur. LFSR seed'ini sadece reset'te alır; 0'da kalan LFSR hiç değişmez → kod hep 0000 → geçersiz → oyun GEN_CODE'da takılır. Bu yüzden top modül açılışta 15 clock boyunca kendini resetliyor.
- **Reset butonu (BTND)** debounce'dan değil 2-FF senkronizörden geçer: sıçrarsa sadece tekrar reset atar, zararı yok.
- **Parametreler:** debounce/refresh/blink sayaçları kartta büyük, simülasyonda küçük (PDF Bölüm 5 tavsiyesi). `USE_EQ_FSM = 1` ile Ali'nin denklem FSM'i kullanılıyor.

## 3. Test sonuçları

- **18/18 test geçti**, 12 786 kontrol, 0 hata — hem `case` FSM ile hem denklem FSM ile.
- PDF Bölüm 8'deki bütün testler: perfect guess, all wrong, only partial, mixed, repeated digits, out of attempts, win on last attempt, invalid code rejected, restart.
- Ekstra: oyun ortasında reset, yanlış durumda basılan butonların yok sayılması, gerçek LFSR ile oyun, **200 rastgele oyun** bağımsız referans modele karşı.
- **Durum diyagramındaki 15 okun hepsi + reset oku** en az bir kez kullanıldı.
- Testbench'in gerçekten hata yakaladığını göstermek için 3 kasıtlı bug denendi (WIN/LOSE önceliği ters, `partial = common`, AL yanlış sayıda) → üçünde de testler FAIL verdi.
- Yosys ile Artix-7 sentezi hatasız: ~130 LUT, 167 flip-flop.

## 4. Hocanın sorabileceği sorular

- **"8. tahminde kodu bilirse ne olur?"** → WIN. SHOW_FEEDBACK'te önce E4'e bakılıyor. Waveform: `figures/waveform_last_attempt.png` (sağ taraf, AL = 1 iken WIN).
- **"attempt_last neden 7'de 1 oluyor?"** → 8. tahminin SHOW_FEEDBACK'inde sayaç henüz 7 (artış aynı clock kenarında oluyor). FSM tam o anda AL'ye bakıyor.
- **"Kodu nasıl sabitlediniz?"** → Testbench LFSR register'ını `force` ile istediğimiz değere getiriyor (PDF'in "bypass the LFSR" dediği şey). T15'te ise force yok, gerçek LFSR ile oynanıyor.
- **"Her okun kullanıldığını nasıl biliyorsunuz?"** → Testbench her clock'ta (önceki durum, yeni durum) çiftini kaydediyor, sonunda 16 bitlik kapsama vektörünün tamamen 1 olduğunu kontrol ediyor; tabloda olmayan bir geçiş olursa hata veriyor.
- **"Butona bir kez basınca neden tek tahmin gidiyor?"** → debounce (sabit kalana kadar bekler) + edge detect (sadece yükselen kenarda 1 clock'luk darbe). Testbench'te her basış bilerek sıçramalı başlıyor.

## 5. Yapılması gerekenler (henüz yapılmadı)

- [ ] Vivado'da `build_vivado.tcl` ile bitstream üret, `timing.rpt`'ye bak
- [ ] Kartta test (`INTEGRATION.md` bölüm 5'teki kontrol listesi) ve yedek demo videosu
- [ ] Tarık'a: `tb_match.v` boş şablon olarak yüklenmiş, asıl dosyasını yüklesin; `edge_detect.v` düzeltildi, haberi olsun
- [ ] Waveform'lardan birini Ali'ye ver (FSM slaytı için)
- [ ] Sunum slaytları (`INTEGRATION.md` bölüm 8)
