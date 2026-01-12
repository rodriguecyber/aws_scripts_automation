S3 Bucket Creation Script (Bash + AWS CLI)

This project contains a Bash script that automates the creation of an Amazon S3 bucket with the following features:

Dynamically generated globally unique bucket name

Region-aware bucket creation (us-east-1 vs other regions)

Bucket versioning enabled

File upload to the bucket

Bucket tagging (applied after creation)

Uses IAM permissions only (no public access, no bucket policy)

Script Overview

The script performs these steps:

Parse command-line options

Validate required inputs

Create an S3 bucket in the specified region

Wait for the bucket to exist

Enable bucket versioning

Create a default file if it does not exist

Upload the file to the bucket

Apply tags to the bucket

Bucket names are created using the format:

<prefix>-<unix_timestamp>


Example:

myfirsts3bucket-1768213898

Prerequisites
1. AWS Account

You need an AWS account with an IAM user (not root) to run the script.

2. AWS CLI

AWS CLI v2 is recommended.

aws --version


Install instructions:
https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html

3. Configure AWS CLI

Configure credentials for the IAM user:

aws configure


Provide:

AWS Access Key ID

AWS Secret Access Key

Default region (e.g. eu-north-1)

Output format (json)

Required IAM Permissions

The IAM user running the script must have the following permissions:

{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:CreateBucket",
        "s3:ListBucket",
        "s3:GetBucketLocation",
        "s3:PutBucketVersioning",
        "s3:PutObject",
        "s3:GetObject",
        "s3:PutBucketTagging"
      ],
      "Resource": [
        "arn:aws:s3:::myfirsts3bucket-*",
        "arn:aws:s3:::myfirsts3bucket-*/*"
      ]
    }
  ]
}


No bucket policy is required
Block Public Access can remain enabled

Script Usage
Syntax
./create_s3_bucket.sh -p <bucket_prefix> [-r region] [-f file]

Options
Option	Description	Required	Default
-p	Bucket name prefix	 Yes	—
-r	AWS region	 No	eu-north-1
-f	File to upload	 No	welcome.txt
-h	Show usage help	 No	—
Example
./create_s3_bucket.sh -p myfirsts3bucket -r eu-north-1 -f welcome.txt

Region Handling Logic

If region is us-east-1, the bucket is created without LocationConstraint

For all other regions, LocationConstraint is required

This logic is handled automatically by the script.

Versioning

Bucket versioning is enabled using:

aws s3api put-bucket-versioning


The script waits until the bucket exists before enabling versioning to avoid consistency issues.

File Upload Behavior

If the specified file does not exist, the script:

Creates a default file

Writes:

welcome to s3 bucket


The file is then uploaded to the root of the bucket

Tagging Behavior (Important)

Amazon S3 does not support tagging at bucket creation time.

Tags are applied after creation using:

aws s3api put-bucket-tagging


Example tags:

Environment=Dev

Owner=Rodrigue

Security Notes

Buckets are private by default

Block Public Access remains enabled

No "Principal": "*" policies are used

Access is controlled entirely through IAM

Troubleshooting
Bucket not created

Ensure bucket name prefix is unique

Check IAM permissions

Verify region configuration

AccessDenied errors

Confirm IAM user has required permissions

Ensure you are not applying public bucket policies

Tagging fails

Verify s3:PutBucketTagging permission

Cleanup

To delete the bucket and all objects:

aws s3 rb s3://<bucket-name> --force

Notes

The script uses:

set -euo pipefail


which means it will stop immediately on errors.

AWS CLI region mismatches are a common source of issues.
