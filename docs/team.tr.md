# 26 ajan

[English](team.md) | Türkçe

[Ön sayfaya dön](../README.tr.md)

Ajan dosyaları kurduktan sonra `~/.claude/agents/` altında durur. Model, efor ve araçlar her dosyanın başlık
(frontmatter) bölümünden okunmuştur. Erişim: **RW** = Edit/Write araçları var, **RO** = Edit/Write yok; **Bash** =
kabuk, **Web** = WebFetch (ayrıca WebSearch varsa belirtilmiş), **Docs** = context7 belge araçları.

| Ajan | Rol | Tür | Model | Efor | Erişim |
|---|---|---|---|---|---|
| `project-lead` | Ekibi yönetir, uzman brifini yazar (`expert-brief` becerisiyle), onay kapılarını uygular | Lider | inherit | - | RW, Bash, Agent, Web (+WebSearch), Docs |
| `android-developer` | Yerel Android ve Kotlin Multiplatform (Kotlin, Jetpack Compose) uygulama kodu, testleriyle | Çekirdek yazar | opus | high | RW, Bash, Web, Docs |
| `ios-developer` | iOS (Swift, SwiftUI, KMP ortak kod), Android ile eşitlik | Çekirdek yazar | opus | high | RW, Bash, Web, Docs |
| `web-developer` | Web ön yüzleri ve PHP/JS siteleri, önce güvenlik | Çekirdek yazar | opus | high | RW, Bash, Web, Docs |
| `backend-developer` | Sunucu, API, bulut fonksiyonları, veritabanı | Çekirdek yazar | opus | high | RW, Bash, Web, Docs |
| `ai-ml-engineer` | Cihaz üstü yapay zekâ: konuşma, ses gramerleri, ML modelleri, istemler ve değerlendirme setleri | Çekirdek yazar | opus | high | RW, Bash, Web (+WebSearch), Docs |
| `test-engineer` | Otomatik testler ve test verisi; hatalar önce başarısız testle yeniden üretilir; sözler için dışarıdan testler | Çekirdek yazar | sonnet | xhigh | RW, Bash, Web, Docs |
| `data-asset-engineer` | Veri hatları, derleme betikleri, lisanslı varlıklar ve boyut bütçeleri | Çekirdek yazar | sonnet | medium | RW, Bash, Web, Docs |
| `localization-ux-writer` | Uygulama metinleri, çeviriler, ses cümleleri, mağaza metinleri | Çekirdek yazar | sonnet | medium | RW, Bash, Web |
| `docs-writer` | README, CHANGELOG, devir notları, mağaza ve gizlilik metni taslakları | Çekirdek yazar | sonnet | medium | RW, Web |
| `devops-engineer` | Derleme, CI/CD, imzalama, mağaza paketleme, boyut bütçesi | Çekirdek yazar | opus | high | RW, Bash, Web, Docs |
| `security-auditor` | Kırmızı takım: kendi uygulamana ve servislerine saldırır, sonra düzeltir ve yeniden dener; web/PHP ve mobil güvenlik, gizlilik hukuku uyumu, gizli anahtarlar | Çekirdek yazar | fable | high | RW, Bash, Web (+WebSearch), Docs |
| `code-reviewer` | Kurulumdan ya da commit'ten önce bağımsız inceleme: önce hatalar ve veri kaybı yolları, sonra testler, değişiklik denetimi, uyarılar, kök neden kalitesi; değişiklik onlara dokunuyorsa veritabanı erişim kuralları | Çekirdek inceleyen | opus | high | RO, Bash, Web, Docs |
| `qa-accessibility-lead` | Otomatik testler, ISO/IEC 25010, WCAG, çevrimdışı ve hata dayanıklılığı; kör deneme (sözleri kodu görmeden dener) | Çekirdek inceleyen | sonnet | high | RO, Bash, Web, Docs |
| `ui-ux-architect` | Koddan önce tel çerçeveler (ASCII, Mermaid, SVG); arayüz tasarımı | Çekirdek inceleyen | opus | high | RO, Web, Docs |
| `legal-ip-advisor` | Telif, marka, lisans ve gizlilik hukuku riskleri | Çekirdek inceleyen | sonnet | xhigh | RO, Web (+WebSearch), Docs |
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
eşleşme [`rules/lead-team.md`](../rules/lead-team.md) içindeki tablodadır. Yedek yazarlar yalnız proje gerektirdiğinde
çağrılır. Aynı anda en fazla 21 ajan çalışır.

Her ajan modelini ve eforunu açıkça yazar (yalnız `project-lead` oturumunkini devralır); böylece daha pahalı ya da daha
ucuz bir modelde çalışan bir oturum bütün ekibi sessizce değiştirmez. Lider bunları iş başına düşürebilir ya da
yükseltebilir. Modellerin nasıl seçildiği ve Claude Code'unda `fable` adlı bir model yoksa ne yapacağın:
[faq.tr.md](faq.tr.md#model-ve-efor-nasıl-seçiliyor).
