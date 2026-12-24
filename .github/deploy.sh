#!/bin/sh
# Executed by the remote login shell. The release archive arrives on stdin.
set -eu
export COMPOSE_PROJECT_NAME="$1" DOMAIN="$2"
root="$HOME/deployments/$COMPOSE_PROJECT_NAME"
mkdir -p "$root"
stage=$(mktemp -d "$root/release.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
mkdir "$stage/new"
cd "$stage/new"
tar xzf -
printf 'COMPOSE_PROJECT_NAME=%s\nDOMAIN=%s\n' "$COMPOSE_PROJECT_NAME" "$DOMAIN" > .env
docker compose config -q
docker compose build game
docker compose pull caddy

# Keep the current bind mounts intact until both images are available.
cd "$root"
if [ -d current ]; then
  mv current "$stage/old"
fi
mv "$stage/new" current
cd current
docker compose up -d --no-build --force-recreate --wait
