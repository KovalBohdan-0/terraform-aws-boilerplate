#Requires -Version 7.0

<#
.SYNOPSIS
    Deploy containerized application to AWS using Terraform
.DESCRIPTION
    Comprehensive deployment script with modular functions, error handling, and logging.
    Configuration-driven approach with environment variable overrides.
.PARAMETER ConfigPath
    Path to deployment configuration JSON file (default: deploy.config.json)
.PARAMETER Environment
    Deployment environment: dev, staging, or prod (overrides config file)
.PARAMETER DryRun
    Run terraform plan only without applying changes
.PARAMETER NoValidation
    Skip prerequisite validation
.EXAMPLE
    .\deploy.ps1
    Deploy using default dev configuration
.EXAMPLE
    .\deploy.ps1 -Environment prod
    Deploy to production environment
.EXAMPLE
    .\deploy.ps1 -DryRun
    Plan only, do not apply changes
#>

param(
    [Parameter(Mandatory = $false)]
    [string]$ConfigPath = 'deploy.config.json',
    
    [Parameter(Mandatory = $false)]
    [ValidateSet('dev', 'staging', 'prod')]
    [string]$Environment,
    
    [Parameter(Mandatory = $false)]
    [switch]$DryRun = $false,
    
    [Parameter(Mandatory = $false)]
    [switch]$NoValidation = $false
)

$ErrorActionPreference = 'Stop'
$InformationPreference = 'Continue'

#region ============= LOGGING FUNCTIONS =============

function Write-Log {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet('INFO', 'SUCCESS', 'WARN', 'ERROR', 'DEBUG')]
        [string]$Level,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [string]$Message
    )

    $colors = @{
        'INFO'    = 'Cyan'
        'SUCCESS' = 'Green'
        'WARN'    = 'Yellow'
        'ERROR'   = 'Red'
        'DEBUG'   = 'DarkGray'
    }

    $timestamp = Get-Date -Format 'HH:mm:ss'
    $color = $colors[$Level]
    
    Write-Host "[$timestamp] [$Level] $Message" -ForegroundColor $color
}

function Write-Section {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Title
    )
    
    Write-Host "`n" -NoNewline
    Write-Host ('=' * 70) -ForegroundColor Cyan
    Write-Host "  $Title" -ForegroundColor Cyan
    Write-Host ('=' * 70) -NoNewline
    Write-Host "`n"
}

#endregion

#region ============= CONFIGURATION FUNCTIONS =============

function Get-Configuration {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ConfigPath
    )

    Write-Log -Level INFO "Loading configuration from: $ConfigPath"

    if (!(Test-Path $ConfigPath)) {
        Write-Log -Level ERROR "Configuration file not found: $ConfigPath"
        throw "Configuration file not found: $ConfigPath"
    }

    try {
        $config = Get-Content $ConfigPath | ConvertFrom-Json
        Write-Log -Level SUCCESS "Configuration loaded successfully"
        return $config
    }
    catch {
        Write-Log -Level ERROR "Failed to parse configuration: $_"
        throw "Failed to parse configuration JSON: $_"
    }
}

function Merge-ConfigurationOverrides {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [object]$Config,

        [Parameter(Mandatory = $false)]
        [string]$EnvironmentOverride
    )

    Write-Log -Level DEBUG "Applying configuration overrides"

    # Environment variable overrides (highest priority)
    if ($env:AWS_REGION) {
        Write-Log -Level DEBUG "Override AWS Region from env var: $($env:AWS_REGION)"
        $Config.AWS.Region = $env:AWS_REGION
    }

    if ($env:PROJECT_NAME) {
        Write-Log -Level DEBUG "Override Project Name from env var: $($env:PROJECT_NAME)"
        $Config.Project.Name = $env:PROJECT_NAME
    }

    if ($env:IMAGE_NAME) {
        Write-Log -Level DEBUG "Override Image Name from env var: $($env:IMAGE_NAME)"
        $Config.Project.ImageName = $env:IMAGE_NAME
    }

    if ($env:DB_PASSWORD) {
        Write-Log -Level DEBUG "Override Database Password from env var (length: $($env:DB_PASSWORD.Length))"
        $Config.Database.Password = $env:DB_PASSWORD
    }

    # Parameter overrides (medium priority)
    if ($EnvironmentOverride) {
        Write-Log -Level DEBUG "Override Environment from parameter: $EnvironmentOverride"
        $Config.Terraform.Environment = $EnvironmentOverride
    }

    # Validate required fields
    if ([string]::IsNullOrWhiteSpace($Config.Database.Password)) {
        Write-Log -Level ERROR "Database password not set. Use env var DB_PASSWORD, config file, or parameter"
        throw "Database password is required. Set via env var, config file, or parameter"
    }

    return $Config
}

