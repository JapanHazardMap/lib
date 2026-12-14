# .\overwrite_a_repo.ps1
# まずはこのファイルをWorkspace/publicReposディレクトリ内にある各リポジトリのルートディレクトリにコピーする。
# First, copy this file to the root directory of each repository located within the `Workspace/publicRepos` directory.

$loggerCandidates = @(
  (Join-Path $PSScriptRoot "Runtime\bin\lib\ps-logger.ps1"),
  (Join-Path $PSScriptRoot "..\lib\ps-logger.ps1"),
  "C:\Users\aizza\MyProjects\pnpmManagedRT\MyRepos\Closed\TestTopoProject\Runtime\bin\lib\ps-logger.ps1"
)
$loggerPath = $loggerCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if ($loggerPath) {
  . $loggerPath
  $repoName = Split-Path -Leaf $PSScriptRoot
  Initialize-PsLogger -ScriptName "overwrite_a_repo_$repoName" -PipelineId "common" | Out-Null
} else {
  function Write-PsLog { param([string]$Level = "INFO", [string]$Message) Write-Host "[$Level] $Message" }
}

Set-Location $PSScriptRoot
Write-PsLog -Level "INFO" -Message "Checking repository changes: $PSScriptRoot"

git add -A 2>&1 | Out-Null
$changes = git status --porcelain
if ([string]::IsNullOrWhiteSpace(($changes | Out-String))) {
  Write-PsLog -Level "INFO" -Message "No changes detected. Skipping push: $PSScriptRoot"
  exit 0
}

$commitCount = [int](git rev-list --count HEAD 2>$null)
if ($commitCount -ge 2) {
  git reset --soft HEAD~1 2>&1 | Out-Null
  git commit --amend -m "Update snapshot ($(Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))" 2>&1 | Out-Null
  $pushOut = git push --force-with-lease origin main 2>&1
} else {
  git commit -m "Update snapshot ($(Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))" 2>&1 | Out-Null
  $pushOut = git push origin main 2>&1
}

if ($LASTEXITCODE -eq 0) {
  Write-PsLog -Level "INFO" -Message "Push succeeded: $PSScriptRoot"
} else {
  Write-PsLog -Level "ERROR" -Message "Push failed ($PSScriptRoot): $($pushOut | Out-String)"
  exit 1
}

git reflog expire --expire=now --all 2>&1 | Out-Null
git gc --prune=now 2>&1 | Out-Null
Write-PsLog -Level "INFO" -Message "Garbage collection complete: $PSScriptRoot"
