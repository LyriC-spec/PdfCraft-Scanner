param([Parameter(Mandatory=$true)][string]$Version)
$ErrorActionPreference = 'Stop'
$setup = Join-Path $PWD "artifact/PdfCraft-Scanner-$Version-Setup.exe"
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
    $result = Start-Process -FilePath $setup -ArgumentList '/S' -Wait -PassThru
    if ($result.ExitCode -ne 0) { throw "Initial setup failed: $($result.ExitCode)" }
    if ((Get-Content "$installed/scanner-build.txt" -Raw).Trim() -ne $Version) { throw 'Wrong initial installed version' }
    New-Item -ItemType Directory -Force "$installed/PdfCraftData" | Out-Null
    $sentinel = "$installed/PdfCraftData/acceptance-sentinel.txt"
    Set-Content -Path $sentinel -Value 'synthetic data must survive' -NoNewline
    # Synthetic previous revision; this exercises real Win32 wait/setup/restart, not old-driver compatibility.
    Set-Content "$installed/scanner-build.txt" '0.18.2.2' -NoNewline
    Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\PdfCraftScanner' DisplayVersion '0.18.2.2'
    New-Item -ItemType Directory $job | Out-Null
    Copy-Item "$installed/pdfcraft-scanner-updater.exe" "$job/helper.exe"
    Copy-Item "releases/$Version.json" "$job/offer.json"
    Copy-Item $setup "$job/setup.exe"
    $parent = Start-Process powershell.exe -ArgumentList '-NoProfile','-Command','Start-Sleep -Seconds 90' -PassThru -WindowStyle Hidden
    @{parent_pid=$parent.Id; installed_version='0.18.2.2'} | ConvertTo-Json | Set-Content "$job/job.json" -Encoding utf8NoBOM
    $helper = Start-Process "$job/helper.exe" -ArgumentList '--install' -PassThru -RedirectStandardError "$job/helper-error.txt" -RedirectStandardOutput "$job/helper-output.txt"
    $deadline = (Get-Date).AddSeconds(25)
    while (!(Test-Path "$job/ready") -and (Get-Date) -lt $deadline) {
        if ($helper.HasExited) { Write-HelperDiagnostics; throw "Helper exited before readiness: $($helper.ExitCode)" }
        Start-Sleep -Milliseconds 100
    }
    if (!(Test-Path "$job/ready")) { Write-HelperDiagnostics; throw 'Helper readiness timeout' }
    if ((Get-Content "$installed/scanner-build.txt" -Raw).Trim() -ne '0.18.2.2') { throw 'Installer ran before the parent exited' }
    Stop-Process -Id $parent.Id -Force
    if (!$helper.WaitForExit(180000)) { Write-HelperDiagnostics; throw 'Installer handoff timed out' }
    if ($helper.ExitCode -ne 0) { Write-HelperDiagnostics; throw "Update helper failed: $($helper.ExitCode)" }
    if ((Get-Content "$installed/scanner-build.txt" -Raw).Trim() -ne $Version) { throw 'Update did not install the approved version' }
    if ((Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\PdfCraftScanner').DisplayVersion -ne $Version) { throw 'Uninstall version mismatch' }
    if ((Get-Content $sentinel -Raw) -ne 'synthetic data must survive') { throw 'Application data was changed' }
    Start-Sleep -Seconds 10
    $apps = @(Get-Process pdfcraft -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$installed\pdfcraft.exe" })
    if ($apps.Count -eq 0) { throw 'PdfCraft did not remain running after the update restart' }
    $apps | Stop-Process -Force
    $uninstall = Start-Process "$installed/Uninstall.exe" -ArgumentList '/S' -Wait -PassThru
    $deadline = (Get-Date).AddSeconds(30)
    while ((Test-Path "$installed/pdfcraft.exe") -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 100 }
    if ($uninstall.ExitCode -ne 0 -or (Test-Path "$installed/pdfcraft.exe")) { throw 'Uninstallation failed' }
    if ((Get-Content $sentinel -Raw) -ne 'synthetic data must survive') { throw 'Uninstallation removed application data' }
    Write-Output 'Windows installer, authenticated helper wait/setup/restart, version checks and data-preserving uninstall passed.'
} finally {
    if ($parent -and !$parent.HasExited) { Stop-Process -Id $parent.Id -Force -ErrorAction SilentlyContinue }
    if ($helper -and !$helper.HasExited) { Stop-Process -Id $helper.Id -Force -ErrorAction SilentlyContinue }
    Get-Process pdfcraft -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$installed\pdfcraft.exe" } | Stop-Process -Force -ErrorAction SilentlyContinue
}
