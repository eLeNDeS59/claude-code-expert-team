# Claude Code Uzman Ekibi

[![Lisans: CC BY-ND 4.0](https://img.shields.io/badge/License-CC%20BY--ND%204.0-lightgrey.svg)](LICENSE)

[English](README.md) | Türkçe

**Sade istekleri uzman kalitesinde işe çevir: Claude Code için bir anayasa ve 26 ajanlık ekip.**

Bu depoda tek bir genel `CLAUDE.md` (Claude'un her projede uyduğu kurallar), 26 alt ajan tanımı (`agents/`) ve bir
ortam kontrol betiği (`tools/env-check.ps1`) var.

## Neden

Uzman sonucu almak için alanın terimlerini bilmen gerekmemeli. "Bu ekran daha güzel olsun" ya da "gizlilik metni
lazım" dersin; lider ajan bunu bir üst düzey uzmanın yazacağı brife çevirir (standartlar adıyla, kabul ölçütleri,
uç durumlar, yapılmayacaklar), yazar ve inceleyenleri seçer, sen görmeden önce gerçek çıktıyı kontrol eder. Kurallar
bir geliştiricinin kendi günlük işi için yazıldı ve olduğu gibi paylaşılıyor.

## Öne çıkanlar

- **Uzman brifi:** gündelik sözlerin, hiçbir ajan başlamadan önce uzman brifine çevrilir (`CLAUDE.md` bölüm 3, adım 1).
- **Çalışma disiplini (Working Discipline):** `CLAUDE.md` bölüm 4'teki, her ajanın uyduğu ortak blok (ajanlar `CLAUDE.md` dosyasını kendiliğinden yüklediği için ajan dosyaları kısa kalır): brifi geliştir, yolda bulduğunu düzelt, zaman sınırı ve dürüst durum, kapsamda kal, tutarlılık, sınırını bil, önce kaynak, uygulama belleğine Claude'un karar vermesi, kötü iş ve boşa giden kota olmaması, ajan belleği, projeye göre ölçülen derleme belleği.
- **Kesinlik kapısı:** ajan bir işi ancak her iddia için kanıtla (çalıştırdığı komut ve sonucu) "bitti" diye bildirir. Bilinen sekiz zayıf nokta her rapordan önce kontrol edilir: cihaz testleri (hiç koşmayan test "koşmadı" diye bildirilir), uyarılar (gerçek, sessiz olmayan bir derleme ve lint ile kanıtlanır), kullanıcı verisi (bozuk dosya, daha yeni biçim, çift geri yükleme, yazarken çökme), gerçek cihazda gerçek kullanım, sahibin sözleri (kastedildiği gibi yapılır, seçilen okuma söylenir), üretilmiş içerik (ayrı, ana dili düzeyinde inceleme), çökmeler (her kurulumdan sonra çökme kayıtları okunur ve betikli bir stres turu yapılır; her çökme "bitti"yi engeller) ve ortak makineler (atomik kilitler, kurulum yalnız kilitlenen cihaza).
- **Kırmızı takım güvenlik ajanı:** `security-auditor` kendi uygulamana ve servislerine saldırır (asla üçüncü kişilerin sistemlerine, gerçek verilere ya da telefonuna değil), her zayıflığı tekrarlanabilir bir saldırıyla kanıtlar, kök nedeni düzeltir, saldırıyı regresyon testi olarak saklar; düzeltmeleri bağımsız bir `code-reviewer` incelemesinden geçer. Kendi model katmanında (`fable`) çalışır; bu katman varsayılan modelden daha pahalıdır.
- **Varsayılan olarak kuantum sonrası şifreleme:** kullanıcı verisini koruyan anahtar değişimleri hibrit ML-KEM (X25519 + ML-KEM-768) kullanır; verinin kendisi AES-256-GCM ya da ChaCha20-Poly1305; cihazdaki veri platform anahtar deposundaki anahtarla.
- **Silmeye lider karar verir:** hiçbir ajan kendi başına bir şey silmez; `project-lead` karar verir ve neyin gideceğini sana tek sade satırda söyler. Senin kendi sakladığın veri açık "evet"in olmadan asla silinmez. Diğer teslim kuralları: onaylananı yap, kurulumdan önce gerileme yok, kırmızı test uygulamayı geri götürmez, teslim yolları (hatırlatıcı, alarm) kurulduğu yerde denetlenir, kullanıcı verisi her çıkışta korunur, gerçek cihazda gerçek kullanım.
- **Sade sözler, kod yok:** sana yöneltilen soru ve raporlar ne göreceğini ya da neyi kaybedeceğini anlatır; kod ya da dosya adı göstermez (kod okuyorsan bu kuralı sil).
- **Beceri ve eklenti uyumluluk haritası:** kurulu beceriler ve eklentiler yöntemdir, yasa `CLAUDE.md`'dir: genel ajanlar kadro ajanlarıyla değiştirilir, git adımları senin kapında durur, silme adımları yalnız aday listeler.
- **Beş katmanlı teslim öncesi doğrulama:** gerçek bir şeyi modelleyen her iş, sen görmeden önce beş kontrolden geçer: önce gerçek hayat kuralları, ölçülebilen kuralların otomatik kontrole dönüşmesi, gerçek sonucun titiz bir eleştirmen gözüyle gözden geçirilmesi, onu kullanacak kişi gibi baştan sona yaşanması (işi baştan sona yap, bir hata yapıp düzelt, ekranı tek elle kullan) ve tek bir uzmanın ötesine geçilmesi (aynı anda birkaç uzman gözü, örnek yerine her durum, her sayının iki yoldan hesabı, bilerek bozmaya çalışma).
- **Kural defteri:** her gerçek dünya kuralı (yasa maddesi, oran, formül, güvenlik ölçüsü) bölümün kural defterine (`docs/rules/<bölüm>.md`) resmî kaynağı, koddaki yeri ve onu kanıtlayan testle yazılır; yıllık değerler her 1 Ocak'ta yeniden kontrol edilir, asla tahmin edilmez.
- **Ders döngüsü (Lessons Loop):** bir ajanın hatası ortaya çıkınca lider onu onarır, tekrarını önleyen en dar kuralı ekler, mümkünse otomatik koruma (test, lint ya da izin kuralı, hook) ekler ve `~/.claude/lessons.md` dosyasına tek satır yazar (depodaki `lessons.md` boş şablondur).
- **Yayından önce bağımsız inceleme:** depolar, sürümler, mağaza sayfaları, siteler ve e-posta taslakları, onları yazmamış bir ajanın gözünden geçer; ajana "burada kişisel, özel ya da başka bir projeden alınmış bir şey var mı?" diye açıkça sorulur.
- **Önce resim, sonra test:** görünen her değişiklik önce bir kez çizilip sana gösterilir; uzun testler ancak senin onayından sonra başlar.
- **Kırmızı ve sarıyı hemen düzelt:** iş ancak sıfır lint hatası, sıfır uyarı ve dokunulan her testin yeşil olmasıyla biter; "sonra bakarız" yok.
- **Onay kapıları:** `git commit`, `git push`, dal ya da PR, e-posta, mağazaya yükleme ya da ödemeyle ilgili adım senin açık onayın olmadan yapılmaz; çalışan kodu hiçbir ajan kendi başına silmez.
- **Lisans güvenli açık kaynak araştırması:** her yeni özellik GitHub aramasıyla başlar; kod yalnız MIT, Apache-2.0, BSD ya da ISC altında ve atıfla alınır; GPL, AGPL, NC ve belirsiz projeler yalnız fikir için okunur.
- **Hukuk uyum modülü:** `legal-ip-advisor`'ın özellikleri karşı denetlediği örnek bir modül (Türkiye + AB); ajanlar seni avukata göndermek yerine resmî kaynaklardan karar verir ve en temkinli seçeneği uygular. Kendi ülkenin modülünü koy.
- **Ortak cihaz ve derleme kilidi, derleme belleği:** birden çok ajan aynı telefonu, emülatörü ya da proje derlemesini kullanabilecekse, bir kilit dosyası sıra beklemelerini sağlar; paralel ajanlar birbirinin derlemesini çökertmez. Derleyici belleği yetmezse ajanlar yeniden denemek yerine projenin derleme ayarlarında bellek sınırını makineye göre yükseltir.
- **Yarıda kalan ajanı sürdürme:** ağ ya da API hatasından sonra ajan baştan başlatılmaz, kaldığı yerden sürdürülür; biten düzenlemeler korunur.
- **Efor seçimi:** normal işte yüksek, zor kısımlarda (tekrarlayan hata, güvenlik, mimari) ekstra yüksek efor; model her ajan için ayrı ayarlıdır.
- **Ayar izleme ve güvenlik ayarları örneği:** oturum başında Claude, Claude Code ayarlarına bakar ve neyin yanlış olduğunu tek satırda söyler; `settings.example.json` isteğe bağlı bir izin kümesidir (commit, push ve sürüm yayını her seferinde sorar; gizli dosyalar ve geçmişi silen git komutları yasaktır).

## Nasıl çalışır

```mermaid
flowchart TD
    A[Sade sözlerle isteğin] --> B[project-lead'den uzman brifi]
    B --> C[Araştırma: hukuk, lisanslar, açık kaynak projeler, rakipler]
    C --> D[Plan + tel çerçeve]
    D --> E{Senin onayın}
    E -->|evet| F[Yazar ve inceleyen çiftleri]
    E -->|değişiklik| D
    F --> G[Gerçek hayat kontrolleri ve eleştirmen gözüyle kendi kontrolü]
    G --> H[Önce resim, senin OK'in]
    H --> I[Testler: önce değişikliğe dokunanlar, sonra tüm paket]
    I --> J[Test cihazına kurulum]
    J --> K[git status / diff özeti]
    K --> L{Senin onayın}
    L -->|evet| M[Commit]
```

Alt ajanlar `~/.claude/CLAUDE.md` dosyanı kendiliğinden yükler (Claude Code
[alt ajanlar belgesi](https://code.claude.com/docs/en/sub-agents)). Ajan dosyalarının kısa olmasının nedeni budur:
Çalışma disiplini gibi ortak kurallar `CLAUDE.md` içinde bir kez yazılıdır, her ajan dosyasında yalnız o rolün kendi
kuralları durur.

Ayrıntı: [docs/how-it-works.tr.md](docs/how-it-works.tr.md).

## 26 ajan

Ajan dosyaları kurduktan sonra `~/.claude/agents/` altında durur. Model, efor ve araçlar her dosyanın başlık
(frontmatter) bölümünden okunmuştur. Erişim: **RW** = Edit/Write araçları var, **RO** = Edit/Write yok; **Bash** =
kabuk, **Web** = WebFetch (ayrıca WebSearch varsa belirtilmiş), **Docs** = context7 belge araçları.

| Ajan | Rol | Tür | Model | Efor | Erişim |
|---|---|---|---|---|---|
| `project-lead` | Ekibi yönetir, uzman brifini yazar, onay kapılarını uygular | Lider | inherit | - | RW, Bash, Agent, Web (+WebSearch), Docs |
| `android-developer` | Yerel Android ve Kotlin Multiplatform (Kotlin, Jetpack Compose) uygulama kodu, testleriyle | Çekirdek yazar | inherit | - | RW, Bash, Web, Docs |
| `ios-developer` | iOS (Swift, SwiftUI, KMP ortak kod), Android ile eşitlik | Çekirdek yazar | inherit | - | RW, Bash, Web, Docs |
| `web-developer` | Web ön yüzleri ve PHP/JS siteleri, önce güvenlik | Çekirdek yazar | inherit | - | RW, Bash, Web, Docs |
| `backend-developer` | Sunucu, API, bulut fonksiyonları, veritabanı | Çekirdek yazar | inherit | - | RW, Bash, Web, Docs |
| `ai-ml-engineer` | Cihaz üstü yapay zekâ: konuşma, ses gramerleri, ML modelleri, istemler ve değerlendirme setleri | Çekirdek yazar | inherit | - | RW, Bash, Web (+WebSearch), Docs |
| `test-engineer` | Otomatik testler ve test verisi; hatalar önce başarısız testle yeniden üretilir | Çekirdek yazar | sonnet | - | RW, Bash, Web, Docs |
| `data-asset-engineer` | Veri hatları, derleme betikleri, lisanslı varlıklar ve boyut bütçeleri | Çekirdek yazar | sonnet | - | RW, Bash, Web, Docs |
| `localization-ux-writer` | Uygulama metinleri, çeviriler, ses cümleleri, mağaza metinleri | Çekirdek yazar | sonnet | - | RW, Bash, Web |
| `docs-writer` | README, CHANGELOG, devir notları, mağaza ve gizlilik metni taslakları | Çekirdek yazar | sonnet | - | RW, Web |
| `devops-engineer` | Derleme, CI/CD, imzalama, mağaza paketleme, boyut bütçesi | Çekirdek yazar | inherit | - | RW, Bash, Web, Docs |
| `code-reviewer` | Ölü kod, sıfır uyarı, kök neden düzeltmesi, değişiklik denetimi | Çekirdek inceleyen | inherit | - | RO, Bash, Web, Docs |
| `security-auditor` | Kırmızı takım: kendi uygulamana ve servislerine saldırır, sonra düzeltir ve yeniden dener; web/PHP ve mobil güvenlik, gizlilik hukuku uyumu, gizli anahtarlar | Çekirdek yazar | fable | - | RW, Bash, Web (+WebSearch), Docs |
| `qa-accessibility-lead` | Otomatik testler, ISO/IEC 25010, WCAG, çevrimdışı ve hata dayanıklılığı | Çekirdek inceleyen | sonnet | medium | RO, Bash, Web, Docs |
| `ui-ux-architect` | Koddan önce tel çerçeveler (ASCII, Mermaid, SVG); arayüz tasarımı | Çekirdek inceleyen | inherit | - | RO, Web, Docs |
| `legal-ip-advisor` | Telif, marka, lisans ve gizlilik hukuku riskleri | Çekirdek inceleyen | inherit | - | RO, Web (+WebSearch), Docs |
| `performance-optimizer` | Paket boyutu, Lighthouse, bellek ve kare hızı | Çekirdek inceleyen | sonnet | medium | RO, Bash, Web, Docs |
| `mobile-store-specialist` | Android/iOS eşitliği, mağaza uyumu, yaş dereceleri | Çekirdek inceleyen | sonnet | medium | RO, Bash, Web (+WebSearch), Docs |
| `competitor-analyst` | Rakip uygulama, oyun ve site karşılaştırması | Çekirdek inceleyen | sonnet | medium | RO, Web (+WebSearch) |
| `growth-aso-seo` | Mağaza sayfası eniyilemesi, teknik SEO, yayına hazırlık | Çekirdek inceleyen | sonnet | medium | RO, Web (+WebSearch) |
| `release-git-manager` | Bağımlılık sürümleri, `git status`/diff denetimi, git onay kapısı | Çekirdek inceleyen | haiku | low | RO, Bash, Web, Docs |
| `content-writer` | Blog, sosyal medya, e-posta ve YouTube metinleri | Yedek yazar | sonnet | - | RW, Web (+WebSearch) |
| `video-producer` | Video/ses hatları, altyazı, YouTube API otomasyonu | Yedek yazar | sonnet | - | RW, Bash, Web (+WebSearch), Docs |
| `game-developer` | Özgün oyunlar (Godot, Unity, web), testleriyle | Yedek yazar | inherit | - | RW, Bash, Web (+WebSearch), Docs |
| `visual-designer` | Özgün SVG simgeler, logolar, tasarım belirteçleri, küçük resim şablonları | Yedek yazar | inherit | - | RW, Bash, Web |
| `data-analyst` | SQL, tablolar, panolar, gizlilik güvenli analitik | Yedek yazar | sonnet | - | RW, Bash, Web, Docs |

Kadro 1 lider, 11 çekirdek yazar, 9 çekirdek inceleyen ve 5 yedek yazardır. Her yazarın en az bir inceleyeni vardır
(`security-auditor` kendi düzeltmelerini yazar, bağımsız bir `code-reviewer` onları kontrol eder); proje türüne göre
eşleşme `CLAUDE.md` bölüm 4'teki tablodadır. Yedek yazarlar yalnız proje gerektirdiğinde çağrılır. Aynı anda en fazla
21 ajan çalışır.

## "Sahip" kim?

**Sahip sensin**: ajanların kendisi için çalıştığı kişi. Kurallarda "the owner" geçen her yer seni anlatır. Bu
depodaki `CLAUDE.md` bir **Owner profile** (sahip profili) ile başlar; onu bir kez doldurursun:

| Owner profile alanı | Ne yazılır | Örnek (uydurma kişi) |
|---|---|---|
| Sahip adı (`{{OWNER_NAME}}`) | Adın | Ayşe Yılmaz |
| İletişim dili (`{{LANGUAGE}}`) | Yanıt, özet ve raporların hangi dilde olacağı | Türkçe |
| Ülke ve saat dilimi (`{{COUNTRY}}`, `{{TIMEZONE}}`) | Bulunduğun yer; yerelleştirme, mağaza ve ödeme ayarları için | Türkiye, UTC+3 |
| Hukuk modülleri (`{{LEGAL_MODULES}}`) | Projelerine uygulanan hukuk | Türkiye + AB, ya da kendi ülken |
| Test cihazları (`{{TEST_DEVICES}}`) | Telefon ve emülatörler, günlük cihazın hangisi; yoksa boş bırak | Pixel 8 (adb seri no) |
| Resim ve video aracı (`{{IMAGE_TOOL}}`) | Claude'un istediği resimleri yaptığın araç; yoksa boş bırak | kullandığın herhangi bir görsel üretici |

Bu alanları kendi kullanımın için doldurmak lisansa aykırı değildir (CC BY-ND 4.0).

## Hızlı başlangıç

[Claude Code](https://docs.claude.com/en/docs/claude-code) gerekir. Dosyalar `~/.claude/` altına gider (`CLAUDE.md`,
`agents/`, `tools/`). **Bu işlem `~/.claude` içindeki aynı adlı dosyaların üzerine yazar: önce yedekle** (aşağıdaki
komutlar bunu yapar).

### 1. yol: tek indirme (her şey tek zip'te)

**[claude-code-expert-team.zip](https://github.com/eLeNDeS59/claude-code-expert-team/releases/latest/download/claude-code-expert-team.zip)**
dosyasını indir (son sürüm). İçinde hazır bir `.claude` klasörü var: `CLAUDE.md`, 26 ajanın hepsi ve araçlar
(`settings.example.json` depoda yanında durur ve isteğe bağlıdır, aşağıdaki "Güvenlik ayarları" bölümüne bak). Önce
kendi `~/.claude/CLAUDE.md`, `agents/` ve `tools/` dosyalarını yedekle, sonra zip'i ana klasörüne (macOS/Linux'ta `~`,
Windows'ta `C:\Users\<adın>`) çıkar; içindeki `.claude` klasörü seninkiyle birleşir. Zip'teki `INSTALL.txt` aynı şeyi
İngilizce ve Türkçe anlatır.

### 2. yol: depodan

macOS / Linux:

```bash
git clone https://github.com/eLeNDeS59/claude-code-expert-team.git
cd claude-code-expert-team
bk=~/.claude-backup-$(date +%Y%m%d-%H%M%S); mkdir -p "$bk"
for p in CLAUDE.md agents tools; do [ -e ~/.claude/$p ] && cp -R ~/.claude/$p "$bk"/; done
mkdir -p ~/.claude/agents ~/.claude/tools
cp agents/*.md ~/.claude/agents/
cp tools/env-check.ps1 ~/.claude/tools/
cp CLAUDE.md ~/.claude/CLAUDE.md
```

Windows (PowerShell):

```powershell
git clone https://github.com/eLeNDeS59/claude-code-expert-team.git
cd claude-code-expert-team
$bk = "$HOME\.claude-backup-$(Get-Date -Format yyyyMMdd-HHmmss)"; New-Item -ItemType Directory $bk | Out-Null
foreach ($p in 'CLAUDE.md','agents','tools') { if (Test-Path "$HOME\.claude\$p") { Copy-Item "$HOME\.claude\$p" $bk -Recurse } }
New-Item -ItemType Directory -Force "$HOME\.claude\agents","$HOME\.claude\tools" | Out-Null
Copy-Item .\agents\*.md "$HOME\.claude\agents\" -Force
Copy-Item .\tools\env-check.ps1 "$HOME\.claude\tools\" -Force
Copy-Item .\CLAUDE.md "$HOME\.claude\CLAUDE.md" -Force
```

Sonra `~/.claude/CLAUDE.md` dosyasını aç, **Owner profile** bölümünü doldur ve "START HERE" yorumunu sil. İstersen ortam
kontrolünü çalıştır (yalnız okur ve yazdırır, hiçbir şey kurmaz; `winget` tabanlı öneriler verir, yani PowerShell 7
olan Windows içindir):

```powershell
pwsh -NoProfile -File ~/.claude/tools/env-check.ps1 -Profile common
```

İstersen `settings.example.json` içindeki güvenlik ayarlarını da kendi `~/.claude/settings.json` dosyana ekle (kendiliğinden
kopyalanmaz, çünkü mevcut ayarlarınla birleştirilmesi gerekir; sonraki bölüme bak).

## Güvenlik ayarları (isteğe bağlı)

`settings.example.json` yalnız Claude Code için bir `permissions` (izinler) bloğu içerir; eklenti, pazar yeri ya da kişisel
anahtar yoktur. Claude Code izin kurallarını **önce deny, sonra ask, sonra allow** sırasıyla değerlendirir: eşleşen ilk
kural geçerlidir, yani `deny` her zaman `ask` ve `allow` kurallarının önüne geçer.

- **`ask`** (98 kural, `Bash` ve `PowerShell` için aynı küme): Claude her seferinde onayını sorar. `git commit`,
  `git push`, dal açma, merge, rebase, etiket, pull request, sürüm yayını ve yayın yapan diğer `gh` komutları ile
  yinelemeli silme için kullanılır.
- **`deny`** (103 kural): Claude'un yerleşik araçlarının bunu yapması durdurulur. Gizli dosyaları okuma (`.env*`, anahtar
  deposu, sertifika, anahtar dosyaları, servis hesabı JSON'u, `~/.ssh`, git, npm, `.netrc` ve AWS kimlik bilgileri,
  GitHub CLI kimlik bilgileri), `.env*` düzenleme, geçmişi ya da işi silen git komutları (`reset --hard`, `clean`,
  `restore`, `checkout --`, `stash drop`/`clear`, `reflog expire`, `gc --prune`, `filter-branch`, `update-ref -d`),
  zorla push ve `gh auth token` için kullanılır.

Bu kurallar Claude'un yerleşik araçlarını ve olağan kabuk biçimlerini durdurur; sert bir güvenlik sınırı değildir (bir betik
yine de dosyaya erişebilir). Sert sınır için Claude Code'un sandbox özelliğini kullan; bkz.
[izinler](https://code.claude.com/docs/en/permissions) ve [sandbox](https://code.claude.com/docs/en/sandboxing) belgeleri.

Kullanmak için kendi dosyanın üzerine yazma: `~/.claude/settings.json` dosyasını aç, `ask` ve `deny` listelerini
mevcut `"permissions"` bloğuna birleştir (blok yoksa oluştur). Kurallar hem `Bash` hem `PowerShell` aracı için yazılıdır.
İşine yaramayan satırı silebilirsin. Kaynak: Claude Code izinler belgesi, <https://code.claude.com/docs/en/permissions>.
Bu kurallar bir güvenlik ağıdır; `CLAUDE.md` içindeki onay kapılarının yerini tutmaz.

## Özelleştirme

İndirdiğin kopyayı kendi kullanımın için uyarlayabilirsin; işe Owner profile yer tutucularıyla başla, bkz.
[docs/customize.tr.md](docs/customize.tr.md). Proje olduğu gibi yayımlanır: issue, tartışma ya da pull request
kabul edilmez, bkz. [CONTRIBUTING.md](CONTRIBUTING.md).

## Sık sorulanlar

**Neden bu kadar çok onay kapısı var?** Ajanlar hızlı çalışır ve dakikalar içinde çok şey değiştirebilir. Commit, push,
silme, e-posta ve yükleme geri alması zor ya da imkânsız işlerdir; her biri senin açık onayını bekler. Geri alınabilir
rutin işler (okuma, test, yerel düzenleme) beklemez.

**Model ve efor nasıl seçiliyor?** Her ajanın başlık bölümünde (`model:` ve bazılarında `effort:`): yayına giden kod,
hukuk, imzalama ve tasarımcılar (`ui-ux-architect`, `visual-designer`) oturumun modelini (`inherit`), `security-auditor`
(kırmızı takım) `fable`'ı, test, varlık, metin, belge, kalite, performans, mağaza ve pazar işleri `sonnet`'i, git özeti
`haiku`'yu kullanır. Claude Code'unda `fable` adlı bir model yoksa o tek satırı `inherit` yap. Ayrıca `CLAUDE.md`,
Claude'a normal işte yüksek, zor kısımlarda ekstra yüksek eforu sana sormadan seçmesini söyler.

**Değiştirebilir miyim?** İndirdiğin kopyayı kendi kullanımın için istediğin gibi uyarlayabilirsin (sahip profili
dahil); değiştirilmiş sürümü yayımlayamazsın (CC BY-ND 4.0). GitHub'daki asıl depo yalnız bakımcı tarafından
güncellenir.

**Zorlayıcı mı?** `CLAUDE.md`'nin kendisi değil: kuralları Claude'un okuduğu talimatlardır; sonuç modele ve raporları
okumana bağlıdır. İsteğe bağlı izin ayarları ise Claude'un araçlarının listedeki komutları çalıştırmasını gerçekten
durdurur, ama mutlak değildir ("Güvenlik ayarları" bölümüne bak). İkisi de kendi incelemenin yerini tutmaz.

**Claude kendi başına neye izin alıyor?** Bölüm 1'deki kalıcı onay, Claude'un resmî kaynaklardan araç kurmasına ve MCP
sunucusu ya da beceri eklemesine sormadan izin verir; parola, anahtar ya da ödeme gerektiren hiçbir şeyi yapmaz ve sana
tek satırda bildirir. Kurmadan önce `CLAUDE.md` dosyasını oku.

**Yalnız Windows'ta mı çalışır?** Kurallar ve ajanlar düz Markdown'dır, işletim sistemine bağlı değildir. Yalnız
`env-check.ps1` Windows/PowerShell odaklıdır.

## Lisans

[Creative Commons Atıf-Türetilemez 4.0 Uluslararası (CC BY-ND 4.0)](LICENSE) ile lisanslıdır. Atıf yaparak, ticari
amaçla da paylaşabilirsin; değiştirilmiş sürümünü yayımlayamazsın.

Hukuki tavsiye değildir: hukuk modülü bir örnektir, uyum sorumluluğu sende kalır.
