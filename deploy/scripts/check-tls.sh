# NICHT AUSGEFÜHRT — manuell prüfen und anpassen
#!/usr/bin/env bash
# ============================================================================
# deploy/scripts/check-tls.sh — TLS-Gesundheitscheck mojobus.co / .org
# Security-Audit Abschnitt 7: TLS-Zertifikat, Ablauf, HSTS, Certbot.
# Laufzeit: < 2 min. Erwartete Ausgabe: alle Checks PASS.
# Aufruf (manuell auf dem VPS oder von außen mit openssl/curl):
#   bash deploy/scripts/check-tls.sh
# ============================================================================

set -u

DOMAINS=(mojobus.co www.mojobus.co mojobus.org www.mojobus.org)
WARN_DAYS=14
FAIL=0

warn_days() {
    # Restlaufzeit in Tagen eines Hosts
    echo | openssl s_client -servername "$1" -connect "$1:443" 2>/dev/null \
        | openssl x509 -noout -enddate 2>/dev/null \
        | awk -F= '{ print $2 }' \
        | { read -r d; [ -n "$d" ] && echo $(( ( $(date -d "$d" +%s) - $(date +%s) ) / 86400 )) || echo ""; }
}

for host in "${DOMAINS[@]}"; do
    echo "=== $host ==="
    # 1) Erreichbar + Zertifikat gültig?
    if echo | openssl s_client -servername "$host" -connect "$host:443" 2>/dev/null \
         | openssl x509 -noout -subject >/dev/null 2>&1; then
        echo "  PASS  TLS erreichbar, Zertifikat lesbar"
    else
        echo "  FAIL  TLS-Handshake fehlgeschlagen"
        FAIL=1
        continue
    fi

    # 2) Ablaufdatum
    days="$(warn_days "$host")"
    if [ -z "$days" ]; then
        echo "  WARN  Ablaufdatum nicht lesbar (Zertifikatskette?)"
    elif [ "$days" -lt "$WARN_DAYS" ]; then
        echo "  WARN  Zertifikat läuft in ${days} Tagen ab → certbot renew"
        FAIL=1
    else
        echo "  PASS  Zertifikat noch ${days} Tage gültig"
    fi

    # 3) TLS-Versionen: 1.0 muss abgelehnt werden.
    #    WICHTIG: s_client druckt "CONNECTED" schon beim TCP-Connect aus,
    #    BEVOR der Handshake abgewiesen wird — deshalb zählt nur
    #    "Cipher is (NONE)" (Handshake fehlgeschlagen = gut).
    if echo | openssl s_client -servername "$host" -connect "$host:443" -tls1 2>/dev/null \
         | grep -q "Cipher is (NONE)"; then
        echo "  PASS  TLSv1.0 abgelehnt (Handshake fehlgeschlagen)"
    else
        echo "  FAIL  TLSv1.0 noch akzeptiert (Handshake gelang)!"
        FAIL=1
    fi

    # 4) HSTS-Header
    hsts="$(curl -sI "https://$host/" | grep -i strict-transport-security || true)"
    if [ -n "$hsts" ]; then
        echo "  PASS  HSTS: $(echo "$hsts" | tr -d '\r')"
    else
        echo "  FAIL  Kein HSTS-Header!"
        FAIL=1
    fi
done

echo "=== Certbot-Trockentest (nur auf dem VPS) ==="
if command -v certbot >/dev/null 2>&1; then
    if certbot renew --dry-run >/dev/null 2>&1; then
        echo "  PASS  certbot renew --dry-run erfolgreich"
    else
        echo "  FAIL  certbot dry-run fehlgeschlagen → Zertifikatserneuerung prüfen!"
        FAIL=1
    fi
else
    echo "  INFO  certbot nicht installiert (CentminMod nutzt ggf. acme.sh — manuell prüfen)"
fi

echo
[ "$FAIL" -eq 0 ] && echo "ERGEBNIS: alle Checks PASS" || echo "ERGEBNIS: mindestens ein FAIL → HANDLUNGSBEDARF"
exit $FAIL
