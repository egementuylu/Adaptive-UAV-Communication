param(
    [Parameter(Mandatory=$true)][string]$MatlabExe,
    [Parameter(Mandatory=$true)][string]$OutputDirectory,
    [Parameter(Mandatory=$true)][string]$ExpectedSha
)
$ErrorActionPreference='Stop'
$checkout=(Get-Location).Path
$sha=(& git -c "safe.directory=$checkout" rev-parse HEAD | Out-String).Trim()
if($LASTEXITCODE -ne 0 -or $sha -ne $ExpectedSha){throw 'Unexpected source SHA'}
$before=(& git -c "safe.directory=$checkout" status --porcelain --untracked-files=all | Out-String).Trim()
if($LASTEXITCODE -ne 0 -or $before){throw 'Dirty checkout before MATLAB'}
$outAbsolute=[IO.Path]::GetFullPath($OutputDirectory)
if(Test-Path -LiteralPath $outAbsolute){throw 'Refuse existing evidence directory'}
$escaped=$outAbsolute.Replace("'","''")
$launch=$outAbsolute+'-launch.log'
& $MatlabExe -batch "addpath('scripts');run_cp_l1_002_review_validation('$escaped');" -logfile $launch
$matlabExit=$LASTEXITCODE
$after=(& git -c "safe.directory=$checkout" status --porcelain --untracked-files=all | Out-String).Trim()
$gitExit=$LASTEXITCODE
if(-not(Test-Path -LiteralPath $outAbsolute)){New-Item -ItemType Directory -Path $outAbsolute | Out-Null}
$proof=[ordered]@{sourceSHA=$sha;matlabExitCode=$matlabExit;postGitExitCode=$gitExit;preStatus=$before;postStatus=$after;completedUTC=[DateTime]::UtcNow.ToString('o')}
$proof | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $outAbsolute 'execution.json') -Encoding utf8
Write-Output ("MATLAB_PROCESS_EXIT_CODE="+$matlabExit)
if($after -or $gitExit -ne 0){throw 'Checkout changed or git status failed after MATLAB'}
exit $matlabExit
