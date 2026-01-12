#!/usr/bin/env bash
set -euo pipefail

# Default values
INSTANCE_TYPE="t3.micro"
TAG="Project=AutomationLab"
REGION="eu-north-1"
KEY_NAME=""
VPC_ID=""

# Usage function
usage () {
    echo "Usage: $0 [OPTIONS]"
    echo
    echo "Options:"
    echo "  --region REGION       AWS Region (default: eu-north-1)"
    echo "  --key-name NAME       EC2 key pair name (required)"
    echo "  --instance-type TYPE  EC2 instance type (default: t3.micro)"
    echo "  --tag KEY=value       Tag for EC2 instance"
    echo "  --vpc-id VPC_ID       VPC ID to launch EC2 in (optional)"
    echo "  --help                Show this help message"
    exit 1
}

# Parse CLI arguments
while [[ $# -gt 0 ]]; do
    case "$1" in
        --region)
            REGION="$2"
            shift 2
            ;;
        --instance-type)
            INSTANCE_TYPE="$2"
            shift 2
            ;;
        --key-name)
            KEY_NAME="$2"
            shift 2
            ;;
        --tag)
            TAG="$2"
            shift 2
            ;;
        --vpc-id)
            VPC_ID="$2"
            shift 2
            ;;
        --help)
            usage
            ;;
        *)
            echo "Unknown parameter: $1"
            usage
            ;;
    esac
done

# Validate key-name
if [[ -z "$KEY_NAME" ]]; then
    echo "--key-name option required"
    exit 1
fi

# Parse tag
TAG_KEY="${TAG%%=*}"
TAG_NAME="${TAG#*=}"

# Fetch AMI ID
AMI_ID=$(aws ssm get-parameter \
  --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 \
  --region "$REGION" \
  --query "Parameter.Value" \
  --output text)

if [[ -z "$AMI_ID" || "$AMI_ID" == "None" ]]; then
    echo "Failed to get AMI ID in $REGION"
    exit 1
fi

echo "Using AMI: $AMI_ID"

# Create key pair if it doesn't exist
if ! aws ec2 describe-key-pairs --key-names "$KEY_NAME" --region "$REGION" >/dev/null 2>&1; then
    echo "Creating EC2 key pair: $KEY_NAME"
    aws ec2 create-key-pair \
        --key-name "$KEY_NAME" \
        --region "$REGION" \
        --query "KeyMaterial" \
        --output text > "${KEY_NAME}.pem"
    chmod 400 "${KEY_NAME}.pem"
else
    echo "Key pair $KEY_NAME already exists, skipping creation"
fi

# Determine VPC
if [[ -z "$VPC_ID" ]]; then
    # Use default VPC
    VPC_ID=$(aws ec2 describe-vpcs \
        --filters "Name=isDefault,Values=true" \
        --region "$REGION" \
        --query "Vpcs[0].VpcId" \
        --output text)
    if [[ -z "$VPC_ID" || "$VPC_ID" == "None" ]]; then
        echo " No default VPC found in region $REGION. Please create a VPC first."
        exit 1
    fi
    echo "Using default VPC: $VPC_ID"
else
    echo "Using provided VPC: $VPC_ID"
fi

# Find a subnet in the selected VPC
SUBNET_ID=$(aws ec2 describe-subnets \
    --filters "Name=vpc-id,Values=$VPC_ID" \
    --region "$REGION" \
    --query "Subnets[0].SubnetId" \
    --output text)

if [[ -z "$SUBNET_ID" || "$SUBNET_ID" == "None" ]]; then
    echo "No subnet found in VPC $VPC_ID. Please create a subnet before launching EC2."
    exit 1
fi

echo "Using Subnet: $SUBNET_ID"

# Launch EC2 instance
INSTANCE_ID=$(aws ec2 run-instances \
    --image-id "$AMI_ID" \
    --instance-type "$INSTANCE_TYPE" \
    --subnet-id "$SUBNET_ID" \
    --key-name "$KEY_NAME" \
    --region "$REGION" \
    --tag-specifications "ResourceType=instance,Tags=[{Key=${TAG_KEY},Value=${TAG_NAME}}]" \
    --query "Instances[0].InstanceId" \
    --output text)

# Waiting until instance is running
aws ec2 wait instance-running \
    --instance-ids "$INSTANCE_ID" \
    --region "$REGION"

# Fetch public IP
PUBLIC_IP=$(aws ec2 describe-instances \
    --instance-id "$INSTANCE_ID" \
    --region "$REGION" \
    --query "Reservations[0].Instances[0].PublicIpAddress" \
    --output text)

echo "===================================="
echo "EC2 Instance Created Successfully"
echo "Instance ID : $INSTANCE_ID"
echo "Public IP   : $PUBLIC_IP"
echo "VPC ID      : $VPC_ID"
echo "Tag         : $TAG"
echo "Subnet ID   : $SUBNET_ID"
echo "===================================="
