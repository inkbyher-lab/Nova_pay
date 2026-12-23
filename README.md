## Status & Progress

Progress: This architecture is actively being updated for better tooling and efficiency.

## Hybrid Cloud Network Architecture (Novapay)

A hybrid network lab connecting a segmented on-premises GNS3 environment (VLANs with router-on-a-stick routing and DHCP/DNS) to a multi-AZ AWS VPC (ALB, EC2 app tier, and primary/standby RDS databases) over an IPSec Site-to-Site VPN.

## Key Components

- On-Premises (GNS3): Segments traffic across four VLANs (Payments, IT, Operations, and Management) using a router-on-a-stick setup, 802.1q trunking, and centralized DHCP/DNS services.

- Cloud (AWS us-east-1): Separates public load balancers, private EC2 app instances, and private primary/standby RDS databases across two Availability Zones with layered security groups.

- Connectivity: Links on-prem and AWS via a Site-to-Site VPN (IPSec IKEv2) alongside standard internet egress through NAT and an Internet Gateway.

## Why build this way?
- The lab constraints. (where the upgrade is at now)
- quick reasoning as to why. 

## Hard lessons learned/ what it taught me:
- the secrets leaked thing. 
- the site to site vpn being tricky af
- downloading gns3 on my own and deploying the project on my own and the trickiness of it. 

