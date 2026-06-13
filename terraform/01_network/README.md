# Network - us-east-1 (Virginia)

## Network Diagram

```
                          Internet
                              │
                    ┌─────────▼─────────┐
                    │  Internet Gateway  │
                    │  wdxxl-virginia-igw│
                    └─────────┬─────────┘
                              │
┌─────────────────────────────▼──────────────────────────────────┐
│  VPC: wdxxl-virginia-vpc   26.119.0.0/16                        │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │  Public Subnet   us-east-1a   26.119.0.0/24              │   │
│  │  Route: 0.0.0.0/0 → IGW                                  │   │
│  │                                                          │   │
│  │   ┌──────────────────────────────────────────────────┐   │   │
│  │   │  NAT Instance  (t3a.nano, amzn-ami-vpc-nat)      │   │   │
│  │   │  EIP: 107.22.165.104   (SSH jump / NAT gateway)  │   │   │
│  │   │  source_dest_check = false                        │   │   │
│  │   │  SG nat_sg:                                       │   │   │
│  │   │    ingress  :22        0.0.0.0/0   (SSH jump)    │   │   │
│  │   │    ingress  :ALL  26.119.128.0/20  (private 1a)  │   │   │
│  │   │    ingress  :ALL  26.119.144.0/20  (private 1b)  │   │   │
│  │   │    egress   :ALL  0.0.0.0/0                      │   │   │
│  │   └──────────────────────────────────────────────────┘   │   │
│  └──────────────────────────────────────────────────────────┘   │
│                              │                                   │
│           ┌──────────────────┴───────────────────┐              │
│           │  Private RT: 0.0.0.0/0 → NAT ENI     │              │
│           ▼                                       ▼              │
│  ┌─────────────────────┐             ┌────────────────────────┐  │
│  │ Private  us-east-1a │             │ Private   us-east-1b   │  │
│  │ 26.119.128.0/20     │             │ 26.119.144.0/20        │  │
│  │                     │             │                        │  │
│  │  EKS Nodes (Spot)   │             │  EKS Nodes (Spot)      │  │
│  │  SG: eks_sg         │             │  SG: eks_sg            │  │
│  └─────────────────────┘             └────────────────────────┘  │
└──────────────────────────────────────────────────────────────────┘
```

## Resource List

| Resource            | Name                        | CIDR / Notes                  |
|---------------------|-----------------------------|-------------------------------|
| VPC                 | wdxxl-virginia-vpc          | 26.119.0.0/16                 |
| Internet Gateway    | wdxxl-virginia-igw          | Attached to VPC               |
| Public Subnet (1a)  | public-wdxxl-virginia-1a-1  | 26.119.0.0/24                 |
| Private Subnet (1a) | wdxxl_virginia_private_1a_1 | 26.119.128.0/20               |
| Private Subnet (1b) | wdxxl_virginia_private_1b_1 | 26.119.144.0/20               |
| Public Route Table  | wdxxl-virginia-public-rt    | 0.0.0.0/0 → IGW               |
| Private Route Table | wdxxl-virginia-private-rt   | 0.0.0.0/0 → NAT ENI           |
| NAT Instance        | nat                         | t3a.nano, amzn-ami-vpc-nat    |
| Elastic IP          | nat_eip                     | 107.22.165.104                |
| NAT Security Group  | nat_sg                      | SSH + private subnets inbound |
| EKS Security Group  | eks_sg                      | EKS nodes in private subnets  |

## NAT Instance - SSH Jump Host

`~/.ssh/config` configuration:

```
Host wdxxl_virginia_nat
    HostName 107.22.165.104
    User ec2-user
    IdentityFile ~/.ssh/wdxxl-virginia-nat-instance-20260417.pem

Host 26.119.*.*
    User ec2-user
    StrictHostKeyChecking no
    UserKnownHostsFile /dev/null
    ProxyCommand ssh -q wdxxl_virginia_nat "nc -w 3600 %h %p"
    IdentityFile ~/.ssh/wdxxl-virginia-internal-20260417.pem
```

## terraform init, plan & apply

```bash
export AWS_PROFILE="wdxxl-virgina"
export AWS_DEFAULT_REGION="us-east-1"

terraform init
terraform plan
terraform apply
```
