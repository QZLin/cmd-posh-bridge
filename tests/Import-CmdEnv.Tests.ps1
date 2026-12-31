$ErrorActionPreference = 'Stop'

$modulePath = Join-Path (Split-Path -Parent $PSScriptRoot) 'cmd-posh-bridge.psd1'
Import-Module $modulePath -Force

$suffix = [guid]::NewGuid().ToString('N')
$createName = "CPB_TEST_CREATE_$suffix"
$updateName = "CPB_TEST_UPDATE_$suffix"
$removeName = "CPB_TEST_REMOVE_$suffix"
$failureName = "CPB_TEST_FAILURE_$suffix"
$scriptPath = Join-Path ([System.IO.Path]::GetTempPath()) "cmd-posh-bridge-$suffix.bat"
$failurePath = Join-Path ([System.IO.Path]::GetTempPath()) "cmd-posh-bridge-failure-$suffix.bat"

try {
    [System.Environment]::SetEnvironmentVariable($updateName, 'before', 'Process')
    [System.Environment]::SetEnvironmentVariable($removeName, 'remove me', 'Process')

    $scriptLines = @(
        '@echo off'
        ('set "{0}=created"' -f $createName)
        ('set "{0}=updated"' -f $updateName)
        ('set "{0}="' -f $removeName)
        ('echo {0}=must-not-be-imported' -f $failureName)
        'exit /b 0'
    )
    [System.IO.File]::WriteAllLines($scriptPath, $scriptLines, [System.Text.Encoding]::ASCII)

    Import-CmdEnv -CmdPath $scriptPath

    if ([System.Environment]::GetEnvironmentVariable($createName, 'Process') -ne 'created') {
        throw 'New environment variables were not imported.'
    }
    if ([System.Environment]::GetEnvironmentVariable($updateName, 'Process') -ne 'updated') {
        throw 'Changed environment variables were not imported.'
    }
    if ($null -ne [System.Environment]::GetEnvironmentVariable($removeName, 'Process')) {
        throw 'Removed environment variables were not removed.'
    }
    if ($null -ne [System.Environment]::GetEnvironmentVariable($failureName, 'Process')) {
        throw 'Command output was incorrectly parsed as an environment variable.'
    }

    $failureLines = @(
        '@echo off'
        ('set "{0}=must-not-be-imported"' -f $failureName)
        'exit /b 7'
    )
    [System.IO.File]::WriteAllLines($failurePath, $failureLines, [System.Text.Encoding]::ASCII)

    $failedAsExpected = $false
    try {
        Import-CmdEnv -CmdPath $failurePath
    }
    catch {
        $failedAsExpected = $true
    }
    if (-not $failedAsExpected) {
        throw 'A failing command script did not raise an error.'
    }
    if ($null -ne [System.Environment]::GetEnvironmentVariable($failureName, 'Process')) {
        throw 'The environment was modified after a failed command script.'
    }

    Write-Output 'Import-CmdEnv tests passed.'
}
finally {
    foreach ($name in @($createName, $updateName, $removeName, $failureName)) {
        [System.Environment]::SetEnvironmentVariable($name, $null, 'Process')
    }
    Remove-Item -LiteralPath $scriptPath, $failurePath -Force -ErrorAction SilentlyContinue
    Remove-Module cmd-posh-bridge -ErrorAction SilentlyContinue
}
