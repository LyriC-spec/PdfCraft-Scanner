param([Parameter(Mandatory=$true)][string]$Version, [switch]$FromPublishedPredecessor)
$ErrorActionPreference = 'Stop'
$setup = Join-Path $PWD "artifact/dist/PdfCraft-Scanner-$Version-Setup.exe"
$installed = Join-Path $env:LOCALAPPDATA 'Programs/PdfCraftScanner'
if (Test-Path $installed) { throw 'Refusing to overwrite an existing CI-user installation' }
$job = Join-Path $env:TEMP ('scanner-acceptance-' + [guid]::NewGuid().ToString('N'))
$parent = $null
$helper = $null
function Write-HelperDiagnostics {
    foreach ($name in @('helper-error.txt','helper-output.txt')) {
        $path = Join-Path $job $name
        if (Test-Path $path) { Get-Content $path -ErrorAction SilentlyContinue | Write-Output }
    }
}
try {
    $initialSetup = $setup
    $previousVersion = '0.18.2.2'
    if ($FromPublishedPredecessor) {
        $previousVersion = '0.18.2.3'
        $initialSetup = Join-Path $env:TEMP ('scanner-predecessor-' + [guid]::NewGuid().ToString('N') + '.exe')
        Invoke-WebRequest 'https://github.com/LyriC-spec/PdfCraft-Scanner/releases/download/scanner-v0.18.2.3/PdfCraft-Scanner-0.18.2.3-Setup.exe' -OutFile $initialSetup
        & source/target/release/scanner-verify.exe releases/0.18.2.3.json $initialSetup $previousVersion
        if ($LASTEXITCODE) { throw 'Published predecessor signature/package verification failed' }
    }
    $result = Start-Process -FilePath $initialSetup -ArgumentList '/S' -Wait -PassThru
    if ($result.ExitCode -ne 0) { throw "Initial setup failed: $($result.ExitCode)" }
    $initialVersion = if ($FromPublishedPredecessor) { $previousVersion } else { $Version }
    if ((Get-Content "$installed/scanner-build.txt" -Raw).Trim() -ne $initialVersion) { throw 'Wrong initial installed version' }
    New-Item -ItemType Directory -Force "$installed/PdfCraftData" | Out-Null
    $sentinel = "$installed/PdfCraftData/acceptance-sentinel.txt"
    Set-Content -Path $sentinel -Value 'synthetic data must survive' -NoNewline
    if ($FromPublishedPredecessor) {
        $legacySettings = "$installed/PdfCraftData/app.ron"
        $preferences = @{author='Scanner upgrade acceptance'; recent_limit=7; reopen_last_session=$false; theme='dark'} | ConvertTo-Json -Compress
        @{pdfcraft=$preferences} | ConvertTo-Json -Compress | Set-Content $legacySettings -Encoding utf8NoBOM
    }
    if (!$FromPublishedPredecessor) {
        # Retain the original synthetic-revision acceptance test as a separate run.
        Set-Content "$installed/scanner-build.txt" $previousVersion -NoNewline
        Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\PdfCraftScanner' DisplayVersion $previousVersion
    }
    New-Item -ItemType Directory $job | Out-Null
    Copy-Item "$installed/pdfcraft-scanner-updater.exe" "$job/helper.exe"
    Copy-Item "releases/$Version.json" "$job/offer.json"
    Copy-Item $setup "$job/setup.exe"
    $parent = Start-Process powershell.exe -ArgumentList '-NoProfile','-Command','Start-Sleep -Seconds 90' -PassThru -WindowStyle Hidden
    @{parent_pid=$parent.Id; installed_version=$previousVersion} | ConvertTo-Json | Set-Content "$job/job.json" -Encoding utf8NoBOM
    $helper = Start-Process "$job/helper.exe" -ArgumentList '--install' -PassThru -RedirectStandardError "$job/helper-error.txt" -RedirectStandardOutput "$job/helper-output.txt"
    $deadline = (Get-Date).AddSeconds(25)
    while (!(Test-Path "$job/ready") -and (Get-Date) -lt $deadline) {
        if ($helper.HasExited) { throw "Helper exited before readiness: $($helper.ExitCode)" }
        Start-Sleep -Milliseconds 100
    }
    if (!(Test-Path "$job/ready")) { throw 'Helper readiness timeout' }
    if ((Get-Content "$installed/scanner-build.txt" -Raw).Trim() -ne $previousVersion) { throw 'Installer ran before the parent exited' }
    Stop-Process -Id $parent.Id -Force
    if (!$helper.WaitForExit(180000)) { throw 'Installer handoff timed out' }
    if ($helper.ExitCode -ne 0) { throw "Update helper failed: $($helper.ExitCode)" }
    if ((Get-Content "$installed/scanner-build.txt" -Raw).Trim() -ne $Version) { throw 'Update did not install the approved version' }
    if ((Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\PdfCraftScanner').DisplayVersion -ne $Version) { throw 'Uninstall version mismatch' }
    if ((Get-Content $sentinel -Raw) -ne 'synthetic data must survive') { throw 'Application data was changed' }
    Start-Sleep -Seconds 10
    $apps = @(Get-Process pdfcraft -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$installed\pdfcraft.exe" })
    if ($apps.Count -eq 0) { throw 'PdfCraft did not remain running after the update restart' }
    if ($FromPublishedPredecessor) {
        foreach ($app in $apps) {
            if (!$app.CloseMainWindow() -or !$app.WaitForExit(30000)) { throw 'Upgraded application could not close normally and save its settings' }
        }
        # eframe still keeps window placement in app.ron and may reformat its map.
        # Its original PdfCraft preference payload must remain intact.
        $legacyMatch = [regex]::Match((Get-Content $legacySettings -Raw), '"pdfcraft"\s*:\s*("(?:\\.|[^"\\])*")')
        if (!$legacyMatch.Success -or (($legacyMatch.Groups[1].Value | ConvertFrom-Json) -cne $preferences)) {
            throw 'Legacy preference payload was changed during migration'
        }
        $config = "$installed/PdfCraftData/config.toml"
        if (!(Test-Path $config) -or !(Select-String -Path $config -Pattern 'author\s*=\s*"Scanner upgrade acceptance"' -Quiet)) {
            throw 'The upgraded application did not preserve the legacy author setting'
        }
    } else {
        $apps | Stop-Process -Force
    }
    $uninstall = Start-Process "$installed/Uninstall.exe" -ArgumentList '/S' -Wait -PassThru
    $deadline = (Get-Date).AddSeconds(30)
    while ((Test-Path "$installed/pdfcraft.exe") -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 100 }
    if ($uninstall.ExitCode -ne 0 -or (Test-Path "$installed/pdfcraft.exe")) { throw 'Uninstallation failed' }
    if ((Get-Content $sentinel -Raw) -ne 'synthetic data must survive') { throw 'Uninstallation removed application data' }
    Write-Output 'Windows installer, authenticated helper wait/setup/restart, version checks and data-preserving uninstall passed.'
    if ($FromPublishedPredecessor) { Write-Output 'The authenticated published 0.18.2.3 installer and its original update helper upgraded successfully.' }
} catch {
    Write-HelperDiagnostics
    throw
} finally {
    if ($parent -and !$parent.HasExited) { Stop-Process -Id $parent.Id -Force -ErrorAction SilentlyContinue }
    if ($helper -and !$helper.HasExited) { Stop-Process -Id $helper.Id -Force -ErrorAction SilentlyContinue }
    Get-Process pdfcraft -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$installed\pdfcraft.exe" } | Stop-Process -Force -ErrorAction SilentlyContinue
}

