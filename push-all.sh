#!/bin/sh
# Push main to Gitea (runs CI) and GitHub. Never forces.
set -eu
cd "$(dirname "$0")"
[ "$(git branch --show-current)" = main ] || { echo "Switch to main first."; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "Commit or stash your changes first."; git status --short; exit 1; }

# Bring in anything merged on either server, e.g. GitHub pull requests.
git pull --no-rebase --no-edit origin main
git pull --no-rebase --no-edit gitea main

node 26-ipad-wall-monitor/configs/monitor.test.js

git push gitea main
git push origin main
echo "Pushed to Gitea and GitHub."
