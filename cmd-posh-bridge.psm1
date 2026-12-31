function Import-CmdEnv {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$CmdPath
    )

    $file = Get-Item -LiteralPath $CmdPath -ErrorAction Stop
    if ($file.PSIsContainer) {
        throw "'$CmdPath' is not a file."
    }

    $cmdEnvironment = Get-CmdEnvironment -FilePath $file.FullName
    $processEnvironment = [System.Environment]::GetEnvironmentVariables()

    foreach ($name in @($processEnvironment.Keys)) {
        if (-not $cmdEnvironment.ContainsKey($name)) {
            [System.Environment]::SetEnvironmentVariable(
                [string]$name,
                $null,
                [System.EnvironmentVariableTarget]::Process
            )
        }
    }

    foreach ($name in $cmdEnvironment.Keys) {
        [System.Environment]::SetEnvironmentVariable(
            [string]$name,
            [string]$cmdEnvironment[$name],
            [System.EnvironmentVariableTarget]::Process
        )
    }
}

function Get-CmdEnvironment {
    param(
        [Parameter(Mandatory = $true)]
        [string]$FilePath
    )

    if (-not $env:ComSpec) {
        throw 'cmd.exe could not be located because ComSpec is not set.'
    }

    $token = '__CMD_POSH_BRIDGE_' + [guid]::NewGuid().ToString('N')
    $successMarker = $token + '_SUCCESS'
    $environmentMarker = $token + '_ENV'
    $command = "`"$FilePath`" && echo $successMarker & echo $environmentMarker & set"
    $output = @(& $env:ComSpec /d /q /c $command)
    $cmdExitCode = $LASTEXITCODE

    $environmentMarkerIndex = -1
    $successMarkerIndex = -1
    for ($index = 0; $index -lt $output.Count; $index++) {
        $line = ([string]$output[$index]).Trim()
        if ($line -eq $successMarker) {
            $successMarkerIndex = $index
        }
        if ($line -eq $environmentMarker) {
            $environmentMarkerIndex = $index
        }
    }

    if ($environmentMarkerIndex -lt 0) {
        throw "cmd.exe did not return the environment marker for '$FilePath' (exit code: $cmdExitCode; output lines: $($output.Count))."
    }

    if ($successMarkerIndex -lt 0 -or $successMarkerIndex -gt $environmentMarkerIndex) {
        throw "The command script '$FilePath' did not complete successfully."
    }

    $environment = @{}
    for ($index = $environmentMarkerIndex + 1; $index -lt $output.Count; $index++) {
        $line = [string]$output[$index]
        $separator = $line.IndexOf('=')
        if ($separator -le 0) {
            continue
        }

        $name = $line.Substring(0, $separator)
        $environment[$name] = $line.Substring($separator + 1)
    }

    Write-Verbose ("Imported {0} environment variables from '{1}'." -f $environment.Count, $FilePath)
    return $environment
}

Export-ModuleMember -Function Import-CmdEnv
