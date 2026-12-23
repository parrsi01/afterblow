#!/bin/sh
# Runs on the server, brought there by publish.sh:
#     server.sh <folder with the new files> [address]
set -eu
new=$1
address=${2:-}
home=/srv/afterblow
PATH=$PATH:/usr/sbin:/sbin
admin() { if [ "$(id -u)" = 0 ]; then "$@"; else sudo -n "$@"; fi; }

command -v nginx >/dev/null || { echo "This server has no nginx. Nothing was changed."; exit 1; }
admin true 2>/dev/null || { echo "This login may not change the server: sudo wants a password. Nothing was changed."; exit 1; }

# afterblow.1-2-3-4.sslip.io leads to 1.2.3.4, without anybody having to register it.
if [ -z "$address" ]; then
  ip=$(ip -4 -o addr show scope global | awk '{ print $4 }' | cut -d/ -f1 |
    grep -Ev '^(10|127)\.|^169\.254\.|^172\.(1[6-9]|2[0-9]|3[01])\.|^192\.168\.|^100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.' | head -n 1)
  [ -n "$ip" ] || { echo "This server has no public address of its own. Nothing was changed."; exit 1; }
  address=afterblow.$(echo "$ip" | tr . -).sslip.io
fi

# The files. The version before stays in $home/before.
find "$new" -name '*.html' -exec sed -i "s#https://example.org#https://$address#g" {} +
find "$new" -type d -exec chmod 755 {} +
find "$new" -type f -exec chmod 644 {} +
admin mkdir -p "$home"
admin rm -rf "$home/next"
admin cp -R "$new" "$home/next"
admin chown -R 0:0 "$home/next"
if [ -d "$home/site" ]; then
  admin rm -rf "$home/before"
  admin mv "$home/site" "$home/before"
fi
admin mv "$home/next" "$home/site"

# The entry in nginx, only the first time or when the address changes.
if [ -d /etc/nginx/sites-enabled ]; then
  entry=/etc/nginx/sites-available/afterblow
  link=/etc/nginx/sites-enabled/afterblow
else
  entry=/etc/nginx/conf.d/afterblow.conf
  link=
fi
if ! admin grep -qs "server_name $address;" "$entry"; then
  text=$(mktemp)
  v6=; if [ -f /proc/net/if_inet6 ]; then v6='listen [::]:80;'; fi
  cat > "$text" <<END
server {
    listen 80;
    $v6
    server_name $address;
    root $home/site;
    server_tokens off;
    access_log off;             # The privacy page promises that nobody is counted.
    error_page 404 /404.html;
    gzip on;
    gzip_types text/css application/javascript;

    add_header X-Content-Type-Options nosniff always;
    add_header Referrer-Policy strict-origin-when-cross-origin always;
    add_header Content-Security-Policy "default-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'" always;

    location / {
        try_files \$uri \$uri/ =404;
    }
    location ~ \.(webp|jpg|png|mp4|woff2)\$ {
        expires 7d;
    }
}
END
  admin cp "$text" "$entry"
  rm -f "$text"
  admin chmod 644 "$entry"
  if [ -n "$link" ]; then admin ln -sf "$entry" "$link"; fi
  if ! problem=$(admin nginx -t 2>&1); then
    admin rm -f "$entry" $link
    echo "nginx refuses the new site, so its entry is out again. The other sites run as before."
    echo "$problem"
    exit 1
  fi
  admin systemctl reload nginx
fi

# A certificate, for https. Certbot adds it to the entry and renews it by itself.
if ! admin grep -q ssl_certificate "$entry"; then
  if ! command -v certbot >/dev/null; then
    echo "There is no certbot here, so the site has no https yet."
  elif ! problem=$(admin certbot --nginx -d "$address" --non-interactive --redirect --keep-until-expiring 2>&1); then
    echo "There is no certificate yet, so the site has no https for now. Certbot says:"
    echo "$problem" | tail -n 6
  fi
fi

for kind in https http; do
  if [ "$(curl -s -o /dev/null -m 20 -w '%{http_code}' "$kind://$address/" || true)" = 200 ]; then
    echo "Online: $kind://$address/"
    exit 0
  fi
done
echo "Everything is in place, but $address does not answer yet. Try the link again in a minute."
exit 1
