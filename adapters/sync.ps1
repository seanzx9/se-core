<#
.SYNOPSIS
    Deploy agent-core (CORE.md and gates/) into a target workspace.
.DESCRIPTION
    Copies a read-only snapshot of core/ into <TargetDir>\.agent-core (default)
    or creates a directory junction in link mode. Automatically adds .agent-core/
    to local .git/info/exclude unless -Track is set or Git already tracks it.
.PARAMETER TargetDir
    Target workspace directory (required unless -Help is specified).
.PARAMETER Mode
    Deploy mode: "copy" (read-only snapshot, default) or "link" (directory junction).
.PARAMETER InitAgentsMd
    Scaffold root AGENTS.md from AGENTS.md.tpl if it does not already exist.
.PARAMETER Track
    Skip adding .agent-core/ to .git/info/exclude (copy mode only).
.PARAMETER Help
    Show this help message and exit.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\adapters\sync.ps1 -TargetDir "C:\path\to\project" -Mode copy -InitAgentsMd
#>
param(
    [string]$TargetDir = "",

    [ValidateSet("link", "copy")]
    [string]$Mode = "copy",

    [switch]$InitAgentsMd,
    [switch]$Track,
    [switch]$Help
)

$ErrorActionPreference = "Stop"
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Show-Usage {
    @"
Usage: sync.ps1 -TargetDir <dir> [-Mode link|copy] [-InitAgentsMd] [-Track] [-Help]

Options:
  -TargetDir <dir>   Target workspace directory (required)
  -Mode <link|copy>  Deploy mode: junction to core/ or read-only copy (default: copy)
  -InitAgentsMd      Scaffold root AGENTS.md if it does not already exist
  -Track             Skip adding .agent-core/ to .git/info/exclude (copy mode only)
  -Help              Show this help message
"@ | Write-Host
}

function Write-CliError {
    param([string]$Message)
    [Console]::Error.WriteLine("Error: $Message")
    exit 1
}

if ($Help) {
    Show-Usage
    exit 0
}

if ([string]::IsNullOrWhiteSpace($TargetDir)) {
    [Console]::Error.WriteLine("Error: -TargetDir is required. Pass -TargetDir <project-dir> (or run with -Help for usage).")
    exit 1
}

if ($Track -and $Mode -eq "link") {
    Write-CliError "Cannot use -Track with -Mode link (links point to a local path outside the repo). Use -Mode copy -Track to commit a snapshot, or omit -Track for a local link."
}

$CoreRepoRoot = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
$CoreDistDir = [IO.Path]::GetFullPath((Join-Path $CoreRepoRoot "core"))

if (-not (Test-Path -LiteralPath (Join-Path $CoreDistDir "CORE.md") -PathType Leaf)) {
    Write-CliError "Missing core distribution files at '$CoreDistDir'. Run this script from a complete agent-core checkout containing core\CORE.md."
}

if (-not (Test-Path -LiteralPath $TargetDir -PathType Container)) {
    Write-CliError "Target directory does not exist or is not a directory: '$TargetDir'. Create the folder first or pass a valid directory path to -TargetDir."
}

$ResolvedTarget = [IO.Path]::GetFullPath((Resolve-Path -LiteralPath $TargetDir).Path)
$RepoPrefix = $CoreRepoRoot.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
if ($ResolvedTarget.Equals($CoreRepoRoot, [StringComparison]::OrdinalIgnoreCase) -or
    $ResolvedTarget.StartsWith($RepoPrefix, [StringComparison]::OrdinalIgnoreCase)) {
    Write-CliError "Target directory cannot be inside the agent-core repository: '$ResolvedTarget'. Pass a separate project directory to -TargetDir."
}

$DestCore = Join-Path $ResolvedTarget ".agent-core"

# 1. Clean existing .agent-core (junction, symlink, or read-only folder)
$existing = Get-Item -LiteralPath $DestCore -Force -ErrorAction SilentlyContinue
if ($null -ne $existing) {
    if ($existing.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        if ($existing.PSIsContainer) {
            [IO.Directory]::Delete($DestCore)
        } else {
            [IO.File]::Delete($DestCore)
        }
    } elseif ($existing.PSIsContainer) {
        Get-ChildItem -LiteralPath $DestCore -Recurse -Force -ErrorAction SilentlyContinue | ForEach-Object {
            if ($_.Attributes -band [IO.FileAttributes]::ReadOnly) {
                $_.Attributes = $_.Attributes -band (-bnot [IO.FileAttributes]::ReadOnly)
            }
        }
        if ($existing.Attributes -band [IO.FileAttributes]::ReadOnly) {
            $existing.Attributes = $existing.Attributes -band (-bnot [IO.FileAttributes]::ReadOnly)
        }
        Remove-Item -LiteralPath $DestCore -Recurse -Force
    } else {
        if ($existing.Attributes -band [IO.FileAttributes]::ReadOnly) {
            $existing.Attributes = $existing.Attributes -band (-bnot [IO.FileAttributes]::ReadOnly)
        }
        Remove-Item -LiteralPath $DestCore -Force
    }
}

