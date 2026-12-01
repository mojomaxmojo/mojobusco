# NICHT AUSGEFÜHRT — manuell prüfen und anpassen

# INCIDENT-RUNBOOK MojoBus

Security-Audit Phase 2, Artefakt 7. Notfall-Anleitungen für die Fälle, die
keinen Experimentier-Laufraum vertragen. Ruhe bewahren, in dieser Reihenfolge.

Referenzen: SECURITY-AUDIT.md (Befunde F1–F13, nsec-Lage Kategorie B),
docs/BACKUP.md, docs/TOR-ONION.md, AGENTS.md (Regeln/Tabus).

---

## 1. nsec-Leak (Secret Key einer Nostr-Identität kompromittiert)

**Wichtig:** Sicherheitshierarchie laut Audit: Republish-Skripte
(`scripts/rewrite-article-links.js`) nutzen die Haupt-Autoren-nsecs — Leaks
durch Shell-History/Logs sind möglich (F3/F4).

### Vorgehen

1. **Drehkreuz klären:** Von wo leakt der nsec? (Shell-History? Log-Datei?
   Screenshot? Doku? localStorage?)
2. **Am Leak-Ort dämpfen, noch nichts aus dem Repo löschen:**
   - Shell-History: `history -c && rm -f ~/.bash_history` (Audit verbietet
     History-Rewrite des GIT-Repos — lokale Shell-History ist ok)
   - Offen im Nostr-Netzwerk gepostet? → sofort weiter zu Schritt 3.
   - Nur lokal (Datei, Log, Shell) geleakt → rotieren trotzdem.
3. **Rotation (nur der Mensch, nicht der Agent):**
   - Neuen Key erzeugen in einem sauberen Client (Amethyst/nos2x) —
     **kein** KI-/CI-System mit der Neuerzeugung beauftragen.
   - Aktive Sessions/Logins mit altem Key invalidieren wo möglich
     (Bunker: Einträge kicken, Extension: nichts zu tun).
4. **Identitätssignale:** Profil (kind 0) mit neuem Key republishen und
   im alten Profil-Event (falls steuerbar) auf Rotation hinweisen.
5. **Cachier/Verweise reparieren:** `src/config/authors.json` +
   `src/config/relays.ts` Autoren-Pubkeys → wenn PUBKEY rotiert wird
   (NPUB ändert sich!), alle konfigurierbaren Stellen + noindex.
6. **Post-mortem:** Leak-Quelle, wann/wo, verlorene Zeit — Absatz in
   MOJOBUS_CHANGELOG.md; Ursachen für F3-Fix heranziehen.

**Rotationsentscheidung:** Wenn LEAK nur in Shell-History/lokalem Log und
keine Indizien für fremden Zugriff: Rotation trotzdem durchführen —
Geschwindigkeit > Perfektion.

## 2. VPS-Kompromittierung (unbekannter Zugriff auf Root/ai-api)

1. **Kompromittierungshypothese verifizieren:** `last -a`, `journalctl -u ssh`,
   offene Ports `ss -tlnp`, crontabs (`crontab -l` aller User,
   `ls /etc/cron*`), `/tmp` auf Fremd-Binaries.
2. **ai-api stoppen** (kein weiterer Datenabfluss):
   `sudo systemctl stop ai-api` — seiten-effekte ok, Notfall.
3. **Firewall-Drossel:** nur SSH von Bekannter IP, 3002 bleibt 127.0.0.1
   (produktiv verifizieren: `ss -tlnp | grep 3002`).
4. **NICHT direkt nsec-Dinge über den kompromittierten VPS erledigen** —
   alle Key-Operationen von einem sauberen Gerät.
5. **Restore statt-Reparatur:** Falls kein klarer Eindringweg ermittelbar:
   VPS neu aufsetzen + Restore laut BACKUP.md. ai-api.env → ALLE API-Keys
   rotieren (ANTHROPIC / OPENROUTER / XAI / GSC Service-Account / IndexNow).
6. **Aus Repos entfernen:** wie SECURITY-AUDIT.md F10/History — kein
   History-Rewrite als Automatik; der Mensch entscheidet über Rewrite.

## 3. TLS-Ausfall (Zertifikat abgelaufen / nicht erneuerbar)

1. **Status verifizieren:** `bash deploy/scripts/check-tls.sh` (Ausgabe
   dokumentieren).
2. **Erneuern:** `certbot renew --dry-run` (Analyse) → `certbot renew`;
   bei CentminMod ggf. acme.sh — laut CONTEXT_DEPLOY.md verifizieren.
3. **Bei HTTP-01-Fehlschlag:** `.well-known/acme-challenge` erreichbar?
   nginx-Config geändert? (Deploy-main.sh könnte Pfad überschrieben haben)
4. **Selbst-signiert als Brücke (max. 24h):** bringt Browser-Warnung —
   besser Cloudflare-Proxy kurzfristig vorübergehend aktivieren.
5. **Wenn Garage:** Change-Absatz in MOJOBUS_CHANGELOG.md,
   in check-tls.sh Cron einplanen (wöchentlich) — um Wiederholung zu
   verhindern.

## 4. Relay-Ausfall (wss://relay.mojobus.co weg oder hängt)

1. **Ist es das Relay oder die Nutzerseite?** `wscat`/Browser-Test direkt
   gegen das Relay; parallel `dig relay.mojobus.co` (DNS!)
2. **Migrierter Content ist nicht weg:** Artikel/Notes leben auf anderen
   Relays (Spiegel). Prüfen: nos.lol, relay.damus.io, nostr.wine,
   cache.clearnet.one — naddr dort händisch öffnen.
3. **ai-api-KI-Routen** laufen weiter (kein Relay nötig).
4. **Fehlerbild im Frontend:** `relays.ts` Read-/Write-Config prüfen —
   wenn `relay.mojobus.co` als WRITE-Relay fehlt, kann NICHTS publiziert
   werden. Temporär ein zweites Write-Relay aktivieren.
5. **Nach dem Fix:** Stale-Erkennung der rewrite-Skripte hilft, verlorene
   Republishes zu finden (idempotent) — siehe PHASE2_ARTIKEL_LINK_REWRITE.md.

---

## Allgemeine Regeln (aus dem Audit abgeleitet)

- **Keine Secrets in Log-Ausgaben, Screenshots oder Skript-Argumenten**
  (nsec-F4-Warnung).
- **Math.random() in Krypto-Kontexten verboten** (AGENTS.md — Phase 3).
- **Kleiner Fortschritt > perfekte Lösung:** Phase 1 (Fixes) war bereits
  committet und baut darauf auf — beim Incident nicht neu erfinden, sondern
  Sicherheitslücken schließen, die dieser Code gar nicht hat.
- **Restore-Test quartalsweise** (BACKUP.md) — 3-2-1-Regel ohne Test = kein
  Backup.
