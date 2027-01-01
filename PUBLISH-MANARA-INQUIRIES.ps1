$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$projectRef='zgzqoxxhiwrzxsgoqyyb'
$cli=Join-Path $root 'node_modules\.bin\supabase.cmd'
$backup=Join-Path $root 'RUN-MANARA-BACKUP.ps1'
$success=Join-Path $root '.tools\backup\last-success.json'
$linked=Join-Path $root 'supabase\.temp\project-ref'
try {
  Set-Location -LiteralPath $root
  if (-not (Test-Path -LiteralPath $cli)) { throw 'Supabase CLI is missing from the project.' }
  if (-not (Test-Path -LiteralPath $linked) -or (Get-Content -LiteralPath $linked -Raw).Trim() -ne $projectRef) { throw 'The linked Supabase project is not the expected Manara project.' }
  Write-Host '[1/3] Creating a fresh encrypted backup before changing the cloud database...'
  $started=[DateTimeOffset]::Now
  & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $backup -Force -SkipGitHubUpload -WaitForLockSeconds 900
  if ($LASTEXITCODE -ne 0) { throw 'The fresh backup did not complete. No database migration was attempted.' }
  $last=Get-Content -LiteralPath $success -Raw | ConvertFrom-Json
  if ($last.status -ne 'SUCCESS' -or [DateTimeOffset]::Parse($last.completedAt) -lt $started -or -not (Test-Path -LiteralPath $last.archive)) { throw 'A new verified backup was not confirmed. No database migration was attempted.' }
  if ((Get-FileHash -LiteralPath $last.archive -Algorithm SHA256).Hash -ne $last.sha256) { throw 'The backup checksum does not match. No database migration was attempted.' }
  Write-Host "Backup verified: $($last.archive)"
  Write-Host '[2/3] Applying the database migration. Review the list and confirm the Supabase prompt.'
  & $cli db push --linked --agent no --output-format text
  if ($LASTEXITCODE -ne 0) { throw 'Database migration failed or was declined. The API was not deployed.' }
  Write-Host '[3/3] Deploying the updated Manara API...'
  & $cli functions deploy manara-api --project-ref $projectRef --no-verify-jwt --use-api --agent no --output-format text
  if ($LASTEXITCODE -ne 0) { throw 'API deployment failed. The database migration may already be applied; report this error before retrying.' }
  Write-Host 'MANARA INQUIRY API DEPLOYED. Upload the matching Cloudflare package, then test before distributing the Android APK.' -ForegroundColor Green
  exit 0
} catch {
  Write-Host "PUBLISH FAILED: $($_.Exception.Message)" -ForegroundColor Red
  exit 1
}
