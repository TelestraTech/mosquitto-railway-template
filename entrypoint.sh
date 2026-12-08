#!/bin/sh

# Shutdown on error
set -e

# Check if MOSQUITTO_USERNAME and MOSQUITTO_PASSWORD environment variables are defined
if [ -z "$MOSQUITTO_USERNAME" ] || [ -z "$MOSQUITTO_PASSWORD" ]; then
  echo "ERROR: Environment variables MOSQUITTO_USERNAME and MOSQUITTO_PASSWORD must be defined."
  exit 1
fi

# Check if GUEST_USERNAME and GUEST_PASSWORD environment variables are defined
if [ -z "$GUEST_USERNAME" ] || [ -z "$GUEST_PASSWORD" ]; then
  echo "ERROR: Environment variables GUEST_USERNAME and GUEST_PASSWORD must be defined."
  exit 1
fi

# Remove old password file if it exists (prevents write-permission errors on restart)
rm -f /mosquitto/config/password_file

# Create password file with the primary user (-c creates/overwrites the file)
mosquitto_passwd -b -c /mosquitto/config/password_file "$MOSQUITTO_USERNAME" "$MOSQUITTO_PASSWORD"

# Add the guest user (append to existing file, no -c flag)
mosquitto_passwd -b /mosquitto/config/password_file "$GUEST_USERNAME" "$GUEST_PASSWORD"

# ── Vessel uplinks and the live reader (optional) ─────────────────────────────
# VESSEL_ACCOUNTS: entries "username:password:company/vessel" separated by ";".
#   Each vessel may only PUBLISH under t/<company>/<vessel>/ and cannot subscribe.
#   telestra-geo's POST /v1/devices prints the entry to add for a new vessel.
# READER_USERNAME / READER_PASSWORD: read-only account for telestra-geo (t/+/+/live).
# LEGACY_FULL_ACCESS: "true" (default) keeps the main and guest users on read/write "#",
#   exactly as before this change. Set "false" once telestra-mqtt.dll and the file-server
#   are on their own accounts.
ACL=/mosquitto/config/acl_file
cp /mosquitto/config/acl_base "$ACL"

if [ "${LEGACY_FULL_ACCESS:-true}" = "true" ]; then
  printf '\nuser %s\ntopic readwrite #\n' "$MOSQUITTO_USERNAME" >> "$ACL"
  printf '\nuser %s\ntopic readwrite #\n' "$GUEST_USERNAME" >> "$ACL"
else
  # Main user keeps everything (admin); guest keeps only the legacy <company>/<vessel> topics
  # the file-server reads today, never the new t/ tree.
  printf '\nuser %s\ntopic readwrite #\n' "$MOSQUITTO_USERNAME" >> "$ACL"
  printf '\nuser %s\ntopic readwrite +/+\ntopic readwrite +/+/#\ntopic deny t/#\n' "$GUEST_USERNAME" >> "$ACL"
fi

if [ -n "$READER_USERNAME" ] && [ -n "$READER_PASSWORD" ]; then
  mosquitto_passwd -b /mosquitto/config/password_file "$READER_USERNAME" "$READER_PASSWORD"
  printf '\nuser %s\ntopic read t/+/+/live\n' "$READER_USERNAME" >> "$ACL"
  echo "reader account: $READER_USERNAME (read t/+/+/live)"
fi

vessels=0
if [ -n "$VESSEL_ACCOUNTS" ]; then
  OLDIFS=$IFS; IFS=';'
  for entry in $VESSEL_ACCOUNTS; do
    IFS=$OLDIFS
    entry=$(printf '%s' "$entry" | tr -d ' \t\r\n')
    [ -z "$entry" ] && { IFS=';'; continue; }
    user=${entry%%:*}; rest=${entry#*:}
    pass=${rest%%:*}; path=${rest#*:}
    company=${path%%/*}; vessel=${path#*/}
    # Reject anything that could widen the topic rule or break the files.
    case "$user$pass$company$vessel" in
      *'#'*|*'+'*) echo "VESSEL_ACCOUNTS: skipped an entry with '#' or '+'"; IFS=';'; continue ;;
    esac
    if [ -z "$user" ] || [ -z "$pass" ] || [ -z "$company" ] || [ -z "$vessel" ] \
       || [ "$rest" = "$entry" ] || [ "$path" = "$rest" ] || [ "$vessel" = "$path" ] \
       || printf '%s' "$vessel" | grep -q '/'; then
      echo "VESSEL_ACCOUNTS: skipped a malformed entry (want username:password:company/vessel)"
      IFS=';'; continue
    fi
    mosquitto_passwd -b /mosquitto/config/password_file "$user" "$pass"
    printf '\nuser %s\ntopic write t/%s/%s/#\n' "$user" "$company" "$vessel" >> "$ACL"
    echo "vessel account: $user -> t/$company/$vessel/#"
    vessels=$((vessels + 1))
    IFS=';'
  done
  IFS=$OLDIFS
fi
echo "vessel accounts: $vessels"

# Define "mosquitto" as owner of the password file
chown mosquitto:mosquitto /mosquitto/config/password_file
chmod 0700 /mosquitto/config/password_file

# Ensure the ACL file has correct ownership
chown mosquitto:mosquitto "$ACL"
chmod 0700 "$ACL"

# Verify both files exist and are non-empty before starting the broker
if [ ! -s /mosquitto/config/password_file ]; then
  echo "ERROR: password_file is missing or empty."
  exit 1
fi

if [ ! -s /mosquitto/config/acl_file ]; then
  echo "ERROR: acl_file is missing or empty."
  exit 1
fi

echo "password_file and acl_file verified — starting Mosquitto."

# Passes execution to the container's original command (starts Mosquitto)
# "$@" represents all arguments passed to the script, which in our case
# will be the command to start the broker defined in the Dockerfile.
exec "$@"
