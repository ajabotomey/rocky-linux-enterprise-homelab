# Lab 08: Centralized Identity & Authentication with FreeIPA (IdM)

## Scenario & Objective
Managing local user accounts and `sudo` policies individually across servers does not scale in enterprise environments. In this lab, I deployed a dedicated **FreeIPA (Red Hat IdM)** domain controller (`rocky-idm01.lab.local`) providing integrated LDAP, Kerberos KDC, PKI certificate management, and DNS, then enrolled `rocky-lab01` and `rocky-nfs01` as domain clients with automated home-directory creation and centralized `sudo` rules.

## Identity Architecture
* **Domain Controller (`rocky-idm01.lab.local`):** FreeIPA Server + Integrated BIND DNS (`LAB.LOCAL` realm)
* **Enrolled Domain Clients:** `rocky-lab01.lab.local`, `rocky-nfs01.lab.local` running `sssd` and `oddjob-mkhomedir`
* **Protocols & Services:** Kerberos v5 (`TCP/UDP 88`), LDAP/LDAPS (`389/636`), DNS (`53`), NTP (`chronyd`)

## Implementation Summary
1. **Domain Controller Deployment:** Provisioned `rocky-idm01` with 4 GiB RAM, configured strict FQDN `/etc/hosts` resolution, opened FreeIPA firewall services, and initialized the `LAB.LOCAL` realm via `ipa-server-install --setup-dns`.
2. **Centralized User & Privilege Management:** Created domain user `jdoe` and centralized `sudo` policy `allow_domain_admins` directly in LDAP/IdM.
3. **Client Enrollment & SSO:** Configured NetworkManager DNS on `rocky-lab01` and `rocky-nfs01` to query `rocky-idm01`, enrolled both hosts with `ipa-client-install --mkhomedir`, and verified Kerberos tickets (`kinit`/`klist`) and password-authenticated SSH logins without local `/etc/passwd` entries.

## Proof of Work
* **Kerberos Configuration:** [`configs/krb5.conf`](./configs/krb5.conf)
* **SSSD Client Configuration:** [`configs/sssd.conf`](./configs/sssd.conf)
* **Domain & Kerberos Verification Output:** [`verification-output.txt`](./verification-output.txt)
