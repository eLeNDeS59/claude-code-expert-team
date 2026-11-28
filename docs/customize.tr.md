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

## Projeye özel kurallar

Her projenin proje ayrıntılarını (adlar, özellikler, cihazlar, komutlar) içeren kendi `CLAUDE.md` dosyası olabilir.
Genel dosya genel kalmalıdır; şablonun başında da bu yazar.

## Kurallarda ve ajanlarda değişiklik

Proje olduğu gibi yayımlanır; issue, tartışma ve pull request kabul edilmez (bkz. [CONTRIBUTING.md](../CONTRIBUTING.md)).
Asıl depoyu yalnız bakımcı günceller.
