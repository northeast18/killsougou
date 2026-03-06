#Requires -RunAsAdministrator

# --- 1. 准备工作 & 定义路径 ---
Write-Host ">>> 正在初始化搜狗输入法封锁程序..." -ForegroundColor Cyan

# 强制停止相关进程，防止文件被占用或锁住
Write-Host "[-] 正在终止搜狗相关进程..." -ForegroundColor Yellow
Get-Process | Where-Object { $_.ProcessName -like "*Sogou*" -or $_.Path -like "*Sogou*" } | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2

# 定义搜索路径 (增加了 ProgramData 和 CommonFiles)
$targetPaths = @(
    "C:\Windows\SysWOW64\IME\SogouPY",
    "C:\Windows\System32\IME\SogouPY",
    "${env:ProgramFiles(x86)}\SogouInput",
    "${env:ProgramFiles}\SogouInput",
    "${env:ProgramData}\SogouInput",
    "${env:AppData}\SogouInput",
    "${env:LocalAppData}\SogouInput",
    "${env:CommonProgramFiles(x86)}\SogouInput",
    "C:\Users\Public\Documents\SogouInput" # 有时会藏在这里
)

# 尝试从注册表获取真实安装路径
$regKeys = @(
    "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\SogouInput",
    "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\SogouInput"
)
foreach ($key in $regKeys) {
    $reg = Get-ItemProperty -Path $key -Name "InstallLocation" -ErrorAction SilentlyContinue
    if ($reg -and $reg.InstallLocation) { $targetPaths += $reg.InstallLocation }
}

# 去重并验证路径存在
$validPaths = $targetPaths | Select-Object -Unique | Where-Object { Test-Path $_ }

# --- 2. 处理 Windows 服务 ---
Write-Host "[-] 正在禁用搜狗相关服务..." -ForegroundColor Yellow
$services = Get-Service | Where-Object { $_.DisplayName -like "*Sogou*" -or $_.Name -like "*Sogou*" }
foreach ($svc in $services) {
    Stop-Service $svc.Name -Force -ErrorAction SilentlyContinue
    Set-Service $svc.Name -StartupType Disabled -ErrorAction SilentlyContinue
    Write-Host "    已禁用服务: $($svc.Name)" -ForegroundColor Gray
}

# --- 3. 处理计划任务 (这是复活的关键) ---
Write-Host "[-] 正在禁用搜狗计划任务..." -ForegroundColor Yellow
$tasks = Get-ScheduledTask | Where-Object { $_.TaskName -like "*Sogou*" -or $_.TaskPath -like "*Sogou*" }
foreach ($task in $tasks) {
    Disable-ScheduledTask -TaskName $task.TaskName -ErrorAction SilentlyContinue
    Write-Host "    已禁用任务: $($task.TaskName)" -ForegroundColor Gray
}

# --- 4. 配置防火墙规则 ---
Write-Host "[-] 正在配置防火墙规则..." -ForegroundColor Yellow

# 清理旧的搜狗规则 (防止规则打架)
Remove-NetFirewallRule -DisplayName "Sogou_Block_*" -ErrorAction SilentlyContinue
# 同时也删除可能存在的“允许”规则（搜狗安装程序自己添加的）
Get-NetFirewallRule | Where-Object { $_.DisplayName -like "*Sogou*" } | Remove-NetFirewallRule -ErrorAction SilentlyContinue

$blockedCount = 0

foreach ($path in $validPaths) {
    Write-Host "    扫描目录: $path" -ForegroundColor DarkGray
    # 递归查找所有 EXE
    $exes = Get-ChildItem -Path $path -Recurse -Filter "*.exe" -ErrorAction SilentlyContinue
    
    foreach ($exe in $exes) {
        $ruleName = "Sogou_Block_All_$(Split-Path -Leaf $exe.Name)"
        $desc = "Auto Blocked by Script for path: $($exe.FullName)"
        
        # 创建出站拦截 (Outbound) - 最重要
        New-NetFirewallRule -DisplayName $ruleName -Direction Outbound -Program $exe.FullName -Action Block -Profile Any -Description $desc -ErrorAction SilentlyContinue | Out-Null
        
        # 创建入站拦截 (Inbound)
        New-NetFirewallRule -DisplayName $ruleName -Direction Inbound -Program $exe.FullName -Action Block -Profile Any -Description $desc -ErrorAction SilentlyContinue | Out-Null
        
        $blockedCount++
    }
}

# --- 5. 补充：Host屏蔽 (针对域名) ---
# 这是一个可选步骤，针对搜狗常用的云服务域名
$hostsPath = "C:\Windows\System32\drivers\etc\hosts"
$domainsToBlock = @(
    "127.0.0.1 pinyin.sogou.com",
    "127.0.0.1 cloud.pinyin.sogou.com",
    "127.0.0.1 config.pinyin.sogou.com",
    "127.0.0.1 update.pinyin.sogou.com",
    "127.0.0.1 ime.sogou.com"
)
try {
    $content = Get-Content $hostsPath -Raw
    $needsWrite = $false
    foreach ($line in $domainsToBlock) {
        if ($content -notmatch [regex]::Escape($line)) {
            $content += "`r`n$line"
            $needsWrite = $true
        }
    }
    if ($needsWrite) {
        Set-Content -Path $hostsPath -Value $content -Force
        Write-Host "[-] 已将搜狗域名添加到 Hosts 文件屏蔽列表" -ForegroundColor Cyan
    }
} catch {
    Write-Host "    Hosts 文件写入失败 (可能是杀毒软件拦截)，跳过此步。" -ForegroundColor Red
}

Write-Host ">>> 封锁完成！共处理 $blockedCount 个可执行文件。" -ForegroundColor Green
Write-Host ">>> 建议重启电脑以确保所有进程和服务状态生效。" -ForegroundColor Green