# 2. Link (junction to core/ only) or Copy (read-only vendored snapshot)
if ($Mode -eq "link") {
    New-Item -ItemType Junction -Path $DestCore -Target $CoreDistDir | Out-Null
    Write-Host "Linked $DestCore -> $CoreDistDir"
    Write-Host "Note: Sandboxed or containerized agents may block junctions outside the workspace; use -Mode copy there."
} else {
    $DestGates = Join-Path $DestCore "gates"
    New-Item -ItemType Directory -Path $DestGates -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $CoreDistDir "CORE.md") -Destination $DestCore -Force
    $GateFiles = @(Get-ChildItem -LiteralPath (Join-Path $CoreDistDir "gates") -Filter "*.md" -File)
    if ($GateFiles.Count -eq 0) {
        Write-CliError "No gate markdown files found in '$(Join-Path $CoreDistDir 'gates')'. Restore core\gates\*.md from the agent-core repo and re-run."
    }
    $GateFiles | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination $DestGates -Force
    }

    $Commit = "unknown"
    $GitCmd = Get-Command git -ErrorAction SilentlyContinue
    if ($null -ne $GitCmd -and (Test-Path -LiteralPath (Join-Path $CoreRepoRoot ".git"))) {
        $prevEap = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        $rev = (& git -C $CoreRepoRoot rev-parse --short HEAD 2>$null)
        $exitCode = $LASTEXITCODE
        $ErrorActionPreference = $prevEap
        if ($exitCode -eq 0 -and -not [string]::IsNullOrWhiteSpace($rev)) {
            $Commit = $rev.Trim()
        }
    }

    $Meta = @(
        "mode=copy"
        "source_commit=$Commit"
        "synced_at=$((Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'))"
    ) -join "`n"
    [IO.File]::WriteAllText((Join-Path $DestCore ".sync-meta"), $Meta + "`n", $Utf8NoBom)

    Get-ChildItem -LiteralPath $DestCore -Recurse -File -Force | ForEach-Object {
        $_.IsReadOnly = $true
    }
    Write-Host "Copied core + gates to $DestCore (read-only)"
}

# 3. Manage local .git/info/exclude safely
$ExcludePath = $null
$IsTracked = $false
$GitCmd = Get-Command git -ErrorAction SilentlyContinue
if ($null -ne $GitCmd) {
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    $rawExclude = (& git -C $ResolvedTarget rev-parse --git-path info/exclude 2>$null)
    $excludeExit = $LASTEXITCODE
    if ($excludeExit -eq 0 -and -not [string]::IsNullOrWhiteSpace($rawExclude)) {
        $trimmed = $rawExclude.Trim()
        if ([IO.Path]::IsPathRooted($trimmed)) {
            $ExcludePath = [IO.Path]::GetFullPath($trimmed)
        } else {
            $ExcludePath = [IO.Path]::GetFullPath((Join-Path $ResolvedTarget $trimmed))
        }
    }
    $trackedFiles = (& git -C $ResolvedTarget ls-files -- .agent-core/ 2>$null)
    $lsExit = $LASTEXITCODE
    $ErrorActionPreference = $prevEap
    if ($lsExit -eq 0 -and -not [string]::IsNullOrWhiteSpace(($trackedFiles -join ""))) {
        $IsTracked = $true
    }
} elseif (Test-Path -LiteralPath (Join-Path $ResolvedTarget ".git") -PathType Container) {
    $ExcludePath = Join-Path $ResolvedTarget ".git\info\exclude"
}

if ($Track) {
    if ($null -ne $ExcludePath -and (Test-Path -LiteralPath $ExcludePath -PathType Leaf)) {
        $existingText = [IO.File]::ReadAllText($ExcludePath, $Utf8NoBom)
        $lines = @($existingText -split "`r?`n" | ForEach-Object { $_.Trim() })
        if ($lines -contains ".agent-core/" -or $lines -contains "/.agent-core/") {
            Write-Warning ".agent-core/ is still listed in $ExcludePath. Remove it so newly added gate files are not ignored by Git."
        }
    }
} elseif ($IsTracked) {
    Write-Warning ".agent-core/ is already tracked in Git; skipping info/exclude update. Pass -Track explicitly when syncing a tracked copy."
} elseif ($null -ne $ExcludePath) {
    $ExcludeDir = Split-Path -Parent $ExcludePath
    if (-not (Test-Path -LiteralPath $ExcludeDir -PathType Container)) {
        New-Item -ItemType Directory -Path $ExcludeDir -Force | Out-Null
    }
    if ((Test-Path -LiteralPath $ExcludePath) -and -not (Test-Path -LiteralPath $ExcludePath -PathType Leaf)) {
        Write-CliError "Exclude path is not a regular file: '$ExcludePath'. Fix or remove that path, or pass -Track to skip updating info/exclude."
    }
    $existingText = ""
    if (Test-Path -LiteralPath $ExcludePath -PathType Leaf) {
        $existingText = [IO.File]::ReadAllText($ExcludePath, $Utf8NoBom)
    }
    $lines = @($existingText -split "`r?`n" | ForEach-Object { $_.Trim() })
    if ($lines -notcontains ".agent-core/" -and $lines -notcontains "/.agent-core/") {
        $prefix = if ($existingText.Length -gt 0 -and -not $existingText.EndsWith("`n")) { "`n" } else { "" }
        [IO.File]::WriteAllText($ExcludePath, $existingText + $prefix + ".agent-core/`n", $Utf8NoBom)
        Write-Host "Added .agent-core/ to $ExcludePath"
    }
}

# 4. Optionally scaffold root AGENTS.md (never overwrites existing)
if ($InitAgentsMd) {
    $TemplatePath = Join-Path $PSScriptRoot "AGENTS.md.tpl"
    if (-not (Test-Path -LiteralPath $TemplatePath -PathType Leaf)) {
        Write-CliError "Missing AGENTS.md template at '$TemplatePath'. Restore adapters\AGENTS.md.tpl or omit -InitAgentsMd."
    }
    $DestAgents = Join-Path $ResolvedTarget "AGENTS.md"
    if (-not (Test-Path -LiteralPath $DestAgents)) {
        Copy-Item -LiteralPath $TemplatePath -Destination $DestAgents
        Write-Host "Created $DestAgents"
    } else {
        Write-Host "Skipped AGENTS.md (already exists)"
    }
}
