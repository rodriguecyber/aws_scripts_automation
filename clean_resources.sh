#!/bin/bash
set -euo pipefail

REGION="eu-north-1"
TAG_KEY="Project"
TAG_VALUE="AutomationLab"

echo "Cleaning up resources with tag $TAG_KEY=$TAG_VALUE in $REGION"

############################
# EC2 INSTANCES
############################
echo "Terminating EC2 instances..."

INSTANCE_IDS=$(aws ec2 describe-instances \
  --region "$REGION" \
  --filters "Name=tag:$TAG_KEY,Values=$TAG_VALUE" \
  --query "Reservations[].Instances[].InstanceId" \
  --output text)

if [[ -n "$INSTANCE_IDS" ]]; then
  aws ec2 terminate-instances \
    --region "$REGION" \
    --instance-ids $INSTANCE_IDS
else
  echo "No EC2 instances found"
fi

############################
# SECURITY GROUPS
############################
echo "Deleting Security Groups..."

SGS=$(aws ec2 describe-security-groups \
  --region "$REGION" \
  --filters "Name=tag:$TAG_KEY,Values=$TAG_VALUE" \
  --query "SecurityGroups[].GroupId" \
  --output text)

if [[ -z "$SGS" ]]; then
  echo "No Security Groups found"
else
  for SG in $SGS; do
    echo "Deleting SG $SG"
    aws ec2 delete-security-group --group-id "$SG" --region "$REGION"
  done
fi

############################
# S3 BUCKETS
############################
echo "Deleting S3 buckets..."

S3BUCKETS=$(aws s3api list-buckets \
  --query "Buckets[].Name" \
  --output text)

for BUCKET in $S3BUCKETS; do
  TAG=$(aws s3api get-bucket-tagging \
    --bucket "$BUCKET" \
    --query "TagSet[?Key=='$TAG_KEY'].Value" \
    --output text 2>/dev/null || true)

  if [[ "$TAG" == "$TAG_VALUE" ]]; then
    echo "Emptying bucket $BUCKET"

    # Delete all versions
    aws s3api list-object-versions \
      --bucket "$BUCKET" \
      --query '{Objects: Versions[].{Key:Key,VersionId:VersionId}}' \
      --output json > versions.json || true

    aws s3api delete-objects \
      --bucket "$BUCKET" \
      --delete file://versions.json || true

    # Delete delete markers
    aws s3api list-object-versions \
      --bucket "$BUCKET" \
      --query '{Objects: DeleteMarkers[].{Key:Key,VersionId:VersionId}}' \
      --output json > markers.json || true

    aws s3api delete-objects \
      --bucket "$BUCKET" \
      --delete file://markers.json || true

    aws s3api delete-bucket --bucket "$BUCKET" --region "$REGION"
    echo "Deleted bucket $BUCKET"
  fi
done

echo "Cleanup completed successfully "
