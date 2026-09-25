<# ProcessCommand
Author: Giuseppe Malandrone
Description: Runs a command in a isolated PowerShell session
Input: $Command, Timeout
Output: -
Use:
	ProcessCommand $Command $Timeout
#>
function ProcessCommand {
     param(
        [Parameter(Mandatory = $True)]  [string] $Command,
		[Parameter(Mandatory = $False)] [int] $Timeout
	)

$psi = [System.Diagnostics.ProcessStartInfo]::new()
$psi.FileName = "powershell.exe"
$psi.Arguments = "-NoProfile -Command `"$command`""
$psi.UseShellExecute = $false
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.CreateNoWindow = $true

$process = [System.Diagnostics.Process]::new()
$process.StartInfo = $psi

$process.Start() | Out-Null

if ($process.WaitForExit($timeout*1000)) {
    $output = $process.StandardOutput.ReadToEnd()
    $errorOutput = $process.StandardError.ReadToEnd()

    Write-Host $output

    if ($errorOutput) {
        Write-Host $errorOutput -Foregroundcolor yellow
    }
}
else {
    Write-Host "Timeout reached" -Foregroundcolor red
    $process.Kill()
}

return
}