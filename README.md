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
![link testing 2](segmentation_rules.png) 

## Functionality of the Cloud architecture:


## Hard lessons learned/ what it taught me/Errors:
- the secrets leaked thing. 
- the site to site vpn being tricky af
- downloading gns3 on my own and deploying the project on my own and the trickiness of it. 
