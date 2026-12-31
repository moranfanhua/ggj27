param(
    [ValidateSet("vscode", "vs", "rider")]
    [string]$Ide = "vscode",
    [switch]$Build,
    [string]$EngineDir = ""
)

$ErrorActionPreference = "Stop"
$ProjectRoot = $PSScriptRoot

# 1. Configure repository Git hooks and Git LFS
if (Test-Path (Join-Path $ProjectRoot ".githooks")) {
    git -C $ProjectRoot config --local core.hooksPath .githooks
    if ($LASTEXITCODE -ne 0) { throw "Failed to set core.hooksPath." }
    Write-Host "[Git]     Enabled core.hooksPath = .githooks" -ForegroundColor Green
}

if (Get-Command git-lfs -ErrorAction SilentlyContinue) {
    Push-Location $ProjectRoot
    try {
        git lfs install --local
        if ($LASTEXITCODE -ne 0) { throw "git lfs install --local failed (exit code $LASTEXITCODE)." }
        git lfs pull
        if ($LASTEXITCODE -ne 0) { throw "git lfs pull failed (exit code $LASTEXITCODE)." }
        Write-Host "[GitLFS]  Configured local Git LFS filters and pulled LFS files." -ForegroundColor Green
    } finally {
        Pop-Location
    }
} else {
    Write-Warning "git-lfs was not found on PATH. Install Git LFS and re-run this script before working with assets."
}

# 2. Auto-discover .uproject
$uprojectFile = Get-ChildItem -Path $ProjectRoot -Filter "*.uproject" -File | Select-Object -First 1
if (-not $uprojectFile) {
    Write-Host "[Project] No .uproject file found yet. Git hooks and LFS setup are complete; re-run after adding .uproject." -ForegroundColor Yellow
    exit 0
}

