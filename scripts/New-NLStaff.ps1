# New-NLStaff.ps1
# Creates Northern Lights Care Home staff accounts from HR's CSV list.

param(
    [string]$CsvPath = "C:\Scripts\newhires.csv"
)

# --- The company's layout ---
$staffOU = "OU=Staff,OU=Northern Lights,DC=nlcare,DC=internal"
$groups  = @{
    "Nursing"        = "GRP-Nursing"
    "Care Aides"     = "GRP-CareAides"
    "Administration" = "GRP-Administration"
}
$logFile = "C:\Scripts\newhires-log.txt"

# --- Ask once for the temporary password ---
$tempPassword = Read-Host "Temporary password for new staff" -AsSecureString

# --- Read HR's list ---
$people = Import-Csv -Path $CsvPath

foreach ($person in $people) {

    # Work out this person's details
    $username = "$($person.FirstName).$($person.LastName)".ToLower()
    $ou       = "OU=$($person.Department),$staffOU"
    $group    = $groups[$person.Department]

    # Skip anyone who already has an account
    if (Get-ADUser -Filter "SamAccountName -eq '$username'") {
        Write-Warning "$username already exists - skipped"
        Add-Content -Path $logFile -Value "$(Get-Date) SKIPPED $username (already exists)"
        continue
    }

    # Create the account
    $userDetails = @{
        Name                  = "$($person.FirstName) $($person.LastName)"
        GivenName             = $person.FirstName
        Surname               = $person.LastName
        SamAccountName        = $username
        UserPrincipalName     = "$username@nlcare.internal"
        Title                 = $person.Title
        Department            = $person.Department
        Path                  = $ou
        AccountPassword       = $tempPassword
        ChangePasswordAtLogon = $true
        Enabled               = $true
    }
    New-ADUser @userDetails

    # Give them their department's keys
    Add-ADGroupMember -Identity $group -Members $username

    Write-Host "Created $username in $($person.Department)" -ForegroundColor Green
    Add-Content -Path $logFile -Value "$(Get-Date) CREATED $username ($($person.Title), $($person.Department))"
}