# Kendine uyarlama

[English](customize.md) | Türkçe

İndirdiğin kopyayı kendi kullanımın için uyarlayabilirsin. İlk ve asıl adım, `CLAUDE.md` dosyasının başındaki
**Sahip profilini** doldurmaktır. Lisans (CC BY-ND 4.0) gereği değiştirilmiş bir sürümü yayımlayamazsın.

## Sahip profili alanları

| Yer tutucu | Ne yazılır | Örnek (uydurma kişi) |
|---|---|---|
| `{{OWNER_NAME}}` | Adın | Ayşe Yılmaz |
| `{{LANGUAGE}}` | Cevapların, özetlerin ve raporların dili | Türkçe |
| `{{COUNTRY}}`, `{{TIMEZONE}}` | Ülke ve saat dilimi | Türkiye, UTC+3 |
| `{{LEGAL_MODULES}}` | Projelerine uygulanan hukuk modülleri | Türkiye + AB ya da kendi ülken |
| `{{TEST_DEVICES}}` | Test telefonları ve emülatörler; hangisi günlük cihazın; yoksa boş | Pixel 8 (adb seri no) |
| `{{IMAGE_TOOL}}` | Claude'un istediği resim ve videoları yaptığın araç; yoksa boş | kullandığın herhangi bir resim üreticisi |

Profili doldurduktan sonra en baştaki "START HERE" yorumunu sil.

## Hukuk modülü

2. bölümde "Legal compliance — example module (Türkiye + EU)" vardır. Bir ülkenin yasalarının, resmî kaynaklarının ve
platform kurallarının nasıl listeleneceğini gösteren bir örnektir. Sahip profilindeki `{{LEGAL_MODULES}}` alanı sana
uygulanan modülleri adlandırır; `legal-ip-advisor` onlardan çalışsın diye kendi ülkenin yasalarını ve resmî
kaynaklarını oraya yaz. Kuralın geri kalanı (resmî kaynaktan karar ver, en temkinli seçenek, avukat listesi yok) aynen
kalır.

## Resim ve video aracı

Bölüm 6'daki ("Media Generation") kural, işin bir resme ya da videoya ihtiyacı olduğunda Claude'un sormana gerek
kalmadan sana hazır bir kopyala-yapıştır istem vermesini söyler (amaç, boyut, kardeşleriyle uyumlu stil, yazı yok, marka
ya da gerçek ürün yok). Kendi aracını `{{IMAGE_TOOL}}` alanına yaz. Claude o aracı yalnız ona tarayıcı erişimi
verdiysen ve senin kendi hesabınla açıksa kendisi kullanır (parola yazmaz). Yedek araç yalnız her zamanki aracının
kotası dolduğunda kullanılır. Sonucu Claude boyutlandırır, yerleştirir ve lisansını kaydeder.

## Güvenlik ayarları

`settings.example.json`, isteğe bağlı bir `permissions` bloğudur (`ask` ve `deny` listeleri). Kendi
`~/.claude/settings.json` dosyana birleştir; dosyanın üzerine yazma. İstemediğin satırı sil ya da engellenmek yerine
sorulmasını istiyorsan `deny` listesinden `ask` listesine taşı. Bkz. [README](../README.tr.md) içindeki "Güvenlik
ayarları" ve [Claude Code izinler belgesi](https://code.claude.com/docs/en/permissions).

## Kişisel tercih olan kurallar

Birkaç kural ilk sahibin çalışma biçimini yansıtır ve kendi kopyan için değiştirebilesin diye öyle yazılmıştır:

- **Plain Words, No Code** (bölüm 1): kod okuyorsan sil.
- **Deletions Decided by the Lead** (bölüm 2): dosyada daha sıkı seçenek (her silmeyi kendin onayla) italik olarak
  yazılıdır; tercih edersen onu kullan.
- **Model adları** (bölüm 4 ve ajanların bilgi bloğu): `security-auditor` `fable` model adını kullanır. Claude Code'unda
  böyle bir model yoksa `agents/security-auditor.md` içinde `model: fable` satırını `model: inherit` yap.
- **Post-Quantum Encryption by Default** (bölüm 2) ve **Installed Skills & Plugins compatibility map** (bölüm 4)
  geneldir; bir projenin bunu bırakmak için nedeni yoksa koru.

## Projeye özel kurallar

Her projenin proje ayrıntılarını (adlar, özellikler, cihazlar, komutlar) içeren kendi `CLAUDE.md` dosyası olabilir.
Genel dosya genel kalmalıdır; şablonun başında da bu yazar.

## Kurallarda ve ajanlarda değişiklik

Proje olduğu gibi yayımlanır; issue, tartışma ve pull request kabul edilmez (bkz. [CONTRIBUTING.md](../CONTRIBUTING.md)).
Asıl depoyu yalnız bakımcı günceller.
