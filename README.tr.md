# Claude Code Uzman Ekibi

[![Lisans: CC BY-ND 4.0](https://img.shields.io/badge/License-CC%20BY--ND%204.0-lightgrey.svg)](LICENSE)

[English](README.md) | Türkçe

**Sade istekleri uzman kalitesinde işe çevir: Claude Code için bir anayasa, 26 ajanlık ekip ve dört otomatik bekçi.**

Bağımsız ve resmî olmayan bir projedir: Anthropic ile bağlantılı değildir, Anthropic tarafından onaylanmamış ya da
desteklenmemiştir. Claude, Claude Code ve Anthropic, Anthropic, PBC'nin markalarıdır; diğer adlar sahiplerine aittir ve
yalnız bu projenin neyle çalıştığını belirtmek için kullanılır.

Bu depoda tek bir genel `CLAUDE.md` (Claude'un her projede uyduğu çekirdek kurallar), yalnız gerektiği yerde yüklenen
on kural dosyası (`rules/`), 26 alt ajan tanımı (`agents/`), testleriyle birlikte dört bekçi betiği (`hooks/`) ve
kuralların adını andığı araçlar (`tools/`: ortak kilit, kural dökümüyle birlikte kural denetimi, yedekleme, ortam
kontrolü ve iki yardımcı) var.

## Neden

Uzman sonucu almak için alanın terimlerini bilmen gerekmemeli. "Bu ekran daha güzel olsun" ya da "gizlilik metni
lazım" dersin; lider ajan bunu bir üst düzey uzmanın yazacağı brife çevirir (standartlar adıyla, kabul ölçütleri,
uç durumlar, yapılmayacaklar), yazar ve inceleyenleri seçer, sen görmeden önce gerçek çıktıyı kontrol eder. Kurallar
bir geliştiricinin kendi günlük işi için yazıldı ve olduğu gibi paylaşılıyor.

## Öne çıkanlar

- **Uzman brifi:** gündelik sözlerin, hiçbir ajan başlamadan önce uzman brifine çevrilir (`CLAUDE.md` bölüm 3, adım 1).
- **Kısa bir çekirdek ve on kural dosyası:** `CLAUDE.md` yalnız her oturumun ve her alt ajanın her seferinde ihtiyaç duyduğu şeyi tutar (denetlenen bir boyut sınırı vardır). Gerisi `rules/` altındadır ve yalnız eşleşen bir dosya açıldığında kendiliğinden yüklenir: Android ve iOS, web ve PHP, derlemeler ve kilitler, kopyalar ve iş sahiplenme, özellikler ve ekranlar, hukuk ve lisanslar, şifreleme, liderin ekip kuralları, beceriler ve eklentiler, bakım. Çekirdeğin başındaki tablo hangi işten önce hangi dosyanın okunacağını söyler.
- **Kural dökümü:** çekirdeğin ve kural dosyalarının her cümlesinin, tablo satırının ve başlığının numaralı bir kaydı vardır. Kaydı olmadan kaybolan, çiftlenen, taşınan ya da değişen bir cümle, bir sonraki oturum başında kural denetimini başarısız yapar; kurallar fark edilmeden aşınamaz.
- **Dört otomatik bekçi** (kancalar: üçü araç çağrısından önce, biri oturum başında çalışır): cihaz ve derleme bekçisi, kadro bekçisi, silme bekçisi ve oturum denetimi. Bir ajanın unutabileceğini durdururlar; her birinin neyi durdurduğu ve neyi **görmediği** için [Dört bekçi](#dört-bekçi) bölümüne bak.
- **Çalışma disiplini (Working Discipline):** `CLAUDE.md` bölüm 4'teki, her ajanın uyduğu ortak blok (ajanlar `CLAUDE.md` dosyasını kendiliğinden yüklediği için ajan dosyaları kısa kalır): brifi geliştir, yolda bulduğunu düzelt, zaman sınırı ve dürüst durum, kapsamda kal, tutarlılık, sınırını bil, önce kaynak, kötü iş ve boşa giden kota olmasın.
- **Kesinlik kapısı (Certainty gate):** bir ajan "bitti" demeyi yalnız her iddia için kanıtla yapar (çalıştırdığı komut ve sonucu). Bilinen zayıf noktalar her rapordan önce kontrol edilir: uyarılar (gerçek, sessiz olmayan bir derleme ve lint ile kanıtlanır), kullanıcı verisi (bozuk dosya, daha yeni biçim, iki kez geri yükleme, yazma ortasında çökme), gerçek cihazda gerçek kullanım, sahibin sözleri (kastedildiği gibi yapılır, seçilen yorum söylenir), üretilmiş içerik (ayrı, ana dili düzeyinde inceleme) ve telefonda ya da emülatörde cihaz testleri (hiç çalışmamış test "çalışmadı"dır), çökmeler, gerçek bir görüntüleyici ve paylaşılan makineler.
- **Tek kilit aracı:** derleme, test ve cihaz işleri tek, ortak ve test edilmiş bir kilit aracının (`tools/lock.ps1`) altında çalışır; paralel ajanlar ve oturumlar bir telefonu, bir emülatörü ya da bir proje derlemesini sırayla kullanır, birbirini çökertmez. Bir oturum dosya değiştirmeden önce işi sahiplenir; yazar kendi kopyasında çalışır ve kopya tek bir denetimli adımla eve döner (`tools/copy-home.ps1`).
- **Küçük görünür değişiklikler için hızlı şerit:** yalnız görüneni değiştiren bir iş (bir metin, bir renk, bir simge, boşluk) dakikalar içinde yapılır ve sana resim olarak gösterilir; ağır adımlar (bağımsız inceleme, tüm test paketi, tüm uygulama turu, kurulum, commit) bekleyen değişikliklerin hepsi için bir kez çalışır.
- **Kırmızı takım güvenlik ajanı:** `security-auditor` kendi uygulamana ve servislerine saldırır (asla üçüncü taraf sistemlere, canlı kullanıcı verisine ya da telefonuna değil), her zayıflığı yeniden üretilebilir bir saldırıyla kanıtlar, kök nedeni düzeltir, saldırıyı kalıcı test olarak saklar; düzeltmeleri bağımsız bir `code-reviewer` incelemesinden geçer.
- **Varsayılan olarak kuantum sonrası şifreleme** (`rules/encryption.md`): kullanıcı verisini koruyan anahtar değişimleri hibrit ML-KEM kullanır (X25519 + ML-KEM-768); verinin kendisi AES-256-GCM ya da ChaCha20-Poly1305 ile, cihazdaki veri platform anahtar deposundaki bir anahtarla şifrelenir.
- **Silmelere lider karar verir:** hiçbir ajan kendi başına bir şey silmez; `project-lead` karar verir ve neyin gittiğini sana tek sade satırda söyler. Kendi kayıtlı verin açık onayın olmadan asla silinmez.
- **Sade söz, kod yok:** sana sorulan sorular ve raporlar ne göreceğini ya da ne kaybedeceğini anlatır, kod ya da dosya adı göstermez (kod okuyorsan bu kuralı değiştir).
- **Beceri ve eklenti uyum haritası** (`rules/skills-plugins.md`): kurulu beceriler ve eklentiler yöntemdir, `CLAUDE.md` yasadır: genel ajanların yerini kadro ajanları alır, git adımları senin kapında durur, silme adımları yalnız aday listeler.
- **Beş katmanlı teslim öncesi doğrulama** (`rules/features-and-screens.md`): gerçek bir şeyi modelleyen her iş sen görmeden beş kontrolden geçer: önce gerçek hayat kuralları, ölçülebilir kuralların otomatik kontrole çevrilmesi, gerçek sonucun titiz bir eleştirmen gözüyle incelenmesi, kullanacak kişi olarak baştan sona yürüyüş ve tek uzmanın ötesine geçme (birkaç uzman gözü, örnek yerine her durum, her sayının iki kez hesaplanması, bilerek bozma denemesi).
- **Kural defteri:** gerçek dünyadaki her kural (bir kanun maddesi, bir oran, bir formül, bir güvenlik ölçüsü) projedeki bölüm kural defterine (`docs/rules/<bölüm>.md`) resmî kaynağı, kod yeri ve onu kanıtlayan testle yazılır.
- **Ders döngüsü (Lessons Loop)** (`rules/upkeep.md`): bir ajanın hatası ortaya çıktığında lider onu onarır, tekrarını önleyen en dar kuralı ekler, mümkünse otomatik bir bekçi ekler ve `~/.claude/lessons.md` dosyasına bir satır yazar (bu depodaki `lessons.md` boş şablondur).
- **Herkese açık her şeyden ve her kurulumdan önce bağımsız inceleme:** depolar, sürümler, mağaza sayfaları, web siteleri ve e-posta taslakları, onları yazmamış bir ajanın incelemesinden geçer; cihazına kurulmadan önce bir derlemedeki her iş de öyle.
- **Testten önce resim:** görünür her değişiklik bir kez çizilir ve önce sana gösterilir; uzun testler ancak senin onayından sonra başlar.
- **Kırmızı ve sarı hemen:** bir iş yalnız sıfır hata, sıfır uyarı ve dokunulan her test yeşilken biter; uyarılar düzeltilir, asla susturulmaz.
- **Onay kapıları:** açık onayın olmadan `git commit`, `git push`, dal ya da PR, e-posta, mağaza yüklemesi yok. Yerel commit için kalıcı onay yalnız sen kendin verdiysen ve projenin kendi `CLAUDE.md` dosyasına yazıldıysa sayılır; push ve yayın her zaman yeni bir onay ister.
- **Lisans güvenli açık kaynak araştırması:** her yeni özellik bir GitHub aramasıyla başlar; kod yalnız MIT, Apache-2.0, BSD ya da ISC altında ve atıfla yeniden kullanılır.
- **Hukuk uyum modülü** (`rules/legal-licences.md`): `legal-ip-advisor` ajanının özellikleri denetlediği örnek bir modül (Türkiye + AB); ajanlar resmî kaynaklardan karar verir ve en temkinli seçeneği seçer. Kendi ülkenin modülünü yerine koy.
- **Kurulumun yedeği:** `tools/backup.ps1`, Claude kurulumunun (kurallar, ajanlar, araçlar, bekçiler, gizli değerleri çıkarılmış ayarlar, dersler, proje belleği) tek dosyalık paketlerini tutar ve formattan sonra birini geri koyabilir. Oturum denetimini açmadan önce [Yedek](#yedek-kendiliğinden-ne-olur) bölümünü oku.
- **Ayar izleme ve güvenlik ayarları örneği:** oturum başında Claude, Claude Code ayarlarına bakar ve neyin yanlış olduğunu tek satırda söyler; `settings.example.json` isteğe bağlı bir izin kümesini ve bekçileri açan kanca bloğunu içerir.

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
    I --> R[Bağımsız inceleme]
    R --> J[Test cihazına kurulum]
    J --> K[git status / diff özeti]
    K --> L{Senin onayın}
    L -->|evet| M[Commit]
```

Alt ajanlar `~/.claude/CLAUDE.md` dosyanı kendiliğinden yükler (Claude Code
[alt ajanlar belgesi](https://code.claude.com/docs/en/sub-agents)). Ajan dosyalarının kısa olmasının nedeni budur:
Çalışma disiplini gibi ortak kurallar `CLAUDE.md` içinde bir kez yazılıdır, her ajan dosyasında yalnız o rolün kendi
kuralları durur. `~/.claude/rules/` altındaki bir kural dosyası bir `paths:` listesiyle başlar ve bir oturum ona uyan
bir dosya açtığında kendiliğinden yüklenir; hiçbiri yüklenmediyse çekirdekteki tablo ajana önce hangi kural dosyasını
okuyacağını söyler.

Ayrıntı: [docs/how-it-works.tr.md](docs/how-it-works.tr.md).

## 26 ajan

Ajan dosyaları kurduktan sonra `~/.claude/agents/` altında durur. Model, efor ve araçlar her dosyanın başlık
(frontmatter) bölümünden okunmuştur. Erişim: **RW** = Edit/Write araçları var, **RO** = Edit/Write yok; **Bash** =
kabuk, **Web** = WebFetch (ayrıca WebSearch varsa belirtilmiş), **Docs** = context7 belge araçları.

| Ajan | Rol | Tür | Model | Efor | Erişim |
|---|---|---|---|---|---|
| `project-lead` | Ekibi yönetir, uzman brifini yazar, onay kapılarını uygular | Lider | inherit | - | RW, Bash, Agent, Web (+WebSearch), Docs |
| `android-developer` | Yerel Android ve Kotlin Multiplatform (Kotlin, Jetpack Compose) uygulama kodu, testleriyle | Çekirdek yazar | opus | high | RW, Bash, Web, Docs |
| `ios-developer` | iOS (Swift, SwiftUI, KMP ortak kod), Android ile eşitlik | Çekirdek yazar | opus | high | RW, Bash, Web, Docs |
| `web-developer` | Web ön yüzleri ve PHP/JS siteleri, önce güvenlik | Çekirdek yazar | opus | high | RW, Bash, Web, Docs |
| `backend-developer` | Sunucu, API, bulut fonksiyonları, veritabanı | Çekirdek yazar | opus | high | RW, Bash, Web, Docs |
| `ai-ml-engineer` | Cihaz üstü yapay zekâ: konuşma, ses gramerleri, ML modelleri, istemler ve değerlendirme setleri | Çekirdek yazar | opus | high | RW, Bash, Web (+WebSearch), Docs |
| `test-engineer` | Otomatik testler ve test verisi; hatalar önce başarısız testle yeniden üretilir | Çekirdek yazar | sonnet | high | RW, Bash, Web, Docs |
| `data-asset-engineer` | Veri hatları, derleme betikleri, lisanslı varlıklar ve boyut bütçeleri | Çekirdek yazar | sonnet | medium | RW, Bash, Web, Docs |
| `localization-ux-writer` | Uygulama metinleri, çeviriler, ses cümleleri, mağaza metinleri | Çekirdek yazar | sonnet | medium | RW, Bash, Web |
| `docs-writer` | README, CHANGELOG, devir notları, mağaza ve gizlilik metni taslakları | Çekirdek yazar | sonnet | medium | RW, Web |
| `devops-engineer` | Derleme, CI/CD, imzalama, mağaza paketleme, boyut bütçesi | Çekirdek yazar | opus | high | RW, Bash, Web, Docs |
| `security-auditor` | Kırmızı takım: kendi uygulamana ve servislerine saldırır, sonra düzeltir ve yeniden dener; web/PHP ve mobil güvenlik, gizlilik hukuku uyumu, gizli anahtarlar | Çekirdek yazar | fable | high | RW, Bash, Web (+WebSearch), Docs |
| `code-reviewer` | Kurulumdan ya da commit'ten önce bağımsız inceleme: önce hatalar ve veri kaybı yolları, sonra testler, değişiklik denetimi, uyarılar, kök neden kalitesi | Çekirdek inceleyen | opus | high | RO, Bash, Web, Docs |
| `qa-accessibility-lead` | Otomatik testler, ISO/IEC 25010, WCAG, çevrimdışı ve hata dayanıklılığı | Çekirdek inceleyen | sonnet | high | RO, Bash, Web, Docs |
| `ui-ux-architect` | Koddan önce tel çerçeveler (ASCII, Mermaid, SVG); arayüz tasarımı | Çekirdek inceleyen | opus | high | RO, Web, Docs |
| `legal-ip-advisor` | Telif, marka, lisans ve gizlilik hukuku riskleri | Çekirdek inceleyen | fable | high | RO, Web (+WebSearch), Docs |
| `performance-optimizer` | Paket boyutu, Lighthouse, bellek ve kare hızı | Çekirdek inceleyen | sonnet | medium | RO, Bash, Web, Docs |
| `mobile-store-specialist` | Android/iOS eşitliği, mağaza uyumu, yaş dereceleri | Çekirdek inceleyen | sonnet | high | RO, Bash, Web (+WebSearch), Docs |
| `competitor-analyst` | Rakip uygulama, oyun ve site karşılaştırması | Çekirdek inceleyen | sonnet | medium | RO, Web (+WebSearch) |
| `growth-aso-seo` | Mağaza sayfası eniyilemesi, teknik SEO, yayına hazırlık | Çekirdek inceleyen | sonnet | medium | RO, Web (+WebSearch) |
| `release-git-manager` | Bağımlılık sürümleri, `git status`/diff denetimi, git onay kapısı | Çekirdek inceleyen | sonnet | medium | RO, Bash, Web, Docs |
| `content-writer` | Blog, sosyal medya, e-posta ve YouTube metinleri | Yedek yazar | sonnet | medium | RW, Web (+WebSearch) |
| `video-producer` | Video/ses hatları, altyazı, YouTube API otomasyonu | Yedek yazar | sonnet | medium | RW, Bash, Web (+WebSearch), Docs |
| `game-developer` | Özgün oyunlar (Godot, Unity, web), testleriyle | Yedek yazar | opus | high | RW, Bash, Web (+WebSearch), Docs |
| `visual-designer` | Özgün SVG simgeler, logolar, tasarım belirteçleri, küçük resim şablonları | Yedek yazar | opus | high | RW, Bash, Web |
| `data-analyst` | SQL, tablolar, panolar, gizlilik güvenli analitik | Yedek yazar | sonnet | high | RW, Bash, Web, Docs |

Kadro 1 lider, 11 çekirdek yazar, 9 çekirdek inceleyen ve 5 yedek yazardır. Her yazarın en az bir inceleyeni vardır
(`security-auditor` kendi düzeltmelerini yazar, bağımsız bir `code-reviewer` onları kontrol eder); proje türüne göre
eşleşme `rules/lead-team.md` içindeki tablodadır. Yedek yazarlar yalnız proje gerektirdiğinde çağrılır. Aynı anda en
fazla 21 ajan çalışır. Her ajan modelini ve eforunu açıkça yazar (yalnız `project-lead` oturumunkini devralır); böylece daha pahalı ya da daha ucuz bir modelde
çalışan bir oturum bütün ekibi sessizce değiştirmez. Lider bunları iş başına düşürebilir ya da yükseltebilir.

## Dört bekçi

Bekçi, Claude Code'un kanca olarak çalıştırdığı küçük bir betiktir: üçü araç çağrısından önce çalışır, çağrıyı
reddedebilir ve ajana nedenini söyler; biri oturum başında çalışır. **Bekçi bir emniyet payıdır, duvar değildir:** kaçırdığı şey yazılı kuralla yine yasaktır ve
hiçbiri senin kendi incelemenin yerini tutmaz. Her betiğin başındaki açıklama neyi gördüğünü ve neyi görmediğini tam
olarak sayar; özeti:

| Bekçi | Durdurduğu | GÖRMEDİĞİ |
|---|---|---|
| `guard.ps1` (cihaz ve derleme bekçisi) | Cihaz adı vermeyen bir `adb` komutu; bağlı her cihaza kuran ya da her cihazda çalışan bir Gradle görevi; komuttan okuyamadığı bir cihaz; `lock.ps1` derleme kilidinin içinde çalışmayan bir Gradle derlemesi, lint'i, testi, temizliği ya da kurulumu. Alt ajan için ayrıca: gerçek bir cihazda okumak dışında her şey ve makinedeki bütün derleme süreçlerini durdurmak. | Betik dosyalarına gizlenmiş komutlar, `python -c`, `flutter`, `react-native`, `fastboot`, kodlanmış PowerShell komutu; betik dosyasından başlatılan derleme; Gradle dışındaki derleme araçları; süzgecinin onu başlattığı sözcüklerden hiçbirini içermeyen komutlar. Yan oturumu ana oturum sayar. Geçici klasörün altındaki atılacak bir proje serbesttir. |
| `agent-guard.ps1` (kadro bekçisi) | Türü `~/.claude/agents` içindeki ajan dosyalarından biri olmayan bir ajan başlatma: genel ajan, bir eklentinin ajanı, tür vermeyen başlatma, oturumun çatallanması. | Bir iş akışı betiğinin ya da kendi ajanında çalışan bir becerinin başlattığı ajanlar. |
| `delete-guard.ps1` (silme bekçisi) | Hedefi bütün olarak şunlardan biri olan silme komutu: bir sürücü, kullanıcı klasörün ya da onun kendi klasörlerinden biri (Belgeler, Masaüstü, ...), Claude kurulumu, yedek klasörü, `~/.claude/protected-folders.txt` dosyasına yazdığın bir klasör, bir proje klasörü (`.git`, `CLAUDE.md` ya da `.claude` içeren), onun `.git` klasörü ya da içinde proje olan bir klasör. | Bir dosyadan okunan ya da başka bir programın ürettiği hedefler, silme yapan bir betik dosyası, taşıma, klasörünü açıkça yazmayan başka dildeki kod, tek tek silinen çok sayıda dosya. Git'i olmayan, Claude dosyası bulunmayan ve hiçbir oturumun çalışmadığı bir klasör proje olarak bilinmez. |
| `session-check.ps1` (oturum denetimi) | Hiçbir şeyi: oturum başında kural denetimini çalıştırır, son yedek çalışmasının raporunu okur ve yedeği tazeler. Yalnız bir şey ters gittiğinde konuşur. | Oturum başladıktan sonra olan hiçbir şeyi. |

Nasıl başarısız olurlar:

- Araç çağrısından önce çalışan üç bekçi `"onFailure": "block"` ile kayıtlıdır: başlayamayan, hata koduyla biten ya da
  süre sınırında kesilen bir bekçi çağrıyı denetimsiz geçirmek yerine **durdurur**. Bunun için **Claude Code v2.1.295
  ya da daha yenisi** gerekir ([kanca belgesi](https://code.claude.com/docs/en/hooks)); daha eski bir sürümde böyle bir
  hata çağrıyı geçirir.
- Her bekçinin süre sınırı 30 saniyedir (`"timeout": 30`).
- Çalışan ama bir çağrıyı okuyamayan bekçi karar vermez: olağan izin akışı sürer. Bekçinin içindeki bir hata her
  komutu engellememelidir.
- Bir reddin gereği yapılır. Kurallar her ajana, bir bekçiyi aşmak için komutu asla yeniden yazmamasını söyler.

Her bekçinin yanında bir test dosyası vardır (`hooks/*.tests.ps1`); bekçide bir şey değiştirdikten sonra çalıştır.
`tools/rules-check.ps1` her bekçinin gerçekten çalışacak biçimde kayıtlı olduğunu kanıtlar.

**Platform:** bekçiler ve araçlar PowerShell 7 betikleridir, yalnız **Windows** için yazıldı ve orada test edildi.
Cihaz ve derleme bekçisi `adb` ile ve **Android olsun olmasın her Gradle derlemesiyle** ilgilidir; ikisini de
kullanmıyorsan reddettiği tek şey, bir alt ajanın bilgisayardaki bütün Java süreçlerini durdurmasıdır. Gradle kullanıyorsan projenin kendi `CLAUDE.md` dosyasında ortak bir kilit
klasörü adlandır (projenin dışında, var olan bir klasör); çünkü bekçi bir derlemeye yalnız `tools/lock.ps1`
üzerinden `<proje>-build` kilidiyle çalıştığında izin verir (çağrı `lock.ps1` dosyasının başında gösterilir).

## "Sahip" kim?

**Sahip sensin**: ajanların kendisi için çalıştığı kişi. Kurallarda "the owner" geçen her yer seni anlatır. Bu
depodaki `CLAUDE.md` dosyasının başına yakın bir **Owner Profile** (sahip profili) vardır; onu bir kez doldurursun:

| Owner Profile alanı | Ne yazılır | Örnek (uydurma kişi) |
|---|---|---|
| Sahip adı (`{{OWNER_NAME}}`) | Adın | Ayşe Yılmaz |
| İletişim dili (`{{LANGUAGE}}`) | Yanıt, özet ve raporların hangi dilde olacağı | Türkçe |
| Ülke ve saat dilimi (`{{COUNTRY}}`, `{{TIMEZONE}}`) | Bulunduğun yer; yerelleştirme, mağaza ve ödeme ayarları için | Türkiye, UTC+3 |
| Hukuk modülleri (`{{LEGAL_MODULES}}`) | Projelerine uygulanan hukuk | Türkiye + AB, ya da kendi ülken |
| Test cihazları (`{{TEST_DEVICES}}`) | Telefon ve emülatörler, günlük cihazın hangisi; yoksa "none" yaz | Pixel 8 (adb seri no) |
| Resim ve video aracı (`{{IMAGE_TOOL}}`) | Claude'un istediği resimleri yaptığın araç; yoksa "none" yaz | kullandığın herhangi bir görsel üretici |

Bu alanları kendi kullanımın için doldurmak lisansa aykırı değildir (CC BY-ND 4.0). Kuralların her cümlesi kural
dökümünde olduğu için, doldurduğun altı profil satırının bir kez kaydedilmesi gerekir; hızlı başlangıcın 3. adımı bunu
yapar.

## Hızlı başlangıç

[Claude Code](https://docs.claude.com/en/docs/claude-code) gerekir (bekçilerin "hata olursa durdur" özelliği için
v2.1.295 ya da daha yenisi). Bekçiler ve araçlar ayrıca **Windows ve [PowerShell 7](https://learn.microsoft.com/powershell/)**
(`pwsh`) ister. macOS ya da Linux'ta kuralları ve ajanları (düz Markdown) kullanabilirsin; orada kanca bloğunu ekleme.

Dosyalar `~/.claude/` altına gider (`CLAUDE.md`, `rules/`, `agents/`, `hooks/`, `tools/`, `lessons.md`,
`protected-folders.txt`). **Bu işlem `~/.claude` içindeki aynı adlı dosyaların üzerine yazar: önce yedekle** (aşağıdaki
komutlar bunu yapar). Daha eski bir sürümün üzerine kuruyorsan kendi `lessons.md` ve `protected-folders.txt` dosyalarını
o yedekten geri al ve Owner Profile'ı yeniden doldur.

### 1. Dosyaları al

**A yolu: tek indirme.**
**[claude-code-expert-team.zip](https://github.com/eLeNDeS59/claude-code-expert-team/releases/latest/download/claude-code-expert-team.zip)**
dosyasını indir (son sürüm). İçinde yukarıdakilerin hepsini taşıyan hazır bir `.claude` klasörü var;
`settings.example.json`, `LICENSE` ve `INSTALL.txt` yanında durur. Önce kendi `~/.claude` klasörünü yedekle, sonra
zip'i ev klasörüne aç (Windows'ta `C:\Users\<sen>`, macOS/Linux'ta `~`); içindeki `.claude` klasörü seninkiyle
birleşir. macOS/Linux'ta `unzip claude-code-expert-team.zip -d ~` kullan (klasörü Finder'da sürüklemek bütün `.claude`
klasörünü değiştirmeyi önerir). `INSTALL.txt` aynı şeyi İngilizce ve Türkçe anlatır.

**B yolu: depodan.** Windows (PowerShell 7):

```powershell
git clone https://github.com/eLeNDeS59/claude-code-expert-team.git
cd claude-code-expert-team
$bk = "$HOME\.claude-backup-$(Get-Date -Format yyyyMMdd-HHmmss)"; New-Item -ItemType Directory $bk | Out-Null
foreach ($p in 'CLAUDE.md','rules','agents','hooks','tools','lessons.md','protected-folders.txt','settings.json') { if (Test-Path "$HOME\.claude\$p") { Copy-Item "$HOME\.claude\$p" $bk -Recurse } }
foreach ($d in 'rules','agents','hooks','tools') { New-Item -ItemType Directory -Force "$HOME\.claude\$d" | Out-Null; Copy-Item ".\$d\*" "$HOME\.claude\$d\" -Force }
Copy-Item .\CLAUDE.md "$HOME\.claude\CLAUDE.md" -Force
foreach ($f in 'lessons.md','protected-folders.txt') { if (-not (Test-Path "$HOME\.claude\$f")) { Copy-Item ".\$f" "$HOME\.claude\$f" } }
```

Oluşturduğu `~\.claude-backup-<zaman>` klasöründe, içindeki anahtarlarla birlikte `settings.json` dosyan durur: yeni
kurulum çalışınca sil.

macOS / Linux (yalnız kurallar ve ajanlar):

```bash
git clone https://github.com/eLeNDeS59/claude-code-expert-team.git
cd claude-code-expert-team
bk=~/.claude-backup-$(date +%Y%m%d-%H%M%S); mkdir -p "$bk"
for p in CLAUDE.md rules agents lessons.md; do [ -e ~/.claude/$p ] && cp -R ~/.claude/$p "$bk"/; done
mkdir -p ~/.claude/rules ~/.claude/agents
cp rules/*.md ~/.claude/rules/
cp agents/*.md ~/.claude/agents/
cp CLAUDE.md ~/.claude/CLAUDE.md
[ -e ~/.claude/lessons.md ] || cp lessons.md ~/.claude/lessons.md
```

### 2. Bekçileri aç (Windows)

**Açmadan önce:**

- Kurulum, `~/.claude` içinde tam olarak bu 26 ajanı ve bu on kural dosyasını bekler. Orada kendi ajanların ya da
  kural dosyaların varsa kural denetimi onları her oturum başında sorun olarak listeler; kadro bekçisi de
  `~/.claude/agents` içinde dosyası olmayan her ajanı reddeder (bir projenin kendi ajanları ve eklenti ajanları
  dahil). Kendi kural dosyalarını bir projenin `.claude/rules` klasöründe tut; kendi ajanlarına ihtiyacın varsa kadro
  bekçisini ve oturum denetimini dışarıda bırak.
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
dosyanın üzerine yazma; henüz ayar dosyan yoksa `{ "hooks": <komutun yazdırdığı> }` olarak oluştur). `settings.example.json` aynı bloğu uydurma `C:/Users/YOU/.claude/...` yoluyla ve bir sonraki
bölümdeki isteğe bağlı izin kurallarıyla gösterir. Sonra denetimin kendisini çalıştır; `RULES CHECK PASSED (26 agents)`
ile bitmelidir:

```powershell
pwsh -NoProfile -File "$HOME\.claude\tools\rules-check.ps1"
```

Bu adımdan sonra Claude birden komut çalıştıramaz ya da ajan başlatamaz olursa bir bekçi başlayamıyordur (yanlış bir
yol, hâlâ "indirilmiş" işaretli bir betik): `settings.json` dosyasından `hooks` bloğunu çıkar, yeni bir oturum başlat
ve bu adımı yeniden yap.

### 3. Owner Profile'ı doldur

**Yeni** bir Claude Code oturumu başlat (kurallar, ajanlar ve bekçiler yalnız yeni oturumdan itibaren sayılır) ve
Claude'a kendi sözlerinle, kendi değerlerinle şunu söyle:

> ~/.claude/CLAUDE.md içindeki Owner Profile'ımı doldur: ad ..., dil ..., ülke ..., saat dilimi ..., hukuk modülleri
> ..., test cihazları ..., resim aracı .... Değişen altı satırı kural dökümüne kaydet, yeni mührü kural denetimine koy
> ve kural denetimini çalıştır.

Claude altı satırı düzenler, her birini `rules-inventory.ps1 -Reword` ile kaydeder, `rules-check.ps1` içindeki mühür
satırını `rules-inventory.ps1 -Pin` komutunun yazdırdığıyla değiştirir ve denetimi çalıştırır. Elle de adımlar aynıdır;
komutlar `tools/rules-inventory.ps1` dosyasının başında listelidir. Düzenleme ile kayıt arasında kural denetimi altı
satırı "değişmiş" diye bildirir; bu, dökümün amaçlandığı gibi çalıştığını gösterir. Araçların çalışmadığı
macOS/Linux'ta yalnız altı değeri doldur; kaydedilecek bir şey yoktur.

### 4. İsteğe bağlı: ortam kontrolü

Yalnız okur ve yazdırır, hiçbir şey kurmaz; önerileri `winget` tabanlıdır:

```powershell
pwsh -NoProfile -File "$HOME\.claude\tools\env-check.ps1" -Profile common
```

## Güvenlik ayarları

`settings.example.json` Claude Code için iki blok içerir: `permissions` (izinler, isteğe bağlı) ve `hooks` (2. adımdaki
bekçiler). Eklenti, pazar yeri ya da kişisel anahtar içermez.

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
giren bir şey değiştiyse `Belgeler\Claude-Backup` klasörüne yeni bir paket yazar (`claude-backup-<zaman>.zip`). Açmadan
önce şunları bil:

- **Pakette:** `CLAUDE.md`, kural dosyaları, ajanlar, araçlar, bekçiler, kendi becerilerin ve komutların, gizli
  değerleri bir işaretle değiştirilmiş `settings.json` ve `settings.local.json`, `lessons.md`, proje belleği, kişisel
  MCP sunucularının listesi, proje klasörlerinin listesi, devir notları, çıktı biçimleri, klavye kısayolları ve
  eklenti listeleri. **Asla:** giriş bilgisi, konuşma dökümleri, eklenti indirmeleri ya da gizli bilgi deposuna benzeyen dosyalar.
- **Paket düz bir zip'tir, şifreli değildir** ve kurallarını ve proje notlarını içerir. Hiçbir şey onu bir yere
  göndermez. Belgeler klasörün bir bulut hizmetiyle (örneğin OneDrive) eşitleniyorsa paketler de onunla eşitlenir;
  onları buluttan uzak tut ya da oturum denetimini açma.
- Gizli değerler bir aracın anlayabildiği ölçüde çıkarılır. `tools/backup.ps1` dosyasının başı, "What it cannot
  promise" altında tanımadığı gizli değer biçimlerini sayar. Yalnız gizli bilgi içeriyor gibi görünen bir dosya, sana
  bildirildiğinde **zaten paketin içindedir**: gizli bilgiyi çıkar ya da `~/.claude/backup-reviewed.txt` dosyasına
  `leave out: <yol>` yaz ve onu hâlâ taşıyan eski paketleri sil.
- Eski paketler kendiliğinden silinir (tutulanlar: en yeni üçü, son haftanın her günü için bir tane ve son dört
  haftanın her haftası için bir tane); sildiğin bir şey yaklaşık dört hafta daha birinde durabilir. Notlarında başkalarının ya da
  işvereninin verisi varsa bu şifresiz kopyayı korumak senin sorumluluğundur. Hepsini kaldırmak için oturum
  denetiminin kaydını sil ve `Belgeler\Claude-Backup` klasörünü sil.
- Aynı diskteki paket formattan sağ çıkmaz: en yenisinin bir kopyasını bilgisayarın dışında, şifreli bir USB bellekte
  tut. `backup.ps1 -Restore -From <paket>` birini geri koyar; paketin içindeki `RESTORE.txt` adımları sayar.
- Yedeği dışarıda bırakmak için `session-check.ps1` betiğini kaydetme (kural denetimi o zaman kayıtlı olmadığını
  bildirir; dışarıda bırakmanın bedeli budur).

## Özelleştirme

İndirdiğin kopyayı kendi kullanımın için uyarlayabilirsin; işe Owner Profile ile başla, bkz.
[docs/customize.tr.md](docs/customize.tr.md). Proje olduğu gibi yayımlanır: issue, tartışma ya da pull request
kabul edilmez, bkz. [CONTRIBUTING.md](CONTRIBUTING.md).

## Sık sorulanlar

**Neden bu kadar çok onay kapısı var?** Ajanlar hızlı çalışır ve dakikalar içinde çok şey değiştirebilir. Commit, push,
silme, e-posta ve yükleme geri alması zor ya da imkânsız işlerdir; her biri senin açık onayını bekler. Geri alınabilir
rutin işler (okuma, test, yerel düzenleme) beklemez.

**Model ve efor nasıl seçiliyor?** Her ajanın başlık bölümünde (`model:` ve `effort:`); aynı varsayılanlar
`rules/lead-team.md` içindeki kademe kuralında da yazılıdır: `security-auditor` ve `legal-ip-advisor` için `fable`
(orada bir kaçırma ihlal ya da ceza demektir), yayına giden kod, onun incelemesi, sürüm mühendisliği ve tasarım için
`opus`, kesin bir briften yapılan iyi sınırlanmış işler için `sonnet`. Lider, bir aracın kanıtladığı mekanik işte bir
kademe düşürür, yanlış olduğunda pahalıya patlayan işte yükseltir. Claude Code'unda `fable` adlı bir model yoksa
Claude'dan o iki ajanı başlık bölümünde ve kademe kuralında `opus` yapmasını ve değişikliği kural dökümüne kaydetmesini
iste (kural denetimi iki yeri karşılaştırır).

**Değiştirebilir miyim?** İndirdiğin kopyayı kendi kullanımın için istediğin gibi uyarlayabilirsin (sahip profili
dahil); değiştirilmiş sürümü yayımlayamazsın (CC BY-ND 4.0). GitHub'daki asıl depo yalnız bakımcı tarafından
güncellenir.

**Zorlayıcı mı?** Kuralların kendisi Claude'un okuduğu talimatlardır; sonuç modele ve raporları okumana bağlıdır.
Bekçiler ve isteğe bağlı izin ayarları tanıdıkları çağrıları gerçekten durdurur, ama her birinin kör noktaları vardır
("Dört bekçi" ve "Güvenlik ayarları" bölümlerine bak). İkisi de kendi incelemenin yerini tutmaz.

**Claude kendi başına neye izin alıyor?** Bölüm 1'deki kalıcı onay, Claude'un resmî kaynaklardan araç kurmasına ve MCP
sunucusu ya da beceri eklemesine sormadan izin verir; parola, anahtar ya da ödeme gerektiren hiçbir şeyi yapmaz ve sana
tek satırda bildirir. Ayrıca hangi kodun ve dosyaların kaldırılacağına lider karar verir (sana tek satırda söyler, her
şey git'ten geri alınabilir kalır) ve bir ajanın hatasından sonra `~/.claude` içinde bir kural ekleyebilir, bir ajan
dosyasını değiştirebilir ya da bir bekçi ekleyebilir, sonra sana bildirir (`rules/upkeep.md`, Lessons Loop). Kurmadan
önce `CLAUDE.md` dosyasını oku.

**Yalnız Windows'ta mı çalışır?** Kurallar ve ajanlar düz Markdown'dır, işletim sistemine bağlı değildir. Bekçiler ve
araçlar yalnız Windows için yazılmış ve orada test edilmiş PowerShell 7 betikleridir. Onlar olmadan yazılı kurallar yine
geçerlidir, ama hiçbir şey onları otomatik denetlemez ve kurallar sende olmayan araçların (`lock.ps1`,
`rules-check.ps1`) adını anar.

**Bir kuralı düzenledikten sonra kural denetimi başarısız oluyor. Neden?** Her cümle kural dökümündedir. Metni geri
koy ya da değişikliği kaydet (`rules-inventory.ps1 -Reword`, `-Retire`, `-Move` ya da `-Add`, her biri bir nedenle) ve
`rules-check.ps1` içindeki mühür satırını `-Pin` komutunun yazdırdığıyla değiştir. Claude'a "kural değişikliğimi dökümde
kaydet ve mühürle" demek de aynı işi yapar.

## Lisans

[Creative Commons Atıf-Türetilemez 4.0 Uluslararası (CC BY-ND 4.0)](LICENSE) ile lisanslıdır. Atıf yaparak, ticari
amaçla da paylaşabilirsin; değiştirilmiş sürümünü yayımlayamazsın.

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