#endregion

#region ============= VALIDATION FUNCTIONS =============

function Test-Prerequisites {
    [CmdletBinding()]
    param()

    Write-Section "Checking Prerequisites"

    $tools = @('aws', 'docker', 'terraform')
    $missing = @()

    foreach ($tool in $tools) {
        if (Get-Command $tool -ErrorAction SilentlyContinue) {
            try {
                $version = & $tool --version 2>&1 | Select-Object -First 1
                Write-Log -Level SUCCESS "$tool is installed: $version"
            }
            catch {
                Write-Log -Level WARN "$tool found but could not get version"
            }
        }
        else {
            $missing += $tool
            Write-Log -Level WARN "$tool not found in PATH"
        }
    }

    if ($missing.Count -gt 0) {
        Write-Log -Level ERROR "Missing required tools: $($missing -join ', ')"
        throw "Missing required tools: $($missing -join ', ')"
    }

    Write-Log -Level SUCCESS "All prerequisites satisfied"
}

function Test-AwsAccess {
    [CmdletBinding()]
    param()

    Write-Section "Validating AWS Access"

    try {
        Write-Log -Level INFO "Retrieving AWS account information..."
        $identity = aws sts get-caller-identity --output json --no-cli-pager | ConvertFrom-Json

        Write-Log -Level SUCCESS "AWS Account: $($identity.Account)"
        Write-Log -Level SUCCESS "AWS User/Role: $($identity.Arn)"

        return $identity.Account
    }
    catch {
        Write-Log -Level ERROR "Failed to access AWS: $_"
        Write-Log -Level ERROR "Run 'aws configure' to set up credentials"
        throw "AWS CLI error: $_"
    }
}

function Test-DockerAccess {
    [CmdletBinding()]
    param()

    Write-Section "Validating Docker Access"

    try {
        Write-Log -Level INFO "Checking Docker daemon..."
        $version = docker --version
        Write-Log -Level SUCCESS $version

        # Verify Docker is running
        docker ps > $null 2>&1
        if ($LASTEXITCODE -ne 0) {
            throw "Docker daemon is not responding"
        }

        Write-Log -Level SUCCESS "Docker is running and accessible"
    }
    catch {
        Write-Log -Level ERROR "Docker error: $_"
        throw "Docker is not running or not accessible: $_"
    }
}

#endregion

#region ============= DOCKER FUNCTIONS =============

function Build-DockerImage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ImageName,

        [Parameter(Mandatory = $true)]
        [string]$BuildContext
    )

    Write-Section "Building Docker Image"

    Write-Log -Level INFO "Image name: $ImageName"
    Write-Log -Level INFO "Build context: $BuildContext"

    if (!(Test-Path $BuildContext)) {
        Write-Log -Level ERROR "Build context not found: $BuildContext"
        throw "Build context directory not found: $BuildContext"
    }

    try {
        Push-Location $BuildContext
        Write-Log -Level INFO "Building Docker image..."

        docker build -t "${ImageName}:latest" -f Dockerfile . | Out-Null
        
        if ($LASTEXITCODE -ne 0) {
            throw "Docker build failed with exit code $LASTEXITCODE"
        }

        Write-Log -Level SUCCESS "Docker image built successfully"
        Pop-Location
    }
    catch {
        Pop-Location
        Write-Log -Level ERROR "Docker build failed: $_"
        throw $_
    }
}

