<#
.SYNOPSIS
    Diagnose, fix, or restore Windows ms-gamingoverlay protocol popup settings (HKCU only).

.DESCRIPTION
    Eliminates the "You'll need a new app to open this ms-gamingoverlay link" popup on Windows 10/11
    when Xbox Game Bar is uninstalled, without requiring administrator privileges.

.PARAMETER Action
    Check        - Read-only inspection of GameDVR, GameBar, XboxGamingOverlay package, and protocol registration.
    Apply        - Disable HKCU GameDVR/GameBar triggers and register a silent ms-gamingoverlay protocol handler.
    ApplyMinimal - Disable HKCU GameDVR/GameBar triggers only (no protocol handler override).
    Restore      - Revert all HKCU changes made by this script.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\fix-gamingoverlay.ps1 -Action Check
    powershell -ExecutionPolicy Bypass -File .\scripts\fix-gamingoverlay.ps1 -Action Apply
    powershell -ExecutionPolicy Bypass -File .\scripts\fix-gamingoverlay.ps1 -Action Restore
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [ValidateSet('Check', 'Apply', 'ApplyMinimal', 'Restore')]
    [string]$Action = 'Check'
)

$ErrorActionPreference = 'Stop'

$GameDvrPath       = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'
$GameConfigPath    = 'HKCU:\System\GameConfigStore'
$GameBarPath       = 'HKCU:\Software\Microsoft\GameBar'
$PolicyPath        = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR'
$HkcuProtocolPath  = 'HKCU:\Software\Classes\ms-gamingoverlay'
$HkcrProtocolPath  = 'Registry::HKEY_CLASSES_ROOT\ms-gamingoverlay'

function Get-RegValue {
    param(
        [string]$Path,
        [string]$Name
    )
    if (-not (Test-Path $Path)) {
        return $null
    }
    $item = Get-ItemProperty -Path $Path -ErrorAction SilentlyContinue
    if ($null -eq $item) {
        return $null
    }
    $prop = $item.PSObject.Properties[$Name]
    if ($null -eq $prop) {
        return $null
    }
    return $prop.Value
}

function Invoke-Check {
    $appx = Get-AppxPackage -Name '*XboxGamingOverlay*' -ErrorAction SilentlyContinue
    $hkcuCmd = Get-RegValue -Path "$HkcuProtocolPath\shell\open\command" -Name '(default)'
    $hkcrCmd = Get-RegValue -Path "$HkcrProtocolPath\shell\open\command" -Name '(default)'

    [PSCustomObject]@{
        XboxGamingOverlayInstalled = [bool]($null -ne $appx)
        AppCaptureEnabled          = Get-RegValue -Path $GameDvrPath -Name 'AppCaptureEnabled'
        GameDVR_Enabled            = Get-RegValue -Path $GameConfigPath -Name 'GameDVR_Enabled'
        UseNexusForGameBarEnabled  = Get-RegValue -Path $GameBarPath -Name 'UseNexusForGameBarEnabled'
        ShowStartupPanel           = Get-RegValue -Path $GameBarPath -Name 'ShowStartupPanel'
        AutoGameModeEnabled        = Get-RegValue -Path $GameBarPath -Name 'AutoGameModeEnabled'
        PolicyAllowGameDVR         = Get-RegValue -Path $PolicyPath -Name 'AllowGameDVR'
        ProtocolHKCRExists         = Test-Path $HkcrProtocolPath
        ProtocolHKCUExists         = Test-Path $HkcuProtocolPath
        ProtocolHKCUCommand        = $hkcuCmd
        ProtocolHKCRCommand        = $hkcrCmd
    } | Format-List
}

function Disable-GameDvrAndBar {
    if (-not (Test-Path $GameDvrPath)) { New-Item -Path $GameDvrPath -Force | Out-Null }
    Set-ItemProperty -Path $GameDvrPath -Name 'AppCaptureEnabled' -Value 0 -Type DWord

    if (-not (Test-Path $GameConfigPath)) { New-Item -Path $GameConfigPath -Force | Out-Null }
    Set-ItemProperty -Path $GameConfigPath -Name 'GameDVR_Enabled' -Value 0 -Type DWord

    if (-not (Test-Path $GameBarPath)) { New-Item -Path $GameBarPath -Force | Out-Null }
    Set-ItemProperty -Path $GameBarPath -Name 'UseNexusForGameBarEnabled' -Value 0 -Type DWord
    Set-ItemProperty -Path $GameBarPath -Name 'ShowStartupPanel' -Value 0 -Type DWord
}

function Register-SilentProtocolHandler {
    $silentExe = if (Test-Path 'C:\Windows\System32\systray.exe') {
        'C:\Windows\System32\systray.exe'
    } else {
        'C:\Windows\System32\rundll32.exe'
    }

    $cmdPath = "$HkcuProtocolPath\shell\open\command"
    New-Item -Path $cmdPath -Force | Out-Null
    Set-ItemProperty -Path $HkcuProtocolPath -Name '(Default)' -Value 'URL:ms-gamingoverlay' -Type String
    Set-ItemProperty -Path $HkcuProtocolPath -Name 'URL Protocol' -Value '' -Type String
    Set-ItemProperty -Path $HkcuProtocolPath -Name 'NoOpenWith' -Value '' -Type String
    Set-ItemProperty -Path $cmdPath -Name '(Default)' -Value "`"$silentExe`"" -Type String

    return $silentExe
}

function Invoke-Restore {
    if (Test-Path $GameDvrPath) {
        Set-ItemProperty -Path $GameDvrPath -Name 'AppCaptureEnabled' -Value 1 -Type DWord
    }
    if (Test-Path $GameConfigPath) {
        Remove-ItemProperty -Path $GameConfigPath -Name 'GameDVR_Enabled' -ErrorAction SilentlyContinue
    }
    if (Test-Path $GameBarPath) {
        Remove-ItemProperty -Path $GameBarPath -Name 'UseNexusForGameBarEnabled', 'ShowStartupPanel' -ErrorAction SilentlyContinue
    }
    if (Test-Path $HkcuProtocolPath) {
        Remove-Item -Path $HkcuProtocolPath -Recurse -Force -ErrorAction SilentlyContinue
    }
}

switch ($Action) {
    'Check' {
        Invoke-Check
    }
    'Apply' {
        Disable-GameDvrAndBar
        $handler = Register-SilentProtocolHandler
        Write-Output "Applied full fix (HKCU). Silent handler: $handler"
        Invoke-Check
    }
    'ApplyMinimal' {
        Disable-GameDvrAndBar
        Write-Output "Applied minimal fix (HKCU GameDVR/GameBar disabled, no protocol override)."
        Invoke-Check
    }
    'Restore' {
        Invoke-Restore
        Write-Output "Restored HKCU GameDVR/GameBar settings and removed ms-gamingoverlay override."
        Invoke-Check
    }
}
