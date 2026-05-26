<# 
    PWSH Version: 7.6.2
    Date-Written: 26/05/2026
    Author: Finlay Gray

    Script is used to automate compliance not available in Augmentt. 
    Requires sign in to tenant admin account.

    No Credentials or tenant-specific information is included.

    Edits the following Augmentt complicance settings:
        Users Are Allowed To Create Apps -> Disabled
        SMTP Auth -> Disabled
        Mailbox Intelligence and Protection -> Enabled
        Auto email forwarding Rules -> Disabled

    Dependencies (configured to auto-install if not already):
        MG Graph - sub libraries:
            - Identity.SignIns
            -
        Exchange-Online
#>
Write-Host "████████╗███████╗██╗  ██╗███████╗███████╗██████╗ ██╗   ██╗" -ForegroundColor Red
Write-Host "╚══██╔══╝██╔════╝██║ ██╔╝██╔════╝██╔════╝██╔══██╗██║   ██║" -ForegroundColor Red
Write-Host "   ██║   █████╗  █████╔╝ ███████╗█████╗  ██████╔╝██║   ██║" -ForegroundColor Red
Write-Host "   ██║   ██╔══╝  ██╔═██╗ ╚════██║██╔══╝  ██╔══██╗╚██╗ ██╔╝" -ForegroundColor Red
Write-Host "   ██║   ███████╗██║  ██╗███████║███████╗██║  ██║ ╚████╔╝ " -ForegroundColor Red
Write-Host "   ╚═╝   ╚══════╝╚═╝  ╚═╝╚══════╝╚══════╝╚═╝  ╚═╝  ╚═══╝  " -ForegroundColor Red
Write-Host "Welcome to the Augmentt Compliance Automation Script`nThis script will automate compliance tasks not available in Augmentt." -ForegroundColor Cyan
Read-Host "`nPress Enter to continue to module installation..." | Out-Null

Write-Host "`nChecking for required modules..." -ForegroundColor Cyan
if(-not (Get-Module Microsoft.Graph.Identity.SignIns -ListAvailable)){
    Write-Host "Installing Microsoft Graph..." -ForegroundColor Cyan
    Install-Module Microsoft.Graph.Identity.SignIns -Scope CurrentUser -Force
    $install = "Microsoft Graph Identity SignIns, "
}

if(-not (Get-Module ExchangeOnlineManagement -ListAvailable)){
    Write-Host "Installing Exchange Online Management..." -ForegroundColor Cyan
    Install-Module ExchangeOnlineManagement -Scope CurrentUser -Force
    $install += "Exchange Online Management"
}

if ($install) {
    Write-Host "Installed modules: $install" -ForegroundColor Green
}
else {
    Write-Host "All required modules are already installed." -ForegroundColor Green
}

Import-Module ExchangeOnlineManagement
Import-Module Microsoft.Graph.Identity.SignIns

$adminAcc = Read-Host "Please enter your tenant admin account email to continue..."

try {
    Connect-ExchangeOnline `
        -UserPrincipalName $adminAcc `
        -ShowBanner:$false `
        -ErrorAction Stop
    Write-Host "Successfully connected to Exchange Online." -ForegroundColor Green
}
catch {
    Write-Host "Failed to connect to Exchange Online. Please check your credentials and try again." -ForegroundColor Red
    exit
}

try {
    Connect-MgGraph `
        -Scopes "Policy.ReadWrite.Authorization" `
        -NoWelcome `
        -ErrorAction Stop | Out-Null
    Write-Host "Successfully connected to Microsoft Graph." -ForegroundColor Green
}
catch {
    Write-Host "Failed to connect to Microsoft Graph. Please check your credentials and try again." -ForegroundColor Red
    exit
}

Write-Host "`nStarting compliance configuration..." -ForegroundColor Cyan
$results = @()
Write-Host "Disabling user app creation permissions..." -ForegroundColor Cyan
try {
    $params = @{
        defaultUserRolePermissions = @{
            allowedToCreateApps = $false
        }
    }

    Update-MgPolicyAuthorizationPolicy -BodyParameter $params | Out-Null
    $results += [PSCustomObject]@{
        "Setting" = "User App Creation Permissions"
        "Status" = "Success"
        "New Configuration" = "Disabled"
    }
} catch {
    Write-Host "Failed to update user app creation permissions." -ForegroundColor Red
    Write-Host $_.Exception.Message
    $results += [PSCustomObject]@{
        "Setting" = "User App Creation Permissions"
        "Status" = "Failed"
        "New Configuration" = "N/A"
    }
}

Write-Host "`nDisabling SMTP Authentication..." -ForegroundColor Cyan
try {
    Set-TransportConfig `
        -SmtpClientAuthenticationDisabled $true
    $results += [PSCustomObject]@{
        "Setting" = "SMTP Authentication"
        "Status" = "Success"
        "New Configuration" = "Disabled"
    }
} catch {
    Write-Host "Failed to disable SMTP Auth." -ForegroundColor Red
    Write-Host $_.Exception.Message
    $results += [PSCustomObject]@{
        "Setting" = "SMTP Authentication"
        "Status" = "Failed"
        "New Configuration" = "N/A"
    }
}

Write-Host "`nEnabling Mailbox Intelligence and Protection..." -ForegroundColor Cyan
try {
    Set-AntiPhishPolicy `
        -Identity "Office365 AntiPhish Default" `
        -EnableMailboxIntelligence $true `
        -EnableMailboxIntelligenceProtection $true
    $results += [PSCustomObject]@{
        "Setting" = "Mailbox Intelligence and Protection"
        "Status" = "Success"
        "New Configuration" = "Enabled"
    }
} catch {
    Write-Host "Failed to enable Mailbox Intelligence and Protection." -ForegroundColor Red
    Write-Host $_.Exception.Message
    $results += [PSCustomObject]@{
        "Setting" = "Mailbox Intelligence and Protection"
        "Status" = "Failed"
        "New Configuration" = "N/A"
    }
}

Write-Host "`nDisabling Auto Email Forwarding Rules..." -ForegroundColor Cyan
try {
    Set-HostedOutboundSpamFilterPolicy `
        -Identity Default `
        -AutoForwardingMode Off
    $results += [PSCustomObject]@{
        "Setting" = "Auto Email Forwarding Rules"
        "Status" = "Success"
        "New Configuration" = "Disabled"
    }
} catch {
    Write-Host "Failed to disable Auto Email Forwarding Rules." -ForegroundColor Red
    Write-Host $_.Exception.Message
    $results += [PSCustomObject]@{
        "Setting" = "Auto Email Forwarding Rules"
        "Status" = "Failed"
        "New Configuration" = "N/A"
    }
}

Write-Host "`nCompliance configuration completed. Summary of results:" -ForegroundColor Cyan
$results | Format-Table -AutoSize

Write-Host "`nDisconnecting from services..." -ForegroundColor Cyan
Disconnect-ExchangeOnline `
    -Confirm:$false `
    -ErrorAction SilentlyContinue
Disconnect-MgGraph `
    -ErrorAction SilentlyContinue | Out-Null
