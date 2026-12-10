param (
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^subnet-[0-9a-f]{8}([0-9a-f]{9})?$')]
    [string]$subnetId,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^sg-[0-9a-f]{8}([0-9a-f]{9})?$')]
    [string]$securityGroupId,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[a-zA-Z0-9_+=,.@-]{1,128}$')]
    [string]$instanceProfile,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^subnet-[0-9a-f]{8}([0-9a-f]{9})?$')]
    [string]$unauthorizedSubnetId,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^sg-[0-9a-f]{8}([0-9a-f]{9})?$')]
    [string]$unauthorizedSecurityGroupId,

    [Parameter(Mandatory = $true)]
    [ValidateSet("us-east-1")]
    [string]$unauthorizedRegion,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^ami-[0-9a-f]{8}([0-9a-f]{9})?$')]
    [string]$regionalAmiId,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^subnet-[0-9a-f]{8}([0-9a-f]{9})?$')]
    [string]$regionalSubnetId,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^sg-[0-9a-f]{8}([0-9a-f]{9})?$')]
    [string]$regionalSecurityGroupId
)
# IAM EC2 Launch Policy Regression Tests
# All launch authorization tests must use --dry-run.

$region = "us-east-2"
$approvedAmi = "ami-07c7e8b60dec8165c"
$unauthorizedAmi = "ami-0a4a53369c20b0ccf"

$instanceType = "t3.micro"
$volumeSize = 8
$volumeType = "gp3"
$environment = "Lab"

$baseArguments = @(
    "ec2"
    "run-instances"
    "--image-id", $approvedAmi
    "--instance-type", $instanceType
    "--subnet-id", $subnetId
    "--security-group-ids", $securityGroupId
    "--iam-instance-profile", "Name=$instanceProfile"
    "--associate-public-ip-address"
    "--block-device-mappings", "DeviceName=/dev/xvda,Ebs={VolumeSize=$volumeSize,VolumeType=$volumeType,DeleteOnTermination=true}"
    "--tag-specifications", "ResourceType=instance,Tags=[{Key=Environment,Value=$environment}]"
    "--region", $region
    "--dry-run"
)

function Invoke-LaunchTest {
    param (
        [string]$testName,
        [string[]]$cliArguments,
        [string]$expectedResponse
    )

    if (
        $cliArguments -notcontains "--dry-run" -or
        $cliArguments -contains "--no-dry-run"
    ) {
        throw "Safety violation: Only dry-run operations are permitted."
    }
    if (
        $cliArguments[0] -cne "ec2" -or
        $cliArguments[1] -cne "run-instances"
    ) {
        throw "Safety violation: Only EC2 RunInstances tests are permitted."
    }

    $safeArguments = @($cliArguments | Where-Object { $_ -cne "--dry-run" })

    $output = aws @safeArguments --dry-run 2>&1
    $response = $output | Out-String

    $actualResponse = "Unknown"

    if ($response -match 'An error occurred \(([^)]+)\)') {
        $actualResponse = $Matches[1]
    }

    if ($actualResponse -eq $expectedResponse) {
        Write-Host "[PASS] $testName" -ForegroundColor Green
    }
    elseif ($actualResponse -in @("DryRunOperation", "UnauthorizedOperation")) {
        Write-Host "[FAIL] $testName" -ForegroundColor Red
    }
    else {
        Write-Host "[ERROR] $testName" -ForegroundColor Yellow
    }

    Write-Host "  Expected: $expectedResponse"
    Write-Host "  Actual:   $actualResponse"
    if ($actualResponse -eq "UnauthorizedOperation") {
        $details = $response -replace '(?s)^.*?(aws: \[ERROR\]:)', '$1'
        $details = $details -replace '(?s)Encoded authorization failure message:.*$', ''

        Write-Host "  Authorization details:"
        Write-Host $details.Trim()
    }

    return [PSCustomObject]@{
        TestName = $testName
        Expected = $expectedResponse
        Actual   = $actualResponse
        Passed   = ($actualResponse -eq $expectedResponse)
    }
}

$results = @()

$results += Invoke-LaunchTest `
    -testName "Approved Amazon Linux AMI" `
    -cliArguments $baseArguments `
    -expectedResponse "DryRunOperation"

$unauthorizedAmiArguments = $baseArguments.Clone()

$amiIndex = [array]::IndexOf($unauthorizedAmiArguments, "--image-id")
$unauthorizedAmiArguments[$amiIndex + 1] = $unauthorizedAmi

$results += Invoke-LaunchTest `
    -testName "Unauthorized Canonical Ubuntu AMI" `
    -cliArguments $unauthorizedAmiArguments `
    -expectedResponse "UnauthorizedOperation"

$unauthorizedTypeArguments = $baseArguments.Clone()

