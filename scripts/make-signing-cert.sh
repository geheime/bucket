#!/bin/bash
# One-time: creates a self-signed "Bucket Local Signing" code signing identity in the login keychain.
# For your own builds. NOT for releases: those use one existing certificate, pinned in scripts/package.sh. If it is lost,
# restore its backup (docs/RELEASING.md); a new one makes everyone grant Screen Recording again.
# Remove yours with: security delete-certificate -c "Bucket Local Signing" (never on the release Mac without the backup)
set -euo pipefail
if [[ "$(security find-identity -p codesigning)" == *'"Bucket Local Signing"'* ]]; then
  echo '"Bucket Local Signing" is already in the keychain; nothing to do.' >&2
  exit 0
fi
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
cat > "$TMP/cert.cnf" <<'CNF'
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = Bucket Local Signing
[ext]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
CNF
openssl req -x509 -newkey rsa:2048 -nodes -keyout "$TMP/key.pem" -out "$TMP/cert.pem" -days 3650 -config "$TMP/cert.cnf"
PASS=$(openssl rand -hex 16)
openssl pkcs12 -export -legacy -inkey "$TMP/key.pem" -in "$TMP/cert.pem" -out "$TMP/cert.p12" -passout "pass:$PASS" 2>/dev/null \
  || openssl pkcs12 -export -inkey "$TMP/key.pem" -in "$TMP/cert.pem" -out "$TMP/cert.p12" -passout "pass:$PASS"
security import "$TMP/cert.p12" -k ~/Library/Keychains/login.keychain-db -P "$PASS" -T /usr/bin/codesign
