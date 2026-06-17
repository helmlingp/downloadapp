# downloadapp

A PowerShell script to find and download an internal application binary from **Workspace ONE UEM** using the enhanced blob API introduced in **WS1 UEM 2602**.

## How it works

1. Authenticates with WS1 UEM (Basic or OAuth2) via the [WS1API](https://github.com/helmlingp/WS1API) module
2. Resolves the Organization Group by name
3. Searches for an internal application by name
4. Calls `GET /API/mam/apps/internal/{applicationId}` to retrieve the `ApplicationFileBlobGUID`
5. Downloads the application file via `GET /API/mam/blobs/downloadblob/{uuid}`

## Requirements

| Requirement | Details |
|---|---|
| PowerShell | 5.1+ or 7+ |
| WS1 UEM | 2602 or later |
| [WS1API module](https://github.com/helmlingp/WS1API) | Clone to `~/GitHub/WS1API` |

## Usage

### Basic authentication

```powershell
.\downloadapp.ps1 `
    -Server https://asXXX.awmdm.com `
    -Username admin `
    -Password secret `
    -ApiKey APIKEY `
    -OGName "My OG" `
    -AppName "Google Chrome" `
    -OutputPath "C:\Downloads"
```

### OAuth2 authentication

```powershell
.\downloadapp.ps1 `
    -Server https://asXXX.awmdm.com `
    -ClientId myClientId `
    -ClientSecret myClientSecret `
    -TokenUrl https://na.uemauth.workspaceone.com/connect/token `
    -ApiKey APIKEY `
    -OGName "My OG" `
    -AppName "Google Chrome" `
    -OutputPath "C:\Downloads"
```

### Interactive mode
Run without parameters and you will be prompted for all required values:

```powershell
.\downloadapp.ps1
```

## Parameters
Parameter	| required | Description
--- | --- | ---
-Server	| Yes | WS1 UEM API server URL
-Username	| Basic auth | API admin username
-Password	| Basic auth | API admin password
-ClientId	| OAuth2 | OAuth2 Client ID
-ClientSecret	| OAuth2 | OAuth2 Client Secret
-TokenUrl	| OAuth2 | OAuth2 token endpoint URL
-ApiKey	| Yes | REST API key (aw-tenant-code)
-OGName	| Yes | Organization Group name
-AppName	| Yes | Application name to search for
-OutputPath	| No | Download destination folder (defaults to script directory)

## Related
(apps_uploadlargeapps)[https://github.com/helmlingp/apps_uploadlargeapps] — Upload large apps to WS1 UEM
(WS1API)[https://github.com/helmlingp/apps_uploadlargeapps] — PowerShell module for WS1 UEM REST API
(Omnissa Developer Portal)[https://developer.omnissa.com/workspace-one-uem-apis/]
