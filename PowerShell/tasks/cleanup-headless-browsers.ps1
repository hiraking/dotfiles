<#
.SYNOPSIS
  残ったヘッドレスのブラウザ（Edge・Chrome）を片付ける。

.DESCRIPTION
  次のすべてに当たるブラウザを、プロセスのツリーごと終了する。
  - msedge.exe か chrome.exe の親プロセス（--type= の付かないもの）
  - 起動のときに --headless が付いている
  - --user-data-dir が %TEMP% の中（使い捨てのプロファイル）
  - 起動したプロセス（親）がもう終わっている
  - 起動から MinAgeMinutes 分以上たっている
  いつもの Edge・Chrome・WebView2 は条件に当たらないので触れない。
  1つでも片付けたら、ログに書き、Windows の通知を出す。

.PARAMETER WhatIf
  終了せず、対象を表示するだけにする。
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [int]$MinAgeMinutes = 30,
    [string]$LogPath = (Join-Path $env:LOCALAPPDATA 'cleanup-headless-browsers\cleanup.log')
)

$ErrorActionPreference = 'Stop'
$temp = [IO.Path]::GetFullPath($env:TEMP).TrimEnd('\')
$now = Get-Date
$all = Get-CimInstance Win32_Process -Filter "Name='msedge.exe' OR Name='chrome.exe'"
$alive = @{}
Get-CimInstance Win32_Process | ForEach-Object { $alive[[int]$_.ProcessId] = $_.CreationDate }

$targets = foreach ($p in $all) {
    $cmd = [string]$p.CommandLine
    if ($cmd -match '--type=') { continue }
    if ($cmd -notmatch '--headless') { continue }
    if ($cmd -notmatch '--user-data-dir=(?:"([^"]+)"|(\S+))') { continue }
    $profile = if ($Matches[1]) { $Matches[1] } else { $Matches[2] }
    try { $full = [IO.Path]::GetFullPath($profile) } catch { continue }
    if (-not $full.StartsWith($temp, [StringComparison]::OrdinalIgnoreCase)) { continue }
    # 親が生きていれば、使っている最中なので触れない（PID の使い回しは、親の方が後に起動していることで見分ける）
    $parentStart = $alive[[int]$p.ParentProcessId]
    if ($parentStart -and $parentStart -lt $p.CreationDate) { continue }
    if (($now - $p.CreationDate).TotalMinutes -lt $MinAgeMinutes) { continue }
    $p
}

if (-not $targets) { return }

$count = 0
foreach ($t in $targets) {
    $label = "{0} PID {1}（{2} 起動）" -f $t.Name, $t.ProcessId, $t.CreationDate.ToString('yyyy-MM-dd HH:mm')
    if ($PSCmdlet.ShouldProcess($label, 'プロセスのツリーごと終了')) {
        & taskkill.exe /PID $t.ProcessId /T /F *> $null
        $count++
    }
}
if ($count -eq 0) { return }

$dir = Split-Path $LogPath
if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
Add-Content -Path $LogPath -Encoding utf8 -Value ("{0} 片付けた：{1} 個（{2}）" -f $now.ToString('yyyy-MM-dd HH:mm:ss'), $count, (($targets | ForEach-Object { "$($_.Name)#$($_.ProcessId)" }) -join ', '))

# Windows の通知（追加のモジュールは使わない）
try {
    [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null
    [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom, ContentType = WindowsRuntime] | Out-Null
    $script = $MyInvocation.MyCommand.Path
    $xml = [Windows.Data.Xml.Dom.XmlDocument]::new()
    $xml.LoadXml(@"
<toast><visual><binding template="ToastGeneric">
<text>残っていたヘッドレスのブラウザを $count 個片付けました</text>
<text>$([Security.SecurityElement]::Escape($script))</text>
</binding></visual></toast>
"@)
    $appId = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'
    [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($appId).Show([Windows.UI.Notifications.ToastNotification]::new($xml))
} catch {
    Add-Content -Path $LogPath -Encoding utf8 -Value "  通知を出せませんでした：$($_.Exception.Message)"
}
