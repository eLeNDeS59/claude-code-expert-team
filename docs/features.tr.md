# Kutudaki her şey

[English](features.md) | Türkçe

[Ön sayfaya dön](../README.tr.md)

**Sade istekleri uzman kalitesinde işe çevir: Claude Code için bir anayasa, 26 ajanlık ekip ve dört otomatik bekçi.**

Bu depoda tek bir genel `CLAUDE.md` (Claude'un her projede uyduğu çekirdek kurallar), yalnız gerektiği yerde yüklenen
12 kural dosyası (`rules/`), 26 alt ajan tanımı (`agents/`), testleriyle birlikte dört bekçi betiği (`hooks/`),
kuralların adını andığı araçlar (`tools/`: ortak kilit, kural dökümüyle birlikte kural denetimi, yedekleme, ortam
kontrolü ve iki yardımcı) ve lider için bir beceri (`skills/expert-brief/`) var.

## Neden var

Uzman sonucu almak için alanın terimlerini bilmen gerekmemeli. "Bu ekran daha güzel olsun" ya da "gizlilik metni
lazım" dersin; lider ajan bunu bir üst düzey uzmanın yazacağı brife çevirir (standartlar adıyla, kabul ölçütleri,
uç durumlar, yapılmayacaklar), yazar ve inceleyenleri seçer, sen görmeden önce gerçek çıktıyı kontrol eder. Kurallar
bir geliştiricinin kendi günlük işi için yazıldı ve olduğu gibi paylaşılıyor.

## 1.6.0'da yeni

- **Yapım sırası** (`rules/lead-team.md`): yeni bir ürünün ya da orta veya büyük bir özelliğin ilk dosyasından önce plan,
  adımları yapılacakları sırayla ve nedeniyle sayar: neyin saklandığı, kimin olduğu ve kimin görebileceği; baştan sona
  çalışan ince bir yol; her biri boş, yükleniyor, çevrimdışı ve hata durumlarıyla eksiksiz özellikler; en son da ürünün
  bütününü ilgilendiren işler.
- **"Kimse söylemedi" asla bir yanıt değildir** (`rules/lead-brief.md`): bir uzmanın bileceğini bulmak liderin işidir;
  bir uzmanın ihtiyaç duyduklarından sana yalnız senin bildiklerin sorulur.
- **Her kaydın bir sahibi var** (`rules/encryption.md`): bir uygulama, sayfa ya da oyun bir veritabanına ya da depoya
  doğrudan ulaşıyorsa sağlayıcının kendi erişim kuralları, tabloyu oluşturan dosyadan başlayarak devrededir ve açıkça
  izin verilmeyen her erişimi reddeder. Bunu saklanan bir test kanıtlar: verinin sahibi, başka bir kullanıcı, misafir ve
  hiç kimse olarak erişmeyi dener.
- **Söz listesi ve kör deneme** (`rules/features-and-screens.md`): her isteğin, kullanıcının ne yapabildiğini,
  gördüğünü ya da aldığını söyleyen evet-hayır kontrolleri, dışarıdan bir testi olan numaralı sözler olarak saklanır;
  orta ya da büyük bir özellik veya yeni tek sayfalık bir ürün tamamlandığında kodu hiç görmemiş taze bir inceleyen
  bunları dener. Teslim raporu kaçının tuttuğunu sayıyla söyler.
- **Sıfırdan tek sayfalık ürün** (`rules/lead-team.md`): tek ekranlık, sayfalık ya da dosyalık yepyeni bir ürün için daha
  hafif bir çalışma düzeni. Orta işlerde testler, yazar ajan işi yaparken hazırlanır, ardından inceleme ve kör deneme
  birlikte başlar.
- **Zaten ödediğin planlar** (`rules/paid-services.md`): böyle bir plandaki özellik için tek sade satır yeter; yeter ki
  hizmetin kendi sayfası özelliğin plana dahil olduğunu ve kota aşılınca fatura çıkamayacağını söylesin, senin ekran
  görüntün de ek kullanımın kapalı olduğunu göstersin.
