# Dört bekçi

[English](guards.md) | Türkçe

[Ön sayfaya dön](../README.tr.md)

Bekçi, Claude Code'un kanca olarak çalıştırdığı küçük bir betiktir: üçü araç çağrısından önce çalışır, çağrıyı
reddedebilir ve ajana nedenini söyler; biri oturum başında çalışır. **Bekçi bir emniyet payıdır, duvar değildir:**
kaçırdığı şey yazılı kuralla yine yasaktır ve hiçbiri senin kendi incelemenin yerini tutmaz. Her betiğin başındaki
açıklama neyi gördüğünü ve neyi görmediğini tam olarak sayar; özeti:

| Bekçi | Durdurduğu | GÖRMEDİĞİ |
|---|---|---|
| [`guard.ps1`](../hooks/guard.ps1) (cihaz ve derleme bekçisi) | Cihaz adı vermeyen bir `adb` komutu; bağlı her cihaza kuran ya da her cihazda çalışan bir Gradle görevi; komuttan okuyamadığı bir cihaz; `lock.ps1` derleme kilidinin içinde çalışmayan bir Gradle derlemesi, lint'i, testi, temizliği ya da kurulumu. Alt ajan için ayrıca: gerçek bir cihazda okumak dışında her şey ve makinedeki bütün derleme süreçlerini durdurmak. | Betik dosyalarına gizlenmiş komutlar, `python -c`, `flutter`, `react-native`, `fastboot`, kodlanmış PowerShell komutu; betik dosyasından başlatılan derleme; Gradle dışındaki derleme araçları; izlediği sözcüklerden hiçbirini içermeyen komutlar (`adb`, `gradle`; alt ajanda süreç durduran sözcükler de); 200.000 karakterden uzun bir komut. Yan oturumu ana oturum sayar. Geçici klasörün altındaki atılacak bir proje serbesttir. |
| [`agent-guard.ps1`](../hooks/agent-guard.ps1) (kadro bekçisi) | Türü `~/.claude/agents` içindeki ajan dosyalarından biri olmayan bir ajan başlatma: genel ajan, bir eklentinin ajanı, tür vermeyen başlatma, oturumun çatallanması. | Bir iş akışı betiğinin ya da kendi ajanında çalışan bir becerinin başlattığı ajanlar. |
| [`delete-guard.ps1`](../hooks/delete-guard.ps1) (silme bekçisi) | Hedefi bütün olarak şunlardan biri olan silme komutu: bir sürücü, kullanıcı klasörün ya da onun kendi klasörlerinden biri (Belgeler, Masaüstü, ...), Claude kurulumu, yedek klasörü, `~/.claude/protected-folders.txt` dosyasına yazdığın bir klasör, bir proje klasörü (`.git`, `CLAUDE.md` ya da `.claude` içeren), onun `.git` klasörü ya da içinde proje olan bir klasör. | Bir dosyadan okunan ya da başka bir programın ürettiği hedefler, silme yapan bir betik dosyası, taşıma, klasörünü açıkça yazmayan başka dildeki kod, tek tek silinen çok sayıda dosya. Git'i olmayan, Claude dosyası bulunmayan ve hiçbir oturumun çalışmadığı bir klasör proje olarak bilinmez. |
| [`session-check.ps1`](../hooks/session-check.ps1) (oturum denetimi) | Hiçbir şeyi: oturum başında kural denetimini çalıştırır, son yedek çalışmasının raporunu okur ve yedeği tazeler. Lidere çalışma yöntemini de (`expert-brief` becerisinin metni) ana oturumun her açılışında, devam ettirilmesinde ve çatallanmasında, bir de sıkıştırmadan sonra (/clear'dan sonra değil) verir; bu, her ana oturuma birkaç yüz sözcüklük bağlam maliyeti getirir. Sıkıştırmadan sonra yalnız yöntem verilir, denetimler yeniden çalışmaz. Her şey yolundaysa başka bir şey yazmaz. | Oturum başladıktan sonra olan hiçbir şeyi. |

## Nasıl başarısız olurlar

- Araç çağrısından önce çalışan üç bekçi `"onFailure": "block"` ile kayıtlıdır: başlayamayan, hata koduyla biten ya da
  süre sınırında kesilen bir bekçi çağrıyı denetimsiz geçirmek yerine **durdurur**. Bunun için **Claude Code v2.1.295
  ya da daha yenisi** gerekir ([kanca belgesi](https://code.claude.com/docs/en/hooks)); daha eski bir sürümde böyle bir
  hata çağrıyı geçirir.
- Her bekçinin süre sınırı 30 saniyedir (`"timeout": 30`).
- Çalışan ama bir çağrıyı okuyamayan ya da ayrıştıramayan bekçi karar vermez: olağan izin akışı sürer. Bekçinin
  içindeki bir hata her komutu engellememelidir.
- Bir reddin gereği yapılır. Kurallar her ajana, bir bekçiyi aşmak için komutu asla yeniden yazmamasını söyler.

Her bekçinin yanında bir test dosyası vardır (`hooks/*.tests.ps1`); bekçide bir şey değiştirdikten sonra çalıştır.
`tools/rules-check.ps1` her bekçinin gerçekten çalışacak biçimde kayıtlı olduğunu kanıtlar.

## Platform

Bekçiler ve araçlar PowerShell 7 betikleridir, yalnız **Windows** için yazıldı ve orada test edildi. Cihaz ve derleme
bekçisi `adb` ile ve **Android olsun olmasın her Gradle derlemesiyle** ilgilidir; ikisini de kullanmıyorsan reddettiği
tek şey, bir alt ajanın bilgisayardaki bütün Java süreçlerini durdurmasıdır.

Gradle kullanıyorsan projenin kendi `CLAUDE.md` dosyasında ortak bir kilit klasörü adlandır (projenin dışında, var olan
bir klasör); çünkü bekçi bir derlemeye yalnız `tools/lock.ps1` üzerinden `<project>-build` kilidiyle çalıştığında izin
verir (çağrı `lock.ps1` dosyasının başında gösterilir).

Bekçiler nasıl açılır: [install.tr.md, 2. adım](install.tr.md#2-bekçileri-aç-windows).
