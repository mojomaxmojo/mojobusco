# SECURITY-AUDIT MojoBus (mojobusco) — Phase 0

Datum: Audit-Run via Shakespeare, **read-only** (keine Dateien geändert, kein Commit, kein Push).

---

## 1. Befunde

| # | Befund | Schwere | Datei:Zeile | Status |
|---|--------|---------|-------------|--------|
| F1 | **nip04-DM-Verschlüsselung** (deprecated, AES-CBC ohne MAC). Fallback auf nip44 vorhanden, aber nip04 wird bevorzugt, wenn der Signer es anbietet | hoch | `src/hooks/useSendContactDM.ts:75-77` | Fix nötig (Phase 1: nip44 zuerst) |
| F2 | **nsec-Login** speichert Secret via `@nostrify/react` NLogin im **localStorage** (`storageKey='nostr:login'`) — LoginDialog/SignupDialog akzeptieren direkte nsec-Eingabe | hoch | `src/App.tsx:56`, `src/components/auth/LoginDialog.tsx:91`, `src/components/auth/SignupDialog.tsx:117` | Kategorie B → Migration auf NIP-07/NIP-46 empfohlen |
| F3 | **Rewrite-Skript publiziert Events mit echten Autoren-nsecs** aus ENV (`NOSTR_NSEC*`). Das sind die **Haupt-Identitäten** (Autoren) — Restmengenrisiko bei Leak in Shell-History/Logs | hoch | `scripts/rewrite-article-links.js:429-460,480,578`, `scripts/build-article-decisions.js:51` | Kategorie B → eigener Publisher-Key nötig |
| F4 | `docs/PHASE2_ARTIKEL_LINK_REWRITE.md:58` dokumentiert den nsec-ENV-Aufruf (Platzhalter `nsec1(Max)`, kein echter Key, aber Anleitung trägt Secret-Eingabe in Shell-History) | niedrig | `docs/PHASE2_ARTIKEL_LINK_REWRITE.md:58` | Doku-Hinweis ergänzen |
| F5 | `Math.random()` erzeugt **IDs/Upload-Keys** (`id: Math.random().toString(36)…`). Kein Krypto-Kontext, aber vorhersagbare IDs für Upload-Jobs | niedrig | `src/components/CreateVideoDialog.tsx:123`, `src/components/tripPublishForm/useTripUpload.ts:51`, `src/config/tiktokUpload.ts:41`, `src/pages/publish/MediaUploadForm.tsx:373,492`, `server/routes/content/trip.js:32` | Optional fixen (crypto.randomUUID) |
| F6 | `.gitignore` deckt **nicht** ab: `*.keystore`, `*.jks`, `*.p12`, `*.pem`, `*.rsi`. (`.env*` ist korrekt abgedeckt, `local.properties` auch) | mittel | `.gitignore` | Ergänzen |
| F7 | **GSC Private Key** im Klartext in systemd-Env-Datei auf dem VPS (nur aus Repo nicht sichtbar, `.env.example` leer). Korrekt via `process.env`, niemals im Bundle | info | `server/services/gsc-client.js:26-27,173-174` | OK, Server-seitig prüfen |
| F8 | `server/ai-api` API-Keys (ANTHROPIC/OPENROUTER/XAI) nur via `process.env` — korrekt, kein Klartext im Repo. Env-Datei liegt **nicht** im Repo | info | `server/server.js:239-241,274-276` | OK, Server-seitig prüfen |
| F9 | ~~`npm audit` konnte in dieser Umgebung nicht laufen~~ **Abgeschlossen (VPS 2026-11/12):** `npm audit --omit=dev` → 15 Meldungen. **Behoben:** `cross-spawn` 7.0.6 → **7.1.2** (critical, Windows-only — lock-bump, Commit in deploy-repo). **Akzeptierte Rest-Risiken:** (a) `katex` (prototype pollution, via @milkdown/remark-math-Kette) — Fix nur via `audit fix --force` mit **breaking** milkdown-Downgrade auf 7.6.1 → separates Upgrade-Fenster; (b) `zod` <4.6.6 (memory exhaustion, via @nostrify) — **kein Fix verfügbar**, nostrify-Upstream muss ziehen; (c) `ws` < fix (via @remotion dev-Kette) — löst sich beim nächsten Remotion-Update. Dev-Only-Ketten (vitest/tinypool RCE, postcss-selector-parser, elliptic) betreffen Produktionsbundle nicht | niedrig | `package-lock.json` | teilweise geschlossen, Rest dokumentiert-akzeptiert |
| F10 | ~~Git-Historie-Scan konnte nicht laufen~~ **Abgeschlossen (VPS 2026-11):** `git log --all -S "nsec1"` → 11 Commits (alle Code/Doku-Platzhalter); Full-Key-Regex-Scan (`nsec1[a-zA-Z0-9]{58}`) über alle betroffenen Commits → **0 Treffer**. Kategorie B bestätigt, **keine Rotation nötig** | geschlossen | – | ✅ erledigt |
| F11 | Krypto-Abhängigkeiten (@noble/curves, @noble/hashes, @noble/ciphers) teilweise in **alten Versionen** im Lock (1.2.0 / 1.3.1 neben 2.x) | niedrig | `package-lock.json` | Bereinigung bei nächstem Update |
| F12 | `assumed-token`: `VITE_ASSISTANT_TOKEN` ist deprecated & leer (`.env.production` nur Kommentar) — kein aktives Secret im Frontend | info | `.env.production:10` | OK |
| F13 | Kein `obtainium.json` im Repo gefunden — Update-Quelle für APK nicht aus Repo prüfbar | info | – | Manuell klären |

