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
$rawPath='docs/weekly/evidence/week03/2026-11-03_parser-stderr.txt'
$rawExpected=(& git -c "safe.directory=$checkout" rev-parse ("HEAD:"+$rawPath) | Out-String).Trim()
$rawBefore=(& git -c "safe.directory=$checkout" hash-object --no-filters -- $rawPath | Out-String).Trim()
if($rawBefore -ne $rawExpected){throw 'Raw evidence bytes differ from committed blob'}
$rawAttributes=(& git -c "safe.directory=$checkout" check-attr -a -- $rawPath | Out-String).Trim()
$outAbsolute=[IO.Path]::GetFullPath($OutputDirectory)
if(Test-Path -LiteralPath $outAbsolute){throw 'Refuse existing evidence directory'}
$escaped=$outAbsolute.Replace("'","''")
$launch=$outAbsolute+'-launch.log'
& $MatlabExe -batch "addpath('scripts');run_cp_l1_002_refined_validation('$escaped');" -logfile $launch
$matlabExit=$LASTEXITCODE
$after=(& git -c "safe.directory=$checkout" status --porcelain --untracked-files=all | Out-String).Trim()
$gitExit=$LASTEXITCODE
if(-not(Test-Path -LiteralPath $outAbsolute)){New-Item -ItemType Directory -Path $outAbsolute | Out-Null}
$rawAfter=(& git -c "safe.directory=$checkout" hash-object --no-filters -- $rawPath | Out-String).Trim()
$proof=[ordered]@{rawExpectedBlob=$rawExpected;rawBeforeBlob=$rawBefore;rawAfterBlob=$rawAfter;rawAttributes=$rawAttributes;sourceSHA=$sha;matlabExitCode=$matlabExit;postGitExitCode=$gitExit;preStatus=$before;postStatus=$after;completedUTC=[DateTime]::UtcNow.ToString('o')}
$proof | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $outAbsolute 'execution.json') -Encoding utf8
Write-Output ("MATLAB_PROCESS_EXIT_CODE="+$matlabExit)
if($after -or $gitExit -ne 0 -or $rawAfter -ne $rawExpected){throw 'Checkout changed or git status failed after MATLAB'}
exit $matlabExit

