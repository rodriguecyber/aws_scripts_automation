#!/usr/bin/env bash
set -euo pipefail

# Default values
TAG_KEY="Project"
TAG_VALUE="AutomationLab"
SG_NAME="devops-sg"
SG_DESC="DevOps Security Group"
REGION="eu-north-1"

# Options Usage

usage() {
  echo "Usage: $0 [OPTIONS]"
  echo
  echo "Options:"
  echo "  --name NAME        Security group name (default: devops-sg)"
  echo "  --description DESC Security group description (default: 'DevOps Security Group')"
  echo "  --region REGION    AWS region (default: eu-north-1)"
  echo "  --help             Show this help message"
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --name)
      SG_NAME="$2"
      shift 2
      ;;
    --description)
      SG_DESC="$2"
      shift 2
      ;;
    --region)
      REGION="$2"
      shift 2
      ;;
    --help)
      usage
      ;;
    *)
      echo "Unknown option: $1"
      usage
      ;;
  esac
done


echo "Creating security group '$SG_NAME' in region $REGION..."

EXISTING_SG_ID=$(aws ec2 describe-security-groups \
  --filters "Name=group-name, Values=$SG_NAME" \
  --region "$REGION" \
    --query "SecurityGroups[0].GroupId" \
  --output text 2>/dev/null || echo "")

if [[ -n "$EXISTING_SG_ID" && "$EXISTING_SG_ID" != "None" ]]; then
    echo "Security group $SG_NAME already exists with ID: $EXISTING_SG_ID"
    SG_ID="$EXISTING_SG_ID"
else
SG_ID=$(aws ec2 create-security-group \
  --group-name "$SG_NAME" \
  --description "$SG_DESC" \
  --region "$REGION" \
  --query "GroupId" \
  --tag-specifications "ResourceType=security-group, Tags=[{Key=$TAG_KEY,Value=$TAG_VALUE}]" \
  --output text)
echo "Security group created with ID: $SG_ID"
fi

echo "Adding ingress rules for SSH (22) and HTTP (80)..."

aws ec2 authorize-security-group-ingress \
  --group-id "$SG_ID" \
  --protocol tcp \
  --port 22 \
  --cidr 0.0.0.0/0 \
  --region "$REGION"  2>/dev/null || echo "SSH rule already exists"

aws ec2 authorize-security-group-ingress \
  --group-id "$SG_ID" \
  --protocol tcp \
  --port 80 \
  --cidr 0.0.0.0/0 \
  --region "$REGION" 2>/dev/null || echo "HTTP rule already exists"


echo "Displaying security group rules..."

echo "===================================="
echo "Security Group ID: $SG_ID"
echo "Name: $SG_NAME"
echo "Region: $REGION"
echo "Rules:"
aws ec2 describe-security-groups \
  --group-ids "$SG_ID" \
  --region "$REGION" \
  --query "SecurityGroups[0].[GroupId, GroupName, IpPermissions][0]" \
  --output text

