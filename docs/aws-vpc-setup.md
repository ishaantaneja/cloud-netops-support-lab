# AWS free-tier VPC setup

Steps for a small practice VPC: one VPC, a public subnet, a private subnet, an internet gateway, route tables, and a security group used as a simple ACL. Do this in your own AWS account. This page does not include resource IDs, account IDs, screenshots or command output.

A NAT gateway is intentionally omitted. It is not free-tier. The private subnet has local routes only, so instances there do not get outbound internet through NAT.

## Before you start

- An AWS account and a principal that can manage VPC and EC2 resources.
- AWS CLI v2 configured with a region. Store credentials in your CLI profile or environment, never in this repository.
- Choose a region and an Availability Zone in that region. Set them as `AWS_REGION` and `AWS_AZ`.
- Choose a source CIDR for SSH (your public IP with a `/32`, or a lab management subnet). Set it as `SSH_SRC_CIDR`. Do not open SSH to `0.0.0.0/0` unless you accept that risk on a short-lived lab VM.

Suggested lab CIDRs (change them if they clash with your network):

| Item | Example |
| --- | --- |
| VPC | `10.20.0.0/16` |
| Public subnet | `10.20.1.0/24` |
| Private subnet | `10.20.2.0/24` |

You can run the same steps with [scripts/create-lab-vpc.sh](../scripts/create-lab-vpc.sh). The script prints the IDs AWS returns. Record those IDs in a local note, not in git.

## 1. Create the VPC

```bash
aws ec2 create-vpc \
  --cidr-block 10.20.0.0/16 \
  --tag-specifications 'ResourceType=vpc,Tags=[{Key=Name,Value=lab-vpc}]' \
  --query 'Vpc.VpcId' --output text
```

Enable DNS hostnames so instances in the VPC can receive a public DNS name when they have a public IP:

```bash
aws ec2 modify-vpc-attribute --vpc-id VPC_ID --enable-dns-support
aws ec2 modify-vpc-attribute --vpc-id VPC_ID --enable-dns-hostnames
```

Replace `VPC_ID` (and later placeholders) with the value the CLI printed.

## 2. Create the subnets

```bash
aws ec2 create-subnet \
  --vpc-id VPC_ID \
  --cidr-block 10.20.1.0/24 \
  --availability-zone AWS_AZ \
  --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=lab-public-subnet}]' \
  --query 'Subnet.SubnetId' --output text

aws ec2 create-subnet \
  --vpc-id VPC_ID \
  --cidr-block 10.20.2.0/24 \
  --availability-zone AWS_AZ \
  --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=lab-private-subnet}]' \
  --query 'Subnet.SubnetId' --output text
```

Give the public subnet a public IP on launch:

```bash
aws ec2 modify-subnet-attribute --subnet-id PUBLIC_SUBNET_ID --map-public-ip-on-launch
```

Leave the private subnet without public IP assignment.

## 3. Attach an internet gateway

```bash
aws ec2 create-internet-gateway \
  --tag-specifications 'ResourceType=internet-gateway,Tags=[{Key=Name,Value=lab-igw}]' \
  --query 'InternetGateway.InternetGatewayId' --output text

aws ec2 attach-internet-gateway --vpc-id VPC_ID --internet-gateway-id IGW_ID
```

## 4. Route tables

Public subnet: default route to the internet gateway.

```bash
aws ec2 create-route-table \
  --vpc-id VPC_ID \
  --tag-specifications 'ResourceType=route-table,Tags=[{Key=Name,Value=lab-public-rtb}]' \
  --query 'RouteTable.RouteTableId' --output text

aws ec2 create-route \
  --route-table-id PUBLIC_RTB_ID \
  --destination-cidr-block 0.0.0.0/0 \
  --gateway-id IGW_ID

aws ec2 associate-route-table --route-table-id PUBLIC_RTB_ID --subnet-id PUBLIC_SUBNET_ID
```

Private subnet: a dedicated route table with no default route to the internet.

```bash
aws ec2 create-route-table \
  --vpc-id VPC_ID \
  --tag-specifications 'ResourceType=route-table,Tags=[{Key=Name,Value=lab-private-rtb}]' \
  --query 'RouteTable.RouteTableId' --output text

aws ec2 associate-route-table --route-table-id PRIVATE_RTB_ID --subnet-id PRIVATE_SUBNET_ID
```

The VPC local route for `10.20.0.0/16` is created for you on each table.

## 5. Security groups as a simple ACL

Create two groups. Use them like host-level ACLs: SSH to the public group only from your source CIDR, and SSH to the private group only from the public subnet.

```bash
aws ec2 create-security-group \
  --vpc-id VPC_ID \
  --group-name lab-public-sg \
  --description "Lab ACL: SSH to public subnet hosts from the management source" \
  --query 'GroupId' --output text

aws ec2 authorize-security-group-ingress \
  --group-id PUBLIC_SG_ID \
  --ip-permissions "IpProtocol=tcp,FromPort=22,ToPort=22,IpRanges=[{CidrIp=SSH_SRC_CIDR,Description=SSH from lab management source}]"

aws ec2 create-security-group \
  --vpc-id VPC_ID \
  --group-name lab-private-sg \
  --description "Lab ACL: SSH to private subnet hosts from the public subnet" \
  --query 'GroupId' --output text

aws ec2 authorize-security-group-ingress \
  --group-id PRIVATE_SG_ID \
  --ip-permissions "IpProtocol=tcp,FromPort=22,ToPort=22,IpRanges=[{CidrIp=10.20.1.0/24,Description=SSH from lab public subnet}]"
```

New security groups already allow all outbound IPv4 traffic unless you change egress. Tighten egress later if you want the group to act as a stricter ACL.

## 6. Optional lab VM

Launch an instance only after you look up a current free-tier AMI for your region. Do not copy an AMI ID from a blog or from this repository; IDs are regional and change. Prefer a free-tier eligible instance type, attach `lab-public-sg` if the instance is in the public subnet, and use a key pair you already own. Stop or terminate the instance when you are not using it.

## 7. Tear down

Delete or terminate in reverse order: instances, security group rules and groups, route table associations, routes you added, subnets, internet gateway detach and delete, then the VPC. The script can print IDs, but it does not delete anything.
