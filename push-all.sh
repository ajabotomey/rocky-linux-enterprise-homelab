#!/bin/sh
# Push main to Gitea (runs CI) and GitHub. Never forces.
# Usage: ./push-all.sh                  push what is already committed
#        ./push-all.sh "your message"   commit all changes first, then push
set -eu
cd "$(dirname "$0")"
[ "$(git branch --show-current)" = main ] || { echo "Switch to main first."; exit 1; }
# Everything pushed here is public on GitHub, so list the files and ask first.
if [ -n "${1:-}" ] && [ -n "$(git status --porcelain)" ]; then
  git status --short --untracked-files=all
  printf 'Commit all of these? [y/N] '
  read -r ok
  [ "$ok" = y ] || { echo "Nothing committed."; exit 1; }
  git add -A
  git commit -m "$1"
fi
[ -z "$(git status --porcelain)" ] || { echo "Commit or stash your changes first."; git status --short; exit 1; }

for r in origin gitea; do
  git remote get-url "$r" >/dev/null 2>&1 || { echo "No '$r' remote. origin = GitHub, gitea = Gitea."; exit 1; }
done

# Bring in anything merged on either server, e.g. GitHub pull requests.
git pull --no-rebase --no-edit origin main
git pull --no-rebase --no-edit gitea main

if command -v node >/dev/null 2>&1; then
  node 26-ipad-wall-monitor/configs/monitor.test.js
else
  echo "Node not installed, skipping the page test (Gitea CI still runs it)."
fi

git push gitea main
git push origin main
echo "Pushed to Gitea and GitHub."
