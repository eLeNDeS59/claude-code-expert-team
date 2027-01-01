# Nasıl çalışır

[English](how-it-works.md) | Türkçe

## Parçalar

- **`CLAUDE.md`** `~/.claude/CLAUDE.md` içine gider. Anayasanın çekirdeğidir, Claude'un her projede okuduğu kısım:
  sahip profili (Owner Profile), güvenlik sınırları, iş akışı, ekip kuralları, bitirme sırası ve ayar izleme. Bilerek
  kısa tutulur (kural denetimi onu 26.000 karakterin altında tutar), çünkü her oturum ve her alt ajan her seferinde
  tamamını yükler. Bir proje kendi `CLAUDE.md` dosyasını ekleyebilir; ikisi ayrıştığında daha sıkı kural geçerlidir.
- **`rules/*.md`** `~/.claude/rules/` içine gider. Çekirdekle aynı bağlayıcılıkta ama yalnız gerektiği yerde yüklenen
  on iki kural dosyası: `android-ios.md`, `web-php.md`, `builds-and-locks.md`, `copies-and-claims.md`,
  `features-and-screens.md`, `legal-licences.md`, `paid-services.md`, `encryption.md`, `lead-brief.md`, `lead-team.md`,
  `skills-plugins.md` ve `upkeep.md`. Her biri bir `paths:` listesiyle başlar; bir oturum çalışma klasöründe ona uyan
  bir dosyayı okuduğunda ya da düzenlediğinde Claude Code dosyayı kendiliğinden yükler. Çekirdeğin başındaki tablo, her
  iş türü için, yüklenmediyse önce hangi kural dosyasının okunacağını söyler. Dördü (`lead-brief.md`, `lead-team.md`,
  `skills-plugins.md`, `upkeep.md`) orada "read it" diye işaretlidir: gerektiğinde okunur.
