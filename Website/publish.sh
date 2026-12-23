#!/bin/sh
# Puts this website on a server that already runs nginx. Run it on the computer that has the
# key to the server:
#
#     sh Website/publish.sh
#
# It adds one site, or updates it, and leaves all others alone. The first run asks how to log
# in and remembers it in .private-deployment/publish.env, which git ignores.
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
private="$here/../.private-deployment"
login=${AFTERBLOW_SSH_HOST:-}
address=${AFTERBLOW_ADDRESS:-}          # Empty: a free sslip.io address made from the server's own.
if [ -f "$private/publish.env" ]; then
  . "$private/publish.env"
  login=${AFTERBLOW_SSH_HOST:-$login}
  address=${AFTERBLOW_ADDRESS:-$address}
fi
if [ -z "$login" ]; then
  guess=${AFTERBLOW_SSH_GUESS:-}
  printf 'How do you log in to the server? Type what comes after "ssh"%s: ' "${guess:+ (Return for $guess)}"
  read -r login || true
  login=${login#ssh }
  login=${login:-$guess}
  [ -n "$login" ] || { echo "No login, so nothing was done."; exit 1; }
fi

bundle=$(mktemp -d "${TMPDIR:-/tmp}/afterblow.XXXXXX")
trap 'rm -rf -- "$bundle"' EXIT HUP INT TERM
mkdir "$bundle/site"
cp -R "$here"/*.html "$here"/*.css "$here"/*.js "$here/fonts" "$here/media" "$bundle/site/"
cp "$here/server.sh" "$bundle/"

echo "Sending the site to $login ..."
# One connection: the files go in, and what the server says comes back.
if said=$(COPYFILE_DISABLE=1 tar --no-xattrs -C "$bundle" -czf - site server.sh | ssh "$login" "
  d=\$(mktemp -d) && tar -xzf - -C \"\$d\" 2>/dev/null && sh \"\$d/server.sh\" \"\$d/site\" '$address'
  s=\$?; rm -rf \"\$d\"; exit \$s"); then worked=yes; else worked=no; fi
printf '%s\n' "$said"
[ "$worked" = yes ] || { echo; echo "The site is not online yet. The message above says why."; exit 1; }

mkdir -p "$private"
printf 'AFTERBLOW_SSH_HOST="%s"\nAFTERBLOW_ADDRESS="%s"\n' "$login" "$address" > "$private/publish.env"
link=$(printf '%s\n' "$said" | sed -n 's/^Online: //p')
if [ -n "$link" ] && command -v open >/dev/null 2>&1; then open "$link" || true; fi
