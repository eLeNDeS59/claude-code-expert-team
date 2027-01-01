# Kurulum: tam hızlı başlangıç

[English](install.md) | Türkçe

[Ön sayfaya dön](../README.tr.md)

Kısa sürümü ön sayfada. Bu sayfada her seçenek, her uyarı ve bir adım başarısız olduğunda ne yapılacağı var.

- [Gerekenler](#gerekenler)
- [1. Dosyaları al](#1-dosyaları-al)
- [2. Bekçileri aç (Windows)](#2-bekçileri-aç-windows)
- [3. Liderle tanış](#3-liderle-tanış)
- [4. Ortam kontrolü (isteğe bağlı)](#4-ortam-kontrolü-isteğe-bağlı)
- ["Sahip" kim?](#sahip-kim)

## Gerekenler

[Claude Code](https://docs.claude.com/en/docs/claude-code) gerekir (bekçilerin "hata olursa durdur" özelliği için
v2.1.295 ya da daha yenisi). Bekçiler ve araçlar ayrıca **Windows ve [PowerShell 7](https://learn.microsoft.com/powershell/)**
(`pwsh`) ister. macOS ya da Linux'ta kuralları, ajanları ve beceriyi (düz Markdown) kullanabilirsin; orada kanca
bloğunu ekleme.

Dosyalar `~/.claude/` altına gider (`CLAUDE.md`, `rules/`, `agents/`, `hooks/`, `tools/`, `skills/`, `lessons.md`,
`protected-folders.txt`). **Bu işlem `~/.claude` içindeki aynı adlı dosyaların üzerine yazar: önce yedekle** (aşağıdaki
komutlar bunu yapar; `expert-brief` adlı kendi becerin varsa onun da; diğer becerilerine dokunulmaz). Daha eski bir sürümün üzerine kuruyorsan kendi `lessons.md` ve `protected-folders.txt` dosyalarını
o yedekten geri al; lider sahip profili için sana yeniden sorar. 1.5.0'dan geliyorsan: `~/.claude` klasörünü yedekle,
yeni paketi üzerine aç (yeni `skills/expert-brief` klasörü onunla gelir), Windows'ta betiklerin indirilme işaretini
yeniden kaldır ([2. adımdaki](#2-bekçileri-aç-windows) `Unblock-File` komutu; yapılmazsa bekçiler başlayamaz ve
Claude'un komutları reddedilir), sonra [2. adımdaki](#2-bekçileri-aç-windows) kural denetimini çalıştır. Oturum
denetiminin kaydı değiştiği için onu sorun olarak yazacaktır: bloğu `-ExpectedHooks` ile yazdır ve yazdırdığını
`~/.claude/settings.json` dosyanın `"hooks"` bloğunda eskisinin yerine koy (kendi başka kancaların varsa yanında kalsın;
dosyanın üzerine yazma), 2. adımda gösterildiği gibi. Kural denetimini yeniden çalıştır ve yeni bir oturum başlat; yeni
kurallar yalnız bundan sonra açtığın oturumlarda geçerli olur.

## 1. Dosyaları al

### A yolu: tek indirme

**[claude-code-expert-team.zip](https://github.com/eLeNDeS59/claude-code-expert-team/releases/latest/download/claude-code-expert-team.zip)**
dosyasını indir (son sürüm). İçinde yukarıdakilerin hepsini taşıyan hazır bir `.claude` klasörü var;
`settings.example.json`, `LICENSE` ve `INSTALL.txt` yanında durur. Önce kendi `~/.claude` klasörünü yedekle, sonra
zip'i ev klasörüne aç (Windows'ta `C:\Users\<you>`, macOS/Linux'ta `~`); içindeki `.claude` klasörü seninkiyle
birleşir. macOS/Linux'ta `unzip claude-code-expert-team.zip -d ~` kullan (klasörü Finder'da sürüklemek bütün `.claude`
klasörünü değiştirmeyi önerir). `INSTALL.txt` aynı şeyi İngilizce ve Türkçe anlatır.

### B yolu: depodan

Windows (PowerShell 7):

```powershell
git clone https://github.com/eLeNDeS59/claude-code-expert-team.git
cd claude-code-expert-team
$bk = "$HOME\.claude-backup-$(Get-Date -Format yyyyMMdd-HHmmss)"; New-Item -ItemType Directory $bk | Out-Null
foreach ($p in 'CLAUDE.md','rules','agents','hooks','tools','skills','lessons.md','protected-folders.txt','settings.json') { if (Test-Path "$HOME\.claude\$p") { Copy-Item "$HOME\.claude\$p" $bk -Recurse } }
foreach ($d in 'rules','agents','hooks','tools','skills') { New-Item -ItemType Directory -Force "$HOME\.claude\$d" | Out-Null; Copy-Item ".\$d\*" "$HOME\.claude\$d\" -Recurse -Force }
Copy-Item .\CLAUDE.md "$HOME\.claude\CLAUDE.md" -Force
foreach ($f in 'lessons.md','protected-folders.txt') { if (-not (Test-Path "$HOME\.claude\$f")) { Copy-Item ".\$f" "$HOME\.claude\$f" } }
```

Oluşturduğu `~\.claude-backup-<time>` klasöründe, içindeki anahtarlarla birlikte `settings.json` dosyan durur: yeni
kurulum çalışınca sil.

macOS / Linux (yalnız kurallar, ajanlar ve beceri):

```bash
git clone https://github.com/eLeNDeS59/claude-code-expert-team.git
cd claude-code-expert-team
bk=~/.claude-backup-$(date +%Y%m%d-%H%M%S); mkdir -p "$bk"
for p in CLAUDE.md rules agents skills lessons.md; do [ -e ~/.claude/$p ] && cp -R ~/.claude/$p "$bk"/; done
mkdir -p ~/.claude/rules ~/.claude/agents ~/.claude/skills
cp rules/*.md ~/.claude/rules/
cp agents/*.md ~/.claude/agents/
cp -R skills/expert-brief ~/.claude/skills/
cp CLAUDE.md ~/.claude/CLAUDE.md
[ -e ~/.claude/lessons.md ] || cp lessons.md ~/.claude/lessons.md
```

## 2. Bekçileri aç (Windows)

**Açmadan önce:**

- Kurulum, `~/.claude` içinde tam olarak bu 26 ajanı ve bu 12 kural dosyasını bekler. Orada kendi ajanların ya da
  kural dosyaların varsa kural denetimi onları her oturum başında sorun olarak listeler; kadro bekçisi de
  `~/.claude/agents` içinde dosyası olmayan her ajanı reddeder (bir projenin kendi ajanları ve eklenti ajanları
  dahil). Kendi kural dosyalarını bir projenin `.claude/rules` klasöründe tut; kendi ajanlarına ihtiyacın varsa kadro
  bekçisini ve oturum denetimini dışarıda bırak.
- Oturum denetimi kurulumunun yedek paketini de kendiliğinden yapar. Önce
  [Yedek: kendiliğinden ne olur](safety-and-backup.tr.md#yedek-kendiliğinden-ne-olur) bölümünü oku.
- Zip'i tarayıcıyla indirdiysen Windows betikleri "indirilmiş" diye işaretler ve PowerShell onları çalıştırmayı
  reddeder. İşareti bir kez kaldır:

```powershell
Get-ChildItem "$HOME\.claude\hooks","$HOME\.claude\tools" -Filter *.ps1 | Unblock-File
```

Bekçiler yalnız `~/.claude/settings.json` dosyan onları **tam yoluyla** adlandırdığında çalışır. Denetim, kendi
klasörün için gereken bloğu aynen yazdırır:

```powershell
pwsh -NoProfile -File "$HOME\.claude\tools\rules-check.ps1" -ExpectedHooks
```

Yazdırdığını `~/.claude/settings.json` dosyanın `"hooks"` bloğuna koy (zaten kancaların varsa onlarla birleştir;
dosyanın üzerine yazma; henüz ayar dosyan yoksa `{ "hooks": <komutun yazdırdığı> }` olarak oluştur).
1.3.0 ya da daha eskisinden geliyorsan: önce `guard.ps1` ya da `delete-guard.ps1` başlatan bütün eski kayıtları çıkar
(her biri bir `"if"` taşıyan onlarca kayıt vardı); yazdırılan blok artık onların kaydının tamamıdır ve kural denetimi,
eskileri yanında tutan bir dosyayı reddeder.
[`settings.example.json`](../settings.example.json) aynı bloğu uydurma `C:/Users/YOU/.claude/...` yoluyla ve
[Güvenlik ayarları](safety-and-backup.tr.md#güvenlik-ayarları) bölümündeki isteğe bağlı izin kurallarıyla gösterir.
Sonra denetimin kendisini çalıştır; `RULES CHECK PASSED (26 agents)` ile bitmelidir:

```powershell
pwsh -NoProfile -File "$HOME\.claude\tools\rules-check.ps1"
```

Bu adımdan sonra Claude birden komut çalıştıramaz ya da ajan başlatamaz olursa bir bekçi başlayamıyordur (yanlış bir
yol, hâlâ "indirilmiş" işaretli bir betik): `settings.json` dosyasından `hooks` bloğunu çıkar, yeni bir oturum başlat
ve bu adımı yeniden yap.

Her bekçinin neyi durdurduğu ve neyi görmediği: [guards.tr.md](guards.tr.md).

## 3. Liderle tanış

**Yeni** bir Claude Code oturumu başlat (kurallar, ajanlar ve bekçiler yalnız yeni oturumdan itibaren sayılır) ve ne
yapmak istediğini söyle ya da yalnızca merhaba de. Sahip profili (Owner Profile) henüz boş olduğu için lider kendini
tanıtır ve **adını sorar**; sonra tek kısa listede ülkeni, test telefonlarını ve emülatörlerini (hangisini her gün
kullandığını) ve resim ile video yaptığın aracı sorar ("none", yani "yok" da geçerli bir yanıttır). Dili senin
yazışından, saat dilimini bilgisayarının saatinden alır, hukuk modüllerini ülkene göre belirler ve neyi aldığını sana
söyler ki düzeltebilesin. Asıl yapmak istediğin iş bu yüzden bekletilmez; bir değeri vermek istemiyorsan söyle: lider
`not given` (verilmedi) yazar ve bir daha sormaz.

Lider yanıtlarını kendi `~/.claude/CLAUDE.md` dosyandaki Owner Profile'a yazar (Claude Code, `~/.claude` içindeki
düzenleme için izin isteyebilir; izin ver), değişen satırları kural dökümüne kaydeder
(`rules-inventory.ps1 -Reword`), `rules-check.ps1` içindeki mühür satırını `rules-inventory.ps1 -Pin` komutunun
yazdırdığıyla değiştirir ve kural denetimini çalıştırır. O andan sonra kurallar senin adını taşır; tam olarak bir
sonraki yeni oturumdan itibaren geçerli olurlar. Adın yalnız senin kendi kopyana yazılır: o dosyaya, yanındaki kural
dökümüne ve yerel yedek paketine. Bütün kuralların gibi Claude onu her oturumda okur. Kural, lidere profili asla bir
depoya, herkese açık bir sayfaya ya da dış bir servise giden bir brife kopyalamamasını söyler.

Kendin doldurmayı yeğlersen `{{...}}` değerlerini elle değiştir ve Claude'dan "Owner Profile'ımı kural dökümüne kaydet
ve mühürle" diye iste (komutlar `tools/rules-inventory.ps1` dosyasının başında listelidir). Her değeri kısa ve tek
satırda tut, içinde nokta, ters tırnak ya da süslü ayraç olmasın (nokta, satırı kural dökümü için böler): çekirdeğin
bir boyut sınırı vardır. Araçların çalışmadığı macOS/Linux'ta kaydedilecek bir şey yoktur.

## 4. Ortam kontrolü (isteğe bağlı)

Yalnız okur ve yazdırır, hiçbir şey kurmaz; önerileri `winget` tabanlıdır:

```powershell
pwsh -NoProfile -File "$HOME\.claude\tools\env-check.ps1" -Profile common
```

## "Sahip" kim?

**Sahip sensin**: ajanların kendisi için çalıştığı kişi. Kurallarda "the owner" geçen her yer seni anlatır. Bu
depodaki `CLAUDE.md` dosyasının başına yakın bir **Owner Profile** (sahip profili) vardır. Yayımlanan dosyada kimsenin
adı yoktur: ilk oturumunda lider kendini tanıtır, adını ve kendi göremediği birkaç şeyi sorar ve bunları **senin kendi
kopyandaki** profile yazar. Alanlar şunlardır:

| Owner Profile alanı | Oraya ne girer | Örnek (uydurma kişi) |
|---|---|---|
| Sahip adı (`{{OWNER_NAME}}`) | Adın | Ayşe Yılmaz |
| İletişim dili (`{{LANGUAGE}}`) | Yanıt, özet ve raporların dili; lider senin yazdığın dili alır | Türkçe |
| Ülke ve saat dilimi (`{{COUNTRY}}`, `{{TIMEZONE}}`) | Bulunduğun yer (lider ülkeyi sorar, saat dilimini bilgisayarın saatinden okur); yerelleştirme, mağaza ve ödeme ayarları için | Türkiye, UTC+3 |
| Hukuk modülleri (`{{LEGAL_MODULES}}`) | Projelerine uygulanan hukuk; lider ülkene göre belirler | Türkiye + AB, ya da kendi ülken |
| Test cihazları (`{{TEST_DEVICES}}`) | Telefon ve emülatörler, günlük cihazın hangisi; yoksa "none" | bir telefon (adb seri numarası) |
| Resim ve video aracı (`{{IMAGE_TOOL}}`) | Resim ve video yaptığın araç; yoksa "none" | kullandığın herhangi bir görsel üretici |

Bu alanları kendi kullanımın için doldurmak lisansa aykırı değildir (CC BY-ND 4.0). Kuralların her cümlesi kural
dökümünde olduğu için lider, yazdığı profil satırlarını ardından kaydeder; [3. adım](#3-liderle-tanış) ne göreceğini
anlatır.

Kopyanı uyarlamanın başka yolları: [customize.tr.md](customize.tr.md).
