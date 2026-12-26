# Güvenlik ayarları ve yedek

[English](safety-and-backup.md) | Türkçe

[Ön sayfaya dön](../README.tr.md)

- [Güvenlik ayarları](#güvenlik-ayarları): Claude Code için isteğe bağlı izin kuralları
- [Yedek: kendiliğinden ne olur](#yedek-kendiliğinden-ne-olur): oturum denetimini açmadan önce oku

## Güvenlik ayarları

[`settings.example.json`](../settings.example.json) Claude Code için iki blok içerir: `permissions` (izinler, isteğe
bağlı) ve `hooks` ([kurulumun 2. adımındaki](install.tr.md#2-bekçileri-aç-windows) bekçiler). Eklenti, pazar yeri ya da
kişisel anahtar içermez.

Claude Code izin kurallarını **önce deny, sonra ask, sonra allow** sırasıyla değerlendirir: eşleşen ilk kural
geçerlidir, yani `deny` her zaman `ask` ve `allow` kurallarının önüne geçer.

- **`ask`** (98 kural, `Bash` ve `PowerShell` için aynı küme): Claude her seferinde onayını sorar. `git commit`,
  `git push`, dal açma, merge, rebase, etiket, pull request, sürüm yayını ve yayın yapan diğer `gh` komutları ile
  yinelemeli silme için kullanılır.
- **`deny`** (103 kural): Claude'un yerleşik araçlarının bunu yapması durdurulur. Gizli dosyaları okuma (`.env*`, anahtar
  deposu, sertifika, anahtar dosyaları, servis hesabı JSON'u, `~/.ssh`, git, npm, `.netrc` ve AWS kimlik bilgileri,
  GitHub CLI kimlik bilgileri), `.env*` düzenleme, geçmişi ya da işi silen git komutları (`reset --hard`, `clean`,
  `restore`, `checkout --`, `stash drop`/`clear`, `reflog expire`, `gc --prune`, `filter-branch`, `update-ref -d`),
  zorla push ve `gh auth token` için kullanılır.

Bu kurallar Claude'un yerleşik araçlarını ve olağan kabuk biçimlerini durdurur; sert bir güvenlik sınırı değildir (bir
betik yine de dosyaya erişebilir). Sert sınır için Claude Code'un sandbox özelliğini kullan; bkz.
[izinler](https://code.claude.com/docs/en/permissions) ve [sandbox](https://code.claude.com/docs/en/sandboxing) belgeleri.

Kullanmak için kendi dosyanın üzerine yazma: `~/.claude/settings.json` dosyasını aç, `ask` ve `deny` listelerini
mevcut `"permissions"` bloğuna birleştir (blok yoksa oluştur). İşine yaramayan satırı silebilirsin. Örnekteki `hooks`
bloğu uydurma bir yol kullanır: her zaman `rules-check.ps1 -ExpectedHooks` komutunun kendi klasörün için yazdırdığı
bloğu al, çünkü başka bir yolla kaydedilmiş bekçi sayılmaz.

## Yedek: kendiliğinden ne olur

Oturum denetimi açıldıktan sonra her oturum başı `tools/backup.ps1 -MakeIfDue` komutunu arka planda çalıştırır. Pakete
giren bir şey değiştiyse Belgeler klasöründeki `Documents\Claude-Backup` klasörüne yeni bir paket yazar (`claude-backup-<time>.zip`). Açmadan
önce şunları bil:

- **Pakette:** `CLAUDE.md`, kural dosyaları, ajanlar, araçlar, bekçiler, kendi becerilerin ve komutların, gizli
  değerleri bir işaretle değiştirilmiş `settings.json` ve `settings.local.json`, `lessons.md`, proje belleği, kişisel
  MCP sunucularının listesi, proje klasörlerinin listesi, devir notları, çıktı biçimleri, klavye kısayolları ve
  eklenti listeleri. **Asla:** giriş bilgisi, konuşma dökümleri, eklenti indirmeleri ya da gizli bilgi deposuna benzeyen
  dosyalar.
- **Paket düz bir zip'tir, şifreli değildir** ve kurallarını ve proje notlarını içerir. Hiçbir şey onu bir yere
  göndermez. Belgeler klasörün bir bulut hizmetiyle (örneğin OneDrive) eşitleniyorsa paketler de onunla eşitlenir;
  onları buluttan uzak tut ya da oturum denetimini açma.
- Gizli değerler bir aracın anlayabildiği ölçüde çıkarılır. `tools/backup.ps1` dosyasının başı, "What it cannot
  promise" altında tanımadığı gizli değer biçimlerini sayar. Yalnız gizli bilgi içeriyor gibi görünen bir dosya, sana
  bildirildiğinde **zaten paketin içindedir**: gizli bilgiyi çıkar ya da `~/.claude/backup-reviewed.txt` dosyasına
  `leave out: <path>` yaz ve onu hâlâ taşıyan eski paketleri sil.
- Eski paketler kendiliğinden silinir (tutulanlar: en yeni üçü, son haftanın her günü için bir tane ve son dört
  haftanın her haftası için bir tane); sildiğin bir şey yaklaşık dört hafta daha birinde durabilir. Notlarında
  başkalarının ya da işvereninin verisi varsa bu şifresiz kopyayı korumak senin sorumluluğundur. Hepsini kaldırmak için
  oturum denetiminin kaydını sil ve Belgeler klasöründeki `Documents\Claude-Backup` klasörünü sil.
- Aynı diskteki paket formattan sağ çıkmaz: en yenisinin bir kopyasını bilgisayarın dışında, şifreli bir USB bellekte
  tut. `backup.ps1 -Restore -From <package>` birini geri koyar; paketin içindeki `RESTORE.txt` adımları sayar.
- Yedeği dışarıda bırakmak için `session-check.ps1` betiğini kaydetme (kural denetimi o zaman kayıtlı olmadığını
  bildirir; dışarıda bırakmanın bedeli budur).