**Kein Befund**: keine echten Secrets (nsec/API-Key/Private Key) im Quellcode, in `public/`, in `.env.*`, im Bundle (`dist/` enthält nur Regex-/Validator-Literale), in Gradle-Dateien oder in `android/`.

---

## 2. Signer-Architektur (0.2)

| Fundstelle | Datei:Zeile | Key-Quelle |
|------------|-------------|-----------|
| `NostrLoginProvider storageKey='nostr:login'` | `src/App.tsx:56` | Login-Session (localStorage) |
| Login-Typen: nsec / bunker (NIP-46) / extension (NIP-07) | `src/hooks/useCurrentUser.ts:14-19`, `src/hooks/useLoginActions.ts:11-24` | User-Input / Extension / Bunker |
| `login.nsec(key)` | `src/components/auth/LoginDialog.tsx:91` | **User-Input** (Roh-nsec im State + localStorage) |
| `generateSecretKey()` beim Signup | `src/components/auth/SignupDialog.tsx:53` | neu generiert → als Login gespeichert |
| NIP-98 authedFetch-Bridge | `src/App.tsx:58-59` | nutzt aktiven Signer (OK) |
| DM-Verschlüsselung nip04→nip44 | `src/hooks/useSendContactDM.ts:73-79` | aktiver Signer |

Anmerkung: `node_modules` ist in dieser Umgebung nicht installiert; die @nostrify-Exporte (NLogin, NUser) sind laut package-lock (JSR `nostrify__react@^0.2.8`) konsistent mit dem verwendeten API — Verifikation im echten Build nachholen.

## 3. Automatisiertes Publizieren (0.3)

- `scripts/rewrite-article-links.js` / `build-article-decisions.js`: Publizieren mit **NOSTR_NSEC-ENV** → signiert mit den **Haupt-Autoren-Identitäten** (Befund F3).
- `server/ai-api`: publiziert **keine** Nostr-Events direkt (nur Content-Generierung; GSC via Service-Account-JWT aus ENV).

## 4. Krypto-Code (0.4)

- `Math.random()` nur in ID/Anim-Kontexten (F5), **kein** Nonce-/KDF-Kontext.
- `crypto.subtle` / eigene KDF: **nicht gefunden** ✅
- nip04: ja, in `useSendContactDM.ts` (F1).
- `JSON.parse(localStorage …)`: nur UI-Prefs (Collapse, Pins, Translate-Checkbox, LUD-Cache) — **keine** Keys werden zurückgelesen; Keys liegen unter `nostr:login` (F2).

## 5. Auslieferungs-Hygiene (0.5)

