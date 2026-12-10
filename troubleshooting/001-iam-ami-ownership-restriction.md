# 001 — IAM AMI Ownership Restriction

| Attribute | Details |
|---|---|
| Status | Under Investigation |
| Category | Security and Access Management |
| Services | AWS IAM, EC2, STS |
| Region | us-east-2 |
| Last updated | December 9, 2026 |

## 1. Problem Statement

During IAM security hardening, an unexpected authorization behavior was discovered while restricting EC2 instance launches to approved Amazon Linux AMIs.

The IAM condition intended to restrict AMI ownership also permitted a third-party Ubuntu AMI published by Canonical.

## 2. Expected Behavior

The Terraform IAM principal should be permitted to launch approved Amazon Linux instances while unauthorized AMIs are denied.

Existing restrictions on instance type, network placement, EBS volume configuration, and resource tagging must remain intact.

## 3. Observed Behavior

| Test | Expected | Actual |
|---|---|---|
| Amazon Linux AMI | Authorized | Authorized |
| Canonical Ubuntu AMI | Denied | Authorized |

The original AMI ownership condition was:

```json
"Condition": {
    "StringEquals": {
        "ec2:Owner": "amazon"
    }
}
```

This condition did not sufficiently distinguish between the two publishers.

## 4. Technical Environment

- Windows 11
- Visual Studio Code
- PowerShell
- AWS CLI
- Terraform
- AWS IAM customer-managed policy
- Amazon EC2
- Amazon Linux 2023
- AWS Systems Manager Session Manager

## 5. Investigation

### 5.1 Inspect AMI ownership

The AWS CLI `describe-images` operation was used to examine AMI ownership metadata.

```powershell
aws ec2 describe-images --image-ids ami-07c7e8b60dec8165c ami-0a4a53369c20b0ccf --region us-east-2 --query "Images[].{ImageId:ImageId,Name:Name,OwnerId:OwnerId,OwnerAlias:ImageOwnerAlias}" --output table
```

### Findings

| Publisher | Owner ID | Owner alias |
|---|---|---|
| Amazon Linux | 137112412989 | amazon |
| Canonical | 099720109477 | amazon |

The owner alias alone was insufficient to distinguish the publishers.

### 5.2 Authorization testing

The EC2 `run-instances` operation was tested using the `--dry-run` parameter.

Dry-run testing evaluates authorization without launching an EC2 instance.

| Response | Interpretation |
|---|---|
| DryRunOperation | Authorization check passed |
| UnauthorizedOperation | Authorization check failed |

A successful authorization check does not guarantee that an actual deployment will succeed.

### 5.3 Decode authorization failures

The IAM principal was granted the following diagnostic permission:

```json
{
    "Effect": "Allow",
    "Action": "sts:DecodeAuthorizationMessage",
    "Resource": "*"
}
```

The following command illustrates how an encoded authorization failure can be decoded using PowerShell:

```powershell
aws sts decode-authorization-message --encoded-message $encodedMessage --query DecodedMessage --output text | ConvertFrom-Json
```

The `$encodedMessage` variable must contain the encoded authorization message returned by AWS.

The decoded authorization context identified the following values for the approved Amazon Linux AMI:

- `ec2:Owner`: amazon
- `aws:Account`: 137112412989

## 6. Root Cause Analysis

The original policy relied on an ownership alias that was shared by both tested AMIs.

The verified finding is that `ec2:Owner` evaluated to `amazon` for the tested Amazon Linux and Canonical Ubuntu images.

A more precise publisher restriction is therefore required.

## 7. Remediation Attempts

### Attempt 1 — Restrict by owner alias

Condition:

```json
"StringEquals": {
    "ec2:Owner": "amazon"
}
```

Result: Unsuccessful. Both tested AMIs were authorized.

### Attempt 2 — Restrict by numerical owner ID

Condition:

```json
"StringEquals": {
    "ec2:Owner": "137112412989"
}
```

Result: Unsuccessful. The approved Amazon Linux AMI was denied.

The decoded authorization context demonstrated that `ec2:Owner` contained the alias rather than the numerical account ID for the approved image.

### Attempt 3 — Evaluate resource account ownership

Proposed condition:

```json
"StringEquals": {
    "ec2:Owner": "amazon",
    "aws:ResourceAccount": "137112412989"
}
```

Status: Successful. On December 9, 2026, the revised IAM condition was implemented and validated through positive and negative EC2 authorization dry-run tests. The approved Amazon Linux AMI returned DryRunOperation, while the Canonical Ubuntu AMI returned UnauthorizedOperation, specifically identifying the AMI resource as unauthorized.

The applicability of `aws:ResourceAccount` to the public AMIs involved in EC2 launch authorization must be verified before accepting this solution.

An explicit AMI allowlist remains a potential alternative if account-based restrictions cannot be enforced reliably.

## 8. Resolution

