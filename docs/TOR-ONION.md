# NICHT AUSGEFÜHRT — manuell prüfen und anpassen

# TOR-ONION.md — Onion-Dienst für mojobus.co (optional)

Security-Audit Phase 2, Artefakt 6. Ziel: Zensur-resistenter, IP-vergarnter
Lese-Zugang zur PWA und den API-Routen (ai-api bleibt trotzdem NUR
127.0.0.1-Bindung — Onion-Server Nginx, nicht ai-api selbst).

## Warnung zuerst

> ⚠️ **Onion-Adresse UNBEDINGT mit backupen:** `/var/lib/tor/<service>/`
> (Dateien `hostname` + `hs_ed25519_secret_key` + `hs_ed25519_public_key`).
> Wenn dieses Verzeichnis verloren geht, ist die `.onion`-Adresse
> **DAUERHAFT VERLOREN** (deterministisch aus dem Key abgeleitet — neue Keys
> = neue Adresse, alle veröffentlichten Onion-Links tot).
> → In das Backup einbeziehen (docs/BACKUP.md), Offsite-Kopie erstellen.

## Installation (AlmaLinux 9.8, yum)

```bash
# NICHT AUSGEFÜHRT — manuell prüfen und anpassen

# 1. EPEL + Tor installieren
sudo yum install -y epel-release
sudo yum install -y tor

# 2. systemd aktivieren
sudo systemctl enable --now tor
```

## torrc-Block

`/etc/tor/torrc` ergänzen (oder `HiddenServiceDir` in Include):

```
# NICHT AUSGEFÜHRT — manuell prüfen und anpassen
HiddenServiceDir /var/lib/tor/mojobus/
HiddenServicePort 80  127.0.0.1:80        # lesende PWA via nginx
HiddenServicePort 443 127.0.0.1:80        # https-URLs fangen wir in nginx ab
HiddenServicePort 3002 127.0.0.1:3002     # ai-api NUR Onion-lokal, nicht öffentlich

# Optional: Nur v3 (empfohlen)
HiddenServiceVersion 3

# Optional: PoW-Burst-Schutz (gegen DoS)
HiddenServicePoWEnabled 1
```

Dann:
```bash
sudo systemctl reload tor
sudo cat /var/lib/tor/mojobus/hostname   # → <64-zeichen>.onion — NOTIEREN
```

## Nginx-Seite (Server-Block für Onion)

Separater `server { listen 127.0.0.1:80; server_name <onion>; … }`-Block —
**kein TLS nötig** (Tor-Kanal ist Ende-zu-Ende-kryptiert):

```
# NICHT AUSGEFÜHRT — manuell prüfen und anpassen
server {
    listen 127.0.0.1:80 default_server;
    server_name _;
    root /home/nginx/domains/mojobus.co/public;
    index index.html;
    # Onion-Dienst: keine HSTS (Wirkt störend, Da Onion via http)
    # add_header Content-Security-Policy … (wie produktiv)
    location / {
        try_files $uri $uri/ /index.html;
    }
}
```

## Frontend-Punkt

- `canonicalUrl`/`SITE_URL` (AGENTS.md Regel 2) bleibt **immer**
  `https://mojobus.co` — Onion-URL wird NUR als zusätzlich lesbarer
  Spiegel kommuniziert, nicht als Canonical.
- Service-Worker: gleiche Origin-Policy wie normal — kein Konflikt.

## Sichern & dokumentieren

1. `/var/lib/tor/mojobus/` in Borg-Backup aufnehmen (siehe BACKUP.md Pfadliste)
2. Onion-URL in docs/CONTEXT_DEPLOY.md vermerken (nicht öffentlich nötig)
3. Test: `curl --socks5-hostname 127.0.0.1:9050 http://<onion>/ | head -3`

## Offene Punkte (Mensch)

- [ ] Tor-Installation auf dem VPS erlauben (CentminMod-Firewall / SELinux-Flags)
- [ ] Backup von `/var/lib/tor/mojobus/` **vor** dem ersten Restart einrichten
- [ ] PoW-Burst-Schutz evaluieren (trotzdem sinnvoll bei aktiver Promotion)
- [ ] Entscheidung: 3002-Port über Onion freigeben oder nur Lese-Access?
