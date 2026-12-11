# Remove-NLStaff.ps1
# Offboards a Northern Lights staff member: disables the account,
# removes their access and moves it to Disabled Users.

param(
    [Parameter(Mandatory)]
    [string]$Username,

    [Parameter(Mandatory)]
    [string]$Ticket
)

$disabledOU = "OU=Disabled Users,OU=Northern Lights,DC=nlcare,DC=internal"
$logFile    = "C:\Scripts\offboarding-log.txt"

# Find the person (stop if they don't exist)
$user = Get-ADUser -Identity $Username -Properties MemberOf -ErrorAction Stop

# 1. Switch the account off
Disable-ADAccount -Identity $user

# 2. Take back their keys (every group they were added to)
foreach ($group in $user.MemberOf) {
    Remove-ADGroupMember -Identity $group -Members $user -Confirm:$false
}

# 3. Write down why and when
Set-ADUser -Identity $user -Description "Disabled $(Get-Date -Format 'yyyy-MM-dd') - $Ticket"

# 4. Move to the Disabled Users drawer
Move-ADObject -Identity $user.DistinguishedName -TargetPath $disabledOU

Write-Host "$Username offboarded ($Ticket)" -ForegroundColor Yellow
Add-Content -Path $logFile -Value "$(Get-Date) OFFBOARDED $Username - $($user.MemberOf.Count) group(s) removed - $Ticket"