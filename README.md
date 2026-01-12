

#  AWS Automation Scripts Documentation

**Project Tag:** `Project=AutomationLab`
**Region (default):** `eu-north-1`

All scripts use **AWS CLI** and **Bash strict mode** to safely create and clean AWS resources.

---

##  Common Requirements (For All Scripts)

Before running any script:

1. **AWS CLI installed**

   ```bash
   aws --version
   ```

2. **AWS credentials configured**

   ```bash
   aws configure
   ```

3. **Required IAM permissions**

   * EC2 (instances, security groups, key pairs)
   * S3 (buckets, objects, versioning, tagging)
   * SSM (AMI parameter)

4. **Bash**

   * Linux / macOS / WSL recommended

---

#  EC2 INSTANCE CREATION SCRIPT

##  Purpose

Creates an EC2 instance with:

* Latest Amazon Linux 2023 AMI
* Custom or default VPC
* Tagged for cleanup automation
* Key pair auto-created if missing

---

##  Features

* Uses **SSM Parameter Store** to fetch AMI
* Uses **default VPC** automatically
* Applies **Project tag**
* Waits until instance is running

---

##  Usage

```bash
bash create_ec2.sh --key-name mykey
```

### Optional parameters

```bash
--region eu-north-1
--instance-type t3.micro
--vpc-id vpc-xxxx
```

---

## Tags Applied

```text
Project=AutomationLab
```

---

## Output

* Instance ID
* Public IP
* VPC ID
* Subnet ID

---

# SECURITY GROUP CREATION SCRIPT

## Purpose

Creates or reuses a security group with:

* SSH (22) access
* HTTP (80) access
* Tagged for cleanup

---

##  Features

* Idempotent (won’t recreate existing SG)
* Automatically applies ingress rules
* Uses AWS-recommended tagging format

---

##  Usage

```bash
bash create_sg.sh
```

### Optional parameters

```bash
--name AutomationLab
--description "DevOps Security Group"
--region eu-north-1
```

---

##  Ingress Rules

| Port | Protocol | Source    |
| ---- | -------- | --------- |
| 22   | TCP      | 0.0.0.0/0 |
| 80   | TCP      | 0.0.0.0/0 |

---

## Tags Applied

```text
Project=AutomationLab
```

---

#  S3 BUCKET CREATION SCRIPT

##  Purpose

Creates a uniquely named S3 bucket with:

* Versioning enabled
* Project tagging
* File upload automation

---

##  Features

* Region-aware bucket creation
* Handles `us-east-1` special case
* Auto-creates upload file if missing
* Safe tagging for cleanup

---

##  Usage

```bash
bash create_s3.sh -p mybucket
```

### Optional parameters

```bash
-r eu-north-1
-f welcome.txt
```

---

##  Bucket Naming

```text
<prefix>-<timestamp>
```

Example:

```text
mybucket-1768213898
```

---

## Tags Applied

```text
Project=AutomationLab
```

---

##  Bucket Configuration

*  Versioning enabled
*  File uploaded to root
* No public access (secure by default)

---

#  CLEANUP RESOURCES SCRIPT

##  Purpose

Safely deletes **only** resources created by these scripts using **tags**.

---

##  Safety Principle

> **Only resources with `Project=AutomationLab` are deleted**

No tags → no deletion 

---

##  Resources Cleaned

| Resource        | Method                  |
| --------------- | ----------------------- |
| EC2 Instances   | `terminate-instances`   |
| Security Groups | `delete-security-group` |
| S3 Buckets      | Version-aware deletion  |

---

##  Usage

```bash
./cleanup_resources.sh
```

No parameters required.

---

##  S3 Cleanup Logic (Important)

Because versioning is enabled:

1. Deletes **all object versions**
2. Deletes **delete markers**
3. Deletes the bucket

Prevents AWS error:

```text
BucketNotEmpty
```

---

## Filtering Logic

```bash
--filters Name=tag:Project,Values=AutomationLab
```

This ensures:

* Safe deletion
* No accidental resource loss

---

#  Bash Safety Standards Used

All scripts use:

```bash
set -euo pipefail
```

| Flag          | Meaning                      |
| ------------- | ---------------------------- |
| `-e`          | Exit on error                |
| `-u`          | Fail on unset variables      |
| `-o pipefail` | Fail on piped command errors |



