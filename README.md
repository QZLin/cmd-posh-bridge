# CMD Powershell Bridge
Import environment variable to powershell from cmd/bat script

## Structure

The module executes a `.cmd` or `.bat` script in `cmd.exe` and imports the resulting process environment into PowerShell. Variables added, changed, or removed by the script are synchronized. If the script fails, the import is aborted.

**Caution**: Only import your trusted script, malicious scripts will harm you pc

## Usage

### Install
Module is available at PowerShell Gallery
```powershell
Install-Module -Name cmd-posh-bridge
```

### Example:
```powershell
Import-Module cmd-posh-bridge
Import-CmdEnv "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat"
```
