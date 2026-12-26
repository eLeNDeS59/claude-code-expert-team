# Özelleştirme

[English](customize.md) | Türkçe

İndirdiğin kopyayı kendi kullanımın için uyarlayabilirsin. İlk ve asıl beklenen adım, `CLAUDE.md` dosyasının başına
yakın **Owner Profile** (sahip profili) bölümüdür. Lisans (CC BY-ND 4.0) gereği değiştirilmiş bir sürümü
yayımlayamazsın.

## Önce bilinmesi gereken: her kural cümlesi kayıtlıdır

`CLAUDE.md` dosyasının ve `rules/` altındaki dosyaların her cümlesinin kural dökümünde (`tools/rules-inventory.json`)
bir kaydı vardır ve kural denetimi her oturum başında çalışır. Bu yüzden o dosyalardaki **her** düzenlemeden sonra
denetim, değişiklik kaydedilip mühürlenene kadar değişen cümleleri bildirir:

1. kaydet: değişen cümle için `rules-inventory.ps1 -Reword <no> -Why "<neden>"`, kaldırılan için `-Retire <no>`, yeni
   cümleler için `-Add` (denetimin kendi mesajı numarayı ve komutu söyler);
2. mühürle: `tools/rules-check.ps1` içindeki `$inventoryAnchor` satırını `rules-inventory.ps1 -Pin` komutunun
   yazdırdığı satırla değiştir;
3. `rules-check.ps1` denetimini çalıştır: `RULES CHECK PASSED (26 agents)` ile bitmelidir.

Kolay yol: değişikliği Claude'a ne istediğini söyleyerek yap ("X kuralını ... olarak değiştir, kural dökümüne kaydet ve
mühürle"). Liderin kendi kuralları (`rules/upkeep.md`) bu adımları anlatır. Ajan dosyaları dökümde değildir; denetim
onların yalnız modelini ve eforunu kademe kuralıyla karşılaştırır.

Çekirdeğin denetlenen bir boyut sınırı vardır (26.000 karakter) ve altı profil değerinin tamamı için yaklaşık 150
karakter yer bırakır; bu yüzden her değeri birkaç sözcükle sınırla, `CLAUDE.md` dosyasına eklediğin diğer her şeyi de
kısa tut. Uzun kurallar bir kural dosyasına aittir.

## Owner Profile alanları

| Yer tutucu | Ne yazılır | Örnek (uydurma) |
|---|---|---|
| `{{OWNER_NAME}}` | Adın | Ayşe Yılmaz |
| `{{LANGUAGE}}` | Yanıt, özet ve raporların dili | Türkçe |
| `{{COUNTRY}}`, `{{TIMEZONE}}` | Ülke ve saat dilimi | Türkiye, UTC+3 |
| `{{LEGAL_MODULES}}` | Projelerine uygulanan hukuk modülleri | Türkiye + AB, ya da kendi ülken |
| `{{TEST_DEVICES}}` | Test telefonları ve emülatörler; günlük cihazın hangisi; yoksa "none" | bir telefon (adb seri numarası) |
| `{{IMAGE_TOOL}}` | Claude'un istediği resim ve videolar için kullandığın araç; yoksa "none" | kullandığın herhangi bir görsel üretici |

