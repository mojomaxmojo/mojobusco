# MojoBus – Changelog-Archiv

## Security-Audit 2026-11 (Phase 0–2, Commit a9c5b50 / e893a80)

**Ergebnis:** nsec-Lage **Kategorie B** (kein Secret im Repo/Bundle/APK,
Autoren nutzen NIP-07-Extension in Produktion) → **keine Rotation nötig**.
Bericht: `SECURITY-AUDIT.md` (Befunde F1–F13).

**Phase 1 Fixes (a9c5b50):**
- F1 `useSendContactDM.ts`: nip44 **vor** nip04 priorisiert (nip04 deprecated,
  AES-CBC ohne MAC) — nip04 nur noch als Fallback für alte Extensions.
- F5 5× `Math.random()`-IDs → `crypto.randomUUID()` (CreateVideoDialog,
  useTripUpload, tiktokUpload, MediaUploadForm×2).
- F6 `.gitignore`: `*.keystore|*.jks|*.p12|*.pem|*.rsi` ergänzt.
- F2-light: nsec-Warnhinweis im LoginDialog existierte bereits (keine Änderung).
- F4 `docs/PHASE2_ARTIKEL_LINK_REWRITE.md`: Security-Warnblock am
  NOSTR_NSEC-ENV-Beispiel (Shell-History-Risiko, `read -s`/`env`-Muster).

**Phase 2 Artefakte (e893a80, alle `# NICHT AUSGEFÜHRT — manuell prüfen`):**
`deploy/nginx/mojobus.conf` (TLS 1.2/1.3, HSTS, ai-api nur 127.0.0.1-Proxy),
`deploy/systemd/mojobus-ai-api.service` (EnvironmentFile, User=nginx,
Sandbox), `deploy/scripts/check-tls.sh`, `docs/DNS-CAA-DNSSEC.md`,
`docs/BACKUP.md` (3-2-1 + Borg, Restore-Test-Pflicht), `docs/TOR-ONION.md`
(⚠ `/var/lib/tor/<service>/` muss ins Backup, sonst Onion-Adresse verloren),
`docs/INCIDENT-RUNBOOK.md` (nsec-Leak/VPS/TLS/Relay).

**Offen:** F3 (eigener Publisher-Key für rewrite-Skripte — Grundsatz-
entscheidung), F9/F10 (npm audit + Git-History-Scan auf echter Maschine),
Mensch-Checks VPS/TLS/DNS/APK. AGENTS.md ergänzt: Secret-Regeln +
Math.random-Verbot in Krypto-Kontexten.

## R4 Autonome Schlussrunde: Phase 2 gemappt, wp-content-Medien, Verify-Kit 11/11 (2026-10-14/15)

**Endstand (live verifiziert 21:59):** 1943-Key-301-Map (+40 human-decided,
0 Verluste) · 410-Map 342 Keys · Prerender 1908 ersetzt/130 unmapped ·
Feed 1 raw · Verify **11/11 PASS** · 6 Medien auf .co (200), ~10 im
Wiederherstellungs-Backlog · Flag `MOJOBUS_REWRITE_WP_MEDIA=1` fest in
der Crontab.