- `.gitignore`: `.env*` ✅, `local.properties` ✅, `dist/` ✅ — fehlen: `*.keystore|*.jks|*.p12|*.pem|*.rsi` (F6).
- `public/`: nur Icons, Fonts, Manifest, SW, `data/` (destinations.json, contentplans), robots, og-image, IndexNow-Verify-Datei (`f4a9c2e17b8d3a65c0e94f21d7b58a03.txt` = nur Verifikations-Token-Dateiname) ✅
- `capacitor.config.ts`: keine `server.url`, kein Debug ✅
- `android/`: kein Keystore/JKS/Passwort im Repo ✅
- `package-lock.json`: committed ✅
- Krypto-Abhängigkeiten: @noble/* gepflegt (schnelle Updates upstream), aber im Lock veraltete Zweigversionen (F11).

## 6. nsec-Lage → Kategorie

**B — Secret in Browser-Storage / Shell-ENV, nicht ausgeliefert** — mit wichtiger Abschwächung:

- **Betriebsbestätigung (User, Audit-Tag):** Autoren loggen sich in der Produktion **mit NIP-07-Extension** ein. Es existieren daher keine aktiven nsec-Logins auf den Hauptkeys → der localStorage-Pfad (F2) ist ein **strukturelles Risiko, aber aktuell nicht besetzt**.
- Der `nostr:login`-localStorage-Eintrag entsteht nur bei nsec-Eingabe oder Signup — beide Pfade werden in Produktion nicht genutzt.
- Rewrite-Skripte setzen nsecs als ENV voraus (F3) — nicht im Repo, aber unsichere Praxis.
- → **Keine Rotation nötig.** Empfehlung: nsec-Feld im LoginUI entwerten/warnen (prophylaktisch), damit zukünftige Fehlbedienung nicht stillschweigend einen Klartext-Key erzeugt. Wenn der Git-Historie-Scan (F10) später ein nsec findet → Kategorie D (dann Rotation).

## 7. Nicht aus diesem Repo prüfbar (Mensch) — Stand 2026-11

**Abgeschlossen (VPS, verifiziert):**
- ✅ Port 3002 lauscht nur auf `127.0.0.1` (ss -tlnp)
- ✅ TLS: TLSv1.0 auf allen 4 Hosts abgelehnt (check-tls.sh 16/16 PASS; CentminMod
  global via `/usr/local/nginx/conf/ssl_include.conf`, dort `TLSv1.2 TLSv1.3`)
- ✅ HSTS auf allen 4 Hosts (www.co + .org nachgepatcht, `includeSubDomains`)
- ✅ ACME: acme.sh v3.1.7 (CentminMod), Zertifikate 80 Tage (.co) / 47 Tage (.org) Restlaufzeit
- ✅ **Post-Quantum TLS (2026-12-03 verifiziert):** nginx 1.31.10 / OpenSSL 3.5.9 —
  `s_client -groups X25519MLKEM768`-Handshake gelingt (TLS_AES_256_GCM_SHA384),
  klassischer X25519-Fallback ebenfalls. PQ-Hybrid (ML-KEM-768, NIST FIPS 203)
  läuft per **OpenSSL-Default-Gruppenliste** (kein `ssl_ecdh_curve`/`ssl_conf_command`
  in den Configs) → **keine Config-Änderung nötig**.
  ⚠️ Regel: PQ-Gruppen nicht per Config einschränken — OpenSSL-Default übernehmen.

**Noch offen (Mensch):**
- VPS: Dateirechte der systemd-Env-Dateien (`ai-api.env`, GSC-Key); systemd-Härtung
  (deploy/systemd-Referenz-Unit)
- DNS: CAA/DNSSEC/SPF-DMARC für mojobus.co und .org
- APK: Keystore-Sicherheit, Signatur, Obtainium-Update-Quelle
- Backup: 3-2-1 (Borg) einrichten + erster Restore-Test
- F3: eigener Publisher-Key für rewrite-Skripte
- TLS: Zertifikatsablauf, TLS-Versionen, HSTS-Header live
- DNS: DNSSEC/CAA-Records, Subdomain-Takeover-Risiken
- APK: Keystore-Sicherheit, Signatur, Obtainium-Update-Quelle
- Git-Remote: Branch-Schutz, History-Scan auf echtem Git
- Relay-/NIP-46-Bunker-Server-Sicherheit

## 8. Empfohlene Reihenfolge (Aufwand)

1. **F6** `.gitignore` ergänzen — 5 min
2. **F1** nip04 → nip44-Priorität umdrehen — 15 min
3. **F2** nsec-Login durch NIP-07/46-Migration ersetzen (UI-Hinweis) — 60–120 min
4. **F3** eigener Publisher-Key für Rewrite-Skripte (ENV-seitig, Phase 1/2) — 30 min
5. **F5** IDs auf `crypto.randomUUID()` — 15 min
6. ~~**F9/F10** npm audit + History-Scan~~ — ✅ erledigt (VPS, siehe Tabelle)
7. ~~Phase 2 (nginx/systemd/Doku-Artefakte)~~ — ✅ erledigt (e893a80; TLS/HSTS live fixiert 2026-11, 16/16 PASS)

---
**STOPP — Phase 0 abgeschlossen. Warte auf Freigabe für Phase 1.**
