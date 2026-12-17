# MouseFix

Sol tuşu aşınmış farelerde oluşan istemsiz çift tıklamayı (switch bounce) engelleyen küçük bir Windows aracı.
Kurulum gerektirmez: sadece PowerShell (Windows'ta hazır gelir).

## Nasıl çalışır
Low-level mouse hook (`WH_MOUSE_LL`) ile sol tuş olaylarını dinler. Sol tuş bırakıldıktan sonra
**eşik süresi (varsayılan 80 ms)** içinde gelen yeni bir basma sahte kabul edilir ve yutulur (eşleşen bırakma da).
Bilinçli çift tıklamalar genelde 100–250 ms arayla olduğu için etkilenmez.
Yazılımla üretilen (injected) tıklara dokunulmaz.

## Kullanım
1. `MouseFix.vbs` dosyasına çift tıklayın — pencere açmadan arka planda başlar.
2. Sistem tepsisinde kalkan simgesi görünür. Üzerine gelince tık / engellenen sayısı görünür.
3. Sağ tık menüsü: **Ozet yaz**, **Logu ac**, **Cikis**.

Her açılışta başlatmak için `MouseFix.vbs` kısayolunu `shell:startup` klasörüne koyun.

## Ayar
`MouseFix.ps1` başındaki `$Threshold` değeri (ms):
- Hâlâ çift tıklıyorsa artırın (100–120).
- Bilinçli çift tıklamalarınız kaçıyorsa azaltın (60).

## Log
Aynı klasörde `MouseFix.log` oluşur:
```
2026-12-17 22:27:09.805  BASLADI     esik=80 ms
2026-12-17 22:30:12.441  ENGELLENDI  aralik=23 ms  konum=(812,440)  toplam engellenen=1
2026-12-17 22:31:05.102  GECTI       aralik=118 ms  (esige yakin, gercek cift tik olabilir)
2026-12-17 23:27:09.900  OZET (saatlik)  sure=1s 0dk  gecerli tik=340  engellenen=27  oran=%7.4
```
- **ENGELLENDI**: yutulan sahte tık ve iki tık arasındaki süre.
- **GECTI**: eşiğin hemen üstünde kalıp geçen tık — eşik ayarı için ipucu.
- **OZET**: saatlik, istek üzerine ve çıkışta yazılır.

## Sınırlamalar
- Yönetici olarak çalışan pencerelerde filtre çalışmayabilir (script'i yönetici olarak başlatmak gerekir).
- Bazı tam ekran oyunlar raw input kullandığı için filtreyi atlayabilir.
- Bu bir yamadır; kalıcı çözüm mikro anahtarı (ör. Omron D2FC-F-7N) değiştirmektir.

## Lisans
MIT
