#!/bin/bash

set -euo pipefail



#default variables

TAG_KEY="Project"
TAG_VALUE="AutomationLab"
REGION="eu-north-1"
FILE="welcome.txt"
PREFIX=""
usage(){
echo "Usage: $0 [-r region  ] [-p bucket_prefix]"
echo "-r AWS region (default eu-north-1)"
echo "-p bucket name prefix (required)"
echo "-f file to upload (default to welcome.txt)"
exit 1
}


# options parsing

while getopts "r:p:f:h" opt; do

  case ${opt} in
   r ) REGION=$OPTARG ;;
   p ) PREFIX=$OPTARG ;;
   f ) FILE=$OPTARG ;;
   h ) usage ;;
   * ) usage ;;
  esac
done


if [[ -z "$PREFIX" ]]; then
 echo "PREFIX and FILE are required with values"

exit 1
fi

TIMESTAMP=$(date +%s)
BUCKET_NAME="${PREFIX}-${TIMESTAMP}"

echo "creating s3 bucket ${BUCKET_NAME} in ${REGION}"

if [ "$REGION" == "us-east-1" ]; then
  aws s3api create-bucket \
  --bucket "$BUCKET_NAME" \
  --region "$REGION"
else
 aws s3api create-bucket \
  --bucket "$BUCKET_NAME" \
  --region "$REGION" \
  --create-bucket-configuration LocationConstraint="$REGION"
fi

echo "adding tags"
aws s3api put-bucket-tagging \
    --bucket "$BUCKET_NAME" \
    --tagging "TagSet=[{Key=$TAG_KEY,Value=$TAG_VALUE}]" 


# enable file versioning

echo "enable versioning"
aws s3api put-bucket-versioning\
  --bucket "$BUCKET_NAME" \
  --region "$REGION" \
  --versioning-configuration Status=Enabled
  
# file upload
if [ ! -f "$FILE" ]; then
  echo "file $FILE not found."
  echo "creating default file.."

  echo "welcome to s3 bucket">"$FILE"
fi

aws s3 cp "$FILE" "s3://$BUCKET_NAME/$FILE"

echo "Bucket created successfully"
echo "Bucket name: $BUCKET_NAME"
