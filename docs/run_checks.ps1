[CmdletBinding()]
param(
	[switch]$Quick,
	[switch]$Import,
	[string]$Filter = "",
	[string]$GodotBin = "godot"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$tempAppData = Join-Path $env:TEMP ("podyezd_appdata_" + $PID)
$previousAppData = $env:APPDATA

$allChecks = @(
	@{ Name = "menu_smoke"; Quick = $true; Args = @("--headless", "--path", ".", "--quit-after", "120") },
	@{ Name = "main_smoke"; Quick = $true; Args = @("--headless", "--path", ".", "res://main.tscn", "--quit-after", "300") },
	@{ Name = "ui/test_settings"; Quick = $true; Args = @("--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://ui/test_settings.gd") },
	@{ Name = "docs/test_core"; Quick = $true; Args = @("--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://docs/test_core.gd") },
	@{ Name = "monster/test_ai"; Quick = $false; Args = @("--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://monster/test_ai.gd") },
	@{ Name = "monster/test_doors"; Quick = $false; Args = @("--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://monster/test_doors.gd") },
	@{ Name = "monster/test_encounter"; Quick = $false; Args = @("--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://monster/test_encounter.gd") },
	@{ Name = "world/test_yard"; Quick = $false; Args = @("--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://world/test_yard.gd") },
	@{ Name = "world/test_route"; Quick = $false; Args = @("--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://world/test_route.gd") },
	@{ Name = "world/test_run"; Quick = $true; Args = @("--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://world/test_run.gd") },
	@{ Name = "world/test_beta"; Quick = $false; Args = @("--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://world/test_beta.gd") },
	@{ Name = "audio/test_audio"; Quick = $false; Args = @("--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://audio/test_audio.gd", "--", "--test-audio") }
)

$selected = @()
foreach ($check in $allChecks) {
	if ($Quick -and -not $check.Quick) {
		continue
	}
	if ($Filter -ne "" -and $check.Name.IndexOf($Filter, [System.StringComparison]::OrdinalIgnoreCase) -lt 0) {
		continue
	}
	$selected += $check
}

if ($selected.Count -eq 0) {
	Write-Host "No checks matched the current filters." -ForegroundColor Yellow
	exit 1
}

$results = @()
$anyFailed = $false

Push-Location $repoRoot
try {
	New-Item -ItemType Directory -Force -Path $tempAppData | Out-Null
	$env:APPDATA = $tempAppData

	if ($Import) {
		Write-Host "Importing project resources into .godot/imported/..." -ForegroundColor Cyan
		$prevPref = $ErrorActionPreference
		$ErrorActionPreference = "Continue"
		$importOut = & $GodotBin --headless --path . --import 2>&1
		$importExit = $LASTEXITCODE
		$ErrorActionPreference = $prevPref
		if ($importExit -ne 0) {
			Write-Host ("[FAIL] resource import (exit={0})" -f $importExit) -ForegroundColor Red
			$importOut | ForEach-Object { "$_" } | Write-Host
			exit 1
		}
	}

	Write-Host "Running $($selected.Count) check(s) with isolated APPDATA..." -ForegroundColor Cyan

	foreach ($check in $selected) {
		$sw = [System.Diagnostics.Stopwatch]::StartNew()
		$prevPref = $ErrorActionPreference
		$ErrorActionPreference = "Continue"
		$raw = & $GodotBin @($check.Args) 2>&1
		$exitCode = $LASTEXITCODE
		$ErrorActionPreference = $prevPref
		$sw.Stop()

		$lines = @($raw | ForEach-Object { "$_" })
		$errorLines = @($lines | Where-Object { $_ -match "SCRIPT ERROR|Parse Error|Failed to load|Failed loading resource|USER ERROR:.*failures" })
		$passed = ($exitCode -eq 0) -and ($errorLines.Count -eq 0)
		$elapsed = [math]::Round($sw.Elapsed.TotalSeconds, 1)

		if ($passed) {
			Write-Host ("[PASS] {0} ({1}s)" -f $check.Name, $elapsed) -ForegroundColor Green
		}
		else {
			$anyFailed = $true
			Write-Host ("[FAIL] {0} (exit={1}, {2}s)" -f $check.Name, $exitCode, $elapsed) -ForegroundColor Red
			foreach ($line in $lines) {
				if ($line -match "ERROR|failures|failed|SCRIPT ERROR|Parse Error|Failed to load") {
					Write-Host ("  {0}" -f $line) -ForegroundColor DarkRed
				}
			}
		}

		$results += [PSCustomObject]@{
			Name    = $check.Name
			Status  = $(if ($passed) { "PASS" } else { "FAIL" })
			Seconds = $elapsed
			Exit    = $exitCode
		}
	}

	Write-Host ""
	Write-Host "=== Summary ===" -ForegroundColor Cyan
	$results | Format-Table -AutoSize | Out-String | Write-Host
}
finally {
	Pop-Location
	$env:APPDATA = $previousAppData
	if (Test-Path $tempAppData) {
		Remove-Item -Recurse -Force -Path $tempAppData -ErrorAction SilentlyContinue
	}
}

if ($anyFailed) {
	exit 1
}
exit 0