The AMI ownership issue was successfully addressed on December 9, 2026, by combining the EC2-specific owner condition with the global resource account condition:

```json
"Condition": {
    "StringEquals": {
        "ec2:Owner": "amazon",
        "aws:ResourceAccount": "137112412989"
    }
}
```

Both conditions must evaluate to true for this statement to grant permission.

### Verified Results

| AMI | Expected response | Actual response | Result |
|---|---|---|---|
| Amazon Linux | DryRunOperation | DryRunOperation | PASS |
| Canonical Ubuntu | UnauthorizedOperation | UnauthorizedOperation | PASS |

Only the AMI ID was changed between the two tests, isolating AMI ownership as the variable under investigation.

This solution preserves dynamic Terraform AMI selection without requiring a hardcoded AMI allowlist. Its effectiveness has been verified against the two tested AMIs.

No EC2 instances were launched during testing.

The AMI ownership remediation is successful. Full policy regression testing remains outstanding before the investigation can be formally closed.

## 9. Validation and Regression Testing

| Test | Expected result | Status |
|---|---|---|
| Approved Amazon Linux AMI | Authorized | PASS |
| Canonical Ubuntu AMI | Denied | PASS |
| Unauthorized instance type | Denied | PASS |
| Unauthorized EBS volume size | Denied | PASS |
| Unauthorized EBS volume type | Denied | PASS |
| Unauthorized subnet | Denied | PASS |
| Unauthorized security group | Denied | PASS |
| Unauthorized environment tag | Denied | PASS |
| Unauthorized region | Denied | PASS |

### Automated Regression Test Results

- Date: December 10, 2026
- Script: `scripts/Test-IAMLaunchPolicy.ps1`
- Total tests: 9
- Passed: 9
- Failed: 0
- Errors: 0
- Pass rate: 100%

All tests were performed using the AWS CLI with the
`--dry-run` flag. No infrastructure was provisioned or modified.

All nine authorization response codes matched expectations.

### Authorization Denial Analysis

| Negative test | Denied resource | Assessment |
|---|---|---|
| Unauthorized AMI | AMI image | Consistent with policy |
| Unauthorized instance type | EC2 instance | Consistent with policy |
| Unauthorized EBS volume size | EBS volume | Consistent with policy |
| Unauthorized EBS volume type | EBS volume | Consistent with policy |
| Unauthorized subnet | Network interface | Consistent with policy |
| Unauthorized security group | Security group | Consistent with policy |
| Unauthorized environment tag | EC2 instance | Consistent with policy |
| Unauthorized region | EC2 instance in us-east-1 | Consistent with policy |

The regression script was enhanced to display readable
authorization denial details while suppressing PowerShell
error metadata and encoded authorization messages.

Following this enhancement, all nine regression tests
passed again with zero failures and zero unexpected errors.

The reported denied resources are consistent with the
intended IAM restrictions. Full decoding of every
authorization failure context was not performed.

No further IAM policy changes were required.

**Current results:** 2 of 9 tests passed.

The AMI ownership restriction has been successfully validated against both tested images.

The remaining tests will verify that the revised policy preserves the existing security restrictions. Although several of these restrictions passed earlier tests under previous policy versions, they remain pending against the current policy version.

All authorization tests use the EC2 `--dry-run` parameter to prevent actual resource creation.

## 10. Operational and Cost Considerations

- No additional EC2 instances were launched during the documented AMI authorization tests.
- Authorization testing uses EC2 dry-run operations.
- The existing lab instance remains unaffected by the AMI launch restriction.
- No Terraform apply is required for this investigation.
- Existing AWS Free Plan constraints remain in effect.

## 11. Lessons Learned

- An AMI owner alias is not necessarily equivalent to a unique publisher account ID.
- IAM condition keys must be evaluated according to their actual authorization context.
- Resource metadata alone does not establish which condition keys are available during authorization.
- Both positive and negative authorization tests are necessary when implementing least-privilege policies.
- STS authorization message decoding provides valuable diagnostic evidence.
- Failed remediation attempts should be documented to prevent repeated mistakes.

## 12. Technical References

- [AWS EC2 IAM policies](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/iam-policies-for-amazon-ec2.html)
- [AWS global condition context keys](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_condition-keys.html)
- [AWS EC2 service authorization reference](https://docs.aws.amazon.com/service-authorization/latest/reference/list_amazonec2.html)
- [AWS CLI describe-images](https://docs.aws.amazon.com/cli/latest/reference/ec2/describe-images.html)
- [AWS CLI run-instances](https://docs.aws.amazon.com/cli/latest/reference/ec2/run-instances.html)
- [AWS CLI decode-authorization-message](https://docs.aws.amazon.com/cli/latest/reference/sts/decode-authorization-message.html)

## 13. Change History

| Date | Update |
|---|---|
| December 9, 2026 | Initial troubleshooting entry documenting verified findings, unsuccessful remediation attempts, and pending investigation. |