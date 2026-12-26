## Status & Progress

Progress: This architecture is actively being updated for better tooling and efficiency.

## Hybrid Cloud Network Architecture (Novapay)

A hybrid network lab connecting a segmented on-premises GNS3 environment (VLANs with router-on-a-stick routing and DHCP/DNS) to a multi-AZ AWS VPC (ALB, EC2 app tier, and primary/standby RDS databases) over an IPSec Site-to-Site VPN.

## Key Components

- On-Premises (GNS3): Segments traffic across four VLANs (Payments, IT, Operations, and Management) using a router-on-a-stick setup, 802.1q trunking, and centralized DHCP/DNS services.
- Cloud (AWS us-east-1): Separates public load balancers, private EC2 app instances, and private primary/standby RDS databases across two Availability Zones with layered security groups.
- Connectivity: Links on-prem and AWS via a Site-to-Site VPN (IPSec IKEv2) alongside standard internet egress through NAT and an Internet Gateway.

## Functionality of the on-premise architecture:
VyOS R1 implements zone-based firewall rules controlling inter-VLAN traffic. Four zones are defined (PAYMENTS, IT, OPS, MGMT), each mapped to its respective VLAN subinterface. Firewall policies between zones enforce the following access rules:
    • Management (VLAN 40): allowed to reach all other VLANs
    • IT (VLAN 20): allowed to reach Operations and Management, blocked from Payments initiation
    • Operations (VLAN 30): allowed to reach Payments, blocked from IT and Management
    • Payments (VLAN 10): blocked from IT and Management; can be reached by Operations and Management
This enforces a least-privilege inter-VLAN policy appropriate for a fintech environment where payment traffic must be isolated from administrative systems.

The below diagram shows the segmentation rules visualized:
![Vlan/Segmentation rules visualized](/images/segmentation_rules.png) 
![link testing 1](images/segmentation_rules.png) 


## Functionality of the Cloud architecture:


## Issues faced during deployment:
### On-Premises Issues
- DHCP relay conflict: Running dhcp-relay and dhcp-server simultaneously on VyOS caused the DHCP server to fail silently. Resolution: Removed the relay configuration and used listen-interface directives on the built-in VyOS DHCP server instead.
- Zone-based firewall default-drop behavior: After implementing zone-based firewall rules, all inter-VLAN traffic was blocked because VyOS drops inter-zone traffic by default unless a policy is explicitly defined. Resolution: Created an ALLOW-ALL firewall policy and applied it to all zone pairs requiring unrestricted communication.

**Minor config notes**: The VyOS 2025.07.13 rolling release uses a newer Kea-based DHCP backend requiring subnet-id fields (resolved using the ? completion helper). Additionally, UbuntuServer-1 initially held both a static IP (192.168.20.10) and a DHCP lease (192.168.20.100); fixed by setting dhcp4: false in netplan and excluding the static IP from the DHCP pool.

### Cloud & Security Issues
- Hardcoded AWS credentials: AWS keys in main.tf were flagged by GitHub secret scanning and automatically quarantined by AWS. Resolution: Removed the credentials, purged them from Git history using filter-branch, and switched to environment variable authentication.
- DB subnet unreachable over VPN: The database EC2 instance in the private subnet was unreachable from on-premises because its route table lacked Virtual Private Gateway route propagation. Resolution: Added aws_vpn_gateway_route_propagation for the DB route table in Terraform.

### VPN & Hybrid Connectivity Issues
- IPsec syntax & PSK identity mismatch: VyOS rolling release replaced IP-based peer names with named peers and moved pre-shared keys to a global vpn ipsec authentication psk block. The tunnel failed with "no shared key found" until both identities were matched. Resolution: Created a named peer (AWS) and configured the global PSK block with both the local public IP and remote tunnel IP explicitly defined.
- NAT traversal (NAT-T) not triggering: IKE remained on UDP port 500 instead of switching to port 4500 for NAT-T, preventing the tunnel from establishing through the host NAT layer. Resolution: Enabled force-udp-encapsulation on the VyOS peer and added host iptables FORWARD rules to allow UDP 500, UDP 4500, and ESP traffic across tap0.
- Traffic routing through the tunnel: Policy-based IPsec does not auto-install routes, and pointing a static route at the tunnel endpoint IP failed. Resolution: Switched to a route-based VPN by creating a vti0 interface with the tunnel inside CIDR, binding the peer to it, and routing 10.2.0.0/16 via vti0.
- Zone firewall blocking vti0: On-premises traffic was silently dropped before entering the tunnel because vti0 was unassigned, triggering VyOS's default-drop behavior for unzoned interfaces. Resolution: Created a VPN firewall zone, assigned vti0 to it, and applied bidirectional ALLOW-ALL policies between the VPN zone and all VLAN zones.
- NAT masquerading VPN-bound traffic: Outbound on-premises traffic was NATted to 192.168.100.2 before entering the tunnel, breaking traffic selectors. Resolution: Added a NAT exclusion rule to bypass masquerading for traffic from 192.168.0.0/16 destined for 10.2.0.0/16.

### Lab Constraints & Workarounds
- AWS Service Control Policies (SCP): Lab restrictions blocked ALB creation, RDS creation, and EC2 tag modifications. To stay within scope, an Nginx EC2 instance in the public subnet replaced the ALB as the reverse proxy, an EC2 instance in the private DB subnet with the RDS security group served as the database tier placeholder, and lifecycle { ignore_changes = [tags, tags_all] } was added to Terraform resources.
- Environment & repo management: To handle VyOS rolling release config instability, working /config/config.boot files were backed up via SCP after each milestone. Because the lab resets AWS IDs/credentials each session, a pre-session checklist was used before running Terraform, and large artifacts (.terraform/, GNS3 portable files) were excluded via .gitignore and hosted on Google Drive.