# Operational Automation

This directory contains reusable PowerShell scripts developed
to automate AWS CloudOps operations and security validation.

## IAM Launch Policy Regression Testing

**Script:** `Test-IAMLaunchPolicy.ps1`

### Purpose

Validate EC2 launch authorization restrictions enforced by the
lab's customer-managed IAM policy.

The script automates positive and negative authorization tests
using AWS CLI dry-run operations.

### Prerequisites

- PowerShell
- AWS CLI configured with appropriate credentials
- Existing IAM policy and associated AWS infrastructure
- Valid AMI, subnet, security group, and instance profile identifiers

### Execution

Run the script from the repository root using PowerShell.

```powershell
.\scripts\Test-IAMLaunchPolicy.ps1 `
    -subnetId "<approved-subnet-id>" `
    -securityGroupId "<approved-security-group-id>" `
    -instanceProfile "<instance-profile-name>" `
    -unauthorizedSubnetId "<unauthorized-subnet-id>" `
    -unauthorizedSecurityGroupId "<unauthorized-security-group-id>" `
    -unauthorizedRegion "us-east-1" `
    -regionalAmiId "<regional-ami-id>" `
    -regionalSubnetId "<regional-subnet-id>" `
    -regionalSecurityGroupId "<regional-security-group-id>"
```

Replace the placeholders with valid identifiers for the
target AWS environment.

### Parameter Reference

| Parameter | Purpose |
|---|---|
| `subnetId` | Approved public subnet |
| `securityGroupId` | Approved security group |
| `instanceProfile` | Approved EC2 IAM instance profile |
| `unauthorizedSubnetId` | Subnet outside the permitted launch configuration |
| `unauthorizedSecurityGroupId` | Security group outside the permitted launch configuration |
| `unauthorizedRegion` | Region outside the permitted launch region |
| `regionalAmiId` | Valid AMI in the unauthorized region |
| `regionalSubnetId` | Valid subnet in the unauthorized region |
| `regionalSecurityGroupId` | Valid security group in the unauthorized region |

All nine parameters are mandatory.

### Expected Output

Each test reports its expected and actual authorization
response, followed by an overall regression test summary.

```text
===== Regression Test Summary =====
Total:  9
Passed: 9
Failed: 0
Errors: 0
```

AWS returns `DryRunOperation` when authorization succeeds
and `UnauthorizedOperation` when authorization is denied.

The script interprets these responses and reports whether
each test behaved as expected.

### Test Coverage

| Test Scenario | Expected Authorization |
|---|---|
| Approved Amazon Linux AMI | Allowed |
| Unauthorized Canonical Ubuntu AMI | Denied |
| Unauthorized instance type | Denied |
| Unauthorized EBS volume size | Denied |
| Unauthorized EBS volume type | Denied |
| Unauthorized subnet | Denied |
| Unauthorized security group | Denied |
| Unauthorized environment tag | Denied |
| Unauthorized AWS region | Denied |

### Safety Controls

- Restricts execution to EC2 RunInstances operations.
- Requires the AWS CLI dry-run flag.
- Rejects arguments containing the no-dry-run flag.
- Explicitly appends the dry-run flag before execution.
- Does not provision additional EC2 instances.

### PowerShell Techniques Demonstrated

- Parameter validation
- Reusable functions
- Argument splatting
- Array cloning and manipulation
- Regular expression matching and replacement
- Custom PowerShell objects
- Conditional logic
- Pipeline filtering
- Automated test result aggregation

### Result Classification

| Result | Meaning |
|---|---|
| PASS | Actual authorization response matches expectations |
| FAIL | Authorization response differs from expectations |
| ERROR | An unexpected response prevents reliable evaluation |

### Verified Results

Test date: December 10, 2026

- Total tests: 9
- Passed: 9
- Failed: 0
- Unexpected errors: 0
- Pass rate: 100%
- Additional EC2 instances provisioned: 0

### Current Limitations

- AMI identifiers are currently hardcoded and may require updates.
- Tests validate specific authorization scenarios rather than
  the entire IAM policy.
- Full authorization failure context decoding is not automated.
- CI/CD-compatible process exit codes are not yet implemented.

### Related Documentation

- [Regression Testing Script](Test-IAMLaunchPolicy.ps1)
- [IAM Troubleshooting Investigation](../troubleshooting/001-iam-ami-ownership-restriction.md)
- [Main Project Documentation](../README.md)