30s screen recording showing functionality (edit as text to explain what you're doing as well)

![alt text](image.png)
![alt text](image-1.png)
![alt text](image-2.png)
![alt text](image-3.png)
![alt text](image-4.png)


Network Troubleshooting
During development and testing of the NovaPay hybrid network, several issues were identified and resolved across both the on-premises and cloud environments.

On-Premises Issues
1. VyOS DHCP server syntax (rolling release) The lab uses VyOS 2025.07.13 rolling release, which has a significantly different DHCP configuration syntax compared to stable releases. The legacy path structure was invalid, and subnet-id fields are now required by the newer Kea-based DHCP backend. Resolution: discovered the correct syntax iteratively using the '?' completion helper in VyOS configure mode.
2. DHCP relay conflict Configuring both dhcp-relay and dhcp-server on VyOS simultaneously caused the DHCP server to fail silently. Resolution: removed the relay configuration entirely and used listen-interface directives on the built-in VyOS DHCP server instead.
3. UbuntuServer-1 dual IP issue UbuntuServer-1 acquired both its static IP (192.168.20.10 via netplan) and a DHCP lease (192.168.20.100) simultaneously. Resolution: added dhcp4: false to the netplan configuration and excluded 192.168.20.10 from the VyOS DHCP pool.
4. Zone-based firewall default-drop behavior After implementing zone-based firewall rules, all inter-VLAN traffic was blocked including explicitly allowed paths, because VyOS zone-based firewalling drops all inter-zone traffic by default unless a policy is defined. Resolution: created an ALLOW-ALL firewall policy and applied it to all zone pairs requiring unrestricted communication.

5. VyOS rolling release config instability On multiple occasions, committing new configuration sections caused previously working sections (DHCP, firewall zones) to be silently wiped. Resolution: established a post-configuration backup routine in the Linux host using SCP to pull /config/config.boot to the host after every working state, allowing full restoration with a single load command.

Cloud Issues
6. Terraform credential management Hardcoded AWS credentials in main.tf were detected by GitHub secret scanning and automatically quarantined by AWS. Resolution: removed credentials from Terraform files, purged them from git history using filter-branch, and switched to environment variable authentication.
7. Lab SCP restrictions The lab's Service Control Policy blocked ELB creation, RDS creation, and EC2 tag modifications. Resolution: replaced ALB with an Nginx EC2 instance as a reverse proxy, and used an EC2 instance as a database placeholder rather than RDS. Added lifecycle ignore changes = [tags, tags_all] to all Terraform resources to prevent tag drift errors.
8. Large file management The .terraform provider directory (674MB) and GNS3 portable project files exceeded GitHub's file size limits. Resolution: added .terraform/ to .gitignore, purged it from git history, and stored large project files in Google Cloud Drive with a link in the README.
9. Constantly changing lab environment Every new lab session resets AWS credentials, VPC IDs, subnet IDs, and key pair names, requiring manual updates to Terraform variables before each apply. Resolution: established a pre-session checklist covering all values that change between sessions, reducing errors and set-up time significantly.

VPN / Hybrid Connectivity Issues
10. VyOS IPsec syntax changes The new VyOS rolling release does not accept IP addresses as peer names and restructured the pre-shared key path entirely. The PSK is now configured globally under vpn ipsec authentication psk rather than per-peer. Resolution: used a named peer (AWS) and set the PSK with both local and remote IDs explicitly.
11. NAT traversal not triggering IKE was staying on UDP port 500 and not switching to port 4500 for NAT-T, preventing the tunnel from establishing through the host's NAT layer. Resolution: enabled force-udp-encapsulation on the VyOS peer and added iptables FORWARD rules on the host to allow UDP 500, UDP 4500, and ESP traffic through tap0.
12. PSK identity mismatch The tunnel failed with "no shared key found" because the PSK block did not include both the local public IP and the remote tunnel IP as identities. Resolution: added both IDs explicitly to the vpn ipsec authentication psk block.
13. Traffic routing through the VPN tunnel Once the tunnel was established, traffic from on-premises VLANs was not reaching AWS. Policy-based IPsec does not auto-install routes, and using the tunnel endpoint IP as a static next-hop was incorrect. Resolution: switched to a VTI-based configuration by creating a vti0 interface with the tunnel inside CIDR, binding the peer to it, and adding a static route for 10.2.0.0/16 via vti0.
14. Zone firewall blocking VTI interface Traffic from on-premises VLANs was silently dropped before entering the VPN tunnel because vti0 was not assigned to any firewall zone. VyOS zone-based firewalling drops all traffic destined for interfaces not in a defined zone. Resolution: created a VPN firewall zone, assigned vti0 to it, and applied ALLOW-ALL policies between the VPN zone and all VLAN zones in both directions.
15. NAT masquerading VPN-bound traffic On-premises VLAN traffic was being NATted to 192.168.100.2 before entering the tunnel, breaking the traffic selectors. Resolution: added a NAT exclusion rule to bypass masquerading for traffic sourced from 192.168.0.0/16 destined for 10.2.0.0/16.
16. DB subnet unreachable over VPN The database EC2 instance in the private DB subnet was unreachable from on-premises because the DB route table had no VGW route propagation. Resolution: added aws_vpn_gateway_route_propagation for the DB route table in Terraform.
17. Nginx as reverse proxy The lab SCP restrictions prevented ALB creation, so an Nginx EC2 instance in the public subnet was used as the reverse proxy instead. Nginx listens on port 80 and serves as the internet-facing entry point, fulfilling the same architectural role as an ALB for the purposes of this lab.

18. Database tier as EC2 placeholder RDS creation was blocked by lab restrictions. Per the capstone requirements, the database tier only needs to exist as a network segment with appropriate access controls — actual database software installation is not required. An EC2 instance was deployed in the private DB subnet and treated as the database tier, with the RDS security group applied to enforce correct traffic boundaries.


Functionality
VyOS R1 implements zone-based firewall rules controlling inter-VLAN traffic. Four zones are defined (PAYMENTS, IT, OPS, MGMT), each mapped to its respective VLAN subinterface. Firewall policies between zones enforce the following access rules:
    • Management (VLAN 40): allowed to reach all other VLANs
    • IT (VLAN 20): allowed to reach Operations and Management, blocked from Payments initiation
    • Operations (VLAN 30): allowed to reach Payments, blocked from IT and Management
    • Payments (VLAN 10): blocked from IT and Management; can be reached by Operations and Management
This enforces a least-privilege inter-VLAN policy appropriate for a fintech environment where payment traffic must be isolated from administrative systems.
