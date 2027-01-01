<p align="center">
  <img src="docs/assets/banner.svg" alt="Claude Code Uzman Ekibi: “Plain words in. Expert work out.” (Sade söz girer, uzman işi çıkar.) Her uzman için bir taşla örülmüş, dört bekçinin üzerinde duran bir taş kapı; ışıklı açıklığında lider." width="100%">
</p>

# Claude Code Uzman Ekibi

Sade sözlerle uygulama ve web sitesi yapmak için hazır bir CLAUDE.md, 26 Claude Code alt ajanı (subagent), 4 bekçi kancası (guard hook) ve 1 beceri (skill).

[![Lisans: CC BY-ND 4.0](https://img.shields.io/badge/License-CC%20BY--ND%204.0-lightgrey.svg)](LICENSE)
[![Sürüm 1.6.0](https://img.shields.io/badge/version-1.6.0-blue.svg)](CHANGELOG.md)
[![26 ajan](https://img.shields.io/badge/agents-26-6f42c1.svg)](docs/team.tr.md)
[![12 kural dosyası](https://img.shields.io/badge/rule%20files-12-6f42c1.svg)](rules)
[![4 bekçi](https://img.shields.io/badge/guards-4-6f42c1.svg)](docs/guards.tr.md)
[![Bekçiler ve araçlar: Windows ve PowerShell 7](https://img.shields.io/badge/guards%20%26%20tools-Windows%20%2B%20PowerShell%207-0078d4.svg)](docs/install.tr.md#gerekenler)

[English](README.md) | Türkçe

**Ne istediğini gündelik sözlerle söyle. 26 ajanlık bir ekip planlar, yapar ve kontrol eder; kurallar, bir başkası
bakmadan hiçbir ajanın işini sana bitmiş diye göstermesine izin vermez.**

Bağımsız ve resmî olmayan bir projedir: Anthropic ile bağlantılı değildir, Anthropic tarafından onaylanmamış ya da
desteklenmemiştir.

Programcı olman ya da terimleri bilmen gerekmez. "Bu ekran daha güzel olsun" dersin; lider ajan bir uzmanın yazacağı
brifi yazar, doğru ajanları seçer ve sana sade sözlerle rapor verir. Paket; kurallardan, ajanlardan, bir beceriden ve
küçük bekçi betiklerinden oluşan, `~/.claude` içine kopyaladığın bir klasördür.

[Hızlı başlangıç](#hızlı-başlangıç) · [Nasıl çalışır](#bir-istek-nasıl-yol-alır) · [Bekçiler](#dört-bekçi) ·
[Ekip](#ekip) · [Sık sorulanlar](#sık-sorulanlar) · [Durum](#durum)

## Artık katlanmak zorunda olmadıkların

| Belki tanıdık gelir | Kuralların bunun yerine istediği |
|---|---|
| **Kaybolan özellikler.** Bir hata "düzeltilir", sevdiğin bir düğme yok olur. | Sorunun nedeni onarılır. Bir düzeltme, yalnız bir testi yeşile döndürmek için uygulamanın yaptığı bir şeyi asla silemez, boşaltamaz ya da kapatamaz. Başka yol yoksa ajan durur ve neyin gideceği sana söylenir. ([kural](rules/builds-and-locks.md)) |
| **Sürpriz faturalar.** Ücretsiz plan bir gün faturaya dönüşür. | Para yazabilecek bir hizmet bağlanmadan önce aylık tahmini ve en fazla ne kaybedebileceğini duyarsın, lider de onayını bekler. Tavan yoksa bunu açıkça söyler. ([kural](rules/paid-services.md)) |
| **Bitmemiş "bitti".** | Her "bitti" kanıtıyla gelir. İşi yapmayan bir ajan önce gerçek sonuca bakar ve rapor, kimsenin neyi kontrol etmediğini söyler. ([kural](rules/features-and-screens.md)) |
| **Her seferinde "Harika fikir!"** | İş başlamadan dürüst bir görüş: iyi mi, orta mı, zayıf mı; neden; en büyük risk; varsa daha iyi bir yol. Seçim yine sende. ([kural](CLAUDE.md)) |
| **"Ben öyle demedim."** Birkaç kelimeyle anlatırsın, en basit hâli yapılır, üç kez düzeltirsin. | Bir şey yapılmadan önce lider ne demek istediğini bir uzman gibi çözer, varsayılan olarak asla en basit hâlinden başlamaz ve anladığını tek sade satırda sana geri söyler. Ardından küçük işe hemen devam eder; onu durdurabilirsin. ([kural](rules/lead-brief.md)) |
| **Yalnız tek telefonda düzgün görünen uygulama.** | Her mobil uygulama, oyun ya da kitap ilk taslağından itibaren telefona, tablete ve katlanabilir cihaza birlikte göre tasarlanır. ([kural](rules/android-ios.md)) |
| **Bütün testler yeşil, ama hatayı yine sen buluyorsun.** | İstediklerin numaralı sözler olarak saklanır; her biri için, ürünü senin gibi kullanan bir test vardır; bir makinenin değerlendiremeyeceği söz "elle" diye işaretlenir. Daha büyük bir iş bitti sayılmadan önce kodu hiç görmemiş taze bir inceleyen bunları dener ve rapor kaçının tuttuğunu sayıyla söyler. ([kural](rules/features-and-screens.md)) |

### 1.6.0'da yeni

- **Önce yapım sırası.** Yeni bir ürünün ya da daha büyük bir özelliğin ilk dosyasından önce plan, neyin hangi sırayla
  ve neden yapılacağını söyler: neyin saklandığı ve kimin görebileceği, sonra baştan sona çalışan ince bir yol, ardından
  da özellikler, her biri eksiksiz olarak.
- **Sözler ve kör deneme.** İsteklerin, “kullanıcı şunu yapabiliyor mu, görüyor mu, alıyor mu?” diye evet-hayır ile
  yanıtlanan sözler olarak saklanır. Her biri dışarıdan, ürünü kullanarak test edilir; kodu hiç görmemiş bir inceleyen
  de bunları dener.
- **Her kaydın bir sahibi var.** Uygulaman verilerin saklandığı veritabanına doğrudan ulaşıyorsa, kimin neyi göreceğine
  veritabanının kendi erişim kuralları karar verir. Açıkça izin verilmeyen hiçbir şeye erişilemez; saklanan bir test de
  bunu kanıtlar.
- **Lider için yeni bir beceri.** `expert-brief`, liderin sekiz adımı nasıl uygulayacağını ve kendi işini nasıl kontrol
  edeceğini anlatır. Senin bir şey yazman gerekmez.

### 1.5.0'da ayrıca yeni

- **Uzman gibi anlar.** Her istekte, en küçüğünde bile, bir şey yapılmadan ya da değiştirilmeden önce sekiz kısa adım.
- **Liderin kendi önerileri.** Eksik bir özellik için en fazla üç numaralı öneri; sen seçmeden hiçbiri yapılmaz.

Kutudaki diğer her şey: [docs/features.tr.md](docs/features.tr.md). Neler değişti: [CHANGELOG.md](CHANGELOG.md).

## Bir istek nasıl yol alır

```mermaid
flowchart TD
    A["Sen, gündelik sözlerle"] --> B["Lider dürüst görüşünü söyler<br/>ve uzman brifini yazar"]
    B -->|"küçük düzeltme"| D["Yazar ajanlar yapar"]
    B -->|"daha büyük özellik"| C["Plan ve taslak çizim"]
    C -->|"onayın"| D
    D --> E["İkinci göz:<br/>işi yapmayan bir ajan"]
    E -->|"ciddi bulgu, en çok 3 tur"| D
    E --> F["Önce resmini görürsün"]
    F -->|"senin OK'in"| G["Tüm testler, uygulama turu,<br/>parmak testi"]
    G --> H["Test cihazına kurulum"]
    H -->|"onayın"| I["Commit"]
    I -->|"yeni bir onayın"| J["Push ya da yayın"]
```

Uzun anlatım, adım adım: [docs/how-it-works.tr.md](docs/how-it-works.tr.md).

## Hızlı başlangıç

[Claude Code](https://docs.claude.com/en/docs/claude-code) (v2.1.295 ya da daha yenisi) gerekir; bekçiler ve araçlar
için ayrıca Windows ve [PowerShell 7](https://learn.microsoft.com/powershell/). macOS ya da Linux'ta kuralları,
ajanları ve beceriyi kullanabilirsin: [o komutlar burada](docs/install.tr.md#b-yolu-depodan). Kurmadan önce
[`CLAUDE.md`](CLAUDE.md) dosyasını oku; Claude'un bütün projelerinde nasıl çalışacağını o belirler.

**1. Dosyaları al.** Git gerekmez:

- **Yedekle.** Kendi `.claude` klasörün (`C:\Users\<you>\.claude`) varsa güvenli bir yere kopyala: sonraki adım,
  içindeki aynı adlı dosyaların üzerine yazar.
- **Aç.**
  [Son sürümün zip dosyasını](https://github.com/eLeNDeS59/claude-code-expert-team/releases/latest/download/claude-code-expert-team.zip)
  ev klasörüne (`C:\Users\<you>`) çıkar; içindeki `.claude` klasörü seninkiyle birleşir. Orada kendi `lessons.md` ya da
  `protected-folders.txt` dosyan vardıysa kopyadan geri koy. ([ayrıntı](docs/install.tr.md#a-yolu-tek-indirme))
- **Engeli kaldır.** Windows indirilen betikleri işaretler ve PowerShell onları çalıştırmayı reddeder: 2. adımdan önce
  [işareti bir kez kaldır](docs/install.tr.md#2-bekçileri-aç-windows).

<details>
<summary><b>Git ile kurmak istersen (PowerShell 7)</b></summary>

Bu işlem `~/.claude` içindeki aynı adlı dosyaların üzerine yazar; komutlar önce eskilerini saklar.

```powershell
git clone https://github.com/eLeNDeS59/claude-code-expert-team.git
cd claude-code-expert-team
$bk = "$HOME\.claude-backup-$(Get-Date -Format yyyyMMdd-HHmmss)"; New-Item -ItemType Directory $bk | Out-Null
foreach ($p in 'CLAUDE.md','rules','agents','hooks','tools','skills','lessons.md','protected-folders.txt','settings.json') { if (Test-Path "$HOME\.claude\$p") { Copy-Item "$HOME\.claude\$p" $bk -Recurse } }
foreach ($d in 'rules','agents','hooks','tools','skills') { New-Item -ItemType Directory -Force "$HOME\.claude\$d" | Out-Null; Copy-Item ".\$d\*" "$HOME\.claude\$d\" -Recurse -Force }
Copy-Item .\CLAUDE.md "$HOME\.claude\CLAUDE.md" -Force
foreach ($f in 'lessons.md','protected-folders.txt') { if (-not (Test-Path "$HOME\.claude\$f")) { Copy-Item ".\$f" "$HOME\.claude\$f" } }
```

Eski dosyalarının kopyası `~\.claude-backup-<time>` klasörüdür.

</details>

Hangi yolu seçersen seç, eski dosyalarının kopyasında ayarlarındaki anahtarlar bulunabilir: yeni kurulum çalışınca sil.

**2. Bekçileri aç.** İlk komut bir blok yazdırır; onu `~/.claude/settings.json` dosyandaki `"hooks"` bölümüne
birleştir. Sonra ikincisini çalıştır. `RULES CHECK PASSED (26 agents)` ile bitmelidir. 1.3.0 ya da daha eskisinden
geliyorsan önce eski bekçi kayıtlarını çıkar ([ayrıntı](docs/install.tr.md#2-bekçileri-aç-windows)).

```powershell
pwsh -NoProfile -File "$HOME\.claude\tools\rules-check.ps1" -ExpectedHooks
pwsh -NoProfile -File "$HOME\.claude\tools\rules-check.ps1"
```

> **Şunlardan biri sensen önce oku.** `~/.claude` içinde kendi ajanların ya da kural dosyaların var: kadro bekçisi
> tanımadığı ajanları reddeder ([ayrıntı](docs/install.tr.md#2-bekçileri-aç-windows)). Belgeler klasörün bir buluta
> eşitleniyor: oturum denetimi kurulumunun şifresiz bir yedeğini oraya yazar
> ([ayrıntı](docs/safety-and-backup.tr.md#yedek-kendiliğinden-ne-olur)). Gradle kullanıyorsun: önce projenin kendi
> `CLAUDE.md` dosyasında ortak bir kilit klasörü adlandır, çünkü bekçi Claude'un derlemelerine yalnız derleme kilidi
> altında izin verir ([ayrıntı](docs/guards.tr.md#platform)).

**3. Liderle tanış.** **Yeni** bir Claude Code oturumu başlat ve merhaba de ya da ne yapılmasını istediğini söyle. Lider
kendini tanıtır, adını ve birkaç kısa soru sorar ve işe koyulur. Kurallarda "the owner" (sahip) geçen her yer seni
anlatır.

Bir şey ters mi gitti, ya da her ayrıntıyı mı istiyorsun? [docs/install.tr.md](docs/install.tr.md)

## Dört bekçi

Kurallar unutulabilir; bu yüzden dört küçük betik pahalıya patlayan hataları gözler. Üçü, bir komutu çalışmadan önce
reddedebilir.

| Bekçi | Neyi durdurur |
|---|---|
| `delete-guard.ps1` | Bütün bir projeyi, bir sürücüyü, Belgeler ya da Masaüstü klasörünü, Claude kurulumunu ya da listesine yazdığın bir klasörü silmeyi |
| `guard.ps1` | Telefon adı vermeyen bir telefon komutunu, bağlı her cihaza kurulumu, Claude'un ortak derleme kilidinin dışında başlattığı her Gradle derlemesini, lint'ini, testini, temizliğini ya da kurulumunu ([ayrıntı](docs/guards.tr.md#platform)) |
| `agent-guard.ps1` | Kadroda olmayan bir ajanı başlatmayı |
| `session-check.ps1` | Hiçbir şeyi durdurmaz; oturum başında kuralları denetler, yedeği tazeler; lidere çalışma yöntemini ana oturumun her açılışında, devam ettirilmesinde ve çatallanmasında, bir de sıkıştırmadan sonra (/clear'dan sonra değil) verir; yalnız bir şey ters gittiğinde konuşur |

Bekçi bir emniyet payıdır, duvar değildir. Her birinin kör noktaları vardır ve açıkça listelenmiştir:
[docs/guards.tr.md](docs/guards.tr.md).

## Ekip

Bir lider, 11 çekirdek yazar, 9 çekirdek inceleyen ve yalnız proje gerektirdiğinde katılan 5 yedek yazar.

<details>
<summary><b>26 ajanın hepsiyle tanış</b></summary>

| Grup | Ajanlar |
|---|---|
| **Lider** | `project-lead` brifi yazar, ekibi seçer, onay kapılarını tutar |
| **Uygulama ve web yazarları** | `android-developer`, `ios-developer`, `web-developer`, `backend-developer`, `ai-ml-engineer` |
| **Test, veri ve sürüm yazarları** | `test-engineer`, `data-asset-engineer`, `devops-engineer` |
| **Metin yazarları** | `localization-ux-writer` (uygulama metinleri, çeviriler), `docs-writer` (belgeler) |
| **Kırmızı takım** | `security-auditor` kendi uygulamana saldırır, bulduğunu düzeltir, saldırıyı test olarak saklar |
| **Kalite inceleyenleri** | `code-reviewer`, `qa-accessibility-lead`, `performance-optimizer`, `release-git-manager` |
| **Tasarım ve hukuk inceleyenleri** | `ui-ux-architect` (koddan önce tel çerçeveler: ekranın kaba taslak çizimleri), `legal-ip-advisor` (lisanslar, gizlilik, markalar) |
| **Mağaza ve pazar inceleyenleri** | `mobile-store-specialist`, `competitor-analyst`, `growth-aso-seo` |
| **Yedek yazarlar** | `content-writer`, `video-producer`, `game-developer`, `visual-designer`, `data-analyst` |

</details>

Her ajanın rolü, modeli, eforu ve araçları: [docs/team.tr.md](docs/team.tr.md).

## Güvenlik ayarları ve yedek

- **İsteğe bağlı izin kuralları.** [`settings.example.json`](settings.example.json), Claude'un commit, push ve
  sürümlerden önce sormasını sağlar; gizli dosyaları, zorla push'u ve işi yok eden git komutlarını ona kapatır.
- **Kendiliğinden yedek.** Oturum denetimi açıkken kurulumun her değiştiğinde Belgeler klasöründeki `Documents\Claude-Backup` klasörüne
  paketlenir. Bilinen gizli değerler bir aracın anlayabildiği ölçüde çıkarılır; zip şifreli değildir.

Neyi kapsadıkları ve neye söz veremeyecekleri: [docs/safety-and-backup.tr.md](docs/safety-and-backup.tr.md).

## Durum

- Sürüm 1.6.0. Betikler kural metninin bozulmadığını denetler ve bekçileri test eder; gerisini incelemeler okur.
- 1.4.0 ve 1.5.0 ile gelen kuralları, onları yazmayan ajanlar inceledi. Aşağıdaki deneme bir kısmını kullandı: liderin
  anladığını geri söylemesi, seviye sorusu, ikinci göz, üç inceleme turu ve ücret çıkarabilecek bir hizmetin satırı
  (yazıldı, ama planın ekran görüntüsüyle doğrulanmadı). Canlı bir projede henüz denenmeyenler: ilk tanışma, telefon,
  tablet ve katlanabilir cihaz kuralı, parmak testi ve liderin kendi önerileri.
- 1.6.0'ın ilk yazılan kuralları canlı bir işte bir kez denendi: yeni bir oturumun tek bir sade cümleden yaptığı tek
  sayfalık bir ürün. Denenenler: yapım sırası, "kimse söylemedi" yasağı, söz listesi ve kör deneme. "Her kaydın bir
  sahibi var" yalnız kısmen denendi: sayfanın içinde durduğu platform erişim kurallarını kendisi koyduğu için kural
  yazılmadı, sınayacak ikinci bir hesap da yoktu. Kör deneme, 74 testin hepsi yeşilken teslime engel olacak iki ciddi
  hata, sonra da bir düzeltmenin getirdiği üçüncüsünü buldu.
- Aynı deneme işin bedelini de gösterdi: tek bir sayfa için yaklaşık üç saat, beş ajan ve yaklaşık 1,3 milyon token
  (modelin okuyup yazdığı metnin ölçü birimi); ilk teslim üç inceleme turu istedi, üçüncü turdan sonraki düzeltmeler
  yalnız testlerle kontrol edildi.
- Bu deneme yüzünden eklenen ve henüz canlı bir işte denenmeyenler: tek sayfalık ürün için daha hafif bir çalışma
  düzeni; orta boy işte testlerin, incelemenin ve kör denemenin yeni sırası; zaten ödediğin plan, tarayıcıdaki sayfa ve
  erişim kurallarını kendisi koyan platform hakkındaki cümleler; `expert-brief` becerisi. Üç yeni oturumla yapılan ilk ölçümde lider beceriyi
  kendiliğinden yüklemedi; bir kural ona dosyayı okumasını söylediğinde de yüklemedi. Oturum denetimi artık metni her ana
  oturuma kendisi koyuyor; yeni bir oturumda metin baştan oradaydı. Liderin işin sonraki adımlarında ona uyup uymadığı
  henüz ölçülmedi.
- Kurallar bir modelin okuduğu talimatlardır. İyi iş çıkma olasılığını artırır; garanti etmez. Raporları okumayı
  sürdür.

## Sık sorulanlar

**Kod okumam gerekiyor mu?** Hayır. Sorular ve raporlar ne göreceğini ya da ne kaybedeceğini anlatır: bir ekran, bir
düğme, verin. Kod okuyorsan o tek kuralı değiştir.

**Bana sormadan bir şey yapar mı?** Bazı şeyleri evet. Resmî kaynaklardan araç kurabilir (parolanı ya da ödeme bilgini
gerektiren hiçbir şeyi değil) ve hangi kodun kaldırılacağına lider karar verir; her seferinde sana tek satırda söyler.
Commit, push, e-posta ve mağaza yüklemesi onayını bekler.
[Tam liste](docs/faq.tr.md#claude-kendi-başına-neye-izin-alıyor)

**Ücretli mi?** Dosyalar ücretsiz. Ajanlar senin kendi Claude planında çalışır ve incelemeli bir ekip, tek bir hızlı
yanıttan daha fazlasını kullanır.

**Değiştirebilir miyim?** Evet, kendi kopyanı istediğin gibi: [docs/customize.tr.md](docs/customize.tr.md).
Değiştirilmiş sürümü yayımlayamazsın.

Modeller, macOS ve Linux, kural denetimi hakkında daha fazla yanıt: [docs/faq.tr.md](docs/faq.tr.md). Proje olduğu gibi
yayımlanır: issue, tartışma ya da pull request kabul edilmez, bkz. [CONTRIBUTING.md](CONTRIBUTING.md).

## Sana bir akşam kazandırırsa

Bir yıldız, sıradaki kişinin burayı bulmasına yardım eder. Teşekkürler.

## Lisans

Bu bağımsız bir projedir; Anthropic, Rick Dakan ya da Joseph Feller ile bağlantılı değildir, onlar tarafından
desteklenmemiş ve onaylanmamıştır. Claude, Claude Code, Claude Academy ve Anthropic adları yalnız hangi ürün ve
kaynaklardan söz edildiğini belirtmek için kullanılır.

Claude, Claude Code ve Anthropic, Anthropic, PBC'nin markalarıdır; diğer adlar sahiplerine aittir.

[Creative Commons Atıf-Türetilemez 4.0 Uluslararası (CC BY-ND 4.0)](LICENSE) ile lisanslıdır. Atıf yaparak, ticari
amaçla da paylaşabilirsin; değiştirilmiş sürümünü yayımlayamazsın. Lisans yalnız bu
projenin kendi içeriğini kapsar; üçüncü tarafların adları ile bağlantı verilen kurslar ve sayfalar sahiplerinde kalır
ve onların kendi koşullarına tabidir.

Aynı lisans betikleri de kapsar: kendi kopyanı düzenleyip çalıştırabilirsin, ama düzenlenmiş bir kopyayı herkese
açamazsın (herkese açık bir dotfiles deposu dahil); CC BY-ND bir yazılım lisansı değildir, patent ya da marka hakkı
vermez. Değiştirilmemiş dosyaları paylaşırken projenin adını yaz, bu depoya ve lisansa bağlantı ver, bildirimleri koru.

Hukuki tavsiye değildir: hukuk modülü eksik bir örnektir ve güncelliğini yitirmiş olabilir, yapay zekânın hukukla
ilgili yanıtı yanlış olabilir, uyum sorumluluğu sende kalır. Ajanların seni avukata yönlendirmemesi kuralı yazarın
kişisel çalışma tercihidir; istersen değiştir ve dayanacağın, yayımlayacağın, imzalayacağın ya da resmî bir yere
vereceğin her şeyi yetkili bir kişiye incelet.

Buradaki her şey, betikler dahil, olduğu gibi ve garanti verilmeden sunulur; yazar, hukukun izin verdiği ölçüde
kullanımdan doğan zarardan sorumlu değildir ([lisans](LICENSE) bölüm 5); bir bekçiye güvenmeden önce başındaki
açıklamayı oku.