- **Tarayıcıda saklama** (`rules/encryption.md`): bir sayfa cihazında yalnız yeniden yüklemeden sağ çıkması gerekeni
  tutar; asla parola, kart bilgisi ya da gizli anahtar tutmaz. Orada varsayılan olarak şifrelenmez: tarayıcının anahtar deposu yoktur, güvenlik incelemesi duruma göre karar verir.
- **`expert-brief` becerisi** (`skills/expert-brief/`): liderin sekiz adımı nasıl uyguladığı: bir ajan için yedi
  parçalı brif, başkası bakmadan önce kendi işinin kontrolü, beklenmedik sonuçlar için bir tablo ve hangi bilginin nerede
  bulunacağını gösteren bir liste. Bekçiler açıksa oturum denetimi onu ana oturumun her açılışında, devam ettirilmesinde ve çatallanmasında, bir de sıkıştırmadan sonra (/clear'dan sonra değil) liderin önüne koyar; adını yazman gerekmez, ekranda da görmezsin.

## 1.5.0'da yeni

- **Uzman gibi anlar** (`rules/lead-brief.md`, 12. kural dosyası): her istekte, en küçüğünde bile, lider bir şey
  yapılmadan ya da değiştirilmeden önce sekiz adımı tamamlar. Sözlerinin ardındaki amacı bulur, kastettiğin şeyi açıp
  senin gördüğün gibi bakar (bir hata ya da yavaşlık şikâyeti önce yeniden üretilir ya da ölçülür), işi bir uzmanın
  koyacağı adla adlandırır ve seviyeyi belirler: varsayılan asla en basit hâl değildir; bu bilgisayarın, araçların ya da
  zamanın nerede yetmediğini dürüstçe söyler. Sözlerin iki anlama geliyorsa gündelik olanı seçer ve sana söyler; yalnız
  iki anlamdan birini daha olası kılan hiçbir şey yoksa ya da yanlış tahmin pahalıya patlayacaksa sorar: tek soru, numaralı şıklar, kendi önerisi başta.
  Yalnız senin bildiğin şeyleri (adlar, fiyatlar, tarihler) asla uydurmaz. İşin neyle bitmiş sayılacağını yazar; en az
  bir kontrolü sen kod bilmeden yapabilirsin. İlk akla gelen aracı değil, iş için en iyisini seçer. Sonra hepsini her
  isteğin için tek sade satırda geri söyler: işten önce, asla yalnız son raporda değil. Küçük işlerde ve hata düzeltmelerinde hemen
  devam eder (durdurabilirsin); orta boy yeni bir özellik ve bütün büyük işler plana vereceğin onayı bekler. "Ben öyle
  demedim" demek zorunda kalırsan bu, ekibin hatası sayılır; aynı istekte ikinci kez yanlış anlaşılırsan, sen bir örneğe "evet"
  diyene kadar başka bir şey yapılmaz.
- **Liderin kendi önerileri** (`rules/lead-brief.md`): lider projeni anladıktan sonra, kimsenin istemediği ama eksik
  olan bir özellik gördüğünde, yalnızca o zaman, en yararlısı başta olmak üzere en fazla üç numaralı öneri sunar. Her
  biri ne kazanacağını, onsuz kullanıcının neyle karşılaşacağını, kabaca ne kadar sürede deneyebileceğini
  ve varsa neye mal olacağını, cihazdan hangi verinin çıkacağını ya da yasanın ne isteyeceğini söyler. "1 ve 3", "hepsi" ya da "hiçbiri"
  demen yeter; sen seçmeden hiçbiri yapılmaz. Bir iş gününde en fazla bir liste gelir, istediğin işi asla bekletmez ve
  geçtiğin bir öneri, sen istemedikçe ya da geçme nedenin ortadan kalkmadıkça yeniden sunulmaz. Hata, güvenlik ya da veri kaybı açığı ve istenen işin tamam
  olması için gereken her şey öneri değildir: sorulmadan yapılır.

## 1.4.0'da yeni

- **Boş övgü yok, dürüst görüş** (`CLAUDE.md` bölüm 1): bir fikir getirdiğinde lider önce neden istediğini anlar, sonra
  iyi mi, orta mı, zayıf mı olduğunu ve nedenini, en büyük riskini, varsa daha iyi bir yolu söyler. Yine kendi yolunu
  seçersen tartışmayı uzatmadan yapar.
- **Sen görmeden önce ikinci bir göz** (`rules/features-and-screens.md`): işi yapmayan bir ajan gerçek sonucu
  incelemeden hiçbir şey (resim, ekran, metin, oynanabilir sürüm, "bitti") önüne hazır diye konmaz. Sana ulaşan rapor
  kimin baktığını, neyin bulunup düzeltildiğini ve kimsenin neyi kontrol etmediğini söyler.
- **Yeşil, uygulamanın yaptığı bir şey silinerek asla satın alınmaz** (`rules/builds-and-locks.md`): bir hata, uyarı ya
  da kırmızı test nedeninden onarılır. Düzeltme, hatanın içinde durduğu özelliği, metni, ayarı ya da testi asla silmez,
  yoruma almaz, boşaltmaz ya da kapatmaz. Başka yol yoksa ajan durur ve lider sana neyin gideceğini söyler. Düzeltme,
  öncesi ve sonrası test sayılarıyla raporlanır.
- **Sürpriz fatura yok** (`rules/paid-services.md`, 11. kural dosyası): para yazabilecek bir hizmet bağlanmadan önce
  (ücretsiz planlar dahil) lider sağlayıcının kendi sayfasını o gün okur; aylık tahmini, en fazla ne kaybedebileceğini
  ve sınıra gelince neyin duracağını söyler ve onayını bekler. Yalnız uyarı gönderen bir bütçeye asla sınır denmez.
  Ödeme bilgisini yalnız sen girersin, testler asla para harcamaz.
- **Telefon, tablet ve katlanabilir cihaz birlikte** (`rules/android-ios.md`): her mobil uygulama, oyun ya da kitap ilk
  taslağından itibaren hepsine göre planlanır, geniş ekran için yapılmış bir yerleşimi olur ve cihaz katlandığında,
  açıldığında ya da döndürüldüğünde kaldığın yeri korur.
- **Parmak testi** (`rules/android-ios.md`): otomatik testler saniyede birçok kez davranır ve parmağın takıldığı yerden
  geçer. Onlar yeşil olduktan sonra ana işlemler sistemin kendi dokunma yolundan, insan hızında tek tek yinelenir ve
  her birinin ardından ekran görüntüsü alınır. Kendi telefonunda bunu yalnız lider, o da yalnız telefon bilgisayarın
  dokunuş göndermesine izin veriyorsa çalıştırır; yoksa rapor çalıştırılmadığını söyler.
- İki yerine **üç inceleme turu** (`rules/lead-team.md`): turlardan sonra hâlâ duran ne varsa sana açıkça söylenir,
  asla bitmiş gibi gösterilmez.
- **İlk tanışma** (`rules/upkeep.md`): lider ilk oturumunda kendini tanıtır, adını sorar ve kendi kopyandaki sahip
  profilini (Owner Profile) doldurur.

## Tüm özellikler

- **Uzman brifi:** gündelik sözlerin, hiçbir ajan başlamadan önce, en küçük işte bile, `rules/lead-brief.md` içindeki sekiz adımla uzman brifine çevrilir (`CLAUDE.md` bölüm 3, adım 1).
- **Kısa bir çekirdek ve 12 kural dosyası:** `CLAUDE.md` yalnız her oturumun ve her alt ajanın her seferinde ihtiyaç duyduğu şeyi tutar (denetlenen bir boyut sınırı vardır). Gerisi `rules/` altındadır ve yalnız eşleşen bir dosya açıldığında kendiliğinden yüklenir: Android ve iOS, web ve PHP, derlemeler ve kilitler, kopyalar ve iş sahiplenme, özellikler ve ekranlar, hukuk ve lisanslar, ücretli hizmetler, şifreleme, liderin brifi ve önerileri, liderin ekip kuralları, beceriler ve eklentiler, bakım. Çekirdeğin başındaki tablo hangi işten önce hangi dosyanın okunacağını söyler.
- **Lider için bir beceri:** `skills/expert-brief/`, sekiz adımın nasıl uygulanacağını tutar; bir kural dosyasıyla çeliştiği yerde kural dosyası geçerlidir.
- **Yapım sırası ve söz listesi:** plan işlerin hangi sırayla yapılacağını söyler; istediklerin numaralı sözler olarak saklanır ve dışarıdan yeniden denenir (`rules/lead-team.md`, `rules/features-and-screens.md`).
- **Kural dökümü:** çekirdeğin ve kural dosyalarının her cümlesinin, tablo satırının ve başlığının numaralı bir kaydı vardır. Kaydı olmadan kaybolan, çiftlenen, taşınan ya da değişen bir cümle, bir sonraki oturum başında kural denetimini başarısız yapar; kurallar fark edilmeden aşınamaz.
- **Dört otomatik bekçi** (kancalar: üçü araç çağrısından önce, biri oturum başında çalışır): cihaz ve derleme bekçisi, kadro bekçisi, silme bekçisi ve oturum denetimi. Bir ajanın unutabileceğini durdururlar; her birinin neyi durdurduğu ve neyi **görmediği** için [Dört bekçi](guards.tr.md) sayfasına bak.
- **Çalışma disiplini (Working Discipline):** `CLAUDE.md` bölüm 4'teki, her ajanın uyduğu ortak blok (ajanlar `CLAUDE.md` dosyasını kendiliğinden yüklediği için ajan dosyaları kısa kalır): brifi geliştir, yolda bulduğunu düzelt, zaman sınırı ve dürüst durum, kapsamda kal, tutarlılık, sınırını bil, önce kaynak, kötü iş ve boşa giden kota olmasın.
- **Kesinlik kapısı (Certainty gate):** bir ajan "bitti" demeyi yalnız her iddia için kanıtla yapar (çalıştırdığı komut ve sonucu). Bilinen zayıf noktalar her rapordan önce kontrol edilir: uyarılar (gerçek, sessiz olmayan bir derleme ve lint ile kanıtlanır), düzeltmeler (düzeltmenin neyi kaldırdığı, öncesi ve sonrası test sayıları), kullanıcı verisi (bozuk dosya, daha yeni biçim, iki kez geri yükleme, yazma ortasında çökme), gerçek cihazda gerçek kullanım, sahibin sözleri (kastedildiği gibi yapılır, seçilen yorum söylenir), üretilmiş içerik (ayrı, ana dili düzeyinde inceleme) ve telefonda ya da emülatörde cihaz testleri (hiç çalışmamış test "çalışmadı"dır), çökmeler, gerçek bir görüntüleyici ve paylaşılan makineler.
- **Tek kilit aracı:** derleme, test ve cihaz işleri tek, ortak ve test edilmiş bir kilit aracının (`tools/lock.ps1`) altında çalışır; paralel ajanlar ve oturumlar bir telefonu, bir emülatörü ya da bir proje derlemesini sırayla kullanır, birbirini çökertmez. Bir oturum dosya değiştirmeden önce işi sahiplenir; yazar kendi kopyasında çalışır ve kopya tek bir denetimli adımla eve döner (`tools/copy-home.ps1`).
- **Küçük görünür değişiklikler için hızlı şerit:** yalnız görüneni değiştiren bir iş (bir metin, bir renk, bir simge, boşluk) dakikalar içinde yapılır, ikinci bir ajan kısaca bakar ve sana resim olarak gösterilir; ağır adımlar (bağımsız inceleme, tüm test paketi, tüm uygulama turu, kurulum, commit) bekleyen değişikliklerin hepsi için bir kez çalışır.
- **Kırmızı takım güvenlik ajanı:** `security-auditor` kendi uygulamana ve servislerine saldırır (asla üçüncü taraf sistemlere, canlı kullanıcı verisine ya da telefonuna değil), her zayıflığı yeniden üretilebilir bir saldırıyla kanıtlar, kök nedeni düzeltir, saldırıyı kalıcı test olarak saklar; düzeltmeleri bağımsız bir `code-reviewer` incelemesinden geçer.
- **Varsayılan olarak kuantum sonrası şifreleme** (`rules/encryption.md`): kullanıcı verisini koruyan anahtar değişimleri hibrit ML-KEM kullanır (X25519 + ML-KEM-768); verinin kendisi AES-256-GCM ya da ChaCha20-Poly1305 ile, telefonda cihazdaki veri platform anahtar deposundaki bir anahtarla şifrelenir; tarayıcıdaki bir sayfanın böyle bir deposu yoktur, orada tuttuğu veri varsayılan olarak şifrelenmez ve güvenlik incelemesi duruma göre karar verir.
- **Silmelere lider karar verir:** hiçbir ajan kendi başına bir şey silmez; `project-lead` karar verir ve neyin gittiğini sana tek sade satırda söyler. Kendi kayıtlı verin açık onayın olmadan asla silinmez.
- **Sade söz, kod yok:** sana sorulan sorular ve raporlar ne göreceğini ya da ne kaybedeceğini anlatır, kod ya da dosya adı göstermez (kod okuyorsan bu kuralı değiştir).
- **Beceri ve eklenti uyum haritası** (`rules/skills-plugins.md`): kurulu beceriler ve eklentiler yöntemdir, `CLAUDE.md` yasadır: genel ajanların yerini kadro ajanları alır, git adımları senin kapında durur, silme adımları yalnız aday listeler.
- **Beş katmanlı teslim öncesi doğrulama** (`rules/features-and-screens.md`): gerçek bir şeyi modelleyen her iş sen görmeden beş kontrolden geçer: önce gerçek hayat kuralları, ölçülebilir kuralların otomatik kontrole çevrilmesi, gerçek sonucun titiz bir eleştirmen gözüyle incelenmesi, kullanacak kişi olarak baştan sona yürüyüş ve tek uzmanın ötesine geçme (birkaç uzman gözü, örnek yerine her durum, her sayının iki kez hesaplanması, bilerek bozma denemesi).
- **Kural defteri:** gerçek dünyadaki her kural (bir kanun maddesi, bir oran, bir formül, bir güvenlik ölçüsü) projedeki bölüm kural defterine (`docs/rules/<section>.md`) resmî kaynağı, kod yeri ve onu kanıtlayan testle yazılır.
- **Ders döngüsü (Lessons Loop)** (`rules/upkeep.md`): bir ajanın hatası ortaya çıktığında lider onu onarır, tekrarını önleyen en dar kuralı ekler, mümkünse otomatik bir bekçi ekler ve `~/.claude/lessons.md` dosyasına bir satır yazar (bu depodaki `lessons.md` boş şablondur).
- **Herkese açık her şeyden ve her kurulumdan önce bağımsız inceleme:** depolar, sürümler, mağaza sayfaları, web siteleri ve e-posta taslakları, onları yazmamış bir ajanın incelemesinden geçer; cihazına kurulmadan önce bir derlemedeki her iş de öyle.
- **Testten önce resim:** görünür her değişiklik bir kez çizilir ve önce sana gösterilir; uzun testler ancak senin onayından sonra başlar.
- **Kırmızı ve sarı hemen:** bir iş yalnız sıfır hata, sıfır uyarı ve dokunulan her test yeşilken biter; uyarılar düzeltilir, asla susturulmaz.
- **Onay kapıları:** açık onayın olmadan `git commit`, `git push`, dal ya da PR, e-posta, mağaza yüklemesi yok. Yerel commit için kalıcı onay yalnız sen kendin verdiysen ve projenin kendi `CLAUDE.md` dosyasına yazıldıysa sayılır; push ve yayın her zaman yeni bir onay ister.
- **Lisans güvenli açık kaynak araştırması:** her yeni özellik bir GitHub aramasıyla başlar; kod yalnız MIT, Apache-2.0, BSD ya da ISC altında ve atıfla yeniden kullanılır.
- **Hukuk uyum modülü** (`rules/legal-licences.md`): `legal-ip-advisor` ajanının özellikleri denetlediği örnek bir modül (Türkiye + AB); ajanlar resmî kaynaklardan karar verir ve en temkinli seçeneği seçer. Kendi ülkenin modülünü yerine koy.
- **Kurulumun yedeği:** `tools/backup.ps1`, Claude kurulumunun (kurallar, ajanlar, araçlar, bekçiler, gizli değerleri çıkarılmış ayarlar, dersler, proje belleği) tek dosyalık paketlerini tutar ve formattan sonra birini geri koyabilir. Oturum denetimini açmadan önce [Yedek](safety-and-backup.tr.md#yedek-kendiliğinden-ne-olur) bölümünü oku.
- **Ayar izleme ve güvenlik ayarları örneği:** oturum başında Claude, Claude Code ayarlarına bakar ve neyin yanlış olduğunu tek satırda söyler; `settings.example.json` isteğe bağlı bir izin kümesini ve bekçileri açan kanca bloğunu içerir.

## Akışın tamamı

```mermaid
flowchart TD
    A[Sade sözlerle isteğin] --> B[project-lead'den uzman brifi]
    B --> C[Araştırma: hukuk, lisanslar, açık kaynak projeler, rakipler]
    C --> D[Plan + tel çerçeve]
    D --> E{Senin onayın}
    E -->|evet| F[Yazar ve inceleyen çiftleri]
    E -->|değişiklik| D
    F --> G[Gerçek hayat kontrolleri ve eleştirmen gözüyle kendi kontrolü]
    G --> S[İkinci göz: işi yapmayan bir ajan]
    S -->|engelleyici ya da büyük bulgu, en çok 3 tur| F
    S --> H[Önce resim, senin OK'in]
    H --> I[Testler: önce değişikliğe dokunanlar, sonra tüm paket, cihaz testleri ve parmak testi]
    I --> R[Tüm derlemenin bağımsız incelemesi]
    R --> J[Test cihazına kurulum]
    J --> K[git status / diff özeti]
    K --> L{Senin onayın}
    L -->|evet| M[Commit]
```

Bu, orta ya da büyük bir özelliğin yoludur. Küçük işler ve hata düzeltmeleri planı ve onayını atlar, hemen başlar.

Alt ajanlar `~/.claude/CLAUDE.md` dosyanı kendiliğinden yükler (Claude Code
[alt ajanlar belgesi](https://code.claude.com/docs/en/sub-agents)). Ajan dosyalarının kısa olmasının nedeni budur:
Çalışma disiplini gibi ortak kurallar `CLAUDE.md` içinde bir kez yazılıdır, her ajan dosyasında yalnız o rolün kendi
kuralları durur. `~/.claude/rules/` altındaki bir kural dosyası bir `paths:` listesiyle başlar ve bir oturum ona uyan
bir dosya açtığında kendiliğinden yüklenir; hiçbiri yüklenmediyse çekirdekteki tablo ajana önce hangi kural dosyasını
okuyacağını söyler.

Ayrıntı: [how-it-works.tr.md](how-it-works.tr.md).
