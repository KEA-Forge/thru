#!/bin/sh
set -e

# Ensure data directory has correct permissions (secrets — restricted)
chown -R thru:thru /home/thru/.thru 2>/dev/null || true
chmod 700 /home/thru/.thru

# Programs directory — ensure thru user owns it
chown thru:thru /home/thru/programs 2>/dev/null || true
chmod 755 /home/thru/programs 2>/dev/null || true

# Set default RPC endpoint if config doesn't exist yet
if [ ! -f /home/thru/.thru/cli/config.yaml ]; then
  mkdir -p /home/thru/.thru/cli
  chown -R thru:thru /home/thru/.thru
  echo "[entrypoint] Created default config directory"
fi

# Generate SSH password on first run, persist in data dir
if [ ! -f /home/thru/.thru/.ssh_password ]; then
  PASSWORD=$(tr -dc 'A-Za-z0-9' < /dev/urandom | head -c 16)
  echo "$PASSWORD" > /home/thru/.thru/.ssh_password
  chmod 600 /home/thru/.thru/.ssh_password
  chown thru:thru /home/thru/.thru/.ssh_password
  echo "[entrypoint] SSH password generated and saved to /home/thru/.thru/.ssh_password"
fi
echo "thru:$(cat /home/thru/.thru/.ssh_password)" | chpasswd
echo "[entrypoint] SSH password stored in: /home/thru/.thru/.ssh_password"

# SSH public key auth — load all .pub files from /ssh-keys/
if ls /ssh-keys/*.pub >/dev/null 2>&1; then
  cat /ssh-keys/*.pub > /home/thru/.ssh/authorized_keys
  chmod 600 /home/thru/.ssh/authorized_keys
  chown thru:thru /home/thru/.ssh/authorized_keys
  echo "[entrypoint] SSH public key(s) loaded: $(ls /ssh-keys/*.pub | wc -l) key(s)"
fi

echo "[entrypoint] thru-cli ready"
echo ""
echo "  KEA Forge Ecosystem:"
echo "    ThruScan (explorer)   https://thruscan.net"
echo "    KEA Wallet            https://keawallet.com"
echo "    Faucet                https://faucet.thruscan.net"
echo ""
echo "  Community:  https://t.me/thru_chat"
echo "  Author:     https://x.com/_anvme_"
echo ""

# Start SSH daemon and keep container alive
/usr/sbin/sshd
exec sleep infinity
