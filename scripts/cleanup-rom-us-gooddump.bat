@echo off
setlocal
pushd "%~dp0" || (
    echo ERROR: Could not access "%~dp0"
    pause
    exit /b 1
)

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
"$ErrorActionPreference='Stop';" ^
"$files = Get-ChildItem -LiteralPath . -File | Where-Object { $_.Name -ne '%~nx0' };" ^
"$items = foreach ($f in $files) {" ^
"  $stem = [IO.Path]::GetFileNameWithoutExtension($f.Name);" ^
"  $norm = $stem -replace '\(U\)', '' -replace '\[!\]', '';" ^
"  $norm = ($norm -replace '\s+', ' ').Trim();" ^
"  [pscustomobject]@{" ^
"    File=$f;" ^
"    Key=($norm.ToLowerInvariant() + '|' + $f.Extension.ToLowerInvariant());" ^
"    IsU=($stem -match '\(U\)');" ^
"    IsGood=($stem -match '\[!\]')" ^
"  }" ^
"};" ^
"$groups = $items | Group-Object Key;" ^
"$toDelete = New-Object System.Collections.Generic.List[object];" ^
"foreach ($g in $groups) {" ^
"  $u = @($g.Group | Where-Object IsU);" ^
"  if ($u.Count -eq 0) { continue }" ^
"  foreach ($x in @($g.Group | Where-Object { -not $_.IsU })) { $toDelete.Add($x) }" ^
"  $goodU = @($u | Where-Object IsGood);" ^
"  if ($goodU.Count -gt 0) {" ^
"    foreach ($x in @($u | Where-Object { -not $_.IsGood })) { $toDelete.Add($x) }" ^
"  }" ^
"};" ^
"if ($toDelete.Count -eq 0) {" ^
"  Write-Host 'No matching files need deletion.';" ^
"  exit 0" ^
"};" ^
"Write-Host 'The following files will be deleted:';" ^
"Write-Host '';" ^
"$toDelete | Sort-Object { $_.File.Name } | ForEach-Object { Write-Host ('  ' + $_.File.Name) };" ^
"Write-Host '';" ^
"$answer = Read-Host 'Type YES to delete these files';" ^
"if ($answer -cne 'YES') {" ^
"  Write-Host 'Cancelled. No files were deleted.';" ^
"  exit 0" ^
"};" ^
"foreach ($x in $toDelete) {" ^
"  Remove-Item -LiteralPath $x.File.FullName -Force;" ^
"  Write-Host ('Deleted: ' + $x.File.Name)" ^
"};" ^
"Write-Host '';" ^
"Write-Host 'Cleanup complete.'"

echo.
pause
popd
endlocal