- **`agents/*.md`** `~/.claude/agents/` içine gider. Her dosyanın başında bir bilgi bloğu (`name`, `description`,
  `tools`, `model`, `effort`) ve o ajanın kısa kuralları vardır. Dosyalar bilerek kısadır: alt ajanlar
  `~/.claude/CLAUDE.md` dosyanı kendiliğinden yükler (Claude Code
  [alt ajanlar belgesi](https://code.claude.com/docs/en/sub-agents)); bu yüzden Çalışma disiplini gibi ortak kurallar
  çekirdekte bir kez yazılıdır.
- **`skills/expert-brief/`** `~/.claude/skills/` içine gider. Dört başvuru dosyası olan tek bir beceri: liderin
  `rules/lead-brief.md` içindeki sekiz adımı nasıl uyguladığı. Adını yazman gerekmez: bekçiler açıksa oturum denetimi metnini ana oturumun her açılışında, devam ettirilmesinde ve çatallanmasında, bir de sıkıştırmadan sonra (/clear'dan sonra değil) oturuma koyar; böylece beceri
  listesine ya da "bu dosyayı oku" kuralına bağlı kalmaz.
- **`hooks/*.ps1`** `~/.claude/hooks/` içine gider. Dört bekçi (üçü araç çağrısından önce, biri oturum başında çalışır)
  ve test dosyaları. Yalnız `~/.claude/settings.json` onları tam yoluyla adlandırdığında çalışırlar.
- **`tools/*.ps1`** `~/.claude/tools/` içine gider:
  - `lock.ps1`: cihaz kilitleri, derleme kilitleri ve iş sahiplenme için tek ortak kilit aracı;
  - `copy-home.ps1`: bir yazarın kopyasını tek denetimli adımda ana ağaca geri getirir;
  - `source-snapshot.ps1`: bir test onarım işinden önce uygulama kaynaklarını kaydeder ve işin neyi değiştirdiğini listeler;
  - `rules-check.ps1`: bütün kurulumun tutarlılık denetimi (`-ExpectedHooks` kanca bloğunu yazdırır);
  - `rules-inventory.ps1` ve `rules-inventory.json`: her kural cümlesinin numaralı dökümü;
  - `backup.ps1`: kurulumun paketleri ve geri yükleme;
  - `env-check.ps1`: bilgisayarı okur, hangi araçların kurulu olduğunu ve eksiklerin nasıl kurulacağını yazar;
  - `rules-check.tests.ps1` ve `rules-files.tests.ps1`: denetimin kendi testleri.
- **`settings.example.json`** isteğe bağlı bir `permissions` bloğu (commit, push, PR ve sürüm yayınında sor; gizli
  dosyalar, geçmişi silen git komutları ve zorla push yasak) ile bekçileri açan `hooks` bloğunu, uydurma bir yolla
  içerir. [Kurulum, 2. adım](install.tr.md#2-bekçileri-aç-windows) ve
  [Güvenlik ayarları](safety-and-backup.tr.md#güvenlik-ayarları) bölümlerine bak.
- **`protected-folders.txt`** `~/.claude/` içine gider. Satır başına bir yol: silme bekçisinin kendi bulduklarına ek
  olarak koruduğu klasörler (ya da tek dosyalar). Bu depodaki dosyada yalnız açıklama satırları vardır.
- **`lessons.md`** `~/.claude/` içine gider. Ders başına bir satır; bu depodaki dosya boş şablondur.

Bekçiler ve araçlar PowerShell 7 betikleridir, yalnız Windows için yazıldı ve orada test edildi.

## Bir işin akışı

1. **Uzman brifi** (`rules/lead-brief.md`). Her istekte, en küçüğünde bile, `project-lead` gündelik sözlerini alanın
   en iyi uzmanının yazacağı brife sekiz adımda çevirir: amaç, neyi kastettiğin, adlarıyla standartlar, seviye
   (varsayılan asla en basit hâl değildir), iki anlam arasında seçim, "bitti"nin ölçüsü, en iyi araç ve senin dilinde
   tek sade satırlık bir "şöyle anladım". Ardından küçük işlerde ve hata düzeltmelerinde hemen devam edilir; orta boy yeni bir özellik
   ve bütün büyük işler plana vereceğin onayı bekler.
2. **İşi boyutlandırma ve yapım sırası** (`rules/lead-team.md`). Küçük (birkaç dosya): lider yazar, bir inceleyen
   kontrol eder. Sıfırdan tek sayfalık ürün (hesabı, ödemesi ya da bizim sunucumuz olmayan, tek ekranlık, sayfalık ya da
   dosyalık yepyeni bir ürün): bir yazar, ardından aynı anda bir inceleme ve kör deneme. Orta: bir yazar, bir ya da iki
   inceleyen; testler, yazar ajan işi yaparken hazırlanır, sonra inceleme ve kör deneme birlikte başlar, en çok 3 tur. Büyük:
   araştırma, tel çerçeveli plan, senin onayın, sonra yazar/inceleyen çiftleri, en çok 3 tur. Yalnız engelleyici ya da
   büyük bulgular yeni tur başlatır. Yeni bir ürün ya da orta veya büyük bir özellik için plan önce yapım sırasını
   sayar: neyin saklandığı ve kimin görebileceği, baştan sona çalışan ince bir yol, her biri eksiksiz özellikler, en son da
   ürünün bütününü ilgilendiren işler. İstediklerin, dışarıdan testleri olan numaralı sözler olarak saklanır
   (`rules/features-and-screens.md`).
3. **Araştırma.** Hukuk ve lisanslar (`legal-ip-advisor`), güvenlik (`security-auditor`), rakipler ve sorunu çözen açık
   kaynak projeler için GitHub araması; kod yalnız serbest lisanslarla yeniden kullanılır.
4. **Plan ve tel çerçeve.** `ui-ux-architect` çizer (ASCII, Mermaid ya da SVG). Orta ve Büyük işler sen onaylamadan
   kodlanmaz ve kurulmaz; Küçük işler ve hata düzeltmeleri hemen yapılır. İşin boyutu ne olursa olsun, para
   yazabilecek bir hizmet (ücretsiz planlar dahil) ancak sen ona ayrıca evet dedikten sonra bağlanır: lider önce aylık
   tahmini, en fazla ne kaybedebileceğini ve sınıra gelince neyin duracağını söyler (`rules/paid-services.md`).
5. **Sahiplenme, kopya, yazar ve inceleyen çiftleri** (`rules/copies-and-claims.md`). Bir oturum dosya değiştirmeden
   önce işi sahiplenir; böylece iki oturum aynı işi yapmaz. Derlemenin derlediği dosyalardaki iş, yazarın projeden
   aldığı kendi kopyasında yapılır; bitince lider derleme kilidini tutarken `copy-home.ps1` ile eve getirir. Her yazar
   briften çalışır ve inceleyeniyle bir not dosyası paylaşır. İki yazar aynı dosyayı aynı anda düzenlemez.
6. **Beş katmanlı teslim öncesi doğrulama** (`rules/features-and-screens.md`). Önce gerçek hayat kuralları, ölçülebilir
   kuralların otomatik kontrole çevrilmesi, gerçek sonucun (ekran görüntüsü, çizim, sayılar) eleştirmen gözüyle
   incelenmesi, kullanacak kişi olarak yürüyüş ve tek uzmanın ötesine geçme: birkaç uzman gözü, örnek yerine her durum,
   her sayının iki kez hesaplanması, bilerek bozma denemesi. Gerçek dünyadaki her kuralın, bölümün kural defterinde
   (projede `docs/rules/<bölüm>.md`) resmî bir kaynağı ve bir testi vardır.
7. **İkinci bir göz** (`rules/features-and-screens.md`). Sen bir şeyi hazır diye görmeden önce, işi yapmayan bir ajan
   gerçek sonucu inceler; engelleyici ve büyük bulgular önce düzeltilir, en çok 3 turda. Sana ulaşan rapor kimin
   baktığını, neyin bulunup düzeltildiğini, neyin hâlâ durduğunu ve kimsenin neyi kontrol etmediğini söyler. Orta ya da
   büyük bir özellik veya yeni tek sayfalık bir ürün tamamlandığında, kodu hiç görmemiş taze bir inceleyen sözleri de
   dener (kör deneme); teslim raporu sayıları verir ve bir söz kırmızıyken hiçbir şey bitti diye bildirilmez.
8. **Testten önce resim, sonra parmak testi.** Görünür bir değişiklik bir kez çizilir ve sana gösterilir; uzun cihaz
   testleri ve tüm paket ancak senin onayından sonra çalışır. Bir mobil uygulamanın cihaz testleri yeşile döndüğünde
   ana işlemleri bir emülatörde sistemin kendi dokunma yolundan, insan hızında tek tek yinelenir ve her birinin
   ardından alınan ekran görüntüsü kontrol edilir; kendi telefonunda bunu yalnız lider, kurulumdan sonra ve yalnız
   telefon bilgisayarın dokunuş göndermesine izin veriyorsa yapar (`rules/android-ios.md`).
9. **Gerileme yok, bağımsız inceleme, kurulum, sonra git** (`CLAUDE.md` bölüm 6). Cihazına her kurulumdan önce bir
   emülatörde otomatik bir tüm uygulama turu çalışır ve her ekran son onaylanan resmiyle karşılaştırılır; derlemedeki
   her iş, onu yazmamış bir ajanın incelemesinden geçmiştir. Sonra lider (asla bir alt ajan değil) uygulama verisini
   koruyarak test cihazına kurar; ardından `git status` ve diff özeti gelir. Commit yalnız senin onayından sonra ya da
   kendin verdiğin ve projenin kendi `CLAUDE.md` dosyasına yazılmış kalıcı bir onay altında yapılır. Push ve mağaza
   yüklemesi her zaman yeni bir onay ister.

## Küçük görünür değişiklikler için hızlı şerit

Yalnız görüneni değiştiren (bir metin, bir renk, bir simge, boşluk, bir öğeyi gizleme ya da kaldırma) ve kayıtlı veriye,
mantığa, izne, ağa, hesaba ya da ödemeye dokunmayan bir iş, lider tarafından dakikalar içinde yapılır: düzenleme, bir
derleme, dokunulan testler, ikinci bir ajanın resme ve diff'e kısaca bakması, sonra sana bir resim. Kendi başına
cihazına kurulmaz. Lider onu bekleyenler listesine yazar
ve telefonu bekleyen kaç değişiklik olduğunu sana tek sade satırda söyler. Ağır adımlar (birleşik değişikliğin tek
bağımsız incelemesi, tüm test paketi, tüm uygulama turu, tek kurulum, commit) bekleyenlerin hepsi için bir kez çalışır:
iş gününün sonunda, sen kurulumu istediğinde ve daha büyük bir iş kurulmadan önce. Görünenden fazlasına dokunduğu
anlaşılan bir değişiklik hızlı şeritten çıkar ve yeniden boyutlandırılır.

## Kural dosyaları ve kural dökümü

Tek kural dosyası, her oturumun tamamının bedelini ödediği bir boyuta büyümüştü. Bölündü: çekirdek herkesin her
seferinde ihtiyaç duyduğunu tutar, gerisi on iki kural dosyasındadır (en yenisi `lead-brief.md`). Bölmenin riski,
bir kuralın yolda kaybolması, çiftlenmesi ya da sessizce değişmesidir. Döküm bu riske yanıttır:

- `tools/rules-inventory.json`, çekirdeğin ve kural dosyalarının her cümlesi, tablo satırı, başlığı ve `paths:` listesi
  için, durduğu dosya ve altında durduğu satırla birlikte numaralı bir kayıt tutar.
- `rules-inventory.ps1` (onu `rules-check.ps1` çalıştırır, onu da oturum denetimi her oturum başında çalıştırır), bir
  cümle artık hiçbir dosyada yoksa, iki kez duruyorsa, başka bir yerde duruyorsa ya da kaydı yoksa başarısız olur.
- Bilerek yapılan değişiklik bir nedenle kaydedilir: `-Reword <no>`, `-Retire <no>`, `-Move` ya da yeni kural için
  `-Add`. `-Changes` kaydedilmiş her değişikliği listeler.
- Mühür: `rules-check.ps1`, kayıt sayısını ve hepsinin özetini taşıyan tek bir satır tutar. Kaydedilmiş her
  değişiklikten sonra denetim, o satır `-Pin` komutunun yazdırdığıyla değiştirilene kadar başarısız olur. Değişikliği
  görünür kılan bu ikinci adımdır; elle düzenlenen bir kayıt da mührü bozar.

Liderin, ilk tanışmadan sonra (kendini tanıtır, adını sorar ve kendi kopyandaki Owner Profile'ı doldurur) değişen profil
satırlarını kaydedip mühürlemesinin nedeni de budur.

## Dört bekçi

Bekçi bir kancadır: Claude Code'un bir araç çağrısından önce (ya da oturum başında) çalıştırdığı ve çağrıyı
reddedebilen bir betik.

- **`guard.ps1`** (cihaz ve derleme bekçisi, `Bash` ve `PowerShell` araçları için). Cihaz adı vermeyen bir `adb`
  komutunu (bağlı hangi cihaz varsa ona, kendi telefonuna da ulaşırdı), bağlı her cihaza kuran ya da her cihazda
  çalışan bir Gradle görevini, komuttan okuyamadığı bir cihazı ve derleme kilidinin dışında derleyen, lint çalıştıran,
  test eden, temizleyen ya da kuran bir Gradle komutunu reddeder (komut `lock.ps1 -Run ... -Name <proje>-build`
  çağrısının `-Command` bölümünde durmalıdır). Alt ajan için ayrıca gerçek bir cihazda okumak dışındaki her şeyi ve
  makinedeki bütün derleme süreçlerini durdurmayı reddeder. Görmediği: betik dosyalarına gizlenmiş komutlar,
  `python -c`, `flutter`, `react-native`, `fastboot`, kodlanmış PowerShell komutu, betik dosyasından başlatılan derleme,
  başka derleme araçları, izlediği sözcüklerden hiçbirini içermeyen komutlar (`adb`, `gradle`; alt ajanda süreç
  durduran sözcükler de) ve 200.000 karakterden uzun bir komut. Yan oturum onun için ana oturumdur.
- **`agent-guard.ps1`** (kadro bekçisi, `Agent` aracı için). Türü `~/.claude/agents` içindeki ajan dosyalarından biri
  olmayan başlatmayı reddeder: genel ajan, bir eklentinin ajanı, tür vermeyen başlatma, oturumun çatallanması.
  Uygulamanın kadroda karşılığı olmayan kendi yardımcıları geçer. Görmediği: bir iş akışı betiğinin ya da kendi
  ajanında çalışan bir becerinin başlattığı ajanlar.
- **`delete-guard.ps1`** (silme bekçisi, `Bash` ve `PowerShell` için). Hedefi bütün olarak bir sürücü, kullanıcı
  klasörün ya da onun kendi klasörlerinden biri, Claude kurulumu, yedek klasörü, `~/.claude/protected-folders.txt`
  dosyasında yazılı bir klasör ya da dosya, bir proje kökü ya da onun `.git` klasörü ya da içinde proje olan bir
  klasör olan silme komutunu (`rm`, `Remove-Item` ve kısa adları, `rd`, `del`, `git rm`, `find ... -delete`,
  `xargs rm` ve daha fazlası) reddeder. Serbest: tek bir dosya, proje içindeki bir klasör (derleme çıktısı, bir modül),
  daha dar bir desen, geçici klasörün altındaki her şey. Görmediği: bir dosyadan okunan ya da başka bir programın
  ürettiği hedefler, silme yapan bir betik dosyası, taşıma, klasörünü açıkça yazmayan başka dildeki kod, tek tek
  silinen çok sayıda dosya. Oturumların çalıştığı projeleri hatırlar (`~/.claude/known-projects.txt`; bekçi kendisi yazar).
- **`session-check.ps1`** (oturum başında, sürdürmede, çatallanmada ve sıkıştırmadan sonra; /clear'dan sonra değil). `rules-check.ps1` denetimini çalıştırır, son
  yedek çalışmasının bıraktığını okur ve arka planda `backup.ps1 -MakeIfDue` komutunu başlatır. `expert-brief`
  becerisinin metnini de ana oturumun her açılışında, devam ettirilmesinde ve çatallanmasında, bir de sıkıştırmadan sonra
  (/clear'dan sonra değil) oturuma koyar; bu birkaç yüz sözcüklük bağlam tutar. Sıkıştırmadan sonra yalnız yöntem
  verilir, denetimler yeniden çalışmaz. Bunun dışında oturuma
  yalnız bir şey ters gittiğinde kısa bir not verir; oturumu asla bekletmez ve hiçbir şeyi durdurmaz.

Hata davranışı: araç çağrısından önce çalışan üç bekçi `"onFailure": "block"` ile kayıtlıdır; başlayamayan, hata
koduyla biten ya da 30 saniyelik sınırında kesilen bir bekçi çağrıyı durdurur (Claude Code v2.1.295 ya da daha
yenisi; bkz. [kanca belgesi](https://code.claude.com/docs/en/hooks)). Çalışan ama bir çağrıyı okuyamayan bekçi karar
vermez. Cihaz bekçisi ile silme bekçisi her Bash ya da PowerShell komutunda birer kez, süzgeçsiz (`if` olmadan)
başlar; komutta izledikleri sözcük yoksa karar vermeden biter. Bu, komut başına iki kısa süreç başlatması demektir,
asla daha fazlası değil. (1.3.0'da her biri onlarca süzgeçli kayıtla çalışıyordu; süzgeç kesin değildir ve
Claude Code'un parçalarına ayıramadığı bir komut, örneğin uzun bir komut, o aracın bütün kayıtlarını birden
başlatabiliyordu.) `rules-check.ps1`, `settings.json` dosyanı kendi tuttuğu kayıt tablosuyla karşılaştırır;
`-ExpectedHooks` o tabloyu yapıştırılacak blok olarak yazdırır. Bekçi kuralın kendisi değil, emniyet payıdır:
kaçırdığı şey yine yasaktır.

## Kilitler, sahiplenme ve kopyalar

`tools/lock.ps1` tek kilit aracıdır (`rules/builds-and-locks.md`). Kilit, projenin ortak kilit klasöründeki (projenin
kendi `CLAUDE.md` dosyasında adı yazılı) bir dosyadır: cihaz kilidi tam adb seri numarasıyla, derleme kilidi
`<proje>-build`, iş sahiplenme `task-<ad>` diye adlandırılır. Tercih edilen biçim kilidi alır, işi çalıştırır ve tek
adımda bırakır; meşgul bir kilit o tek komutun içinde beklenir; süre sınırında iş ve başlattığı her şey durdurulur;
bir kilidi yalnız onu alan belirteç bırakır; bayat bir kilidi yalnız lider, tutanın durduğunu doğruladıktan sonra
temizler. Asla kendi kilit betiğini yazma: aracın başı neyi garanti ettiğini ve nasıl çağrılacağını sayar.

## Her yerde geçerli güvenlik kuralları

Hiçbir ajan kendi başına bir şey silmez: kaldırmak istediğini listeler, `project-lead` karar verir ve ekrandan neyin
neden gittiğini sana tek sade satırda söyler (her kaldırma git'ten geri alınabilir kalır; kendi kayıtlı verin açık
onayın olmadan asla silinmez). Kodda gizli bilgi yok, `.env` okunmaz, onaysız commit ya da push yok, tam metni sen
görmeden e-posta yok, yalnız ücretli ticari kullanıma izin veren lisanslar, gerçek yerlerin uydurma resmi yok, tahmini
fiyat yok. Kullanıcı verisini koruyan anahtar değişimleri hibrit kuantum sonrası şifreleme (X25519 + ML-KEM-768),
verinin kendisi AES-256-GCM ya da ChaCha20-Poly1305 kullanır (`rules/encryption.md`). Bir uygulama, sayfa ya da oyun
bir veritabanına doğrudan ulaşıyorsa veritabanının kendi erişim kuralları, açıkça izin verilmeyen her erişimi reddeder
ve saklanan bir test bunu kanıtlar.

## Sade söz

Sana sorulan sorular ve raporlar ne göreceğini ya da ne kaybedeceğini (bir ekran, bir düğme, bir mesaj, verin),
nedenini ve Claude'un önerisini anlatır; kod ya da dosya adı göstermez. Teknik seçimler Claude'undur. Kod okuyorsan o
kuralı `CLAUDE.md` bölüm 1'de değiştir (ve değişikliği kural dökümüne kaydet).

## Çalışma disiplini

Her ajan `CLAUDE.md` bölüm 4'teki aynı bloğa uyar: brifi geliştir, yolda bulduğunu düzelt, zaman sınırı ve dürüst
durum, yan etkisiz biçimde kapsamda kal, tutarlılık, sınırını bil, tahmin etmeden önce kaynak, kötü iş, yavaşlık ve
boşa giden kota olmasın (yalnız gerekeni oku, bağlamı olan ajanı yeniden kullan, yalnız dokunulan testleri çalıştır,
tek komutun içinde bekle, paralel çalış, kanıtı taşıyan brifler), herkese açık her şeyden önce bağımsız inceleme ve
gerçek sonucu değerlendiren inceleyenler. Uygulama belleği ve derleme belleği `rules/builds-and-locks.md` içinde, ajan
belleği `rules/lead-team.md` içindedir.

## Kesinlik kapısı

Bir ajan bir şeyi yalnız her iddia için kanıtla "bitti" diye bildirir: çalıştırdığı komut ve sonucu. Gerçek ajanların
işinde bulunan zayıf noktalar her rapordan önce kontrol edilir: uyarılar (gerçekten yeniden derleyen, sessiz olmayan
bir derleme ve lint ile kanıtlanır), kullanıcı verisi (her saklama yolu bozuk dosyaya, daha yeni biçime, iki kez geri
yüklemeye, silmelerden sonra yeni telefonda geri yüklemeye ve yazma ortasında çökmeye karşı denenir), gerçek kullanım
(donanım ve arka plan özellikleri kullanıcının çalıştırdığı gibi çalıştırılır; kimsenin izlemediği hareket
"izlenmedi"dir), sahibin sözleri (günlük hayatta kastedildiği gibi yapılır, iki yorum varsa seçilen söylenir) ve
üretilmiş içerik (ayrı, ana dili düzeyinde inceleme). Cihaz maddeleri `rules/android-ios.md` içindedir: cihaz testleri
(hiç çalışmamış test "çalışmadı"dır, asla "geçti" değil), çökmeler (gerçek cihaza her kurulumdan sonra çökme kayıtları
okunur ve betikli bir zorlama turu yapılır; herhangi bir çökme "bitti"yi engeller), parmak testi, gerçek bir
görüntüleyici ve paylaşılan makineler (kilitler, yalnız kilitli cihaza seri numarasıyla kurulum). İlgili teslim kuralları: onaylananı
yap, kullanıcı verisi her çıkıştan sağ çıkar (`rules/features-and-screens.md`), kırmızı test uygulamayı asla geri
almaz (`rules/builds-and-locks.md`) ve hatırlatma, alarm gibi teslim yolları ayarlandıkları yerde kontrol edilir
(`rules/android-ios.md`).

## Kırmızı takım olarak güvenlik

`security-auditor` yalnız inceleyen değil, yazardır: projenin kendi uygulamasına ve servislerine saldırır (emülatörde,
yerel ya da test arka ucunda, kendi bulut projende; asla üçüncü taraf sistemlere, canlı kullanıcı verisine ya da
telefonuna değil), her zayıflığı yeniden üretilebilir bir saldırıyla kanıtlar, kök nedeni düzeltir, saldırıyı kalıcı
test olarak saklar ve yeniden çalıştırır. Yazdığı her düzeltme yayına girmeden önce `project-lead` üzerinden bağımsız
bir `code-reviewer` incelemesinden geçer.

## Beceriler ve eklentiler

Beceriler ve eklentiler yöntemdir; `CLAUDE.md` yasadır. `rules/skills-plugins.md` uyum haritasıdır: genel bir ajan
gönderecek beceri adımı onun yerine eşleşen kadro ajanını kullanır; commit, push ya da PR açan her adım senin onay
kapında durur; "kodu sil" adımları kodu kenara koyar; kodu ya da veriyi dış servislere gönderen beceriler yalnız senin
onayından sonra çalışır. Kadro 26 ajanda kalır.

## Cihazlar

Paylaşılan bir test cihazını aynı anda tek ajan kullanır (cihaz başına bir kilit), aynı proje ağacını aynı anda tek
ajan derler (derleme kilidi); böylece paralel ajanlar birbirinin derlemesini çökertmez. Cihaz testleri varsayılan
olarak emülatörde çalışır. Kendi cihazına yalnız lider, tam ve incelenmiş bir derlemeyi, uygulama verisinin yedeğini
aldıktan sonra kurar. Bir projenin `CLAUDE.md` dosyası ile genel dosya ayrıştığında daha sıkı kural geçerlidir.

## Ders döngüsü

Bir ajanın hatası ortaya çıktığında `project-lead` onu onarır, tekrarını önleyen en dar kuralı ya da otomatik bekçiyi
ekler (çekirdeğe yalnız herkes her seferinde ihtiyaç duyuyorsa, yoksa eşleşen kural dosyasına ya da ajan dosyasına),
değişikliği kural dökümüne kaydeder ve `~/.claude/lessons.md` dosyasına bir satır yazar (biçim için depodaki
`lessons.md` dosyasına bak).

## Yedekleme ve geri yükleme

`tools/backup.ps1`, kurulumun tek dosyalık paketlerini Belgeler klasöründeki `Documents\Claude-Backup` klasöründe oluşturur ve `-Restore` ile
birini geri koyar. Oturum denetimi bir şey değiştiğinde paketi tazeler. Paket giriş bilgisini, konuşma dökümlerini ve
gizli bilgi depolarını dışarıda bırakır, ayarlardaki gizli değerleri bir aracın anlayabildiği ölçüde bir işaretle
değiştirir; düz bir zip'tir, şifreli değildir, bu yüzden bulut klasörüne konmaz. Neyi vaat edemediğini
[Yedek: kendiliğinden ne olur](safety-and-backup.tr.md#yedek-kendiliğinden-ne-olur) bölümü ve aracın başı söyler.

## Modeller ve efor

Her ajanın başlık bölümünde açıkça ayarlanır (yalnız `project-lead` oturumun modelini devralır) ve
`rules/lead-team.md` içindeki kademe kuralında bir kez daha yazılıdır; kural denetimi ikisini karşılaştırır.
Varsayılanlar: `fable` yalnız `security-auditor` için; yayına giden kod, `code-reviewer`, `devops-engineer` ve
tasarımcılar (`ui-ux-architect`, `visual-designer`) için `opus`; test, varlık, metin, belge, kalite, performans,
mağaza, pazar, git kapısı, `legal-ip-advisor` ve diğer yedek yazarlar için `sonnet`. Efor `legal-ip-advisor` ve
`test-engineer` için `xhigh`; her `fable` ve `opus` ajanı ile `qa-accessibility-lead`, `mobile-store-specialist` ve
`data-analyst` için `high`; diğerleri için `medium`dur. Lider bir kademeyi yalnız bir aracın kanıtladığı mekanik işte ya
da kişisel veriye, lisansa, ödemeye, hesaba, ağa veya saklamaya dokunmayan bir değişikliğin hukuk ya da güvenlik
incelemesinde düşürür; yanlış olduğunda pahalıya patlayan işte (hukuki kararlar dahil) yükseltir. `code-reviewer`
incelemesi, bir aracın kanıtladığı mekanik iş dışında, değişikliği yazan ajandan daha zayıf bir modelde asla çalışmaz.
Kadro 1 lider, 11 çekirdek yazar, 9 çekirdek inceleyen ve 5 yedek yazardır.

## Ayar izleme

Oturum başında ve bir araç reddedildiğinde ya da eksik olduğunda Claude, Claude Code ayarlarına bakar ve neyin yanlış
olduğunu, neden önemli olduğunu tek satırda söyler. İzin kiplerini, sandbox ya da güven ayarlarını kendisi asla
değiştirmez; nerede değiştireceğini tam olarak söyler. Hiçbir ajan bir bekçiyi kapatmaz, bir bekçiyi ya da kaydını
düzenlemez.
