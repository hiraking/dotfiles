<#
.SYNOPSIS
  dotfiles の定期タスクを、タスク スケジューラの \dotfiles\ に登録する（何度流してもよい）。

.DESCRIPTION
  - cleanup-headless-browsers：ログオン時と1時間ごとに、残ったヘッドレスのブラウザを片付ける
  自分のユーザーで、管理者権限なしで動かす。conhost.exe --headless 経由なので窓は出ない。
#>
$ErrorActionPreference = 'Stop'

$taskPath = '\dotfiles\'
$name = 'cleanup-headless-browsers'
$script = Join-Path $PSScriptRoot 'cleanup-headless-browsers.ps1'
$user = "$env:USERDOMAIN\$env:USERNAME"

$action = New-ScheduledTaskAction -Execute 'conhost.exe' `
    -Argument "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$script`""
$hourly = New-ScheduledTaskTrigger -Once -At (Get-Date).Date -RepetitionInterval (New-TimeSpan -Hours 1)
$logon = New-ScheduledTaskTrigger -AtLogOn -User $user
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
    -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -MultipleInstances IgnoreNew
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited

Register-ScheduledTask -TaskPath $taskPath -TaskName $name -Action $action -Trigger $hourly, $logon `
    -Settings $settings -Principal $principal `
    -Description "残ったヘッドレスのブラウザ（Edge・Chrome）を片付ける。本体：$script" -Force | Out-Null
Write-Host "Registered: $taskPath$name -> $script"
