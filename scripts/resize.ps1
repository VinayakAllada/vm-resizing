param([string]$ResourceGroup, [string]$VmName, [string]$TargetSize)

Write-Host "Starting VM Resize Process..."
Write-Host "Target VM: $VmName in RG: $ResourceGroup"
Write-Host "Target Size: $TargetSize"
Write-Host "----------------------------------------"

# 1. Check current size
$current = az vm show -g $ResourceGroup -n $VmName --query "hardwareProfile.vmSize" -o tsv

if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to fetch current VM details. Does the VM exist?"
    exit 1
}

Write-Host "Current Size: $current"

# 2. Idempotency Check
if ($current -eq $TargetSize) { 
    Write-Host "Already at $TargetSize — no action required."
    exit 0 
}

# 3. Deallocate the VM
Write-Host "Deallocating VM (this may take a minute)..."
az vm deallocate -g $ResourceGroup -n $VmName
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to deallocate VM."
    exit 1
}

# 4. Resize the VM
Write-Host "Resizing VM to $TargetSize..."
az vm resize -g $ResourceGroup -n $VmName --size $TargetSize
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to resize VM."
    exit 1
}

# 5. Start the VM
Write-Host "Starting VM..."
az vm start -g $ResourceGroup -n $VmName
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to start VM."
    exit 1
}

# 6. Validation
Write-Host "Validating resize..."
$new = az vm show -g $ResourceGroup -n $VmName --query "hardwareProfile.vmSize" -o tsv

if ($new -ne $TargetSize) { 
    Write-Error "Resize failed validation: VM is still size $new"
    exit 1 
}

Write-Host "✅ Validation Passed! Resized $VmName successfully: $current -> $new"
exit 0
