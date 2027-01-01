# Sık sorulanlar

[English](faq.md) | Türkçe

[Ön sayfaya dön](../README.tr.md)

## Neden bu kadar çok onay kapısı var?

Ajanlar hızlı çalışır ve dakikalar içinde çok şey değiştirebilir. Commit, push, silme, e-posta ve yükleme geri alması
zor ya da imkânsız işlerdir; bu yüzden her biri senin açık onayını bekler. Tek istisna: hangi kodun ve dosyaların
kaldırılacağına lider karar verir (sana tek satırda söyler ve her şey git'ten geri alınabilir kalır). Kendi kayıtlı
verin onayın olmadan asla silinmez. Geri alınabilir rutin işler (okuma, test, yerel düzenleme) beklemez.

## Model ve efor nasıl seçiliyor?

Her ajanın başlık bölümünde (`model:` ve `effort:`); aynı varsayılanlar
[`rules/lead-team.md`](../rules/lead-team.md) içindeki kademe kuralında da yazılıdır: `security-auditor` için `fable`
(orada bir kaçırma ihlal demektir), yayına giden kod, onun incelemesi, sürüm mühendisliği ve tasarım için `opus`, kesin
bir briften yapılan iyi sınırlanmış işler için `sonnet`. `legal-ip-advisor` ve `test-engineer`, `sonnet` üzerinde
kuralların kullandığı en yüksek eforla (`xhigh`) çalışır. Lider, bir aracın kanıtladığı mekanik işte bir kademe düşürür,
yanlış olduğunda pahalıya patlayan işte (hukuki kararlar dahil) yükseltir.

Claude Code'unda `fable` adlı bir model yoksa Claude'dan o ajanı başlık bölümünde ve kademe kuralında `opus` yapmasını
ve değişikliği kural dökümüne kaydetmesini iste (kural denetimi iki yeri karşılaştırır).

## Değiştirebilir miyim?

İndirdiğin kopyayı kendi kullanımın için istediğin gibi uyarlayabilirsin (sahip profili dahil); değiştirilmiş sürümü
yayımlayamazsın (CC BY-ND 4.0). GitHub'daki asıl depo yalnız bakımcı tarafından güncellenir. Denetimi bozmadan bir
kuralın nasıl değiştirileceği: [customize.tr.md](customize.tr.md).

## Zorlayıcı mı?

Kuralların kendisi Claude'un okuduğu talimatlardır; sonuç modele ve raporları okumana bağlıdır. Bekçiler ve isteğe
bağlı izin ayarları tanıdıkları çağrıları gerçekten durdurur, ama her birinin kör noktaları vardır (bkz.
[Dört bekçi](guards.tr.md) ve [Güvenlik ayarları](safety-and-backup.tr.md#güvenlik-ayarları)). İkisi de kendi
incelemenin yerini tutmaz.

## Claude kendi başına neye izin alıyor?

Bölüm 1'deki kalıcı onay, Claude'un resmî kaynaklardan araç kurmasına ve MCP sunucusu ya da beceri eklemesine sormadan
izin verir; parola, anahtar ya da ödeme gerektiren hiçbir şeyi yapmaz ve sana tek satırda bildirmek zorundadır. Ayrıca
hangi kodun ve dosyaların kaldırılacağına lider karar verir (sana tek satırda söyler, her şey git'ten geri alınabilir
kalır) ve bir ajanın hatasından sonra `~/.claude` içinde bir kural ekleyebilir, bir ajan dosyasını değiştirebilir ya da
bir bekçi ekleyebilir, sonra sana bildirir ([`rules/upkeep.md`](../rules/upkeep.md), Lessons Loop). Kurmadan önce
[`CLAUDE.md`](../CLAUDE.md) dosyasını oku.

## Yalnız Windows'ta mı çalışır?

Kurallar, ajanlar ve beceri düz Markdown'dır, işletim sistemine bağlı değildir. Bekçiler ve araçlar yalnız Windows için yazılmış
ve orada test edilmiş PowerShell 7 betikleridir. Onlar olmadan yazılı kurallar yine geçerlidir, ama hiçbir şey onları
otomatik denetlemez ve kurallar sende olmayan araçların (`lock.ps1`, `rules-check.ps1`) adını anar.

## Ücretli mi?

Dosyaları indirmek ve kullanmak ücretsizdir. İşin kendisi senin kendi Claude planında çalışır: birkaç ajan ve inceleme
turları, tek bir hızlı yanıttan daha fazla kullanım hakkı harcar. Bu yüzden küçük işler lidere ve tek bir inceleyene
gider, tam ekip yalnız daha büyük işler için kurulur.

## Bir kuralı düzenledikten sonra kural denetimi başarısız oluyor. Neden?

Her cümle kural dökümündedir. Metni geri koy ya da değişikliği kaydet (`rules-inventory.ps1 -Reword`, `-Retire`,
`-Move` ya da `-Add`, her biri bir nedenle) ve `rules-check.ps1` içindeki mühür satırını `-Pin` komutunun yazdırdığıyla
değiştir. Claude'a "kural değişikliğimi dökümde kaydet ve mühürle" demek de aynı işi yapar.
