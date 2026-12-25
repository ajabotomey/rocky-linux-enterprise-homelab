#!/bin/sh
# Push main to Gitea (runs CI) and GitHub. Never forces.
set -eu
cd "$(dirname "$0")"
[ "$(git branch --show-current)" = main ] || { echo "Switch to main first."; exit 1; }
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