$typeIndex = [array]::IndexOf($unauthorizedTypeArguments, "--instance-type")
$unauthorizedTypeArguments[$typeIndex + 1] = "t3.small"

$results += Invoke-LaunchTest `
    -testName "Unauthorized instance type" `
    -cliArguments $unauthorizedTypeArguments `
    -expectedResponse "UnauthorizedOperation"

$unauthorizedSizeArguments = $baseArguments.Clone()

$volumeIndex = [array]::IndexOf($unauthorizedSizeArguments, "--block-device-mappings")
$unauthorizedSizeArguments[$volumeIndex + 1] = "DeviceName=/dev/xvda,Ebs={VolumeSize=16,VolumeType=$volumeType,DeleteOnTermination=true}"

$results += Invoke-LaunchTest `
    -testName "Unauthorized EBS volume size" `
    -cliArguments $unauthorizedSizeArguments `
    -expectedResponse "UnauthorizedOperation"

$unauthorizedVolumeTypeArguments = $baseArguments.Clone()

$volumeTypeIndex = [array]::IndexOf($unauthorizedVolumeTypeArguments, "--block-device-mappings")
$unauthorizedVolumeTypeArguments[$volumeTypeIndex + 1] = "DeviceName=/dev/xvda,Ebs={VolumeSize=$volumeSize,VolumeType=gp2,DeleteOnTermination=true}"

$results += Invoke-LaunchTest `
    -testName "Unauthorized EBS volume type" `
    -cliArguments $unauthorizedVolumeTypeArguments `
    -expectedResponse "UnauthorizedOperation"

$unauthorizedSubnetArguments = $baseArguments.Clone()

$subnetIndex = [array]::IndexOf($unauthorizedSubnetArguments, "--subnet-id")
$unauthorizedSubnetArguments[$subnetIndex + 1] = $unauthorizedSubnetId

$results += Invoke-LaunchTest `
    -testName "Unauthorized subnet" `
    -cliArguments $unauthorizedSubnetArguments `
    -expectedResponse "UnauthorizedOperation"

$unauthorizedSecurityGroupArguments = $baseArguments.Clone()

$securityGroupIndex = [array]::IndexOf($unauthorizedSecurityGroupArguments, "--security-group-ids")
$unauthorizedSecurityGroupArguments[$securityGroupIndex + 1] = $unauthorizedSecurityGroupId

$results += Invoke-LaunchTest `
    -testName "Unauthorized security group" `
    -cliArguments $unauthorizedSecurityGroupArguments `
    -expectedResponse "UnauthorizedOperation"

$unauthorizedEnvironmentArguments = $baseArguments.Clone()

$tagIndex = [array]::IndexOf($unauthorizedEnvironmentArguments, "--tag-specifications")
$unauthorizedEnvironmentArguments[$tagIndex + 1] = "ResourceType=instance,Tags=[{Key=Environment,Value=Production}]"

$results += Invoke-LaunchTest `
    -testName "Unauthorized environment tag" `
    -cliArguments $unauthorizedEnvironmentArguments `
    -expectedResponse "UnauthorizedOperation"

$unauthorizedRegionArguments = $baseArguments.Clone()

$regionIndex = [array]::IndexOf($unauthorizedRegionArguments, "--region")
$unauthorizedRegionArguments[$regionIndex + 1] = $unauthorizedRegion

$amiIndex = [array]::IndexOf($unauthorizedRegionArguments, "--image-id")
$unauthorizedRegionArguments[$amiIndex + 1] = $regionalAmiId

$subnetIndex = [array]::IndexOf($unauthorizedRegionArguments, "--subnet-id")
$unauthorizedRegionArguments[$subnetIndex + 1] = $regionalSubnetId

$securityGroupIndex = [array]::IndexOf($unauthorizedRegionArguments, "--security-group-ids")
$unauthorizedRegionArguments[$securityGroupIndex + 1] = $regionalSecurityGroupId

$results += Invoke-LaunchTest `
    -testName "Unauthorized region" `
    -cliArguments $unauthorizedRegionArguments `
    -expectedResponse "UnauthorizedOperation"

$totalTests = $results.Count

$passedTests = @($results | Where-Object { $_.Passed -eq $true }).Count

$failedTests = @($results | Where-Object {
        $_.Passed -eq $false -and
        $_.Actual -in @("DryRunOperation", "UnauthorizedOperation")
    }).Count

$errorTests = $totalTests - $passedTests - $failedTests

Write-Host "`n===== Regression Test Summary ====="
Write-Host "Total:  $totalTests"
Write-Host "Passed: $passedTests" -ForegroundColor Green
Write-Host "Failed: $failedTests" -ForegroundColor Red
Write-Host "Errors: $errorTests" -ForegroundColor Yellow