Bunları elle doldurmak zorunda değilsin: ilk oturumunda lider kendini tanıtır, adını ve kendi göremediklerini sorar,
değerleri yazar ve kaydeder (`rules/upkeep.md` içindeki "First Meeting";
[kurulumun 3. adımı](install.tr.md#3-liderle-tanış) ne göreceğini anlatır). Kendin düzenlersen her satırın yalnız `{{...}}` kısmını değiştir, satırın gerisini koru (kayıt
adımı bir profil satırını değerin çevresindeki sözcüklerden tanır), her değeri tek satırda tut ve içinde nokta, ters
tırnak ya da süslü ayraç olmasın (nokta, satırı kural dökümü için böler), sonra Claude'dan profili kural dökümüne
kaydedip mühürlemesini iste. Vermek istemediğin bir değer `not given` (verilmedi) olur. Hiç sorulmasını istemiyorsan
soran iki yeri de yeniden yaz: `CLAUDE.md` dosyasının başındaki "First Meeting" satırı ve `rules/upkeep.md`
içindeki kural (ve değişikliği kaydet).

## Hukuk modülü

`rules/legal-licences.md` örnek bir modül (Türkiye + AB) içerir. Bir ülkenin kanunlarının, resmî kaynaklarının ve
platform politikalarının nasıl listelendiğini gösteren bir örnek olarak yazılmıştır. Owner Profile'daki
`{{LEGAL_MODULES}}` alanı sana uygulanan modülleri adlandırır; örnek listeyi kendi ülkenin kanunları ve resmî
kaynaklarıyla değiştir ki `legal-ip-advisor` onlardan çalışsın. Kuralın gerisi (resmî kaynaklardan karar ver, en
temkinli seçenek) kalır. Örnek liste tam değildir (örneğin ePrivacy kurallarını, Avrupa Erişilebilirlik Yasası'nı ve
Yapay Zekâ Yasası'nı anmaz); lisans kuralındaki `CC BY-SA` ve `ODbL` ayrıca uyarlanmış sürümlerin aynı lisansla
paylaşılmasını ister. Dosyanın `paths:` listesi ne zaman yükleneceğini belirler; kendi hukuk
metinlerinin dosya adları farklıysa onları ekle.

## Resim ve video aracı

`rules/features-and-screens.md` içindeki "Media Generation", bir işin gerektirdiği resim ve videoları Claude'un
kendisinin, `{{IMAGE_TOOL}}` alanına yazdığın araçta, tarayıcı üzerinden ve senin hesabınla giriş yapılmış olarak
üretmesini söyler (asla parola yazmaz); kardeşleriyle uyumlu tarz, metin yok, marka ya da gerçek ürün yok. Tarayıcı
araca ulaşamadığında Claude sana hazır bir kopyala-yapıştır istemi verir (amaç, boyut, tarz, dışarıda bırakılanlar).
Claude sonucu boyutlandırır, yerleştirir ve lisansını kaydeder. Aracının koşullarının otomatik kullanıma izin
verdiğini kontrol et; vermiyorsa Claude'a yalnız istemi vermesini söyle.

## Güvenlik ayarları ve bekçiler

`settings.example.json` isteğe bağlı bir `permissions` bloğu (`ask` ve `deny` listeleri) ile bekçilerin `hooks`
bloğunu içerir. Bunları kendi `~/.claude/settings.json` dosyana birleştir; dosyanın üzerine yazma. İstemediğin izin
satırını sil ya da engellenmek yerine sorulmasını istiyorsan `deny` listesinden `ask` listesine taşı. Kancalar için her
zaman `rules-check.ps1 -ExpectedHooks` komutunun kendi klasörün için yazdırdığı bloğu al.
[Kurulum, 2. adım](install.tr.md#2-bekçileri-aç-windows), [Güvenlik ayarları](safety-and-backup.tr.md#güvenlik-ayarları)
ve Claude Code [izinler](https://code.claude.com/docs/en/permissions) ile
[kancalar](https://code.claude.com/docs/en/hooks) belgelerine bak.

- **Silme bekçisinin ayrıca koruduğu klasörler:** `~/.claude/protected-folders.txt` dosyasına satır başına bir yol yaz
  (bir klasör ya da tek bir dosya). Silme bekçisi proje klasörlerini kendisi bulur.
- **Bir bekçiyi dışarıda bırakmak:** onu kaydetme. Kural denetimi o zaman başarısız olur ve onu kayıtlı değil diye
  bildirir; çekirdekteki "Automatic guards" kuralı dördünün de adını anar, birini kalıcı olarak bırakıyorsan o kuralı
  yeniden yaz (ve kaydet).
- **Bir bekçiyi değiştirmek:** her bekçinin yanında bir test dosyası vardır. Her değişiklikten sonra çalıştır;
  testlerini geçemeyen bir bekçi her komutu engelleyebilir ya da hiçbir şeyi korumaz.

## Kişisel tercih olan kurallar

Birkaç kural, özgün sahibin çalışma biçimini yansıtır; kendi kopyan için değiştir (ve değişikliği kaydet):

- **Plain Words, No Code** (`CLAUDE.md` bölüm 1): kod okuyorsan yeniden yaz.
- **Deletions Decided by the Lead** (`CLAUDE.md` bölüm 2): ajanlar listeler, lider karar verir ve sana tek satırda
  söyler. Her silmeyi kendin onaylamak istiyorsan yeniden yaz.
- **Model adları** (ajanların başlık bölümü ve `rules/lead-team.md` içindeki kademe kuralı): `fable` model adını yalnız
  `security-auditor` kullanır. Claude Code'unda böyle bir model yoksa `agents/security-auditor.md` dosyasında
  `model: fable` satırını `model: opus` yap **ve** kademe kuralının "Defaults" cümlesinde o tek adı taşı, sonra kaydet;
  kural denetimi iki yeri karşılaştırır ve `project-lead` dışındaki bir ajan için `inherit` kabul etmez.
- **Avukata yönlendirme yok** (`rules/legal-licences.md`, `agents/legal-ip-advisor.md`): ajanların ne zaman yetkili
  bir kişinin karar vermesi gerektiğini söylemesini istiyorsan yeniden yaz.
- **Oturum başındaki yedek:** oturum denetimini kaydetmeden önce
  [Yedek: kendiliğinden ne olur](safety-and-backup.tr.md#yedek-kendiliğinden-ne-olur) bölümünü oku.
- **Post-Quantum Encryption by Default** (`rules/encryption.md`) ve **beceri ve eklenti uyum haritası**
  (`rules/skills-plugins.md`) geneldir; bir projenin aksi için nedeni yoksa koru.

## Proje kuralları

Her projenin, proje ayrıntılarını (adlar, özellikler, cihazlar, komutlar, ortak kilit klasörü, verdiğin kalıcı bir
onay) taşıyan kendi `CLAUDE.md` dosyası olabilir. Genel dosyalar genel kalmalıdır; çekirdek bunu başında söyler.

## Kurallarda ya da ajanlarda değişiklik

Proje olduğu gibi yayımlanır; issue, tartışma ve pull request kabul edilmez (bkz.
[CONTRIBUTING.md](../CONTRIBUTING.md)). Asıl depo yalnız bakımcı tarafından güncellenir.