**Fix-Kette (mit Live-Beweisen):**
- **Verify-Kit 4× nachgeschärft**: V1 HTML-Kommentar-Strip (FALSE POSITIVE
  „3 canonical-Tags" = T1-Kommentarzeilen), V3 EN-Canonical-Erwartung aus
  lokalem Prerender, V6 echte-crawlbare-URLs statt Zeilen, unmapped-Reports
  aus **conf.d** lesen (Pipeline schreibt neben die GELADENE Map!),
  botcheck-Extraktions-Selftest (VOR iso_date-Definition = Exit-2-Bug).
- **F3 Truncation an 3 Stellen**: renderRichText/stripMarkdown (Prerender),
  cleanContent/description (feed), summary-Slice (site-data) —
  `stripTrailingPartialUrl` entfernt nach jedem Cut hängende URL-Fragmente.
- **Phase 2**: unmapped-decision (291 Vorschläge) → CSV → 40 map →
  `--from-map` **MERGE-Modus** (Fix2-Rekonstruktion verlor 541 Varianten-
  Keys → Verlust-Diff-Fail-Safe rettete es; unmapped 267→297 kurzzeitig).
  Merge-Modus 8d26b26 ist kanonisch; Live→Repo-Rücksync + Commit PFLICHT
  (sonst wirft `git reset --hard` den Merge weg — 20:09-Inzidenz).
- **sync-maps.sh**: Staging-Modus (Diff VOR Installation, Live bleibt bei
  Abort unangetastet) + 410-Map/-Conf im gleichen Muster
  (`SYNC_410_ALLOW_SHRINK=1` für legitimes Schrumpfen).
- **Phase B Medien**: copy-wp-media.sh (DRY-RUN-Default, weserv-kodierte
  Formen erfasst + dekodiert), Flag-Gate in org-link-rewrite.js erweitert
  auf KODIERTE Formen (`mojobus.org%2Fwp-content`) und Feed-Image-Felder.
- **neue Tools**: org-404-list.sh (Googlebot-404er → Phase-2-Input),
  copy-wp-media.sh, devlop-Check über alle dist-Chunks (falsche WARN).

**Mensch-only-Reste:** CF Purge Everything (beide Zonen) · GSC
Adressänderung + Ablehnungsgrund .co · Bing WMT Site Move · botcheck
wöchentlich (KPI .co-404 < 5 %) · ~10 Medien aus WP-Backup · 247
gone-Kandidaten in Portionen.

---

## SEO-Runde 3 T-F3: Live-Deploy-Bugfixes — botcheck-Extraktion, V1-Signatur, Map-Kandidaten (2026-10-14, 19:27/20:04)

**Auslöser**: Live-Verifikation nach dem Deploy — (1) botcheck [3]/[4]/[5]
leer/0 gegen reale CentminMod-Logs (Ground Truth awk $9: 316×200/94×404 .co,
1033×301/83×404 .org — sed-Vollzeilenmuster gegen reale Zeilen fragil), (2)
V1 verlangte „0 canonical-Zeilen", während Browser-UA auf naddr teils das
PRERENDER liefert (CF-Cache ist UA-agnostisch!) mit 1× self-canonical —
beides legitim, (3) conf.d-Map fehlte als org-link-rewrite-Kandidat (redirects/
ist jetzt committeter Snapshot).

**Fixes**: botcheck.sh awk-PRIMÄR ($4/$7/$9-Indizes, TZ „+0100" = eigenes
Feld) mit sed-Fallback + [3]-Diagnose (Probe-Rohzeile bei leerer Verteilung);
post-deploy-verify.sh V1 auf präzises Tag-Muster (<link…rel=.canonical.…>)
mit Signatur-Kaskade (0=Shell-OK / 1×self=Prerender-OK / canonical=/ =FAIL /
>1 =FAIL) + V6 escaped-JSON-LD-Filter-Varianten (https:\/\/mojobus.org);
org-link-rewrite.js Kandidaten env > Snapshot > conf.d-Live-Fallback
(READ-ONLY) > VPS-Checkout.

**Verifikation**: Browser-Selftest Runde 10, 8/8 grün (awk-Mirror reale
Fixture + IPv6/+0000/HTTP1.1/301-Varianten, Status-Distribution,
sed-Fallback-Regression, V1-Evaluator 5 Cases, Tag-Muster vs. JSON-LD/
Kommentar, V6 escaped+roh, Kandidaten-Ordnung).

---

## SEO-Runde 3: Artikel-Prerender-Verlinkung, Linkify, robots.txt, Generator-Rest (2026-10-14)

**Auslöser**: Verifizierte VPS-Fakten — Artikel-Prerender = Waisenseite
(1 interner Link, ~152 Wörter, Teaser statt Volltext), rohe URLs unklickbar
im Fließtext (Extraktionsquelle der T2-404s), robots.txt erlaubte das
interne /prerender/-Cache-Verzeichnis, WP-Redirect-Generator ohne Offline-Weg
bei toter WP-Quelle (mojobus.org liefert seit ~28 Tagen 301+HTML), Sync-
Inkonsistenz (lebende Map = conf.d/mojobus.org.redirects.map, Zweitkopie
conf.d/wp-redirects.map dokumentiert) und 410-Naming-Mismatch
(Repo Bindestrich vs. Install Punkt).

**T-A3 — Artikel-Prerender**: Breadcrumb (Body + BreadcrumbList-JSON-LD)
in ALLEN Entity-Renderern; „Verwandte Artikel" 3–5 Titel-Links
deterministisch (Kategorie ×1000 > Tags ×10 > Jahr ×2, Tiebreak neueste/id,
Sprache folgt Artikel, Orte/Selbst raus; naddr-Encoding nur für Picks);
Kategorie-Link; VOLler Content (Caps 60000/20000/8000/2000 ≪ 300 KB).
Neu `scripts/prerender-nav.js` (server-safe: classifyArticle- und
isPlaceLite-Spiegel, buildBotNavExtras aus data/articles.json — kein
Relay-Call) — Mirror-Pflicht ARTIKEL_SUBCATEGORIES jetzt 3 Stellen.

**T-B3 — Linkify (Quellenfix)**: Neu `scripts/prerender-content.js`
(renderRichText: org→co vorgeschaltet → HTML-Strip → escape-first →
md-Links internal/external → Linkify interner URLs + nostr:-URIs MIT
Trailing-Punct-Trennung → h2/h3/strong/Absätze; maxChars-Cap). Rohe interne
URLs werden zu Anchors, deren href IMMER die clean-URL ist → Google
extrahiert künftig keine „URL-mit-Klammer" mehr an der Quelle. Externe
URLs bleiben Text; Lookbehinds verhindern Doppel-Wrapping.

**T-C3 — robots.txt**: `Disallow: /prerender/` (Voraussetzung V3-grün als
Kommentar in der Datei); sonstige Regeln unangetastet.

**T-D3 — Generator-Rest**: Fail-safe (no-args abortiert bei 301+HTML-Catch-
All VOR jedem Write; WP_ALLOW_DEGRADED=1; WP_MIN_URLS=500) + Offline-Modi
`--from-map` (wp-redirects.json aus der LEBENDEN conf.d-Map → Runtime Stage 1
wieder aktiv; ≥1000-Zeilen-Validation, JSON-Backup; die 1863-Map bleibt
unangetastet) + `--from-snapshot` + `--snapshot` (WP-XML mit Herkunfts-
Markern). Sync-Kanonisierung auf EIN Ziel (lebende Map) + 410-Naming-Fix
(Repo = Install: mojobus.org.410.conf/.map, gerader cp).

**T-E3**: `scripts/sync-maps.sh` (Backup → cp → Verlust-Diff-Abort →
nginx -t && reload); Edge-Klasse ohne `"` bewusst dokumentiert (Resolver
deckt ab).

**Verifikation**: Browser-Selftests T-B3 12/12 (Klammer-Kontext → clean-
Anchor, md internal/external, Doppel-Wrap-Guards, nostr:-URIs, Struktur,
Caps, org→co-Ordnung) · T-A3 9/9 (classifyArticle/isPlaceLite inkl.
Announce-/Media-Kriterien, Related deterministisch + Cap-Clamps, Breadcrumb
HTML+LD, buildBotNavExtras Artikel/Ort/Note, Linkdichte 7≥6) · T-D3:
Shell-Pipeline-Verifikation der Parser (12 Map-Zeilen → 5 Basis-Sources mit
Post-/Page-/Query-Basis-Regeln; Snapshot-Marker-Split → 2 Posts/1 Page/
Sub-Loc ausgeschlossen; Fail-safe-Fälle HTML/301/Timeout → Abort VOR Write;
Stage-1-loadRedirects-Mirror liest --from-map-JSON) — Browser-Selftest
Runde 9 vorbereitet, Preview-SW lieferte aber gecachetes index.html
(staler Bundle), daher Shell-Verifikation als verbindlicher Nachweis +
VPS-Abnahme (Runbook Phase 3).

---

## SEO-Nachlauf TA/TB/TC: Feed/LLMS-Rewrite, Deploy-Abnahme-Kit, Unmapped-Decision-Tooling (2026-10-14)

**Auslöser**: Verifizierte Lücken aus der T1–T5-Welle — (1) generate-feed.js/
generate-llms.js waren NICHT Teil des T3-Rewrites → .org-Links wanderten in
RSS (content:encoded) und llms.txt; (2) kein strukturiertes Abnahme-Verfahren
für den Deploy der Fixes; (3) 65 unmatched WP-Posts + 33 Pages + zukünftige
Unmapped-Cases waren nicht entscheidbar organisiert.

**TA — Feed/LLMS-Rewrite**: `rewriteOrgLinks()` (Single Source:
scripts/org-link-rewrite.js) an den Write-Points von generate-feed.js
(title/description/content VOR escapeXml/CDATA; <link>/<guid>/<enclosure>
bewusst NICHT — Upload-/Image-URLs sind nicht Teil der Migration-Map) und
generate-llms.js (Choke-Point an beiden writeFileSync; deckt entryLine +
body ab). `writeUnmappedOrgLinksReport(scope)` erweitert: Scope-Reports
unmapped-org-links.feed.json / .llms.json (Task-Nomenklatur) neben der T3-
Baseline — je Cron-Stufe eigener Prozess, kein Überschreiben.

**TB — Abnahme-Kit**: `scripts/post-deploy-verify.sh` (VPS-only): V1 Shell-
Canonical weg · V2 Punct-URL→301 clean (reale Test-URL, Catch-all als eigene
Fail-Bedingung) · V3 clean-URL × Googlebot/bingbot/OAI-SearchBot → 200 +
self-canonical · V4 /artikel/diy → 200, self-canonical, >1000 Wörter ·
V5 publish-healthcheck · V6 prerender-Dir .org-frei abzüglich Unmapped
(jq→node→grep-Fallback, Empty-Pattern-Pass-Through) · V7 botcheck ·
V8/V9 feed.xml/llms.txt .org-frei abzüglich Unmapped. Gesamtbilanz +
Exit 1 bei FAIL. naddr via $1 oder frischeste data/sitemap.json.
Optional CF-Purge via API (CF_API_TOKEN/CF_ZONE_ID), sonst Manuell-Hinweis;
`CURL_RESOLVE` für Origin-Bypass. Neu: `docs/deploy-runbook.md` (Phase 1
Deploy-Sequenz mit nginx -t-Gate + Rollback, Phase 2 Unmapped-Merge,
Acceptance-Tabelle).

**TC — Unmapped-Decision-Tooling**: `scripts/unmapped-decision.js` klassifiziert
vor (STRICT, „ähnlich ≠ identisch“): WP-ID↔d-tag 1.0 · Slug==d-tag-Suffix
0.95 · normalisierter Slug==Titel 0.9 · Muster-Tabelle (/impressum/,
/hier-starten/, /kaufen-2/, /ressourcen/, /category/x/ → .co-Kategorien)
0.6 · sonst gone 0.8. Quellen: unmapped-org-links*.json + ORG_404_LIST
(env) + report.json unmatched − bereits gemappte. Outputs:
unmapped-decisions.csv (human_decision LEER) + .json + mojobus.org-410.map
+ -410.conf (map $mojobus_wp_410; CentminMod lädt conf.d/*.conf auto).
Merge NUR über die Source of Truth: generate-wp-redirects.js --apply-decisions
<csv> (offline) → redirects/manual-entries.json → Regenerierung; die
generierte .map bleibt tabu. Vhost mojobus.org.ssl.conf: if($mojobus_wp_410)
return 410 in 4 Location-Blöcken vor dem 301-Check (Installationsreihenfolge
410.conf+410.map VOR reload — nginx -t-Gate).

**Verifikation**: Browser-Selftests — TA 7/7 (CDATA-Kontext, Scope-Namen,
.co/org.au unangetastet), TB 18/18 (Evaluator gegen synthetische curl-
Ausgaben, grep-Fallback, Bilanz-Mathe), TC 22/22 (Heuristiken inkl.
Grenzfälle ähnlicher Slug/leere Inputs, CSV-Roundtrip, apply-Mirror,
410-Syntax). Live-Abnahme = Runbook + post-deploy-verify.sh.

---

## SEO-Indexierungs-Fixes T1–T5: Shell-Canonical, Trailing-Punct-Redirects, .org-Link-Rewrite, Botcheck, Publish-Healthcheck (2026-10-14)

**Auslöser**: Verifizierte Befunde (curl + access.log, Stand 14.10.2026):
App-Shell hatte hardcodiert `canonical=https://mojobus.co/` (Artikel sahen
für nicht-gemappte Crawler wie die Startseite aus); Googlebot-404s durch
URL-Extraktion aus Klammern im Fließtext (114× = 26 % aller Googlebot-Hits,
Muster `/naddr1…)`) statt `/naddr1…`); Prerender-HTMLs enthielten
mojobus.org-Links aus Nostr-Event-Texten (Kategorie-DIY 74×, LiFePO4-Artikel
6×) → Redirect-Ketten .co→.org→301→.co.

**T1 — Shell-Canonical entfernt** (index.html): `<link rel="canonical"
href="https://mojobus.co/" />` gelöscht; @unhead/react (useHead) setzt
routenabhängige Canonicals unverändert weiter. Verifikation:
`grep -c canonical dist/index.html` → 0.

**T2 — Trailing-Punctuation → 301**:
- `server/routes/prerender-fallback.js`: `TRAILING_PUNCT_RE` normalisiert
  den Pfad VOR dem bech32-Decode (Zeichenklasse `) ] } . , ; ' " ! ?`,
  case-insensitive, alle Präfixe `/en/ /trip/ /video/ /bild/`, Token-Typen
  naddr/nevent/note/npub/nprofile). Match → 1:1-301 auf die clean-URL
  (Query erhalten), KEIN Catch-all auf `/`. Danach läuft der Follow-up-
  Request normal (Prerender bzw. Resolver-404, wenn es den Artikel wirklich
  nicht gibt).
- `mojobus.co.ssl.conf`: Server-Level-`if` in allen 3 Blöcken (HTTP:80,
  www:443, Haupt-443):
  `if ($request_uri ~* "^(/[^?]+?)[)\]}\.,;'!?]+(\?.*)?$") { return 301
  https://mojobus.co$1$2; }` — Belt & Braces am Edge; `"` bewusst außen
  (Nginx-Quoting), deckt der Resolver. HTTP-Block: http→https + Clean-URL
  in EINEM Hop.
- Deploy: Nginx-Config syncen (`nginx -t && systemctl reload nginx`,
  ggf. Cloudflare-Cache purgen) + `deploy --force && systemctl restart ai-api`.

**T3 — mojobus.org→mojobus.co beim Rendern**: Neu `scripts/org-link-rewrite.js`
(selbst-enthaltend, damit auch der ai-api-Bot-HTML-Bau es importiert). Liest
die generierte Migrations-Tabelle (redirects/wp-redirects.map — ALLE
Varianten source/sourceNoSlash/sourceIdOnly/„/?p=“ — + wp-redirects.json als
Merge; Kandidatenpfade: env WP_REDIRECTS_FILE → <repo>/redirects/ →
/root/deploy-git/mojobusco/redirects/). Eintrag → 1:1 ersetzt; kein Eintrag
→ Link UNVERÄNDERT + Report. Choke-Point: `writePrerenderFile()` in
prerender-static.js (deckt Artikel-Bodies, Teaser, Plan-Listen, FAQ-JSON-LD
ab); server/bot/html.js rewritet title/description/image/url/keywords vor
dem Escaping. Report: `unmapped-org-links.json` (default neben der Map im
redirects/-Dir, bewusst NICHT im prerender-Output). Abnahme nach Deploy:
`grep -R "mojobus.org" /home/nginx/domains/mojobus.co/public/prerender`
→ 0 Treffer außer den dokumentierten Unmapped-Cases; Bilanz-Logzeile
`[Prerender] org→co Links: N ersetzt, M unmapped`.

**T4 — scripts/botcheck.sh (neu)**: Bot-Monitoring über CentminMod-Access-
Logs (aktuell + rotierte .gz via gzip -dc). Feld-Indices der combined-Zeile
(awk-Zählweise: $4-Tag, $7-Pfad, $9-Status; TZ „+0000" ist eigenes Feld),
implementiert awk-frei (sed/cut/sort/uniq). Sektionen: [1] Hits pro Bot,
[2] Googlebot/Tag (letzte 14, ISO), [3] Statuscodes, [4] Googlebot-404er
auf Content-Pfaden (Junk-Filter, Status-404-FILTER VOR Pfad-Extraktion),
[5] mojobus.org 301-vs-404 (bei ≥ 20 % 404-Anteil Top-10-Liste). Env:
LOG_DIR_CO/LOG_DIR_ORG/DAYS_WINDOW/TOP_N_404. Exit 0.

**T5 — Publish-Healthcheck**: Neu scripts/publish-healthcheck.js
(npm run healthcheck:publish -- <url>) + Hook in
server/services/publish-pipeline.js: nach den Generierungs-Schritten wird
die veröffentlichte URL mit Googlebot-UA gefetcht — erwartet 200
(Prerender oder Resolver-301→200). FAIL (Exit 1 + greppbare Logzeile
`[PublishHealthcheck] ❌ FAIL`) bei: Status ≠ 200, Redirect auf Startseite,
SPA-Shell (id="root") auf Nicht-Home-Seiten, canonical=/ auf Nicht-Home
(Sekundärsignal). Keine neuen Dependencies (Node-18+-fetch); Fehler brechen
die Pipeline nicht (nur Log).

**Verifikation**: Browser-Selftests (Regex/Entscheidungs-Logik exakt gespiegelt):
T2A 18/18 · T2B 16/16 · T3 13/13 (Map-Parsing 7/7) · T5 12/12 grün;
botcheck-Pipelines gegen synthetische CentminMod-Logs verifiziert.

---

## Performance: primal.net-Stillstand entschärft — SPA-Read-Pool + Pipeline-Dead-Cache (2026-09-29)

**Auslöser**: Website wirkte plötzlich überall langsam; Deploy-/node.sh-Log
zeigte SiteData-Laufzeiten von 121,3s. Ursachenanalyse:

- relay.primal.net nimmt WebSocket-Verbindungen an, beantwortet Queries
  aber stumm GAR NICHT (per Node-Test verifiziert: `onopen` ✅, kein EVENT,
  kein EOSE, kein NOTICE/CLOSED). Kein sauberer Verbindungsfehler — worst
  case für Timeouts.
- **Pipeline**: `generate-site-data.js` fragt pro Relay 6 Queries sequenziell
  ab (je 20s Timeout) → 6 × 20s = 120s allein auf primal (Feed nochmal
  ~20–40s). relay.mojobus.co liefert alles in Sekunden.
- **SPA**: Standard-Read-Pool enthielt primal. Der nostrify NPool wartet auf
  EOSE ALLER Read-Relays → jede Live-Query lief ins volle Timeout (3s
  Standard, Detailseiten bis 7,5s): Artikel-Volltext (JSON-Dumps sind
  bewusst slim ohne Content), Likes/Zaps/Kommentare, Profile,
  JSON-Fallback nach Deploy-Wipe.

**Fix 1 — SPA (src/config/relays.ts, src/contexts/AppContext.ts,
src/components/AppProvider.tsx)**:
- `DEFAULT_APP_CONFIG.read.relayUrls` = nur noch `wss://relay.mojobus.co`
  (maxRelays 1). Write (Mirror) + Presets unverändert; primal bleibt im
  Katalog und als balanced-Preset (manuelles Opt-in).
- Neue `APP_CONFIG_VERSION = 2` + `cfgVer`-Feld am AppConfig (Zod-Schema
  erweitert). Migration in AppProvider.deserialize: `cfgVer < 2` → read wird
  EINMALIG auf den neuen Default gesetzt. Nötig, weil die Config im
  localStorage klebt (Key `nostr:app-config`) — ohne Migration würde die
  Default-Änderung Bestandsbesucher nie erreichen. Danach bleibt eine
  manuell gewählte Config unangetastet (idempotent, bis setValue die
  migrierte Version zurückschreibt).

**Fix 2 — Pipeline (scripts/prerender-helpers.js, queryRelay)**:
- Dead-Relay-Cache (TTL 15 Min, pro Skript-Prozess): Relay, das gerade
  weder connectet noch EOSE liefert, wird nach dem ersten Timeout markiert;
  weitere queryRelay-Aufrufe resolven sofort [] (Log: „übersprungen").
  Markiert wird NUR bei Connect-Timeout und bei fehlendem EOSE (Watchdog) —
  ein lebendes Relay mit 0 Treffern (EOSE + leere Seite) bleibt unmarkiert.
- Connect-Timeout vom Seiten-Timeout getrennt: `connectTimeoutMs`
  (Default min(timeoutMs, 10000)) — ein toter Relay blockiert den Walk
  nicht mehr volle 20s.
- `fetchPage` liefert jetzt `{ events, eosed }`; bei Watchdog-Auflösung
  bricht der Seiten-Walk nach der Teilergebnis-Übernahme ab (kein
  Weiterwalken gegen ein stummes Relay).
- Effekt: SiteData 121,3s → ~25–30s (solange primal hängt), Feed ebenso;
  Deploy-Fenster ohne data/*.json schrumpft entsprechend.

**Bewusst NICHT geändert**: primal bleibt Write-Mirror (Publish-Verhalten
unverändert), Dumps/Prerender/Sitemap-Logik unberührt, Kollaps-Guards
greifen weiter (Dead-Cache liefert [] wie ein stummes Relay — der
„ALLE Relays 0 Events"-Schutz in generate-site-data.js bleibt wirksam).

---

## Stufe 2: Pipeline relay-freier, Relay-Config zentral, Deploy-Fenster zu (2026-09-29)

Drei Schritte, je eigener Commit (build+commit pro Schritt). Ziel: Nur noch
`generate-site-data.js` berührt die Relays; Deploy verliert nie Artefakte.

### Schritt 1 — Feed liest Dump (`2dd1fbb`, scripts/generate-feed.js)

- `loadArticles()` mit Dump-first (loadSiteDataEventsDump, < 2 h, Env
  `SITEMAP_EVENTS_DUMP_MAX_AGE_H`), Relay-Abfrage nur noch als Fallback.
  Im Pipeline-Lauf ist der Feed damit komplett relay-frei.
- Neu: `dedupeReplaceables()` — der Dump dedupliziert nur per Event-ID;
  kind 30023 ist Replaceable (pubkey+kind+d), Edits erzeugen neue IDs und
  der Dump sammelt von 2 Relays → alte Versionen (z. B. noch auf primal)
  wären sonst eigene Feed-Items. Neuestes created_at gewinnt je (pubkey,d).
- Nebeneffekt (positiv): Sprach-Feeds bekommen jetzt JEWEILS die 50
  neuesten DE/EN-Artikel aus dem Vollbestand — vorher nur die ~50 neuesten
  gemischten (EN-Feed hatte oft < 5 Items).
- ⚠️ Bekannt (offen): prerender-static.js/generate-sitemap.js deduplizieren
  Replaceables aus dem Dump ebenfalls nicht — bei einem Artikel-Edit, dessen
  alte Version noch auf primal liegt, kann der Prerender die ALTE Version
  rendern (Reihenfolge im Dump entscheidet). Kandidat für Stufe 2.5.

### Schritt 2 — Relay-Liste zentral (`cf61bb9`)

- `prerender-helpers.js`: RELAYS = Single Source of Truth mit Env-Override
  `PIPELINE_RELAYS` (kommasepariert; Default mojobus+primal). Die 3 lokalen
  Kopien in generate-site-data.js/generate-sitemap.js/generate-feed.js
  entfernt (Import stattdessen; prerender-static/backfill taten es schon).
- Nutzen: primal temporär aus der Pipeline ohne Code-Änderung →
  `PIPELINE_RELAYS=wss://relay.mojobus.co` im node.sh/Cron-Env.
- Betrifft NUR die VPS-Pipeline; Browser-Relays: src/config/relays.ts.

### Schritt 3 — Deploy-Fenster geschlossen (`7b4e064`, deploy-main.sh)

- deploy_files(): vor dem Webroot-Wipe data/ + prerender/ + die 5 Dateien
  (sitemap*.xml, feed*.xml) in Temp-Dirs sichern, nach dem dist-Copy (vor
  chown) zurückkopieren — gleiche Technik wie die vorhandenen Backup-Blöcke
  (Musik/DB/Media).
- Effekt: Bots und SPA haben DURING des Deploys durchgehend gültige
  Artefakte; run_seo_pipeline() überschreibt mit frischen. Bei --skip-seo
  bleiben die alten Artefakte online statt zu fehlen (vorher: 404 für
  Prerender-URLs, Dump-404 → SPA-Fallback auf Relay).

**Netto-Effekt der Stufe 2:** Pro Pipeline-Lauf genau EIN Relay-Kontakt
(site-data, mit Dead-Cache ~15–30 s statt 121 s); Prerender, Sitemap,
Feed, Deploy — alles läuft aus dem Dump bzw. ohne Artefakt-Verlust.
Nächster Ausbauschritt (Stufe 3): statische Detail-Inhalte
(data/e/<naddr>.json) → Detailseiten ohne Relay; danach inkrementelles
SiteData.

---

## Stufe 3: Statische Detail-Inhalte data/e/ — Detailseiten ohne Relay (2026-09-29)

10 Schritte, je eigener Commit (build+commit). Ziel: ALLE Content-
Detailseiten (Artikel, Orte, Notes, Bilder, Trips, Videos) laden ihr
Event aus statischen JSON-Dateien statt live vom Relay. Relay bleibt nur
Fallback. Die Website ist damit — bis auf Social-Interaktionen (Likes/
Zaps/Kommentare), Publishing und Hintergrund-Live-Updates — komplett
von Nginx bedient.

| # | Commit | Inhalt |
|---|--------|--------|
| 1 | `b95f5d3` | Stufe 2.5: dedupeReplaceables() zentral (helpers) — Prerender/Sitemap deterministisch, Relay-Fallback als gemergter Batch, Feed nutzt zentrale Funktion |
| 2 | `5853a6d` | Per-Event-Writer data/e/ in generate-site-data.js (naddr für addressable Kinds, Hex-ID für kind 1; Verzeichnis komplett neu je Lauf) |
| 3 | `74d9de7` | Nginx: location ^~ /data/e/ (10 min Cache, nosniff, Vary) |
| 4 | `7bc102e` | src/lib/staticEvent.ts (neu) + useLongformArticle statisch-first |
| 5 | `426995f` | useTrip, VideoDetail, NoteView, ImageDetail statisch-first |
| 6 | `33b7d6a` | Cache-Busting ?v=<index.generatedAtUnix> (einmal pro Session) |
| 7 | `ffeb0a1` | Monitoring: counts.eventFiles in index.json, Guard „0 Dateien", SPA-Debug-Logs |
| 8 | `bf9108c` | Deploy-Backup deckt data/e/ ab (Kommentar, kein Code-Change) |
| 9 | `154e1f8` | Verifikations-Anleitung (CONTEXT_DEPLOY.md, Sektion /data/e/) |
| 10 | (dieser Commit) | Changelog-Eintrag |

**Dateinamen-Schema** (Dateiname = Lookup-Schlüssel, Parität Writer ↔ SPA):
- kind 30023/30025/34235/34236 (addressable) → `<naddr>.json`
- kind 1 (nicht addressable) → `<hex-event-id>.json`

**SPA-Strategie (fetchStaticEvent)**: statisch zuerst mit 4s-Timeout und
Cache-Buster; null bei 404/Netzwerkfehler → unveränderter Relay-Pfad.
Statische Events durchlaufen dieselbe Validierung (validateLongformArticle,
validateTripEvent, parseVideoEvent) wie Relay-Antworten — UI-trotz
Quellwechsel kein Verhaltensunterschied.

**Korrektheit vor Performance**: Schritt 1 (Stufe 2.5) war bewusst VOR dem
Writer — ohne Replaceable-Dedup könnte eine alte Event-Version aus dem
Dump in eine data/e/-Datei rutschen (Dump sammelt von 2 Relays; primal
hält alte Versionen länger).

**Bekannte Grenzen**:
- Edits aus Fremd-Clients (nicht über die eigene Publish-Pipeline) sind in
  data/e/ bis zum nächsten site-data-Lauf (max. 3 h) veraltet — Relay-
  Fallback deckt das nicht ab (greift nur bei 404).
- Relays bleiben für: Publishen, Likes/Zaps/Kommentare, Live-Updates
  (usePreloadedData), Fallback.
- SW v21 cached /data/ per staleWhileRevalidate — data/e/ profitiert
  (offline + schnell), Cache-Busting via ?v= bricht alte Einträge.

**Nächster Ausbauschritt (Stufe 4, optional)**: inkrementelles site-data
(since-basiert, 1× täglich Full-Sync) → Cron-Läufe ~2 s statt ~15 s.

---

## Repository-Optimierung Stufe 2: Backup-Branches gelöscht (2026-09-28)

**Auslöser**: 18 lokale + 19 Remote-Branches (14× backup-N, app, test,
backup-gps, caption-improvements-v2, caption-improvements, Backup-1)
blockierten Clone/Fetch und verstopften die Branch-Liste.

- **Sicherheitsprüfung vorab**: für jeden Branch `git log --oneline
  main..branch` → **0 eindeutige Commits überall**. Jeder Branch war nur
  ein Zeiger auf einen älteren main-Stand (Snapshot-Sicherung), kein
  Commit ging verloren.
- **Gelöscht lokal (18)**: app, test, backup-gps, caption-improvements-v2,
  backup-1…backup-14.
- **Gelöscht remote auf GitHub (19)**: zusätzlich Backup-1 (Duplikat)
  und caption-improvements (Remote-Only) via `git push origin --delete`.
  Zwischendurch GitHub-Rate-Limit 429 → Retry nach Wartezeit erfolgreich.
- **Ergebnis**: nur noch `main` (lokal + remote). Remote-Tracking-Refs
  aufgeräumt (origin/HEAD, origin/main).
- Kein Code-Change; reine Ref-Pflege (deshalb kein diff in diesem Commit
  außer diesem Changelog-Eintrag).

---

## Repository-Optimierung Stufe 1: Root aufgeräumt (2026-09-28)

**Auslöser**: Root-Verzeichnis war mit 55 Markdown-Dateien (alte Pläne,
Prompts, datierte Changelogs) überladen; `.gitignore` war leer.

- **29 Dateien nach `docs/` verschoben**: technische Doku (DEPLOYMENT,
  DOKUMENTATION, STRUKTUR, KONFIGURATION, PERFORMANCE, SERVICE_WORKER,
  PWA_CHECKLIST, ICON_LIBRARY, IMAGE_SERVICE_CONFIG, LINK_DOCUMENTATION,
  MERGE_GUIDE, ROUTING_IMPLEMENTATION_GUIDE, STRATEGY-CACHING,
  TAG_KONFIGURATION, HASHTAG_ÜBERSICHT, KI_PROJEKT_ÜBERSICHT,
  ASSISTENT-CHEATSHEET, GIT_DEPLOY_ANDROID, VPS_DEPLOY_GUIDE,
  REMOTION_VPS_SETUP, VENDOR_CHUNK_OPTIMIZATION, PERFORMANCE_OPTIMIZATIONS)
  + aktive Pläne/Vorlagen/Manuals (reiseziele-formular.md, PLAN_PILLAR_LINKS,
  PLAN_DESTINATIONS_ADMIN, PLAN_SICHERHEIT_SEO_OPTIMIERUNG,
  PROMPT_CONTENTPLAN_VORLAGE, PROMPT_REISEZIELE, EDGE_TTS_PROMPT).
- **22 veraltete Dateien gelöscht** (in Git-History wiederherstellbar):
  PLAN.md–PLAN6.md, 5× FEATURE-*-PLAN.md, CHANGELOG_2026-06-06/12,
  NEXT_SESSION.md, RECOVERY.md, prompt.md, PROMPT-Altversionen,
  CONTENTPLAN_ARMACAO_DE_PERA.md, CONTENTPLAN_FIGUEIRA_BUDENS.md,
  voiceover-plan.md, voiceover2-plan.md, HAUSHALTSBUCH_UI_UX_KONZEPT.md
  (fremdes Projekt), performance-optimierungsplan.html.
- **Root behält nur 5 Kern-Dateien**: README.md (neu gefüllt, war leer),
  AGENTS.md, AGENTS_NOSTR_REF.md, MOJOBUS_CONTEXT.md, MOJOBUS_CHANGELOG.md.
- **`.gitignore` gefüllt** (war komplett leer): node_modules, dist, .env*
  (außer .env.example), Logs, Editor-Dateien, Android-Build-Artfakte,
  backup-old-template/.
- **backup-old-template/ (3 alte TSX) aus Git-Tracking entfernt** – Dateien
  bleiben lokal, Historie behält sie.
- **MOJOBUS_CONTEXT.md**: Pfad-Referenzen auf verschobene Dateien auf
  `docs/...` aktualisiert; Verweise auf gelöschte Feature-Pläne →
  „in Git-History".
- **vps-backup/** bleibt getrackt (aktive haven/rclone-Backup-Scripts).

---

## Berichte-Formular: KI-Defaults Mojobus + Perspektive Paar (2026-09-14)

**Auslöser**: Standard-Vorbelegung der Box „KI-Artikel generieren" im
Berichte-Tab soll Lifestyle=Mojobus + Perspektive=Paar sein.

- **Lifestyle**: Default war bereits `mojobus` – unverändert.
- **Perspektive**: Folgte bisher der Auto-Gender-Erkennung
  (detectGenderFromPubkey: Mojo→„Männlich (Max)", Susanne→„Weiblich
  (Susanne)", beide Ich-Form) inkl. Follow-Effect. Jetzt fest:
  `useState<GenderType>('couple')` = „Paar (Max & Susanne)" = Wir-Form,
  manuell über PerspectiveSelector übersteuerbar. perspectiveTouched-State
  und Auto-Follow-Effect entfernt (sonst hätte die Auto-Erkennung das
  Paar-Default beim Laden sofort wieder überschrieben).
- Konsistent zum Server: ai-api route content/article.js nutzt
  `|| 'couple'` als Fallback (Zeile 46) – Frontend war vorher inkonsistent.
- **Scope**: Nur ArticleForm (Berichte-Tab). NoteForm/PlaceForm/
  MediaUploadForm/TripPublishForm behalten die Auto-Gender-Erkennung.

---

## Berichte-Formular: Kategorie-Liste bereinigt, RV Life + Leon ergänzt (2026-09-14)

**Auslöser**: Redundanzen im Kategorie-Dropdown von /veroeffentlichen →
Tab „Berichte". Jede Kategorie soll 1:1 auf einen öffentlichen Bereich
mappen (Menüstruktur Artikel in src/config/mainMenu.ts).

**Neue Dropdown-Liste** (zentral in `ARTICLE_CATEGORY_OPTIONS`,
src/pages/publish/articleForm/articleFormConfig.ts, mit SelectGroup
„RV Life"):

- 🗺️ reisen → /artikel
- 🛠️ diy → /artikel/diy (schluckt Technik)
- 🚐 rvlife-kueche-essen / rvlife-ausstattung / rvlife-freeliving /
  rvlife-lifestyle → /artikel/rvlife (NEU – war zuvor im Formular nicht
  erreichbar, obwohl Config + Seite existierten; RV_LIFE_TAG_OPTIONS-
  Badges + Auto-Tags greifen jetzt)
- 🏖️ strand-ort → /artikel/strand-ort
- 🦁 leon → /artikel/leon (NEU – Auto-Tags leon/lion/dog)

**Entfernt aus dem Dropdown** (bleiben als LEGACY in ARTICLE_CATEGORIES,
src/config/articles.ts, damit alte Artikel-Edits korrekt aufgelöst werden):

- technik: redundant mit diy (isDIY → #diy), landete ohnehin in
  /artikel/diy; Unterkategorie „Technik & Elektronik" existiert unter
  DIY_CATEGORIES.
- leben: kein Zielbereich (lief nur unter /artikel), thematische Deckung
  über RV Life → Freeliving/Lifestyle.

**Hinweis Kompatibilität**: Beim Editieren alter Artikel mit
category=technik/leben zeigt das Select keinen Treffer mehr (neue Kategorie
wählen) – die t-Tags des Events bleiben beim Republish vollständig erhalten
(Edit-Flow lädt t-Tags via getTagValues). Kein Artikel geht verloren.
RV Life: Die Select-Werte müssen die ARTICLE_CATEGORIES-IDs (rvlife-*)
treffen, damit useArticleTagCategories die Auto-Tags zuordnet.

---

## Performance-Sprint: PSI Home 72→92, Trips 52→97 (2026-09-11/12)

**Auslöser**: PSI-Reports (mobil, Moto G Power + Slow-4G-Lab). Home 72,
Artikel CLS 0,204, Trip-Detail 52 mit **69 MB Nutzlast** (19 × 3–6,7 MB
Raw-Relay-JPGs) und **LCP 92,3 s**.

**Ursachen + Fixes** (Details in MOJOBUS_CONTEXT.md → „Performance /
Core-Web-Vitals"):

1. **LCP-Kette am Hero** (Home, LCP-Element = Hero-h1, 2.280 ms
   Render-Delay): Vite-Plugin `eagerVendorModulePreload()` (vite.config.ts,
   closeBundle) injiziert `<link rel="modulepreload">` für die 4
   eager-Vendor-Chunks in dist/index.html — Downloads parallel statt
   sequenziell nach Entry-Parse. LCP 5,1 → 3,0 s, TBT 170 → 30 ms,
   Score 72 → 92.
2. **ContentCard/Home**: erste Card `eager` + `fetchPriority=high`,
   Rest lazy (ContentCard.tsx Prop `eager`).
3. **Umami** (`initUmamiOnIdle`): Analytics lädt erst nach window load +
   requestIdleCallback — raus aus dem kritischen Pfad. TS2339-Fix:
   window-Narrowing via einmaligem typed Cast + typeof-Guard.
4. **Artikel-CLS** (ArticleView): Featured-Image 16/9-Container +
   absolute/object-cover; Content-Images 4/3 — Höhe vor Load reserviert
   (keine width/height-Rate bei Nostr-Bildern möglich).
5. **Prerender-imageTag** (prerender-entity-templates.js): weserv-Proxy
   (WebP 900×675 q85) statt Raw-Relay-Blobs + aspect-ratio 4/3 + lazy;
   dann Verfeinerung: erstes Bild pro Template `fetchpriority=high`
   (Trip = Waypoint 1), Rest lazy. Trip 52 → 97 (Nutzlast 0,9 MB,
   LCP 2,6 s, CLS 0).
6. **Deko-Fund**: `lusthome.com/en-us/cart.js` im DevTools-Lighthouse-
   kritischen Pfad = Cashback-Browser-Extension (probeblockt Shopify-
   cart.js auf jeder Seite) — 0 Treffer im gesamten Webroot, kein
   Server-Problem; künftig messen in Inkognito/pagespeed.web.dev.

**Deploy-Lektionen**: (a) deploy-main.sh-Whitelist für
`src/config/assistant-cache.js` ergänzen, sonst ai-api
ERR_MODULE_NOT_FOUND-Crash-Loop; (b) VPS-`tsc --noEmit` ist strenger als
der lokale esbuild-Build — zwei TS2304-Wellen (syncStatus-Prop,
fehlende Modul-Helfer) fielen erst dort auf.

**Ergebnis**: Home 92 · Artikel ~96 · Trips 97 · SEO 100 ·
„Agentisches Browsing" 2/2 (Prerender + JSON-LD decken KI-Agents ab).

---

## Topics-Cache 30 → 90 Tage, zentral (2026-09-11)

- Neue Single Source `src/config/assistant-cache.js` (dual-world, Node
  importiert ohne Build): `TOPICS_CACHE_DAYS = 90`. report-assistant.js
  nutzt den Default (env ASSISTANT_TOPICS_CACHE_DAYS bleibt Override);
  ASSISTANT_CONFIG.topicsCacheDays liest dieselbe Datei.
- Begründung: Suchvolumina ändern sich monatsweise — 90 Tage decken
  genau einen Contentplan (8 Wochen + Reserve); schützt DataForSEO-
  Credits + Ideen-Runs.
- Doku synchron (CHEATSHEET, RECOVERY, FEATURE-BAND-PLAN, Prompt-Vorlage
  .md + TS, alle 3 Contentpläne MD + JSON, .env.example).

---

## Contentplan-System: 3 Pläne + Sheet + Server-Sync (2026-09-10/11)

- ContentPlanSheet (📋-Button, Fortschritts-Badge): Liste aller Pläne →
  Detail mit Wochen-Checklisten, Work-Cards je Artikel, „Nächste
  Schritte"-Panel nach „→ ins Formular" (mit ⓘ-Link + „abhaken ✓"),
  Top-Briefs mit FAKTEN-Seed-Copy + SEO-Copy-Button, Places/Trips
  abhakbar, FAKTEN mit Quellen-Links.
- Pläne: `public/data/contentplans/{index,figueira-budens,manta-rota,
  armacao-de-pera}.json` (Schema src/config/contentplanSchema.ts,
  defensives Parsing).
- Server (Phase 2): contentplan-store.js (SQLite
  contentplan-progress.db) + routes/assistant/contentplan.js
  (GET/POST /api/assistant/contentplan-state, NIP-98 via
  /api/assistant-Prefix), Merge per Item-Timestamp im Client,
  404-Fallback = rein lokal.
- Prompt-Vorlage V2 (PROMPT_CONTENTPLAN_VORLAGE.md +
  contentplanPromptTemplate.ts): SERP-Check, PAA-Fragen, FAQ-Block,
  Jahreszahl-Drei-Zonen-Regel (Slug nie Jahr; Refresh-Stempel-Pflicht),
  Schritt 7 Verteilung (Pinterest/EN/OG), UMFANG 30|15, direkter
  JSON-Block nach Schema — Konvertieren entfällt.
- ASSISTENT-CHEATSHEET.md verweist auf Plan + Vorlage + ⓘ-Anleitung.

---

## deploy-main.sh: Redundanten invalidate-cache-Call entfernt (2026-09-07)

**Symptom**: Nach jedem Deploy erschien im ai-api-Journal:
`[Auth] 401 POST /api/render-remotion/invalidate-cache — kein Nostr-Authorization-Header`

**Ursache**: `restart_server()` in `deploy-main.sh` curlte ~3 s nach dem
Neustart `POST http://localhost:3002/api/render-remotion/invalidate-cache`
(direkt am Port, nicht via Nginx → daher leerer access.log). Seit
AI_AUTH_REQUIRED=1 (Fix #2) weist requireAuthor den unauthentifizierten
Call korrekt mit 401 ab.

**Erkenntnis**: Der Call war seit jeher wirkungslos – der Remotion
Bundle-Cache liegt In-Memory (`server/remotion/bundle.js`,
`let bundleCache`) und ist nach jedem Prozess-Neustart automatisch leer.

**Fix**: curl-Block aus `restart_server()` entfernt + Hinweis-Kommentar
hinterlassen. Kein Code in `server/` nötig. Ab dem nächsten Deploy nach
`git pull` verschwindet die 401-Logzeile.

---

## Interne Links automatisch einstreuen — Stufe 1 (2026-09-06)

**Auftrag**: „prüfe wie die in dem Artikel dann gesetzt werden die interne
verlinkung? am beste wäre an passende stelle automatisch einstreuen
## Vorschlag kein code" → Vorschlag präsentiert → User: „Stufe 1 JA".

**Analyse vorher**: Interne Verlinkung war 100 % manuell — SEO-Ampel warnte
„Keine — Assistent-Block „Interne Links" nutzen", der
LinkSuggestionsBlock fügt `[Titel](URL)` nur per Klick ein (Cursorposition
oder Textende). Scoring-Logik existierte bereits (getLinkSuggestions,
report-assistant.js).

**Umsetzung (deterministisch, serverseitig — bewusst NICHT KI-Weaving)**:
Die Einbau-Anweisung hätte in die Tabu-Prompts (src/config/prompts/) oder
in „WAS DER AUTOR SAGT" gemusst; plus Risiko erfundener/falsch
abgeschriebener naddr-URLs durch die KI. Stattdessen Code-Insertion mit
garantiert korrekten canonical URLs:

1. **`server/config/internal-links.js`** (neu): Schutzgeländer als Config —
   MAX_LINKS 3, MIN_WORD_DISTANCE 150, MIN_ARTICLE_WORDS 200,
   SKIP_FIRST_PARAGRAPH true, MIN_CANDIDATE_SCORE 1,
   MIN_ANCHOR_TOKEN_LENGTH 4.
2. **`server/services/internal-links.js`** (neu): `insertInternalLinks()`
   — lädt Kandidaten aus sitemap.json + articles.json (eigene
   loadJsonArray/tokenize-Kopien, bewusst ohne Import aus
   report-assistant.js: Generierungs-Pfad soll nicht von der
   Assistant-Import-Kette GSC/DataForSEO/assistant.db abhängen), scoret
   gegen Artikel-Tokens + Formular-Ort/Tags (Muster wie
   getLinkSuggestions: Titel +2, Summary +1, Tags +2, exakter
   Formular-Tag-Match +3, Ort-Token-Bonus), findet pro Block den ersten
   natürlichen Anker (2-Token-Phrase aus Kandidaten-Titel bevorzugt,
   sonst längstes Token; Regex mit Unicode-Lookarounds — keine Treffer
   mitten in Wörtern/Hashtags), verwandelt ihn in `[Anker](URL)`.
   Catch-all: fehlende Dumps/Exception → Artikel UNVERÄNDERT (nie fatal).
3. **`server/routes/content/article.js`**: Aufruf NACH dem
   generateWithModel-Call, VOR Summary/Titel (diese sehen den finalen
   Text). Neues Response-Feld `internalLinks` (Array inserted) für
   Debug/Future-UI. Server-Log `[KI] Interne Links eingestreut: N → …`.

**Frontend: KEINE Änderung** — Editor erhält den verlinkten Artikel via
response.article, die SeoChecklist-Ampel zeigt dadurch automatisch
„Interne Links: ok — N gesetzt". Beachtet: `[BILD_N]`-Platzhalter,
Überschriften, Bildzeilen, Code-Fences und bereits verlinkte Absätze
werden nie angetastet; Anker = im Text vorhandene Wortfolge (liest sich
natürlich, kein künstlicher „Siehe auch"-Block).

**Doku**: MOJOBUS_CONTEXT.md (Abschnitt nach Kontinuitäts-Gedächtnis,
neuer Block „Interne Links — automatisches Einstreuen").

---

## SEO-Audit-Umsetzung: 7 Fixes (2026-09-06)

**Auftrag**: „Schau dir die ganze Seite noch einmal an, ob wir nun alles für
SEO getan haben. Dann Vorschlag zur Behebung" → User: „JA 1–7" +
„/perpetual-travelers löschen".

**Umgesetzt**:
1. **`/perpetual-travelers` gelöscht** — Route + Lazy-Import aus
   `AppRouter.tsx` entfernt, `src/pages/PerpetualTravelers.tsx` gelöscht
   (internes KI-Tool mit Upload-Formular, war fälschlich in der Sitemap).
   Sitemap-Eintrag aus `generate-sitemap.js` entfernt.
   (Die `'perpetual-travelers'`-Lifestyle-Typen in `prompts/lifestyles.ts`
   sind davon UNBERÜHRT — nur die Route wurde gelöscht.)
2. **`/artikel/strand-ort` in Sitemap aufgenommen** (Route existierte, fehlte
   in den statischen Einträgen).
3. **robots.txt**: `Disallow: /admin` ergänzt; neue Sektion „Maschinen-Routen"
   (`/api/`, `/data/`) — JSON-Dumps + API sind App-only, kein Crawl-Budget.
4. **index.html**: `hreflang="en"` → `https://mojobus.co/en/` (die /en/-Welt
   existierte, wurde aber im Head nicht deklariert), `og:locale:alternate`
   de_DE→en_US, feed-en.xml als zweiten RSS-Link, `apple-touch-icon` +
   favicon-32/192-Links (Dateien existierten, waren nicht verlinkt).
5. **favicon.ico + Icons**: Skript `scripts/generate-icons.js` existierte,
   war aber NIE gelaufen (alle icon-*.png = identische 152×152-Kopien,
   favicon.ico = 0 Bytes). `jimp@^1.6.1` + `png-to-ico@^3.0.2` als
   devDependencies ergänzt. **Ausführen auf dem VPS** (hier kein Node):
   `npm install && node scripts/generate-icons.js` → danach generierte Dateien
   committen + Deploy.
6. **Titel-Suffix vereinheitlicht** auf ` — MojoBus` (Geviertstrich, wie
   Prerender + Doku): Articles, Notes, DIY, RVLife, StrandOrt, Leon
   (`- MojoBus` → ` — MojoBus`) und Videos (`– MojoBus` → ` — MojoBus`).
7. **NotFound**: `robots: noindex, follow` + deutsche Texte (vorher
   englischer Titel „404 - Page Not Found", Soft-404-Risiko).
8. **mojobus.co.ssl.conf**: eigener 443-Serverblock für www.mojobus.co mit
   301 auf kanonische Domain (vorher servierte der Hauptblock www mit
   vollem Content = Duplicate-Host) + HSTS (`max-age=31536000`, bewusst
   ohne includeSubDomains) auf Server-Ebene UND in der HTML-Location
   (nginx-Gotcha: eigene add_header brechen Server-Level-Vererbung).
   **Aktivierung nur auf dem VPS** — VORHER prüfen, dass das Zertifikat
   www.mojobus.co abdeckt (SAN), sonst TLS-Fehler vor dem Redirect;
   dann `nginx -t && nginx -s reload`.

**Noch auf dem VPS nötig** (Kleber im Befehlsblock der Chat-Antwort):
`npm install && node scripts/generate-icons.js` (einmalig),
Sitemap-Regenerierung läuft über den 6:00-Cron bzw. Publish-Pipeline.

---

## KI-Routen-Schutz: NIP-98 Author-Auth (nur Max & Susanne) (2026-09-06)

**Auftrag**: „Zur Zeit sind die KI-Routen alle ungeschützt" — nur die 2
eingeloggten Autoren sollen die KI-Endpunkte nutzen können.

**Lösung**: NIP-98 HTTP-Auth (kind 27235). Frontend signiert mit dem Login
des Autors (NIP-07/nsec/Bunker) via neuem `authedFetch()` (~30 Call-Sites in
22 Dateien umgestellt), Server verifiziert Signatur + Zeitfenster + `u`/
`method`-Tags + Autoren-Allowlist (`src/config/authors.json`). Keine neue
Dependency (nostr-tools war schon da). Rollout-Flag `AI_AUTH_REQUIRED=0/1`
in ai-api.env — Scharfschalten erst nach Frontend-Deploy.

**Neu**:
- `src/config/api-auth.js` — Prefix-Liste (21 geschützte Routen) + öffentliche
  Ausnahmen, von Server UND Frontend importiert (Single Source of Truth)
- `server/middleware/nostr-auth.js` — NIP-98-Verify (nostr-tools `verifyEvent`)
- `src/lib/apiAuth.ts` + `src/components/ApiAuthBridge.tsx` — authedFetch mit
  240s-Token-Cache (schont Extension-Signier-Popups), 401/403 → dt. Fehlermeldung

**Sicherheits-Gewinn**: Bearer-VITE_ASSISTANT_TOKEN (öffentlich im Bundle!)
deprecated — die 🔒-Routen (Drafts/Upload/Published, `assistant/auth.js`)
nutzen jetzt denselben NIP-98-Schutz. Öffentlich bleiben bewusst: Downloads/
Thumbnails (Capability-URLs + 1h Löschung), `music/list`, `health`,
`prerender-resolve`, `bot-cache/clear`.

**Details/Doku**: docs/CONTEXT_DEPLOY.md (Abschnitt „KI-Routen-Schutz
NIP-98" + Rollout), docs/CONTEXT_TIKTOK.md (API-Auth-Block).

---

## PLAN7 abgeschlossen: tsc = 0 Fehler, Typ-Gate scharf, Demo-Route entfernt (2026-09-05)

**Auftrag** (prompt.md, Übergabe aus Vorgänger-Session): Typ-Schulden-Räumung
auf 0 Fehler, dann `check`-Gate in build/deploy scharf schalten.

**Verlauf**: ~150 tsc-Fehler (tsc-out4, Stand `e1dfbf0`) → 16 Runden (Commits
`3217034` … `c65af9e`), ein Commit pro Kategorie/Fix-Batch, nach jedem Batch
`build_project` (esbuild) im VFS und die autoritative Prüfung `npm run check`
auf dem VPS (Zwischenstand 120 → tsc-out5 → 8 → **0 Fehler**, tsc-out6 leer).

**Gate** (`4e686f3`): `build` und `deploy` verketten jetzt `npm run check`
vor build-intelligent.js bzw. nostr-deploy-cli. Grund: esbuild prüft weder
Typen noch TDZ/undefinierte Bezeichner — nur tsc ist der Beweis. Das Gate war
in `b8ea291` bewusst zurückgenommen worden (Schulden-Berg hätte jeden Deploy
blockiert). Escape-Hatch bleibt `npm run build:force` (ohne check).

**Echte Runtime-Bugs, die erst der tsc aufdeckte** (je im Commit benannt):
1. **Zaps auf normale Events ungültig** — `nip57.makeZapRequest` erwartet seit
   nostr-tools ≥2.23 das Event-Objekt (`params.event.id`); der Code übergab die
   ID als String → `'e'`-Tag undefined. useZaps.ts.
2. **Budget-/AFA-Einträge luden nie aus dem Relay** — `const { query } =
   useNostr()` (useBudget/useBudgetRelay): `query` existiert auf dem
   NPool-Kontext nicht → TypeError, still im try/catch verschwunden.
   Fix: `nostr.query([...], { signal: AbortSignal.timeout(...) })`.
3. **Artikel-Löschen wirkungslos** — `nostr.event()` mit unsigned Template
   (NPool erwartet signierte Events, Relays lehnen ab). PostActions →
   useNostrPublish.
4. **Places-Länderseiten zeigten leere Listen** — `filterEventsByCountry`
   bekam das CountryInfo-Objekt statt des Länder-Codes.
5. **SEO-Meta fehlte bei Client-Navigation** — @unhead/react v2 akzeptiert
   keine Getter-Funktionen als useHead-Input (UseHeadInput = ResolvableHead |
   SerializableHead); die Callbacks wurden still ignoriert. ArticleView/
   NoteView/NIP19Page auf IIFE-Objekt-Input umgestellt.
6. **TDZ-Crash in ArticleView** (authorName in der useHead-IIFE vor
   Deklaration) — meine eigene Runde-5-Umstellung; nur der VPS-tsc fand ihn,
   esbuild/build_project nicht. Lesson 1 erneut bestätigt.
7. **npub-Anzeigen „..."** — `user.npub` existiert auf nostrify-NUser nicht →
   `nip19.npubEncode(user.pubkey)` (Profile, BudgetAuthGuard, Settings).
8. **ZapButton-children verworfen** — SocialBar übergab Custom-Inhalt, der
   still gedroppt wurde; children-Prop ergänzt (Fallback: Standard-Rendering).
9. **useReplaceableContent Publish-Doppelfehler** — `nostr.publish` existiert
   auf NPool nicht, `nostr.event` ohne Signierung; a-Tag-Paar war flach im
   tags-Array (invalides Event). Hook letztlich gelöscht (s.u.).
10. **Places/Articles `useState(null)`** — `selectedTag.toLowerCase()` auf
    never; `useState<string | null>(null)`.

**Gelöschte Totdateien** (nie kompiliert/bzw. nirgends referenziert):
- `src/config/tagConfigs.ts`, `src/components/TagDropdown.tsx` (importierten
  eine TAG_CATEGORIES/TagOption-API, die seit dem Tag-Refaktor auf TAG_GROUPS
  nicht mehr existiert)
- `src/components/ui/chart.tsx` (shadcn-Legacy, importierte recharts — Paket
  war nie installiert)
- `src/components/ContentEditor.tsx`, `src/hooks/useReplaceableContent.ts`
  samt Route `/veroeffentlichen/modern` (POC ohne Funktion: String-Kind via
  `30000+30+dTag`, NPool.event ohne Signierung, `#handleAuth` nie verdrahtet)
  — **User-Entscheidung vom 2026-09-05**. useAboutContent (About-Seite, kind
  30078 + `#d`-Filter) ist davon NICHT betroffen.

**Konfiguration**:
- `tsconfig.json`: lib/target ES2020 → ES2022 (löst `replaceAll`, `Error.cause`)
- `@testing-library/dom` als devDependency ergänzt (deklarierter Peer von
  @testing-library/react v16 — fehlte, daher TS2305 `screen` in den Tests;
  auf dem VPS `npm i` nötig!)

**Doku**: DOKUMENTATION.md-Routenliste bereinigt; prompt.md mit
Abschluss-Banner versehen (Archiv/Lessons).

**Offen geblieben** (User-Entscheidungen / eigene Session-Themen):
1. PlaceForm markdownToHtml (prompt.md §4.1): jetzt rohes Markdown wie
   ArticleForm/NoteForm; remark-basierte Konvertierung nur falls der Editor
   HTML braucht.
2. `deploy-git/` (SSH-Key!) liegt untracked im VPS-Repo-Ordner → in
   .gitignore aufnehmen, NIEMALS committen.
3. `public/sw.js` lokal auf dem VPS modifiziert (git status) → committen,
   verwerfen oder Version bumpen. Bei „immer noch kaputt" nach Deploy zuerst
   SW-Cache ausschließen.
4. 14 Dateien >500 Zeilen (RemotionVideoBlock 945, ArticleView ~900, …) —
   Refactoring nach PLAN6-Methode, eigenes Session-Thema.
5. `components/pin/` umbenennen — nur auf ausdrücklichen User-Wunsch.

---

## Fix Berichte/Plätze: `[BILD_1]` blieb als Literaltext im Artikel stehen (2026-09-02)

**Symptom**: Bei mehreren Bildern mit Beschreibungen blieb immer wieder der
Platzhalter (z. B. `[BILD_1]`) als Literaltext im generierten Content stehen,
statt durch das echte Bild ersetzt zu werden.

**Ursache** (Nummerierungs-Kontroverse Prompt ↔ Frontend):
- Titelbilder (Upload, `url: null`) und Editor-Bilder (Blossom-URL) teilten
  sich EINE `[BILD_N]`-Nummerierungssequenz. Das Titelbild hieß
  „(Titelbild 1 – kein Platzhalter)", Editor-Bilder bekamen `[BILD_2]`,
  `[BILD_3]` …
- Die Zonen-Verteilung (`computePlacementZones`) rechnete über ALLE Bilder
  und schrieb trotzdem „[BILD_1] soll zwischen Wort X und Y stehen" –
  obwohl Bild 1 das Titelbild OHNE Platzhalter war. Widerspruch im Prompt.
- Das Modell gehorchte der Zonen-Zeile → schrieb `[BILD_1]`.
- `resolveBildPlaceholders` ersetzt nur Bilder MIT URL (nummeriert über alle
  Bilder inkl. Titelbild) → `[BILD_1]` war nie im Ersetzungs-Set → Literaltext.

**Fix**:
- `src/config/prompts/articles.js` + `place.js`: NUR Bilder mit URL kriegen
  `[BILD_1..k]` (durchgehend). Titelbilder sind Kontext ohne Nummer
  („kein Platzhalter, wird automatisch als Cover verwendet"). Zonen nur für
  URL-Bilder, mit denselben Nummern. Neue Exakt-Form-Anweisung
  („[BILD_1]. Keine Varianten wie [Bild 1], BILD 1 oder (Bild 1)") +
  Mixed-Hinweis („[BILD_1] ist das erste Editor-Bild, NICHT das Titelbild").
  Schreibstil-Blöcke (Foster Stimme/Rhythmus/REGELN/FORMATIERUNG) unangetastet.
- `server/routes/content/article.js`: `computePlacementZones` zählt nur
  Bilder mit URL (1 Zeile) – Zonen-Nummern == Platzhalter-Nummern.
- `src/pages/publish/publishUtils.ts`: filtern-vor-nummerieren (URL-Bilder
  1..k), tolerantes Matching (`[ BILD_1 ]`, `[Bild 1]`, `**[BILD_2]**`,
  `[bild-3]`), Cleanup-Pass entfernt übrige Platzhalter-Artefakte
  (auch runde Klammern) + Leerzeilen-Glättung → nie wieder Literaltext.

**Wichtig**: Fix wirkt erst nach Deploy von `ai-api` (Prompt + Route laufen
im Node-Service): Git-Pull + `systemctl restart ai-api`. Frontend-Teil
(`publishUtils.ts`) geht mit dem Web-Build.

---

## Fix Promotion/Pinterest: „KI hat kein valides JSON zurückgegeben" (2026-09-01)

**Symptom**: Pin-Text-Generierung (Template mojobus-story, Modell medium =
`anthropic/claude-sonnet-5` via OpenRouter) scheiterte zuverlässig mit
„KI hat kein valides JSON zurückgegeben", während TikTok mit demselben Modell
funktionierte (`finish_reason: stop`).

**Ursache**: `server/routes/promotion/ai.js` nutzte das veraltete Call-Muster
(kein `reasoning`-Parameter, `max_tokens: 1200`, kein finish_reason-Check).
Claude Sonnet 5 ist ein Reasoning-Modell – ohne explizites Reasoning-Budget
frisst das Thinking das Token-Budget auf, das JSON wird mid-field abgeschnitten.
Zusätzlich kappte der Fehler-Log auf 500 Zeichen (`substring(0, 500)` – beide
Log-Dumps waren exakt 500 Zeichen), die echte Fehlerstelle war unsichtbar.

**Fix** (Muster aus `ai-content.js` / `tiktok/text.js` übernommen):
- `promotion/ai.js`: `reasoning` aus `ai-models.js` mitschicken (medium/maxi:
  effort low), finish_reason + usage loggen, Timeout 60→90s, Auto-Retry mit
  2× Budget bei `finish_reason: length` oder leerem Content. Rückgabe jetzt
  `{ content, finishReason }`.
- `promotion/utils.js`: `parsePinJson` loggt die echte JSON.parse-Fehlermeldung;
  neue Reparatur-Stufe entfernt rohe Steuerzeichen (Umbrüche/Tabs) innerhalb
  von JSON-Strings (State-Machine, escape-sicher).
- `promotion/routes.js`: max_tokens 1200→4000, einmalige Regeneration bei
  unlesbarem JSON (außer bei „length", da intern bereits retryt), Fehler-Log
  auf 1500 Zeichen erweitert, Fehlermeldung unterscheidet „abgeschnitten" vs.
  „ungültiges JSON".

Deploy: Git-Pull + `systemctl restart ai-api`.

---

## Aktuelle Sitzung – Kontinuitäts-Gedächtnis + Wetter-Kontext (FEATURE-XXXX-PLAN.md, Schritt 1-6)

**Ziel**: Alles was unter `/veroeffentlichen` veröffentlicht wird (Artikel,
Plätze, Notes, Medien, Trips) wird nach dem Publish in einer eigenen
SQLite-DB (`server/data/continuity.db`, Muster `jobs.db`) erfasst und vor
der nächsten KI-Generierung als `contextLines`-Zusatzinfo eingespeist –
zusammen mit echten Wetterdaten (open-meteo, kostenlos). Kontext-Eintrag
siehe `MOJOBUS_CONTEXT.md` (Abschnitt "Kontinuitäts-Gedächtnis + Wetter").

**Schritt 1** – `server/services/continuity-store.js` (neu): DB-Fundament
(Tabellen `posts`, `post_motifs`, `post_entities`, `open_threads`) sowie
Speichern/Fsreichen/Lesen-Funktionen.

**Schritt 2** – `server/config/weather-codes.js` (neu, `WMO_CODE_DE`) +
`server/services/weather-lookup.js` (neu): open-meteo-Geocoding + Wetter
(Per Forecast/Archiv) mit Caching in `continuity.db` (`geocode_cache`,
`weather_cache`).

**Schritt 3** – `server/prompts/continuity-extraction.js` (neu) +
`server/services/generation-context.js` (neu): `getGenerationContext()`
kombiniert Orts-Historie/Motive/offene Fäden + Wetter zu einem Objekt.

**Schritt 4** – Kontext-Abruf vor Generierung in `article.js`, `note.js`,
`place.js`, `media.js`, `trip-generation-runner.js`: `continuity` wird an
`generateXPrompt(...)` übergeben (von den Prompt-Funktionen noch nicht
genutzt, JS-Destrukturierung ignoriert Unbekanntes → kein Verhaltenseffekt).

**Schritt 5** – `server/routes/content/continuity.js` (neu): `POST
/api/continuity/track` (extrahiert per Mini-Modell, speichert, antwortet
immer `{ ok: true }`). `server.js` ruft `initContinuityDatabase()` +
`initWeatherCache()` beim Start. Frontend: `src/hooks/useContinuityTracking.ts`
(neu) + `trackPublishedPost(...)`-Aufruf nach dem Erfolgs-Toast in
`ArticleForm.tsx`, `PlaceForm.tsx`, `NoteForm.tsx`, `MediaUploadForm.tsx`,
`TripPublishForm.tsx`.

**Schritt 6** – Tabu-Ausnahme (`src/config/prompts/`): `buildContinuityContextLine(continuity)`
am Ende von `lifestyles.js` (kein bestehender Export verändert) + in JEDER
der 5 Prompt-Dateien (`articles.js`, `notes.js`, `place.js`, `media.js`,
`trips.js`) je 3 minimale Ergänzungen (Import, Destrukturierung,
`contextLines`-Zeile). Kein bestehender Prompt-Text verändert.

**Bugfix (Replaceable Content)**: `deletePostChildren(postId)` (neu in
`continuity-store.js`), von `continuity.js` vor den drei `save*`-Aufrufen
ausgeführt – verhindert, dass sich beim erneuten Tracking desselben `dTag`
(Edit-Flow bei Artikel/Platz/Trip, kind 30023/30025) in `post_motifs`/
`post_entities`/`open_threads` Duplikate/veraltete Einträge ansammeln.
`posts` selbst ist unverändert via `INSERT OR REPLACE` konsistent.

**Dokumentation aktualisiert**: `MOJOBUS_CONTEXT.md` (neuer Abschnitt
Kontinuitäts-/Wetter-System + `useContinuityTracking()`-Zeile),
`docs/CONTEXT_DEPLOY.md` (Debug-Kommandos für `continuity.db`/Wetter),
`AGENTS.md` (Kontext-Tabelle). 

Alle Schritte einzeln committet.

---

## Aktuelle Sitzung – Trip-Migration auf kind:30025 (FEATURE-XXX-PLAN.md, 7 Schritte)

**Ausgangspunkt**: Trips wurden in `generate-site-data.js`,
`generate-sitemap.js`, `prerender-static.js` und `prerender-helpers.js`
fälschlich über kind:1-Teaser-Notes (`#t trip`) verarbeitet statt über
die echten kind:30025-Trip-Events (`TripPublishForm.tsx`). Folge:
ungültige naddr-Links (`kind:1` statt `kind:30025`), dünner SEO-Content
(nur Teaser-Text statt Wegpunkte/Distanz/Fotos), tote/kaputte URLs in
Sitemap und Prerendering.

**Schritt 1** – `scripts/prerender-helpers.js`: neue Helfer
`isTripEvent()`, `encodeTripNaddr()` (ohne den bei Trips falschen
`kind || 30023`-Fallback), `extractTripWaypoints()`,
`extractTripPhotos()`, `extractTripDistance()` (Haversine-Fallback,
portiert aus `useTrips.ts`).

**Schritt 2** – `scripts/prerender-entity-templates.js`:
`renderTripHtml()` nutzt `encodeTripNaddr()` statt des falschen
kind:30023-Fallbacks und zeigt jetzt echte Wegpunkte/Distanz im
SEO-Content statt nur den kurzen Teaser-Text.

**Schritt 3** – `scripts/generate-site-data.js`: `trips.json` wird aus
einem neuen kind:30025-Query-Block erzeugt (`allTripEvents`,
`metaTrips`, `stripTrip()`), statt aus kind:1-Events gefiltert per
`isTrip()` + `isMojobusKind1()`.

**Schritt 4** – `scripts/prerender-static.js`: Trip-Query läuft jetzt
gegen kind:30025 (`authors: AUTHOR_PUBKEYS`, kein `isMojobusKind1()`-
Filter mehr nötig), naddr über `encodeTripNaddr()`.

**Schritt 5** – `scripts/generate-sitemap.js`: Trip-Block aus
`buildNoteEntry()` entfernt (die Funktion ist jetzt nur noch für
kind:1 Notes/Places/Media zuständig), neuer eigenständiger
kind:30025-Query-Block mit `encodeTripNaddr()` + DE/EN-Alternates
(`findTranslationPair()`).

**Schritt 6 (Bugfix 1+2)** – Frontend:
- `src/hooks/useTrips.ts`: `fastQuery` und `fullQuery` filtern jetzt
  zusätzlich nach `authors: NOSTR_CONFIG.authorPubkeys` – vorher konnte
  theoretisch jeder Nostr-User, der auf `relay.mojobus.co` postet, auf
  `/map/trips` erscheinen.
- `src/pages/TripDetail.tsx`: `tripTitle`/`tripDesc` lesen jetzt
  `trip.title`/`trip.summary` statt des nicht existierenden Felds
  `trip.tripData.title`/`.summary` – der `<title>`-Tag zeigte vorher
  bei JEDER Trip-Seite denselben Fallback-Text "Reise — MojoBus".

**Schritt 7 (Bugfix 3)** – `src/components/SEOHead.tsx`: TypeScript-Typ
der `type`-Prop um `'trip'` ergänzt (Kommentar dokumentierte den Wert
bereits, der Typ erlaubte ihn aber nicht).

**Dokumentation aktualisiert**: `MOJOBUS_CONTEXT.md` (Modulindex
`prerender-helpers.js`, `trips.json`-Beschreibung, `useTrips()`-Zeile,
"offener Bug"-Absatz entfernt) und `docs/CONTEXT_DEPLOY.md`
("offener Bug"-Absatz entfernt) an die neue kind:30025-Trip-Logik
angepasst.

Alle 7 Schritte einzeln committet und nach jedem Schritt erfolgreich
gebaut.

---

## Aktuelle Sitzung – Fix: APK-Deploy `ERR_MODULE_NOT_FOUND @jimp/js-bmp`

**Fehler**: `node scripts/generate-icons.js` schlug auf einer
Desktop-Deploy-Maschine (`~/Mojobus-APK/mojobusco`) mit
`Cannot find package '@jimp/js-bmp'` fehl.

**Ursache**: `jimp` v1 lädt seine Bildformat-Plugins
(`@jimp/js-bmp`, `@jimp/js-png`, `@jimp/js-jpeg`, `@jimp/js-gif`,
`@jimp/js-tiff`) nur als optionale Abhängigkeit nach. Bei `npm install`
auf manchen Node-Versionen landen diese nicht zuverlässig in
`node_modules`.

**Fix**: Alle 5 Formatpakete als explizite `devDependencies` in
`package.json`/`package-lock.json` ergänzt.

**Dokumentation ergänzt**: `docs/CONTEXT_DEPLOY.md` – neuer Absatz
unter "Capacitor (Android APK)" mit Ursache + Fix + Workaround
(`rm -rf node_modules && npm install`).

---

## Aktuelle Sitzung – SEO-Audit: kind:1-Fremd-Content-Filter + Meta-Fixes

**Ausgangspunkt**: SEO-Review von `generate-site-data.js`,
`prerender-static.js`, `generate-sitemap.js`, `generate-feed.js`,
`prerender-meta.js`.

**Kritischer Bug 1 – Orte (kind:30023) fälschlich als Artikel gerendert**:
`PlaceForm.tsx` postet Orte auch als kind:30023 (Tag `type=place`), nicht
nur als kind:1. `prerender-static.js` behandelte bisher ALLE
kind:30023-Events pauschal als Artikel (`renderArticleHtml`) → Orte
bekamen falsches JSON-LD (Article statt Place, keine Geo-Daten) und
landeten in der falschen Kategorie-Liste. Gleicher Bug in
`generate-feed.js` (Orte im RSS-Feed als "Artikel"). Fix: `isPlace()`-
Filter vor dem Rendern/Feed-Eintrag angewendet.

**Kritischer Bug 2 – Dateiname-Mismatch bei kind:1-Orten**:
`prerender-static.js` erzeugte für kind:1-Orte einen Dateinamen mit
`naddr`, obwohl die kanonische URL (`renderPlaceHtml()`,
`generate-sitemap.js`) für kind:1 ein `note1...` erwartet → 404 auf dem
von Nginx gerouteten Bot-Pfad. Fix: Dateiname folgt jetzt derselben
kind-Prüfung wie die URL-Berechnung.

**Kritischer Bug 3 – Fremd-Content in Sitemap/Prerender/JSON-Dumps**:
Alle 3 Skripte behandelten JEDES kind:1-Event der Autoren-Pubkeys als
Website-Content, unabhängig davon, ob es tatsächlich über mojobus.co
veröffentlicht wurde. Autoren nutzen ihre Pubkeys auch in anderen
Nostr-Clients (Primal, Amethyst) – das erklärte die Diskrepanz zwischen
172 "Kind-1-Events" in der Sitemap und den korrekten ≤50 Einträgen in
den Frontend-Listenseiten. Fix: Neue zentrale Funktion
`isMojobusKind1()` in `prerender-helpers.js` (Kriterium: Tag
`['t','mojobus']` ODER Teaser-Note mit `a`-Tag-Verweis, `isTeaserNote()`)
– angewendet in `generate-sitemap.js::buildNoteEntry()`,
`prerender-static.js` (alle kind:1-Queries: Places-aus-Notes, Trips,
Media, Notes) und `generate-site-data.js` (trips/bilder/notes.json).

**Weitere Meta-/SEO-Fixes (`prerender-meta.js`)**:
- `og:locale` war hartcodiert `de_DE` für ALLE Seiten (auch `/en/`) →
  jetzt aus `lang` abgeleitet (`de_DE`/`en_US`).
- `<meta name="language">` war hartcodiert `de` → jetzt aus `lang`.
- robots-Meta ergänzt um `max-snippet:-1`, `max-video-preview:-1`.
- `hreflang x-default` zeigte auf sich selbst → zeigt jetzt konsistent
  auf die deutsche Version.
- RSS-Alternate-Link jetzt sprachabhängig (`feed.xml`/`feed-en.xml`).

**`generate-feed.js`**:
- Feed in DE (`feed.xml`) und EN (`feed-en.xml`) getrennt statt einem
  gemischtsprachigen Feed mit `<language>de</language>`.
- `<enclosure>` nutzt jetzt echten MIME-Type (statt immer `image/jpeg`)
  und versucht die echte Byte-Größe per HEAD-Request zu ermitteln.
- Eindeutige Fallback-GUID bei fehlgeschlagenem `naddrEncode` (vorher
  Kollision auf `/artikel` für alle Fehlerfälle).

**`generate-sitemap.js`**:
- `lastmod` jetzt bei ALLEN statischen Seiten gesetzt (vorher nur bei 2
  von 14 Einträgen).
- Korrekter `feed-en.xml`-Eintrag statt fälschlichem `/en/feed.xml`.

**`robots.txt`**: `feed-en.xml` freigegeben.

**Noch offen (dokumentiert, nicht Teil dieser Session)**: Trips laufen
in allen 3 Skripten weiterhin über kind:1-Teaser-Notes statt der echten
kind:30025-Events (`TripPublishForm.tsx`) → ungültige naddr-Links,
dünner SEO-Content. Zusätzlich 2 verwandte Frontend-Bugs entdeckt:
`TripDetail.tsx` liest ein nicht-existentes `trip.tripData`-Feld (SEO-
Titel immer "Reise" statt echtem Trip-Titel), `useTrips.ts` filtert
nicht nach `authors` (jeder Nostr-User könnte auf `/map/trips`
erscheinen). Migrationsplan mit 7 Schritten: `FEATURE-XXX-PLAN.md`
(Root-Verzeichnis) – noch nicht umgesetzt.

---

## Aktuelle Sitzung – Fix: Google-Fehler „Fehlendes XML-Tag" in Video-Sitemap

**Fehler (Search Console)**: `sitemap-videos.xml` – „Fehlendes XML-Tag",
übergeordnetes Tag `urlset`, fehlendes Tag `url`, Zeile 3.

**Ursachen (zwei Ebenen)**:
1. `scripts/generate-sitemap.js`: Wenn die Relay-Query keine Video-Events
   (kind 34235/34236) findet, erzeugte `generateVideoSitemapXml()` eine
   **leere `<urlset>`** ohne einziges `<url>` → exakt der gemeldete Fehler.
2. Live-Zustand: `/sitemap-videos.xml` lieferte die SPA-`index.html`
   (Nginx `try_files`-Fallback), weil die Datei auf dem Server fehlte.

**Fixes**:
- `generateVideoSitemapXml()`: Bei 0 Videos wird `/videos` als normaler
  `<url>`-Eintrag (ohne `video:video`) geschrieben → immer valide.
- `video:thumbnail_loc` ist Google-Pflicht → Fallback `og-image.jpg`,
  wenn das Event kein `image`-Tag hat (vorher wurde das Tag weggelassen).
- `video:description` (Pflicht, nicht-leer) → Fallback auf Titel.
- Neu: `public/sitemap-videos.xml` als statische Fallback-Datei im Repo →
  jeder Deploy liefert valides XML, der Cron überschreibt mit der
  Vollversion. Verhindert auch den HTML-Fallback-Folgefehler.
- `docs/CONTEXT_DEPLOY.md`: Sitemap-Fakten ergänzt.

**Nebenbefund (nicht geändert, nur dokumentiert)**: Die live
`sitemap.xml` ist die statische Repo-Version (12 URLs), nicht die
Cron-Version → Cron-Lauf bzw. Deploy-Reihenfolge auf dem VPS prüfen.

---

## Aktuelle Sitzung – Performance: Vendor-Chunks aufgelöst, TBT-Mikrofixes, Async-CSS-Experiment (revertiert)

**Chunk-Umbau (vite.config.ts, `699f8f6`):**
- `radix-vendor`-Regel aus `manualChunks` entfernt. Der erzwungene Monolith (188 kB) musste komplett eager evaluiert werden, weil der Header `dropdown-menu`/`collapsible` importiert (Lighthouse: ~39 KiB ungenutztes JS beim Start). Rollup splittet Radix jetzt automatisch per Route.
- `@getalby/sdk` + `webln` aus `nostr-vendor` entfernt (nostr-vendor 228,6 → 179,8 kB). SDK wird in `useNWC.ts` jetzt via `await import('@getalby/sdk')` an den 2 Nutzungsstellen (`addConnection`, `sendPayment`) lazy geladen; `LN` nur noch als `import type`.
- `ngeohash`/`dijkstrajs` aus Config entfernt (tote Deps, kein Import im Code).
- `LoginDialog`/`SignupDialog` in `LoginArea.tsx` via `React.lazy` + `Suspense` (Mounted-State-Pattern, Close-Animation bleibt). Achtung Fallstrick: `AccountSwitcher`-Callback muss ebenfalls den Mounted-State setzen.
- Effekt: Eager JS ~899 → ~799 kB raw. TBT-Messung nur −29 ms (460 → 431 ms) – weniger als erhofft, weil das eager-Radix in den `index`-Chunk umzog (228 → 365 kB) statt zu verschwinden und react/nostr-vendor die Evaluierungszeit dominieren.

**Async-CSS-Experiment (`3e280ce`) + Revert (`aee4539`) – LEKTION:**
- Haupt-CSS via Vite-Plugin (`async-css`, preload+onload-Pattern) non-blocking gemacht + großes Critical-CSS inline in index.html (1:1 aus deployed CSS extrahiert).
- Ergebnis: **schlechter** (FCP 1,76 → 2,17 s, TBT 431 → 664 ms) → komplett revertiert.
- Erkenntnis: FCP/LCP dieser SPA ist **JS-gated** (HTML 400 ms → JS-Download ~1 s → JS-Eval ~1 s → React-Render). Das CSS (470 ms) war nie auf dem kritischen Pfad – Lighthouse-„Render-blocking"-Ersparnis gilt für HTML-gerenderte Seiten, nicht für SPAs mit leerem `#root`. Der rel-Swap triggerte zusätzlich Full-Page-Recalc mitten in der Hydration.
- **Fazit für die Zukunft: Keine CSS-Optimierungen für FCP bei diesem Setup. Einziger verbleibender großer FCP/LCP-Hebel wäre statisch gerenderter Hero-HTML in index.html (Prerender).**

**TBT-Mikrofixes (`0612ddb`):**
- `NostrProvider.tsx`: `queryClient.resetQueries()` wird beim initialen Mount übersprungen (`isInitialMount`-Ref). Bisher: Doppel-Fetches aller JSON-Dumps + Re-Render-Sturm bei jedem App-Start. Bei echtem Config-Wechsel (Login/Logout) bleibt der Reset aktiv.
- `Home.tsx`: `contentItems`-Aufbau + Sortierung in `useMemo` gekapselt (vorher Vollberechnung mit `extractArticleMetadata`/Regex/Sortierung bei jedem der ~5–6 Renders während des Ladens).

**Verbleibende offene Hebel (dokumentiert):** `content-visibility` für Below-Fold-Sections, Logo-WebP, Prerender-Hero (großer FCP-Hebel), `/data/*.json`-Dumps verschlanken (Verdacht für Teile der 560 ms „Unattributable" im Lighthouse-Report).

---

## Aktuelle Sitzung – Bilder aus Nostr-Content responsive & lazy laden

- `src/pages/Notes.tsx`: Note-Bilder nutzen jetzt `getGalleryThumbnailUrl()` + `decoding="async"` statt Roh-URLs.
- `src/components/NoteContent.tsx`: Bild-URLs in Markdown/Notes werden jetzt als optimierte `<img>` mit `srcSet`, `sizes`, `loading="lazy"` und `decoding="async"` gerendert. `hideImageLinks` bleibt funktional.
- `src/pages/ImageDetail.tsx`: Avatar-Thumb und Vollbild-Ansicht mit `decoding="async"` ergänzt, Vollbild-`sizes` auf `100vw` korrigiert.
- `src/components/TripPublishForm.tsx`: Keine Änderung nötig – alle dortigen `<img>` zeigen lokale `station.preview`-Blob-URLs, keine Nostr-Content-Bilder.
- Build erfolgreich.

---

## Aktuelle Sitzung – Konsistente Longform-Teaser

- Neue zentrale Konfiguration `src/config/longformTeaser.ts` für Teaser-Regeln.
- Neue Utility `src/lib/createLongformTeaser.ts` erzeugt konsistente Kind-1-Teaser für Longform-Inhalte.
- Struktur: Titel (Normalschrift) → Bild-URL → Summary → canonical URL → `nostr:{naddr}`.
- Tags: `a`-Referenz, `r`-Tag, `imeta` für Bild/Video, thematische `t`-Tags, Länder-Tag.
- `PlaceForm.tsx`: Plätze (`/plaetze`) posten jetzt optional einen Teaser-Note (Kind 1) ins Nostr-Netzwerk.
- `ArticleForm.tsx`: Berichte posten den Teaser jetzt automatisch, keine manuelle Bestätigung mehr nötig.
- `TripPublishForm.tsx`: Trips posten den Teaser jetzt automatisch, Inline-Logik durch Utility ersetzt.
- Checkbox „Teaser-Note veröffentlichen" (default aktiv) in allen drei Publish-Formularen.
- `VideoPromotion.tsx`: TikTok-/Video-Export nutzt jetzt ebenfalls `createLongformTeaser` für den Kind-1-Feed-Post.
- `createLongformTeaser` erweitert um `video`-Typ, `videoDuration` und `videoDimensions` für vollständige Video-Metadaten.
- Build erfolgreich.

---

## 29.07.2026 – Video-SEO & Detailseiten

- `/videos` in `public/sitemap.xml` und `robots.txt` aufgenommen.
- Neue Route `/video/:naddr` mit Detailseite `src/pages/VideoDetail.tsx`.
- Einzelne Videos bekommen canonical URL `/video/{naddr}` (`src/lib/canonicalUrl.ts`).
- Titel im Video-Feed verlinkt auf die Detailseite.
- `VideoEditDialog` nach `src/components/video/VideoEditDialog.tsx` ausgelagert (wiederverwendbar für Feed + Detail).
- Detailseite mit Open Graph (`video.other`), JSON-LD `VideoObject`, Bearbeiten/Löschen für Autoren.
- `scripts/generate-sitemap.js`: Abfrage von kind 34235/34236, Erzeugung von `/video/{naddr}` URLs in `sitemap.xml`.
- Neue separate `sitemap-videos.xml` mit Google Video-Sitemap Format (Thumbnail, Titel, Dauer, Veröffentlichungsdatum).

---

## 16.06.2026

- AGENTS.md: MojoBus-Header ergänzt, Verweis auf MOJOBUS_CONTEXT.md
- Claude via OpenRouter: `api.anthropic.com` → `openrouter.ai/api/v1/chat/completions`, Modell `~anthropic/claude-sonnet-latest`, Key `OPENROUTER_API_KEY`
- Fix /bilder Filter: `liveFilter` auf `kinds: [1]` reduziert, kind:30023 ausgeschlossen
- Entfernt: `.ttf` Font-Dateien (189+178+194 KB) – GTmetrix Score 50→A

## 17.06.2026

- Fix: `/bilder` + `/notes` Filter-Chaos (297→60 Events, unsichtbare Bilder, falsche transformEvent)
- `generate-site-data.js`: Erste Bild-URL aus vollem Content als `['image', url]` Tag gespeichert
- `extractImages()` liest primär aus Tags: `image` > `imeta` > `r` > Content-Fallback
- Commits: b99ca17, 20238d7, 122ace5

## Juni 2026 – TikTok Promotion System

System-Übersicht → `MOJOBUS_CONTEXT.md` Abschnitt "TikTok System"

### 21.06.2026
- Piper TTS → Edge TTS ersetzt (node-edge-tts@1.2.10, Seraphina ⭐ Standard)
- KI-Modell Switcher (Llama 4 ↔ Claude)
- Voiceover Volume Slider (0.00–1.50)
- CTA-Endkarte: PNG-Logo + Bus 25% größer
- Vignette entfernt (war Ursache für dunkle Ränder)
- Caption-Schrift 50% vergrößert
- Multi-Select ContentSelector (1-3 Artikel)
- Defaults: Claude, Speed 1.0, Musik -25%, Full-Line Captions
- About-Seite neu gestaltet
- Commits: 7d2b696, f008dbc, bb599b4, df18a7c, 87625e4, 4f58ad4, 74b2327, 0a2cdff

### 25.06.2026
- ffprobe-Fix: `execFileAsync = promisify(execFile)` fehlte (Commits: 548d011, 2ae8e94)
- RouteMap-Sync-Fix: 5 Bugs behoben, slide-genaue MP3s, `calculateDuration()` + `showRouteMap`
- +1s Stille nach Voiceover-Segment (Commit: 57f904c)
- TikTok-Prompt ausgelagert nach `src/config/prompts/tiktok.js`
- ffmpeg/ffprobe Pfad: `/usr/local/bin/` (CentminMod-Symlinks)

### 26.06.2026 (Vormittag)
- TikTok Prompt-System komplett überarbeitet: 5 Hook-Mechaniken, voiceoverMode, platform-Parameter, thumbnail-Feld
- Bridge aus Voiceover entfernt (Werbejingle-Sound)
- Voiceover-Sync: slide-genaue MP3s via ffprobe
- Hook 5s → 5s; HookDimOverlay 55%; hookCaption = location statt hookText
- imageContexts: 1 Eintrag pro Bild (statt pro Artikel)
- Commits: 02ffc6b, ece8ace, af9fe37, 7271bbc, d948e27

### 26.06.2026 (Abend)
- Caption Safe Zone per Plattform (TikTok 20%, Reels 25%, YouTube 18%)
- Pill-Hintergrund: rgba(0,0,0,0.28) + blur(4px)
- Dual-Event Publishing: kind 34236 + kind 1 für Feed-Clients
- JSON-Dump `/data/videos.json` + Prerender + Hybrid-Hook
- Commits: aac4452, 6875397, 31f2f2b

### 28.06.2026 – Capacitor-Kompatibilität
- Root Cause: `file:///android_asset/` → relative URLs werden zu `file:///api/`
- Fix: `getApiBaseUrl()` + `getDataBaseUrl()` – bei Capacitor absolute URLs
- Alle 10 API-Calls in TikTokPromotion.tsx korrigiert
- Videos.tsx: `isCapacitorNative()` + `inView` initial true
- Musik-Vorschau Play-Button (useRef HTMLAudioElement, absolute URL `/server/music/`)
- Commits: c190141, 03ae76f, 1f35509, 663690c, 2b3a65c

### 29.06.2026 – Revert auf 87758dc
- Hook-Score/Bild-Empfehlung/Hook-Banner komplett rückgängig (d4c3ae6 → 87758dc)
- Neu eingebracht: Musik fadeInSec 0.3s (Commit: 894ebe1)
- Hybrid-Prompt: Bild-Detail als Anker + Innenleben als Stimme (Commit: 1000d81)
- ContentSelector: Medien als Default (Commit: 51c562c)

### Juli 2026 – Prompt-Feinschliff + Retention-Template
- Paket A (tiktok.js): Fragment-Splitter-Bug, bodyMaxChars, Floskel-Blacklist, Hook↔Bild-1, Thumbnail≠Hook, Foster-Rhythmus dynamisch, Multi-Source-Bilder, Voiceover-Anglizismen
- Paket B (Remotion): HOOK_SECONDS plattformabhängig (TikTok 3s, Reels 4s, YouTube 5s), HookTitle Spring, HookDimOverlay 0.40, Hook-Emoji aus
- Paket C: Retention-Template (PAYOFF + LOOP + KÖDER)
- Leere-Caption-Pipeline sync-sicher

### 03.07.2026 – Hotfixes
- Claude Reasoning-Modell: max_tokens 4096→16384, reasoning effort:low, timeout 45s→90s, Groq-Fallback
- Fix: Bild-Text-Zuordnung (flatten→split→slice Bug, positions-erhaltende Bereinigung)
- tiktok.js: BILD-ANKER-PFLICHT, Selbstcheck neu sortiert, "Gehe Bild für Bild"
- UI: Voiceover-Toggle in Schritt 2

### TikTok-Watchtime-Update (tiktok.js)
- Hook-Limits: TikTok 55→40, Reels 70→55, YouTube 90→80 Zeichen
- bodyLines[0] = zweiter Hook
- Fremden-Test als Pflicht-Block
- Köder für alle Templates (ab 5 Bildern, buildWatchtimeRules())
- Soft-Loop nur TikTok
- 6. Hook-Mechanik: FEHLER/PREIS-HOOK
- Blacklist erweitert
- Selbstcheck neu sortiert (10 Punkte)

### hookAlternatives (A/B-Hook-Auswahl)
- KI liefert 3 Hooks mit 3 verschiedenen Mechaniken
- server.js: Deduplizierung + Bereinigung
- TikTokPromotion.tsx: klickbare Hook-Buttons (★ = KI-Favorit)

### RouteMap-Fix: letzter Ort schlecht sichtbar
- Label-Fade: Ziel bei `coordProgress=1.0` blieb bei 33% Opacity hängen
- Ziel-Label unter dem Punkt (statt darüber, vom Bus-Marker verdeckt)
- Puls-Ring sichtbar ab 90% der Karten-Slide-Dauer
- Label größer + bold + Akzent-Border

### Cinematic Effects (6 neue Effekte)
- `server/remotion/components/CinematicEffects.tsx` (NEU)
- ZoomPunch, WhipPan, FlashCut, LightLeak, CinematicLetterbox, MatchCutZoom
- Plattform-Matrix: TikTok/Reels/YouTube je andere Effekt-Kombination
- Prop `cinematicEffects` (default true) – false = alle Effekte aus
- Deploy: `bash deploy-main.sh --force` + `systemctl restart ai-api` + Bundle-Invalidate

### RouteMap: Echte Route aus GPS-Daten
- `src/lib/routeFromGps.ts` (NEU)
- GPS-Extraktion aus `gps_lat`/`gps_lon`-Tags, Dedupe < 2 km, max 6 Stationen
- Reverse-Geocoding via Nominatim (gecacht, 1.1s Rate-Limit)
- GPS→Prozent: Haversine, cos(lat)-Korrektur, 9:16-Aspect
- UI: grün "Echte Route: N Stationen" / amber "Demo-Route"
- Frontend-only (server/remotion unverändert, routeCoords floss bereits durch)

### 26.07.2026 – Refactoring-Plan Schritt 35 + Start-Fehler behoben
- `server/remotion/MojoBusVideo.tsx` verkleinert (< 500 Zeilen)
  - Gemeinsame Schichten verbleiben in `MojoBusVideo.tsx`
  - Shorts-spezifische Layer ausgelagert nach `server/remotion/flows/ShortsLayer.tsx`
  - Longform-spezifische Layer ausgelagert nach `server/remotion/flows/LongformLayer.tsx`
- `server/remotion/render/` in Module aufgeteilt (`core.js`, `thumbnail.js`, `utils.js`, `index.js`)
- Bugfix Import-Pfade: `server/routes/content/*.js`, `server/routes/promotion/routes.js`, `server/routes/video/*.js` verwendeten falsche `../`-Pfade zu `src/`, `utils/`, `services/`, `config/`, `remotion/`
- Bugfix `server/routes/video/transcode.js`: fehlender `execFile`-Import ergänzt
- Bugfix doppelte Exports entfernt in `server/remotion/render/core.js`, `thumbnail.js`, `utils.js`
- Deploy notwendig: `bash deploy-main.sh --force` + `systemctl restart ai-api` + Bundle-Invalidate

---

## Performance-Optimierungen (Juni 2026)

| Maßnahme | Wirkung |
|----------|---------|
| Skeleton-Grids statt LoadingSpinner | CLS 0.4 → ~0 |
| font-display: optional | Kein CLS durch Font-Swap |
| Critical CSS inline | LCP 2.1s → ~1.2s |
| Logo preload fetchpriority=high | LCP schneller |
| aspect-[3/4] für ImageCards | CLS-freies Bildlayout |
| Nur 3 Font-Gewichte | 149KB → 95KB |
| GTmetrix Score | 58% → A (90/100) |

### Listenseiten-Performance (Runde 2)
- Hybrid-Ansatz: JSON-Dump sofort + Relay-Live im Hintergrund
- SW v19+: staleWhileRevalidate für `/data/`, NetworkError-Fix
- `usePreloadedData`: Promise.all parallel
- Slim-JSON ohne content: articles.json ~80% kleiner
- `/notes`, `/bilder`, `/plaetze`: 3–5s → ~200ms

### Prerender-Cache-System
- `scripts/prerender-static.js`: HTML mit NIP-19 Dateinamen (Cron 6:00)
- Bot-Weiterleitung: `/{naddr}` → `/prerender/{naddr}.html`
- SW Cache-First für `/prerender/`