function Push-DockerToECR {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ImageName,

        [Parameter(Mandatory = $true)]
        [string]$Region,

        [Parameter(Mandatory = $true)]
        [string]$AccountId
    )

    Write-Section "Pushing Docker Image to ECR"

    $registryUrl = "$AccountId.dkr.ecr.$Region.amazonaws.com"
    $ecrUri = "$registryUrl/$ImageName"

    Write-Log -Level INFO "ECR Registry: $registryUrl"
    Write-Log -Level INFO "Image URI: $ecrUri"

    try {
        # Create ECR repository if needed
        Write-Log -Level INFO "Checking ECR repository '$ImageName'..."
        $repoCheck = aws ecr describe-repositories `
            --repository-names $ImageName `
            --region $Region 2>&1

        if ($LASTEXITCODE -ne 0) {
            Write-Log -Level INFO "Creating ECR repository '$ImageName'..."
            aws ecr create-repository `
                --repository-name $ImageName `
                --region $Region > $null

            Write-Log -Level SUCCESS "ECR repository created"
        }
        else {
            Write-Log -Level SUCCESS "ECR repository already exists"
        }

        # Authenticate with ECR
        Write-Log -Level INFO "Authenticating with ECR..."
        $ecrPassword = aws ecr get-login-password --region $Region
        
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to get ECR login password"
        }

        $ecrPassword | docker login --username AWS --password-stdin $registryUrl > $null
        if ($LASTEXITCODE -ne 0) {
            throw "Docker login to ECR failed"
        }
        Write-Log -Level SUCCESS "Authenticated with ECR"

        # Tag image
        Write-Log -Level INFO "Tagging image for ECR..."
        docker tag "${ImageName}:latest" "${ecrUri}:latest"
        if ($LASTEXITCODE -ne 0) {
            throw "Docker tag failed"
        }

        # Push image
        Write-Log -Level INFO "Pushing image to ECR (this may take a minute)..."
        docker push "${ecrUri}:latest"
        if ($LASTEXITCODE -ne 0) {
            throw "Docker push to ECR failed"
        }

        Write-Log -Level SUCCESS "Image pushed successfully: $ecrUri`:latest"
        return $ecrUri
    }
    catch {
        Write-Log -Level ERROR "ECR push failed: $_"
        throw $_
    }
}

#endregion

#region ============= TERRAFORM FUNCTIONS =============

function Import-OrphanedAwsResources {
    <#
    .SYNOPSIS
        Imports AWS resources that exist in AWS but are missing from Terraform state.
        Prevents ResourceExistsException / SubnetInUse errors on re-deploys.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ResourcePrefix,

        [Parameter(Mandatory = $true)]
        [string]$VarsFile,

        [Parameter(Mandatory = $true)]
        [string]$AwsRegion
    )

    Write-Log -Level INFO "Checking for orphaned AWS resources to import..."

    # --- Secrets Manager: db-password secret ---
    $secretName = "$ResourcePrefix/db-password"
    $secretInState = terraform state list 2>$null | Select-String "module.database.aws_secretsmanager_secret.db_password"
    if (-not $secretInState) {
        try {
            $secretArn = aws secretsmanager describe-secret --secret-id $secretName --region $AwsRegion --query ARN --output text --no-cli-pager 2>$null
            if ($LASTEXITCODE -eq 0 -and $secretArn -and $secretArn -ne 'None') {
                Write-Log -Level INFO "Importing existing Secrets Manager secret: $secretName"
                terraform import -var-file="$VarsFile" -no-color `
                    "module.database.aws_secretsmanager_secret.db_password" `
                    $secretArn 2>&1 | Out-Null
                if ($LASTEXITCODE -eq 0) {
                    Write-Log -Level SUCCESS "Imported secret: $secretName"
                } else {
                    Write-Log -Level WARN "Could not import secret (will attempt apply anyway)"
                }
            }
        } catch {
            Write-Log -Level DEBUG "Secret $secretName not found in AWS, no import needed"
        }
    }

    # --- ElastiCache Subnet Group ---
    $subnetGroupName = "$ResourcePrefix-redis-subnet-group"
    $sgInState = terraform state list 2>$null | Select-String "module.cache.aws_elasticache_subnet_group.redis"
    if (-not $sgInState) {
        try {
            $sgExists = aws elasticache describe-cache-subnet-groups `
                --cache-subnet-group-name $subnetGroupName `
                --region $AwsRegion `
                --query "CacheSubnetGroups[0].CacheSubnetGroupName" `
                --output text --no-cli-pager 2>$null
            if ($LASTEXITCODE -eq 0 -and $sgExists -and $sgExists -ne 'None') {
                Write-Log -Level INFO "Importing existing ElastiCache subnet group: $subnetGroupName"
                terraform import -var-file="$VarsFile" -no-color `
                    "module.cache.aws_elasticache_subnet_group.redis" `
                    $subnetGroupName 2>&1 | Out-Null
                if ($LASTEXITCODE -eq 0) {
                    Write-Log -Level SUCCESS "Imported ElastiCache subnet group: $subnetGroupName"
                } else {
                    Write-Log -Level WARN "Could not import ElastiCache subnet group (will attempt apply anyway)"
                }
            }
        } catch {
            Write-Log -Level DEBUG "ElastiCache subnet group $subnetGroupName not found in AWS, no import needed"
        }
    }
}

