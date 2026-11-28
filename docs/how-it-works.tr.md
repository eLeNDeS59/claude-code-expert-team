# Nasıl çalışır

[English](how-it-works.md) | Türkçe

## Parçalar

- **`CLAUDE.md`** `~/.claude/CLAUDE.md` içine gider. Claude'un her projede okuduğu anayasadır: güvenlik sınırları, iş
  akışı, ekip kuralları, kalite ve tasarım çıtası. Bir proje kendi `CLAUDE.md` dosyasını ekleyebilir; ikisi ayrıştığında
  daha sıkı kural geçerlidir.
- **`agents/*.md`** `~/.claude/agents/` içine gider. Her dosyanın başında bir bilgi bloğu (`name`, `description`,
  `tools`, `model`, bazılarında `effort`) ve o ajanın kısa kuralları vardır.
- **`tools/env-check.ps1`** `~/.claude/tools/` içine gider. Bilgisayarı okur, hangi araçların kurulu olduğunu ve
  eksiklerin resmî kaynaklardan nasıl kurulacağını yazar. Hiçbir şeyi değiştirmez.

## Bir işin akışı

1. **Uzman brifi.** `project-lead` senin gündelik sözlerini, alanın en iyi uzmanının yazacağı brife çevirir: amaç,
   adlarıyla standartlar, kabul ölçütleri, uç durumlar, yapılmayacaklar. Büyük işlerde önce senin dilinde iki üç
   satırlık bir "Bunu şöyle anladım" gelir.
2. **İşi boyutlandırma.** Küçük (birkaç dosya): lider yazar, bir inceleyen kontrol eder. Orta: bir yazar, bir ya da iki
   inceleyen; testler ve inceleme aynı anda, en çok 2 tur. Büyük: araştırma, tel çerçeveli plan, senin onayın, sonra
   yazar/inceleyen çiftleri, en çok 2 tur. Yalnız engelleyici ya da büyük bulgular yeni tur başlatır.
3. **Araştırma.** Hukuk ve lisanslar (`legal-ip-advisor`), güvenlik (`security-auditor`), rakipler ve sorunu çözen açık
   kaynak projeler için GitHub araması; kod yalnız serbest lisanslarla yeniden kullanılır.
4. **Plan ve tel çerçeve.** `ui-ux-architect` çizer (ASCII, Mermaid ya da SVG). Sen onaylamadan hiçbir şey kodlanmaz ya
   da kurulmaz.
5. **Yazar ve inceleyen çiftleri.** Her yazar brifle çalışır ve inceleyeniyle bir not dosyası (`docs/notes/<görev>.md`)
   paylaşır. İki yazar aynı dosyayı aynı anda değiştirmez.
6. **Gerçek hayat kontrolleri.** Önce gerçek hayat kuralları, ölçülebilen kuralların otomatik kontrole dönüşmesi,
   gerçek sonucun (ekran görüntüsü, çizim, sayılar) eleştirmen gözüyle gözden geçirilmesi, onu kullanacak kişi gibi
   baştan sona yaşanması (işi baştan sona yap, bir hata yapıp düzelt, ekranı tek elle kullan) ve tek bir uzmanın ötesine geçilmesi:
   aynı anda birkaç uzman gözü, örnek yerine her durum, her sayının iki yoldan hesabı, bilerek bozmaya çalışma. Her
   gerçek dünya kuralının bölümün kural defterinde (`docs/rules/<bölüm>.md`) resmî kaynağı ve testi vardır.
7. **Testlerden önce resim.** Görünen bir değişiklik bir kez çizilip sana gösterilir; uzun cihaz testleri ve tüm test
   paketi ancak senin onayından sonra koşar.
8. **Önce kurulum, sonra git.** Testler yeşil olunca yapı test cihazına kurulur; sonra `git status` ve fark özeti
   gelir; commit yalnız senin onayınla yapılır. Push ve mağazaya yükleme yalnız sen açıkça söylediğinde.

## Her yerde geçerli güvenlik kuralları

Sessiz silme yok, kodda gizli anahtar yok, `.env` okunmaz, onaysız commit ya da push yok, metnini birebir görmediğin
e-posta gönderilmez, yalnız ücretli ticari kullanıma izin veren lisanslar, gerçek yerler için uydurma resim yok,
tahmini fiyat yok.

## Cihazlar

Ortak bir test cihazını aynı anda tek ajan kullanır (cihaz başına bir kilit dosyası); aynı proje ağacını da aynı anda
tek ajan derler (derleme kilidi), böylece paralel ajanlar birbirinin derlemesini çökertmez. Cihaz testleri liderin
söylediği test emülatöründe koşar; senin telefonun bitmiş yapıların kurulması içindir ve verisini silebilecek her test
oturumundan önce verisi yedeklenir.

## Modeller ve efor

Her ajanın bilgi bloğunda ayarlıdır. `CLAUDE.md` ayrıca Claude'a normal işte yüksek, zor kısımlarda ekstra yüksek efor
seçmesini söyler.
