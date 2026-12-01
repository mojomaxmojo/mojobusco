# NICHT AUSGEFÜHRT — manuell prüfen und anpassen

# BACKUP.md — 3-2-1-Backup für MojoBus (VPS CentminMod / AlmaLinux 9.8)

Security-Audit Phase 2, Artefakt 5.

## Warum

Ausfall-/Ransomware-Szenario: ohne Restore-fähiges Backup ist die
mojobus.co-Pipeline (Relay-Content, ai-api-Datenbanken, Uploads, systemd-Env)
nicht wiederherstellbar. Kontext: docs/CONTEXT_DEPLOY.md listet bereits
assistan.db / continuity.db als Deploy-kritisch.

## 3-2-1-Regel

| Regel | Umsetzung |
|---|---|
| **3** Kopien | 1× Live auf VPS (deploy-Konvention), 1× Offsite-Server, 1× Offline/WORM (z. B. Hetzner Storage Box, Borg-Repo mit append-only) |
| **2** Medien | VPS-Disks + externe Storage-Box (nicht beides dieselbe Infrastruktur) |
| **1** Offline | Mindestens eine Kopie, die im laufenden Betrieb nicht lösch-/kryptierbar ist (append-only / Repo-Key extern) |

## Was gesichert werden muss

| Pfad | Inhalt | Priorität |
|---|---|---|
| `/etc/systemd/system/ai-api.env` (+ mcp.env) | API-Keys (⚠️ restaurieren = alte Keys! Rotation erwägen) | 🔴 |
| `/home/nginx/domains/mojobus.co/public/server/*.db` (assistant.db, continuity.db, seo_cache, …) | KI-/SEO-/Kontinuitätsdaten | 🔴 |
| `…/public/server/uploads/` | Nutzer-Uploads | 🔴 |
| `…/public/images/articles/` | Media-Library | 🔴 |
| `/usr/local/nginx/conf/conf.d/*.conf` | nginx-Konfig (mojobus.co/.org) | 🟠 |
| `/root/deploy-git/mojobusco/` | Deploy-Repo inkl. `.env.production` (VITE_ASSISTANT_TOKEN) | 🟠 |
| Git-Remote des Projekts | Code (bereits via git gesichert) | 🟢 (existiert) |

## Beispiel: Borg (empfohlen — Deduplizierung, Kompression)

```bash
# NICHT AUSGEFÜHRT — manuell prüfen und anpassen

# 1) Borg-Repo auf Storage-Box initialisieren (einmalig)
borg init --encryption repokey ssh://uXXXX@<storagebox-host>./backup/mojobus

# 2) Sicherungsskript /root/bin/mojobus-backup.sh
#!/usr/bin/env bash
set -euo pipefail
BORG_REPO="ssh://uXXXX@<storagebox-host>./backup/mojobus"
export BORG_PASSPHRASE="*** manuell setzen, NICHT im Skript/Repo ***"

borg create --progress --stats \
  ::mojobus-{now:%Y-%m-%d_%H:%M} \
  /etc/systemd/system/ai-api.env \
  /etc/systemd/system/mcp.env \
  /home/nginx/domains/mojobus.co/public/server/*.db \
  /home/nginx/domains/mojobus.co/public/server/uploads \
  /home/nginx/domains/mojobus.co/public/images/articles \
  /usr/local/nginx/conf/conf.d \
  /root/deploy-git/mojobusco

borg prune --keep-daily 7 --keep-weekly 4 --keep-monthly 6

# 3) Cron (jede Nacht 03:30)
30 3 * * * /root/bin/mojobus-backup.sh >> /var/log/mojobus-backup.log 2>&1
```

restic geht analog (`restic backup`, `restic forget --keep-*`).

## Restore-Test (Pflicht!)

Ein Backup, das nie getestet wurde, existiert nicht.

**Quartalsweise, dokumentiert in der Incident-Historie:**

```bash
# 1. Test-Restore in ein Sandbox-Verzeichnis (kein Produktiv-Pfad!)
borg mount ::mojobus-<latest> /mnt/restore-test
# 2. ai-api.db in Test-Copy öffnen, Upload-Datei prüfen (Checksumme),
#    ai-api.env-Format gegen Unit-Schema vergleichen
# 3.Unmount, Protokoll-Absatz in Incident-RUNBOOK / CHANGELOG notieren:
#    "Restore-Test <Datum>: OK/Fehler"
```

## Offene Punkte (Mensch)

- [ ] Storage-Box / Offsite-Ziel beschaffen + Repo-Key/Passphrase extern
      (Passwort-Manager, NOT auf dem VPS) sichern
- [ ] Cron/Journik einrichten, Log-Monitoring
- [ ] Append-only-Flag am Borg-Repo setzen (Schutz vor Ransomware mit
      Server-Zugriff: `borg serve --append-only`)
- [ ] Ersten Restore-Test durchführen und dokumentieren
