#!/bin/sh
# Turns the Home Assistant app options into Bitwarden Lite settings, then hands over to
# Bitwarden's own entrypoint.
set -eu

DATA=/etc/bitwarden
OPTIONS="$DATA/options.json"
PORT=8080

fail() {
  echo "Error: $*" >&2
  exit 1
}

# Prints an option, or nothing when it is unset. (jq's // would also drop false.)
option() {
  jq -r --arg key "$1" '.[$key] | if . == null then "" else tostring end' "$OPTIONS"
}

# Exports setting $1 with the value of option $2, if that option is set.
export_option() {
  value="$(option "$2")"
  [ -z "$value" ] || export "$1=$value"
}

[ -r "$OPTIONS" ] || fail "$OPTIONS is missing."

# Extra settings go first, so they cannot replace the ones below.
extra="$(jq -r '.env_vars[]?
  | select(.name | test("^[A-Za-z_][A-Za-z0-9_]*$"))
  | "export \(.name)=\(.value | tostring | @sh)"' "$OPTIONS")"
eval "$extra"

domain="$(option domain)"
[ -n "$domain" ] || fail "Set the domain option."
[ -n "$(option installation_id)" ] && [ -n "$(option installation_key)" ] ||
  fail "Set installation_id and installation_key. Get them at https://bitwarden.com/host/"

export BW_DOMAIN="${domain%%:*}"
export globalSettings__baseServiceUri__vault="https://$domain"
export_option BW_INSTALLATION_ID installation_id
export_option BW_INSTALLATION_KEY installation_key

export BW_DB_PROVIDER=sqlite
export BW_DB_FILE="$DATA/vault.db"
# Home Assistant backups cover the data directory.
export BACKUP_DB=0

if [ "$(option ssl)" = "true" ]; then
  export BW_ENABLE_SSL=true
  export BW_PORT_HTTPS="$PORT"
  # Bitwarden's HTTP to HTTPS redirect needs a port of its own. It is not published.
  export BW_PORT_HTTP=8081

  certfile="$(option certfile)"
  keyfile="$(option keyfile)"
  if [ -n "$certfile" ] && [ -n "$keyfile" ]; then
    [ -r "/ssl/$certfile" ] || fail "Certificate /ssl/$certfile not found."
    [ -r "/ssl/$keyfile" ] || fail "Private key /ssl/$keyfile not found."
    # Bitwarden only reads certificates from its own directory.
    cp "/ssl/$certfile" "$DATA/ha-ssl.crt"
    (umask 077 && cp "/ssl/$keyfile" "$DATA/ha-ssl.key")
    export BW_SSL_CERT=ha-ssl.crt
    export BW_SSL_KEY=ha-ssl.key
  elif [ -n "$certfile$keyfile" ]; then
    fail "Set both certfile and keyfile, or neither."
  else
    echo "No certfile and keyfile set: using a self-signed certificate."
    export BW_SSL_CERT=ssl.crt
    export BW_SSL_KEY=ssl.key
  fi
else
  export BW_ENABLE_SSL=false
  export BW_PORT_HTTP="$PORT"
fi

export_option globalSettings__disableUserRegistration disable_user_registration
adminSettings__admins="$(jq -r '.admin_emails // [] | join(",")' "$OPTIONS")"
export adminSettings__admins

export_option globalSettings__mail__smtp__host smtp_host
export_option globalSettings__mail__smtp__port smtp_port
export_option globalSettings__mail__smtp__ssl smtp_ssl
export_option globalSettings__mail__smtp__username smtp_username
export_option globalSettings__mail__smtp__password smtp_password
export_option globalSettings__mail__replyToEmail smtp_from

# Bitwarden's services log to files. Copy them to the app log.
for service in admin api identity icons notifications nginx; do
  (tail -n 0 -F "/var/log/bitwarden/$service.log" 2>/dev/null |
    awk -v name="$service" '{ print "[" name "] " $0; fflush() }') &
done

exec /entrypoint.sh
