# Lab 09: Kerberized NFSv4 Storage (`sec=krb5p`)

## Scenario & Objective
Standard `AUTH_SYS` NFS exports rely solely on client-reported UIDs/GIDs and transmit file data in plaintext across the network. In this lab, I integrated our multi-node NFSv4 storage architecture with **FreeIPA Kerberos (`LAB.LOCAL`)** to enforce mutual cryptographic authentication and full payload encryption in transit (`sec=krb5p`) between `rocky-nfs01.lab.local` and `rocky-lab01.lab.local`.

## Security & Storage Architecture
* **Kerberos Service Principals & Keytabs (`LAB.LOCAL`):** Provisioned `nfs/rocky-nfs01.lab.local@LAB.LOCAL` and `nfs/rocky-lab01.lab.local@LAB.LOCAL` service principals in FreeIPA and distributed keytabs (`/etc/krb5.keytab`) via `ipa-getkeytab`.
* **Encrypted Export Configuration (`rocky-nfs01`):** Restricted `/srv/nfs/shared` in [`configs/nfs01-exports`](./configs/nfs01-exports) to `rocky-lab01.lab.local` with `sec=krb5p,rw,sync,root_squash`.
* **Persistent Client Mount (`rocky-lab01`):** Configured [`configs/lab01-fstab`](./configs/lab01-fstab) with `nfs4`, `sec=krb5p`, and `_netdev`, enabled `rpc-gssd` / `gssproxy`, and verified encrypted read/write access on `/mnt/nfs-shared`.

## Proof of Work
* **Server & Client Configs:** [`configs/nfs01-exports`](./configs/nfs01-exports), [`configs/lab01-fstab`](./configs/lab01-fstab)
* **Kerberos Principals, Keytab, Export & `sec=krb5p` Mount Verification:** [`verification-output.txt`](./verification-output.txt)