function Get-TerraformVarsPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ConfigDir,

        [Parameter(Mandatory = $true)]
        [string]$Environment
    )

    # Environment-specific tfvars in environments/ subdirectory
    # After flattening: terraform/ is now single-level, no modules/
    $varsFile = Join-Path $ConfigDir "environments" "${Environment}.tfvars"
    return $varsFile
}

function Deploy-Terraform {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$WorkingDir,

        [Parameter(Mandatory = $true)]
        [string]$VarsFile,

        [Parameter(Mandatory = $false)]
        [string]$DbPassword = "",

        [Parameter(Mandatory = $false)]
        [switch]$DryRun = $false
    )

    Write-Section "Deploying Infrastructure with Terraform"

    Write-Log -Level INFO "Working directory: $WorkingDir"
    Write-Log -Level INFO "Variables file: $VarsFile"
    Write-Log -Level INFO "Dry run: $DryRun"

    try {
        # Resolve vars file to absolute path before changing directory
        $resolvedVarsFile = Resolve-Path $VarsFile -ErrorAction Stop

        Push-Location $WorkingDir

        # Expose db_password to Terraform via TF_VAR so plan/apply never prompt interactively
        if ($DbPassword) {
            $env:TF_VAR_db_password = $DbPassword
        } elseif ($env:DB_PASSWORD) {
            $env:TF_VAR_db_password = $env:DB_PASSWORD
        }

        # Initialize Terraform (retry up to 3 times to handle transient file locks from AV scanning)
        Write-Log -Level INFO "Running terraform init..."
        $initSuccess = $false
        for ($attempt = 1; $attempt -le 3; $attempt++) {
            terraform init -no-color > $null
            if ($LASTEXITCODE -eq 0) { $initSuccess = $true; break }
            if ($attempt -lt 3) {
                Write-Log -Level WARN "terraform init attempt $attempt failed (exit $LASTEXITCODE), retrying in 5s..."
                Start-Sleep -Seconds 5
            }
        }
        if (-not $initSuccess) {
            throw "terraform init failed with exit code $LASTEXITCODE"
        }
        Write-Log -Level SUCCESS "Terraform initialized"

        # Import any orphaned AWS resources before planning to prevent conflicts
        try {
            # Derive resource_prefix from the vars file (project_name-environment)
            $varsText = Get-Content $resolvedVarsFile -Raw
            $projectName = if ($varsText -match 'project_name\s*=\s*"([^"]+)"') { $Matches[1] } else { "myapp" }
            $envName     = if ($varsText -match 'environment\s*=\s*"([^"]+)"')   { $Matches[1] } else { "dev" }
            $awsRegion   = if ($varsText -match 'aws_region\s*=\s*"([^"]+)"')    { $Matches[1] } else { "us-east-1" }
            $resourcePrefix = "$projectName-$envName"
            Import-OrphanedAwsResources -ResourcePrefix $resourcePrefix -VarsFile $resolvedVarsFile -AwsRegion $awsRegion
        } catch {
            Write-Log -Level WARN "Pre-import check failed (non-fatal): $_"
        }

        # Validate configuration
        Write-Log -Level INFO "Validating Terraform configuration..."
        terraform validate -no-color > $null

        if ($LASTEXITCODE -ne 0) {
            throw "terraform validate failed with exit code $LASTEXITCODE"
        }
        Write-Log -Level SUCCESS "Configuration is valid"

        # Plan deployment (auto-retry once after clearing a stale state lock)
        Write-Log -Level INFO "Planning deployment..."
        $planOutput = terraform plan -var-file="$resolvedVarsFile" -out=tfplan -no-color 2>&1
        if ($LASTEXITCODE -ne 0) {
            $lockIdMatch = $planOutput | Select-String -Pattern 'ID:\s+([0-9a-f\-]{36})'
            if ($lockIdMatch) {
                $staleLockId = $lockIdMatch.Matches[0].Groups[1].Value
                Write-Log -Level WARN "Stale state lock detected (ID: $staleLockId), force-unlocking..."
                terraform force-unlock -force $staleLockId | Out-Null
                Write-Log -Level INFO "Retrying plan..."
                $planOutput = terraform plan -var-file="$resolvedVarsFile" -out=tfplan -no-color 2>&1
            }
            if ($LASTEXITCODE -ne 0) {
                $planOutput | Where-Object { $_ -match 'Error|error' } | ForEach-Object { Write-Log -Level ERROR $_ }
                throw "terraform plan failed with exit code $LASTEXITCODE"
            }
        }
        Write-Log -Level SUCCESS "Deployment plan created"

        # Apply deployment
        if ($DryRun) {
            Write-Log -Level WARN "DRY RUN MODE - Infrastructure changes not applied"
            Write-Log -Level INFO "To apply changes, run: terraform apply tfplan"
        }
        else {
            Write-Log -Level INFO "Applying infrastructure (this takes 3-5 minutes)..."
            Write-Log -Level INFO "Please wait..."

            terraform apply -no-color tfplan

            if ($LASTEXITCODE -ne 0) {
                throw "terraform apply failed with exit code $LASTEXITCODE"
            }

            Write-Log -Level SUCCESS "Infrastructure deployed successfully"
        }

        return Get-TerraformOutputs
    }
    catch {
        Write-Log -Level ERROR "Terraform deployment failed: $_"
        throw $_
    }
    finally {
        # Clear the sensitive env var regardless of success or failure
        $env:TF_VAR_db_password = $null
        Pop-Location
    }
}

