# Renders icons/icon-192.png and icons/icon-512.png from icons/icon.svg with headless Edge,
# so the PNGs match the SVG exactly (same font, same skew). Background is full-bleed
# terracotta so the PNGs also work where the OS rounds the corners itself (iOS, Android).
# Usage: powershell -ExecutionPolicy Bypass -File scripts\make-icons.ps1
$root = Split-Path -Parent $PSScriptRoot
$icons = Join-Path $root 'icons'
$edge = @(
  "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Google\Chrome\Application\chrome.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $edge) { throw 'Needs Microsoft Edge or Google Chrome installed.' }

$svg = Get-Content (Join-Path $icons 'icon.svg') -Raw
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('conjuga-icons-' + [guid]::NewGuid())
New-Item -ItemType Directory $tmp | Out-Null
try {
  foreach ($size in 192, 512) {
    $page = Join-Path $tmp "icon-$size.html"
    $html = "<!DOCTYPE html><html><body style=`"margin:0;background:#c1502e`">" +
            ($svg -replace '<svg ', "<svg width=`"$size`" height=`"$size`" style=`"display:block`" ") +
            "</body></html>"
    Set-Content -Path $page -Value $html -Encoding utf8
    $out = Join-Path $icons "icon-$size.png"
    & $edge --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 `
      "--user-data-dir=$tmp\profile" "--window-size=$size,$size" "--screenshot=$out" ([Uri]$page).AbsoluteUri 2>$null | Out-Null
    if (-not (Test-Path $out)) { throw "Failed to render $out" }
    Write-Host "Wrote $out"
  }
} finally {
  Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}
