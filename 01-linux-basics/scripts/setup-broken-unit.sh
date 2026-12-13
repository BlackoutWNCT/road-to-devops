#!/usr/bin/env bash
# Lesson 02, Part A setup. Run as root on a THROWAWAY VM only.
# Installs a deliberately broken service called hello.service.
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  echo "Run as root: sudo bash $0" >&2
  exit 1
fi

mkdir -p /opt/hello

cat > /opt/hello/hello-logger.sh <<'SCRIPT'
#!/usr/bin/env bash
while true; do
  echo "hello from $(id -un) at $(date -Is)"
  sleep 5
done
SCRIPT

chown -R root:root /opt/hello
chmod 700 /opt/hello
chmod 700 /opt/hello/hello-logger.sh

cat > /etc/systemd/system/hello.service <<'UNIT'
[Unit]
Description=Hello logger
After=network.target

[Service]
Type=forking
ExecStart=hello-logger.sh
User=helloer
WorkingDirectory=/opt/hello
Restart=always
RestartSec=0

[Install]
WantedBy=multi-user
UNIT

systemctl daemon-reload
echo "hello.service installed. It is broken on purpose. Start diagnosing."