function Get-TerraformOutputs {
    [CmdletBinding()]
    param()

    Write-Log -Level INFO "Retrieving Terraform outputs..."

    try {
        $outputs = terraform output -json -no-color | ConvertFrom-Json
        return $outputs
    }
    catch {
        Write-Log -Level WARN "Could not retrieve Terraform outputs: $_"
        return $null
    }
}

#endregion

#region ============= MAIN EXECUTION =============

function Invoke-Deployment {
    [CmdletBinding()]
    param()

    try {
        # Banner
        Write-Host ""
        Write-Section "AWS Containerized Application Deployment"

        # Load configuration
        $config = Get-Configuration -ConfigPath $ConfigPath
        $config = Merge-ConfigurationOverrides -Config $config -EnvironmentOverride $Environment

        # Display configuration
        Write-Log -Level INFO "Configuration:"
        Write-Log -Level INFO "  AWS Region: $($config.AWS.Region)"
        Write-Log -Level INFO "  Project: $($config.Project.Name)"
        Write-Log -Level INFO "  Environment: $($config.Terraform.Environment)"
        Write-Log -Level INFO "  Docker Image: $($config.Project.ImageName)"

        # Validation
        if (!$NoValidation) {
            Test-Prerequisites
            Test-DockerAccess
            $config.AWS.AccountId = Test-AwsAccess
        }
        else {
            Write-Log -Level WARN "Prerequisite validation skipped"
            # Try to auto-detect Account ID from AWS CLI even when validation is skipped
            try {
                $identity = aws sts get-caller-identity --output json --no-cli-pager | ConvertFrom-Json
                $config.AWS.AccountId = $identity.Account
                Write-Log -Level SUCCESS "Auto-detected AWS Account ID: $($identity.Account)"
            }
            catch {
                Write-Log -Level WARN "Could not auto-detect AWS Account ID"
                $accountId = Read-Host "Enter AWS Account ID (12-digit number)"
                if ($accountId -notmatch '^\d{12}$') {
                    throw "Invalid AWS Account ID '$accountId'. Must be a 12-digit number (e.g., 123456789012)"
                }
                $config.AWS.AccountId = $accountId
            }
        }

        # Build Docker image
        Build-DockerImage -ImageName $config.Project.ImageName `
            -BuildContext $config.Docker.BuildContext

        # Push to ECR
        $ecrUri = Push-DockerToECR -ImageName $config.Project.ImageName `
            -Region $config.AWS.Region `
            -AccountId $config.AWS.AccountId

        # Deploy infrastructure using environment-specific tfvars
        Write-Section "Preparing Terraform Configuration"

        $varsFile = Get-TerraformVarsPath -ConfigDir $config.Terraform.ConfigDir `
            -Environment $config.Terraform.Environment

        Write-Log -Level INFO "Using Terraform variables file: $varsFile"

        # Update .tfvars with the ECR image URI (inject into environment-specific file)
        # The tfvars file already has most values, just needs the image URI
        $varsContent = Get-Content $varsFile -Raw
        $varsContent = $varsContent -replace 'app_image_uri = ".*"', "app_image_uri = `"$ecrUri`:latest`""
        Set-Content $varsFile $varsContent

        Write-Log -Level SUCCESS "Terraform variables prepared"

        # Deploy infrastructure
        $outputs = Deploy-Terraform -WorkingDir $config.Terraform.ConfigDir `
            -VarsFile $varsFile `
            -DbPassword $config.Database.Password `
            -DryRun:$DryRun

        # Display results
        Write-Section "Deployment Summary"

        if ($outputs) {
            Write-Log -Level SUCCESS "Infrastructure Details:"
            Write-Log -Level INFO "  App URL: $($outputs.apprunner_service_url.value)"
            Write-Log -Level INFO "  Database: $($outputs.rds_address.value):5432"
            Write-Log -Level INFO "  Redis: $($outputs.redis_host.value):6379"
            Write-Log -Level INFO "  VPC ID: $($outputs.vpc_id.value)"
        }

        Write-Log -Level SUCCESS "Deployment completed successfully!"

        # Show next steps
        Write-Section "Next Steps"
        if (!$DryRun) {
            Write-Log -Level INFO "1. Test application health:"
            Write-Log -Level INFO "   curl $($outputs.apprunner_service_url.value)/health"
            Write-Host ""
            Write-Log -Level INFO "2. To destroy infrastructure:"
            Write-Log -Level INFO "   terraform -chdir=./terraform destroy"
        }
        else {
            Write-Log -Level INFO "Dry run completed. To apply changes:"
            Write-Log -Level INFO "   terraform -chdir=./terraform apply tfplan"
        }
    }
    catch {
        Write-Section "Deployment Failed"
        if ($_ -and $_.ToString().Trim()) {
            Write-Log -Level ERROR "Error: $_"
            Write-Log -Level ERROR "Stack Trace: $($_.ScriptStackTrace)"
        }
        else {
            Write-Log -Level ERROR "Deployment failed with unknown error"
        }
        exit 1
    }
    finally {
        Write-Host ""
    }
}

# Execute deployment
Invoke-Deployment

#endregion
