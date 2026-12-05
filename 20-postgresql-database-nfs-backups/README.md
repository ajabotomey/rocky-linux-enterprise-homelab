# Lab 20: PostgreSQL Database Administration & Automated Kerberized NFS Backups

## Scenario & Objective
Production relational databases require least-privilege role separation, modern password authentication, and verified off-host backups. In this lab, I deployed **PostgreSQL** on `rocky-lab01`, hardened authentication with **SCRAM-SHA-256**, created a dedicated `enterprise_db` database and non-superuser `app_service` role, automated daily compressed `pg_dump` backups onto our encrypted **Kerberized NFSv4 (`sec=krb5p`)** share on `rocky-nfs01`, and validated recovery with a live drop-and-restore drill.

## Database & Backup Architecture
* **Hardened PostgreSQL Instance (`rocky-lab01`):** Bound locally on `127.0.0.1:5432`, configured with `shared_buffers = 64MB` and `scram-sha-256` authentication in [`configs/pg_hba_active.conf`](./configs/pg_hba_active.conf), isolating application queries under the non-superuser `app_service` role.
* **Kerberized NFSv4 Off-Host Backups ([`configs/pg-backup-nfs.sh`](./configs/pg-backup-nfs.sh)):** Authenticates via host keytab (`kinit -k`) so encrypted `sec=krb5p` NFSv4 writes succeed reliably, exports custom-format compressed archives (`pg_dump -Fc | gzip`) to `/mnt/nfs-shared/pg-backups/`, verifies non-zero archive size, and enforces a 7-day retention policy.
* **Systemd Timer Automation ([`configs/pg-backup.service`](./configs/pg-backup.service), [`configs/pg-backup.timer`](./configs/pg-backup.timer)):** Executes automated daily backups with `Persistent=true` catch-up scheduling.
* **Disaster Recovery Verification:** Simulated accidental database loss (`DROP DATABASE enterprise_db;`) and restored full schema and records via `pg_restore` from the Kerberized NFS archive.

## Proof of Work
* **Scripts, Systemd Units & Auth Config:** [`configs/pg-backup-nfs.sh`](./configs/pg-backup-nfs.sh), [`configs/pg-backup.service`](./configs/pg-backup.service), [`configs/pg-backup.timer`](./configs/pg-backup.timer), [`configs/pg_hba_active.conf`](./configs/pg_hba_active.conf)
* **Service, NFS Backup & Restore Verification:** [`verification-output.txt`](./verification-output.txt)
