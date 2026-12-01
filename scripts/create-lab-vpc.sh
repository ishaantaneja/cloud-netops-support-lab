#!/usr/bin/env bash
# Create the lab VPC described in docs/aws-vpc-setup.md.
# Uses AWS CLI output for resource IDs. This script does not embed account IDs,
# access keys, or preset VPC, subnet, gateway or security-group IDs.
#
# Required environment:
#   AWS_REGION     AWS region, for example ap-south-1
#   AWS_AZ         Availability Zone in that region, for example ap-south-1a
#   SSH_SRC_CIDR   Source CIDR allowed to SSH to the public security group
#
# Optional:
#   VPC_CIDR, PUBLIC_SUBNET_CIDR, PRIVATE_SUBNET_CIDR
#
# The script prints the IDs AWS returns. Record them locally. It does not
# launch an instance and it does not delete resources.

set -euo pipefail

: "${AWS_REGION:?Set AWS_REGION to your AWS region.}"
: "${AWS_AZ:?Set AWS_AZ to an Availability Zone in AWS_REGION.}"
: "${SSH_SRC_CIDR:?Set SSH_SRC_CIDR to the CIDR allowed to SSH (for example a /32).}"

VPC_CIDR="${VPC_CIDR:-10.20.0.0/16}"
PUBLIC_SUBNET_CIDR="${PUBLIC_SUBNET_CIDR:-10.20.1.0/24}"
PRIVATE_SUBNET_CIDR="${PRIVATE_SUBNET_CIDR:-10.20.2.0/24}"

export AWS_DEFAULT_REGION="${AWS_REGION}"

echo "Creating lab VPC in ${AWS_REGION} (${AWS_AZ})"

VPC_ID="$(aws ec2 create-vpc \
  --cidr-block "${VPC_CIDR}" \
  --tag-specifications "ResourceType=vpc,Tags=[{Key=Name,Value=lab-vpc}]" \
  --query 'Vpc.VpcId' --output text)"

aws ec2 modify-vpc-attribute --vpc-id "${VPC_ID}" --enable-dns-support
aws ec2 modify-vpc-attribute --vpc-id "${VPC_ID}" --enable-dns-hostnames
aws ec2 wait vpc-available --vpc-ids "${VPC_ID}"

PUBLIC_SUBNET_ID="$(aws ec2 create-subnet \
  --vpc-id "${VPC_ID}" \
  --cidr-block "${PUBLIC_SUBNET_CIDR}" \
  --availability-zone "${AWS_AZ}" \
  --tag-specifications "ResourceType=subnet,Tags=[{Key=Name,Value=lab-public-subnet}]" \
  --query 'Subnet.SubnetId' --output text)"

PRIVATE_SUBNET_ID="$(aws ec2 create-subnet \
  --vpc-id "${VPC_ID}" \
  --cidr-block "${PRIVATE_SUBNET_CIDR}" \
  --availability-zone "${AWS_AZ}" \
  --tag-specifications "ResourceType=subnet,Tags=[{Key=Name,Value=lab-private-subnet}]" \
  --query 'Subnet.SubnetId' --output text)"

aws ec2 modify-subnet-attribute --subnet-id "${PUBLIC_SUBNET_ID}" --map-public-ip-on-launch

IGW_ID="$(aws ec2 create-internet-gateway \
  --tag-specifications "ResourceType=internet-gateway,Tags=[{Key=Name,Value=lab-igw}]" \
  --query 'InternetGateway.InternetGatewayId' --output text)"

aws ec2 attach-internet-gateway --vpc-id "${VPC_ID}" --internet-gateway-id "${IGW_ID}"

PUBLIC_RTB_ID="$(aws ec2 create-route-table \
  --vpc-id "${VPC_ID}" \
  --tag-specifications "ResourceType=route-table,Tags=[{Key=Name,Value=lab-public-rtb}]" \
  --query 'RouteTable.RouteTableId' --output text)"

aws ec2 create-route \
  --route-table-id "${PUBLIC_RTB_ID}" \
  --destination-cidr-block 0.0.0.0/0 \
  --gateway-id "${IGW_ID}" >/dev/null

aws ec2 associate-route-table --route-table-id "${PUBLIC_RTB_ID}" --subnet-id "${PUBLIC_SUBNET_ID}" >/dev/null

PRIVATE_RTB_ID="$(aws ec2 create-route-table \
  --vpc-id "${VPC_ID}" \
  --tag-specifications "ResourceType=route-table,Tags=[{Key=Name,Value=lab-private-rtb}]" \
  --query 'RouteTable.RouteTableId' --output text)"

aws ec2 associate-route-table --route-table-id "${PRIVATE_RTB_ID}" --subnet-id "${PRIVATE_SUBNET_ID}" >/dev/null

PUBLIC_SG_ID="$(aws ec2 create-security-group \
  --vpc-id "${VPC_ID}" \
  --group-name lab-public-sg \
  --description "Lab ACL: SSH to public subnet hosts from the management source" \
  --query 'GroupId' --output text)"

aws ec2 authorize-security-group-ingress \
  --group-id "${PUBLIC_SG_ID}" \
  --ip-permissions "IpProtocol=tcp,FromPort=22,ToPort=22,IpRanges=[{CidrIp=${SSH_SRC_CIDR},Description=SSH from lab management source}]" >/dev/null

PRIVATE_SG_ID="$(aws ec2 create-security-group \
  --vpc-id "${VPC_ID}" \
  --group-name lab-private-sg \
  --description "Lab ACL: SSH to private subnet hosts from the public subnet" \
  --query 'GroupId' --output text)"

aws ec2 authorize-security-group-ingress \
  --group-id "${PRIVATE_SG_ID}" \
  --ip-permissions "IpProtocol=tcp,FromPort=22,ToPort=22,IpRanges=[{CidrIp=${PUBLIC_SUBNET_CIDR},Description=SSH from lab public subnet}]" >/dev/null

cat <<EOF
Lab VPC created. Record these IDs locally. Do not commit them.

AWS_REGION=${AWS_REGION}
AWS_AZ=${AWS_AZ}
VPC_ID=${VPC_ID}
VPC_CIDR=${VPC_CIDR}
PUBLIC_SUBNET_ID=${PUBLIC_SUBNET_ID}
PUBLIC_SUBNET_CIDR=${PUBLIC_SUBNET_CIDR}
PRIVATE_SUBNET_ID=${PRIVATE_SUBNET_ID}
PRIVATE_SUBNET_CIDR=${PRIVATE_SUBNET_CIDR}
IGW_ID=${IGW_ID}
PUBLIC_RTB_ID=${PUBLIC_RTB_ID}
PRIVATE_RTB_ID=${PRIVATE_RTB_ID}
PUBLIC_SG_ID=${PUBLIC_SG_ID}
PRIVATE_SG_ID=${PRIVATE_SG_ID}
SSH_SRC_CIDR=${SSH_SRC_CIDR}
EOF
