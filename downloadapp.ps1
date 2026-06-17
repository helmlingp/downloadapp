<#
  .SYNOPSIS
    Finds an application in Workspace ONE UEM and downloads its binary blob.
  .DESCRIPTION
    Searches for an Internal application by name, then downloads the application file
    using the blob UUID workflow introduced in WS1 UEM 2602:
      1. GET /API/mam/apps/internal/{applicationId}  -> ApplicationFileBlobGUID
      2. GET /API/mam/blobs/downloadblob/{uuid}      -> file bytes

    Uses the WS1API PowerShell module (~/GitHub/WS1API) for all auth, OG, and API calls.
  .EXAMPLE
    .\downloadapp.ps1 `
        -Server https://asXXX.awmdm.com `
        -Username USERNAME `
        -Password PASSWORD `
        -ApiKey APIKEY `
        -OGName OGNAME `
        -AppName "Google Chrome" `
        -OutputPath "C:\Downloads"
  .PARAMETER Server
    Server URL for the Workspace ONE UEM API Server
  .PARAMETER UserName
    The Workspace ONE UEM API user name (Basic auth)
  .PARAMETER Password
    The password for the user specified in Username (Basic auth)
  .PARAMETER APIKey
    REST API key from All Settings > Advanced > API > REST
  .PARAMETER OGName
    Organization Group name to search within
  .PARAMETER ClientId
    OAuth2 Client ID (alternative to Username/Password)
  .PARAMETER ClientSecret
    OAuth2 Client Secret (alternative to Username/Password)
  .PARAMETER TokenUrl
    OAuth2 Token URL (alternative to Username/Password)
  .PARAMETER AppName
    Name of the internal application to find and download
  .PARAMETER OutputPath
    Local folder path where the downloaded file will be saved. Defaults to script directory.
  .NOTES
    Created:        June, 2026
    Created by:     Phil Helmling, @philhelmling
    Organization:   Omnissa
    Filename:       downloadapp.ps1
    GitHub:         https://github.com/helmlingp/apps_uploadlargeapps
    Requires:       WS1API module (~/GitHub/WS1API), WS1 UEM 2602+
#>

param (
    [Parameter(Mandatory=$false)][string]$Server,
    [Parameter(Mandatory=$false)][string]$Username,
    [Parameter(Mandatory=$false)][string]$Password,
    [Parameter(Mandatory=$false)][string]$ApiKey,
    [Parameter(Mandatory=$false)][string]$OGName,
    [Parameter(Mandatory=$false)][string]$ClientId,
    [Parameter(Mandatory=$false)][string]$ClientSecret,
    [Parameter(Mandatory=$false)][string]$TokenUrl,
    [Parameter(Mandatory=$false)][string]$AppName,
    [Parameter(Mandatory=$false)][string]$OutputPath
)

$current_path = $PSScriptRoot
if ($PSScriptRoot -eq "") { $current_path = "." }
if ([string]::IsNullOrEmpty($OutputPath)) { $OutputPath = $current_path }

# Import WS1API module
$modulePath = Join-Path $HOME "GitHub\WS1API\WS1API.psm1"
if (-not (Test-Path $modulePath)) {
    throw "WS1API module not found at '$modulePath'. Clone https://github.com/helmlingp/WS1API first."
}
Import-Module $modulePath -Force

#region Main

# Authenticate
$auth = Get-ServerAuth `
    -Server $Server `
    -Username $Username `
    -Password $Password `
    -ApiKey $ApiKey `
    -OGName $OGName `
    -ClientId $ClientId `
    -ClientSecret $ClientSecret `
    -TokenUrl $TokenUrl

# Resolve OG
Write-Log -Message "Searching for OG '$($auth.OGName)'..." -Level "Info"
$og = Invoke-OGSearch -Server $auth.Server -Auth $auth.cred -ApiKey $auth.ApiKey -OrgGroup $auth.OGName
if ($null -eq $og) {
    Write-Log -Message "OG '$($auth.OGName)' not found or user cancelled. Exiting." -Level "Error"
    exit 1
}
$groupId = $og.GroupId
Write-Log -Message "Using OG: $($og.Name)  (GroupId=$groupId)" -Level "Info"

# Prompt for app name if not supplied
if ([string]::IsNullOrEmpty($AppName)) {
    $AppName = Read-Host -Prompt 'Enter the application name to search for'
}

# Search for app
Write-Log -Message "Searching for application '$AppName'..." -Level "Info"
$apps = Get-App -Server $auth.Server -Auth $auth.cred -ApiKey $auth.ApiKey -AppName $AppName -GroupId $groupId
if ($null -eq $apps -or $apps.Count -eq 0) {
    Write-Log -Message "No application found matching '$AppName'. Exiting." -Level "Error"
    exit 1
}

# If multiple apps found, let the user pick
if ($apps.Count -eq 1) {
    $selectedApp = $apps[0]
} else {
    Write-Host "`nMultiple applications found. Please select one:" -ForegroundColor Yellow
    $i = 0
    foreach ($app in $apps) {
        Write-Host ('{0}: {1}  v{2}  [{3}]  Id={4}' -f $i, $app.ApplicationName, $app.AppVersion, $app.ApplicationFileName, $app.Id.Value)
        $i++
    }
    $validChoices = 0..($apps.Count - 1)
    $validChoices += 'Q'
    $choice = ''
    while ([string]::IsNullOrEmpty($choice)) {
        $choice = Read-Host -Prompt 'Type the number for the application, or Q to quit'
        if ($choice -in $validChoices) {
            if ($choice -eq 'Q') { Write-Host "Exiting."; exit 0 }
        } else {
            [console]::Beep(1000, 300)
            Write-Host "[ $choice ] is not a valid selection. Please try again."
            $choice = ''
        }
    }
    $selectedApp = $apps[$choice]
}

$applicationId = $selectedApp.Id.Value
$fileName      = $selectedApp.ApplicationFileName
Write-Log -Message "Selected: $($selectedApp.ApplicationName)  v$($selectedApp.AppVersion)  [$fileName]  Id=$applicationId" -Level "Info"

# Build destination file path and download the blob
$outFile = Join-Path $OutputPath $fileName
Write-Log -Message "Downloading application blob to: $outFile" -Level "Info"

$result = Invoke-DownloadUemAppBlob `
    -Server $auth.Server `
    -Auth $auth.cred `
    -ApiKey $auth.ApiKey `
    -ApplicationId $applicationId `
    -BlobType ApplicationFileBlobGUID `
    -OutputPath $outFile `
    -PassThru

if ($result) {
    Write-Log -Message "Download complete: $($result.FullName)  ($($result.Length) bytes)" -Level "Success"
} else {
    Write-Log -Message "Download failed. Check logs above for details." -Level "Error"
    exit 1
}

#endregion