$uprojectPath = $uprojectFile.FullName
$uprojectJson = [System.IO.File]::ReadAllText($uprojectPath, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
$engineAssoc  = [string]$uprojectJson.EngineAssociation
Write-Host "[Project] $($uprojectFile.Name) (EngineAssociation: $engineAssoc)" -ForegroundColor Cyan

# 3. Auto-locate matching Unreal Engine installation
function Resolve-UnrealEngineDir([string]$Association) {
    # 3.1 Epic Launcher Manifests (supports custom install drives)
    $manifestDir = "C:\ProgramData\Epic\EpicGamesLauncher\Data\Manifests"
    if (Test-Path $manifestDir) {
        foreach ($item in Get-ChildItem $manifestDir -Filter "*.item" -ErrorAction SilentlyContinue) {
            try {
                $m = [System.IO.File]::ReadAllText($item.FullName, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
                if ($m.AppName -eq "UE_$Association" -and (Test-Path $m.InstallLocation)) {
                    return $m.InstallLocation
                }
            } catch {}
        }
    }

    # 3.2 LauncherInstalled.dat
    $dat = "C:\ProgramData\Epic\UnrealEngineLauncher\LauncherInstalled.dat"
    if (Test-Path $dat) {
        try {
            $j = [System.IO.File]::ReadAllText($dat, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
            $hit = $j.InstallationList | Where-Object { $_.AppName -eq "UE_$Association" } | Select-Object -First 1
            if ($hit -and (Test-Path $hit.InstallLocation)) { return $hit.InstallLocation }
        } catch {}
    }

    # 3.3 Windows Registry (installed releases & source builds)
    foreach ($reg in @(
        "HKLM:\SOFTWARE\EpicGames\Unreal Engine\$Association",
        "HKLM:\SOFTWARE\WOW6432Node\EpicGames\Unreal Engine\$Association"
    )) {
        $p = Get-ItemProperty $reg -ErrorAction SilentlyContinue
        if ($p.InstalledDirectory -and (Test-Path $p.InstalledDirectory)) {
            return $p.InstalledDirectory.TrimEnd('\')
        }
    }
    $custom = Get-ItemProperty "HKCU:\SOFTWARE\Epic Games\Unreal Engine\Builds" -ErrorAction SilentlyContinue
    if ($custom -and $custom.PSObject.Properties[$Association]) {
        $dir = $custom.PSObject.Properties[$Association].Value
        if (Test-Path $dir) { return $dir.TrimEnd('\') }
    }

    return $null
}

if (-not $EngineDir) {
    $EngineDir = Resolve-UnrealEngineDir $engineAssoc
}
if (-not $EngineDir -or -not (Test-Path $EngineDir)) {
    throw "Unreal Engine $engineAssoc not found. Install it via Epic Games Launcher or pass -EngineDir."
}
Write-Host "[Engine]  $EngineDir" -ForegroundColor Cyan

# 4. Generate project files for the chosen IDE
$ubt = Join-Path $EngineDir "Engine\Binaries\DotNET\UnrealBuildTool\UnrealBuildTool.exe"
if (-not (Test-Path $ubt)) { throw "UnrealBuildTool.exe not found: $ubt" }

$ubtArgs = @("-projectfiles", "-project=$uprojectPath", "-game", "-engine")
switch ($Ide) {
    "vscode" { $ubtArgs += "-vscode" }
    "rider"  { $ubtArgs += "-rider" }
    "vs"     { } # Visual Studio is the default
}

Write-Host "[UBT]     Generating $Ide project files..." -ForegroundColor Cyan
& $ubt @ubtArgs
if ($LASTEXITCODE -ne 0) { throw "Failed to generate project files (exit code $LASTEXITCODE)." }

# Auto-detect Editor target name (e.g. MyGameEditor)
$editorTargetFile = Get-ChildItem (Join-Path $ProjectRoot "Source") -Filter "*Editor.Target.cs" -ErrorAction SilentlyContinue | Select-Object -First 1
$editorTarget = if ($editorTargetFile) { $editorTargetFile.Name -replace '\.Target\.cs$', '' } else { "$($uprojectFile.BaseName)Editor" }

# 5. Post-process VS Code workspace: set default build task and F5 launch target
if ($Ide -eq "vscode") {
    $wsPath = Join-Path $ProjectRoot "$($uprojectFile.BaseName).code-workspace"
    if (Test-Path $wsPath) {
        $wsObj = [System.IO.File]::ReadAllText($wsPath, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
        $changed = $false

        $defaultBuildLabel = "$editorTarget Win64 Development Build"
        if ($wsObj.tasks -and $wsObj.tasks.tasks) {
            foreach ($t in $wsObj.tasks.tasks) {
                if ($t.label -eq $defaultBuildLabel) {
                    $t.group = [PSCustomObject]@{ kind = "build"; isDefault = $true }
                    $changed = $true
                    Write-Host "[VSCode]  Set default build task: $defaultBuildLabel" -ForegroundColor Green
                }
            }
        }

        $defaultLaunchName = "Launch $editorTarget (Development)"
        if ($wsObj.launch -and $wsObj.launch.configurations) {
            $preferred = @($wsObj.launch.configurations | Where-Object { $_.name -eq $defaultLaunchName })
            if ($preferred.Count -gt 0) {
                $others = @($wsObj.launch.configurations | Where-Object { $_.name -ne $defaultLaunchName })
                $wsObj.launch.configurations = @($preferred + $others)
                $changed = $true
                Write-Host "[VSCode]  Set default F5 launch: $defaultLaunchName" -ForegroundColor Green
            }
        }

        if ($changed) {
            $jsonOut = $wsObj | ConvertTo-Json -Depth 10
            [System.IO.File]::WriteAllText($wsPath, $jsonOut, (New-Object System.Text.UTF8Encoding($false)))
        }
    }
}

# 6. Optional: build Editor target
if ($Build) {
    if (-not $editorTargetFile) { throw "No *Editor.Target.cs found under Source/." }
    $buildBat = Join-Path $EngineDir "Engine\Build\BatchFiles\Build.bat"

    Write-Host "[Build]   Building $editorTarget (Win64 Development)..." -ForegroundColor Cyan
    & $buildBat $editorTarget Win64 Development "-Project=$uprojectPath" -WaitMutex -FromMsBuild
    if ($LASTEXITCODE -ne 0) { throw "Build failed (exit code $LASTEXITCODE)." }
}

Write-Host "`nDone!" -ForegroundColor Green
if ($Ide -eq "vscode") {
    $ws = Join-Path $ProjectRoot "$($uprojectFile.BaseName).code-workspace"
    Write-Host "Open workspace: code `"$ws`""
}
