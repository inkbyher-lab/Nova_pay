## Status & Progress

Progress: This architecture is actively being updated for better tooling and efficiency.

## Hybrid Cloud Network Architecture (Novapay)

A hybrid network lab connecting a segmented on-premises GNS3 environment (VLANs with router-on-a-stick routing and DHCP/DNS) to a multi-AZ AWS VPC (ALB, EC2 app tier, and primary/standby RDS databases) over an IPSec Site-to-Site VPN.

## Key Components

- On-Premises (GNS3): Segments traffic across four VLANs (Payments, IT, Operations, and Management) using a router-on-a-stick setup, 802.1q trunking, and centralized DHCP/DNS services.

- Cloud (AWS us-east-1): Separates public load balancers, private EC2 app instances, and private primary/standby RDS databases across two Availability Zones with layered security groups.

- Connectivity: Links on-prem and AWS via a Site-to-Site VPN (IPSec IKEv2) alongside standard internet egress through NAT and an Internet Gateway.
