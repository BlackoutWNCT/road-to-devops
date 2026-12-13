#!/usr/bin/env bash
# Lesson 01 setup. Run as root on a THROWAWAY VM only.
# Creates a deliberately messy starting state. The "API key" is fake.
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  echo "Run as root: sudo bash $0" >&2
  exit 1
fi

for u in alice bob carol; do
  id "$u" &>/dev/null || useradd -m -s /bin/bash "$u"
done

# Group exists but is deliberately empty.
getent group analysts >/dev/null || groupadd analysts

mkdir -p /srv/reports /etc/reportd

# Shared directory: far too open.
chmod 777 /srv/reports

echo "region,total
emea,1200" > /srv/reports/q4.csv
chown alice:alice /srv/reports/q4.csv
chmod 600 /srv/reports/q4.csv

echo "region,total
emea,900" > /srv/reports/q3.csv
chown bob:bob /srv/reports/q3.csv
chmod 644 /srv/reports/q3.csv

# A credential in the wrong place with the wrong permissions (fake value).
echo "API_KEY=not-a-real-key-0000" > /srv/reports/.api_key
chmod 644 /srv/reports/.api_key

echo "REPORT_DIR=/srv/reports" > /etc/reportd/config.env
chmod 644 /etc/reportd/config.env

# alice's SSH directory: wrong modes.
mkdir -p /home/alice/.ssh
touch /home/alice/.ssh/authorized_keys
chown -R alice:alice /home/alice/.ssh
chmod 755 /home/alice/.ssh
chmod 666 /home/alice/.ssh/authorized_keys

echo "Mess created. Audit it before you change anything."
