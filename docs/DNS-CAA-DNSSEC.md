# NICHT AUSGEFÜHRT — manuell prüfen und anpassen (Records sind Beispiele)

# DNS-CAA & DNSSEC für mojobus.co und mojobus.org
# Security-Audit Phase 2, Artefakt 4. Ziel: CA-Ausstellung einschränken (CAA),
# DNS-Fälschung erschweren (DNSSEC). Records manuell beim DNS-Provider setzen
# und dort die Validation aktivieren — mojobus.co liegt vermutlich bei
# Cloudflare (Worker-Images), mojobus.org bei Provider X (verifizieren!).

## 1. CAA (Certification Authority Authorization)

Bestimmt, WELCHE CAs Zertifikate für die Domain ausstellen dürfen.
Reihenfolge beim aktuellen Provider (Let's Encrypt via certbot/acme.sh —
CentminMod):

```
; mojobus.co — Zone Apex
mojobus.co.        IN CAA 0 issue "letsencrypt.org"
mojobus.co.        IN CAA 0 iodef "mailto:admin@mojobus.co"
```

Optional härter (nur wenn alle Subdomains denselben Pfad nutzen):

```
mojobus.co.        IN CAA 0 issuewild "letsencrypt.org"
```

Identische Records für `mojobus.org` (inkl. www):
```
mojobus.org.       IN CAA 0 issue "letsencrypt.org"
mojobus.org.       IN CAA 0 iodef "mailto:admin@mojobus.co"
```

⚠️ Wenn zusätzlich ein zweiter CA-Pfad gewünscht ist (z. B. Cloudflare
Origin-CA), diesen als weiteren `issue`-Eintrag ergänzen. Mehrere CAA-Records
bedeuten ODER — jede gelistete CA darf ausstellen.

**Prüfung (extern):**
```bash
dig CAA mojobus.co +short        # erwartet letsencrypt.org
dig CAA mojobus.org +short
```

## 2. DNSSEC

Signiert die DNS-Zone kryptografisch — verhindert Cache-Poisoning /
MitM-Umleitung auf Fake-Server.

### Vorgehen (typischer Hosting-Flow)

1. Im DNS-Provider-Panel DNSSEC **aktivieren** (erzeugt DS-Daten).
2. Den erzeugten **DS-Record** bei der Registry der TLD hinterlegen
   (.co / .org → meist über den Registrar-Panel).
3. Validation abwarten (15 min – 24 h).

### Prüfung

```bash
dig DNSKEY mojobus.co +short          # sollte 2 Keys zeigen (KSK+ZSK)
dig mojobus.co +dnssec +multi         # AD-Flag = "Authenticated Data"
dig @1.1.1.1 mojobus.co +dnssec | grep -E "flags|RRSIG"
```

Extern prüfen: https://dnsviz.net/d/mojobus.co/dnssec/ → alles grün.

## 3. Sonstige DNS-Härte

| Check | Record | Zweck |
|---|---|---|
| Subdomain-Takeover | Strays aufräumen: `dig +short <sub>.mojobus.co` für alle Subs | Alte CNAMEs auf tote Dienste entfernen |
| Mail-Spoofing | `TXT "v=spf1 -all"` (wenn keine Mail von der Domain versendet wird) + `TXT @ DMARC p=reject` | Niemand kann von mojobus.co fake-mailen |
| Node/FTP-Subdomains | prüfen ob `www` / `mail` / `ftp` wirklich benötigt werden | Angriffsfläche |

## 4. Offene Punkte (Mensch)

- [ ] Ist mojobus.co wirklich komplett bei Cloudflare oder nur teilweise
      (Proxy an/aus)? CAA muss zur CA des ENTLIEFERTEN Zertifikats passen.
- [ ] Registrar der .org-Domain klären (DS-Eintrag dort)
- [ ] SPF/DMARC-Status aktuell prüfen (`dig TXT mojobus.co +short`)
- [ ] Certbot-Deployment-Methode (HTTP-01 vs DNS-01) — bei DNS-01 braucht
      die CA DNS-Zugriff, CAA lässt das unberührt.
