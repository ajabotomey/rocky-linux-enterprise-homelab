#!/bin/bash
set -euo pipefail

TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
DISK_USAGE=$(df -h /mnt/appdata | awk 'NR==2 {print $5}')
HTTPD_STATE=$(systemctl is-active httpd)

MSG="[${TIMESTAMP}] HealthCheck OK | /mnt/appdata usage: ${DISK_USAGE} | httpd: ${HTTPD_STATE}"

echo "${MSG}" >> /var/log/syshealth-check.log
logger -t syshealth-check "${MSG}"
