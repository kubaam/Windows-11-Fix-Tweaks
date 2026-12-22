# Runs the script's own :Run and :AskAndRun helpers with harmless commands.
$ErrorActionPreference = 'Stop'
$source = Get-Content "$PSScriptRoot\..\Win11_AllInOneTweaks.bat" -Raw -Encoding utf8
$dir = Join-Path ([IO.Path]::GetTempPath()) "tweaks test $PID"
New-Item -ItemType Directory -Force $dir | Out-Null
try {
    # Commands passed to the helpers must not contain carets: inside quotes they stay literal.
    $lines = $source -split "`r?`n"
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $isCall = $lines[$i] -match '^\s*call :(Run|AskAndRun) '
        $isArgument = $i -gt 0 -and $lines[$i - 1] -match '^\s*call :AskAndRun .*\^$'
        if (($isCall -or $isArgument) -and ($lines[$i] -replace ' \^$', '').Contains('^')) { throw "Stray caret on line $($i + 1)" }
    }
    if ($source -match 'BACKUP_DIR=%TEMP%') { throw 'Backups must not live in the folder that temp cleanup empties' }

    $helpers = $source.Substring($source.IndexOf("`n:AskAndRun") + 1)
    $helpers = $helpers.Substring(0, $helpers.IndexOf(':SafeRegAdd'))
    $log = $source.Substring($source.IndexOf("`n:Log") + 1)
    $log = $log.Substring(0, $log.IndexOf(':: ====='))
    Set-Content "$dir\a file.txt" 'x'
    $harness = @"
@echo off
setlocal EnableExtensions
set "AUTO=1"
set "LOGFILE=$dir\log.txt"
if "%AUTO%"=="1" (
    call :AskAndRun "chain" ^
        "echo one>""$dir\one.txt"" & echo two>""$dir\two.txt"""
    call :AskAndRun "pipe" "powershell -NoProfile -Command ""'a b' | ForEach-Object {Set-Content -Path '$dir\pipe.txt' -Value (`$_ + '-ok')}"""
)
call :Run "del /f /q ""$dir\a file.txt"""
echo REACHED_END
exit /b 0
$helpers
$log
"@
    [IO.File]::WriteAllText("$dir\harness.cmd", ($harness -replace "`r?`n", "`r`n"))
    $output = cmd /d /c "`"$dir\harness.cmd`"" 2>&1 | Out-String
    $failures = @()
    if ($output -notmatch 'REACHED_END') { $failures += 'the script aborted' }
    if (-not (Test-Path "$dir\one.txt") -or -not (Test-Path "$dir\two.txt")) { $failures += 'a chained command did not run' }
    if (-not (Test-Path "$dir\pipe.txt") -or (Get-Content "$dir\pipe.txt") -ne 'a b-ok') { $failures += 'the PowerShell pipeline did not run' }
    if (Test-Path "$dir\a file.txt") { $failures += 'a path with spaces was not handled' }
    if ($failures) { throw "$($failures -join '; ')`n$output" }
    'helpers ok'
}
finally { Remove-Item -Recurse -Force $dir }
