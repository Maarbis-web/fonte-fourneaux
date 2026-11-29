# Équivalent Windows de build.py : génère index.html (version installable hors ligne) à partir de app-claude.html.
# Utilisation : pwsh -File build.ps1
$here = $PSScriptRoot
$src = [IO.File]::ReadAllText((Join-Path $here 'app-claude.html'), [Text.UTF8Encoding]::new($false))
$head = @'
<meta name="theme-color" content="#181c25">
<link rel="manifest" href="manifest.webmanifest">
<link rel="icon" href="icon-192.png">
<link rel="apple-touch-icon" href="icon-192.png">
<style>:root{color-scheme:light;padding-top:env(safe-area-inset-top,0px);padding-bottom:env(safe-area-inset-bottom,0px)}body{margin:0}img{max-width:100%}</style>

'@ -replace "`r`n", "`n"
$marker = '<meta name="claude:viewport-fit-sides" content="cover">'
$i = $src.IndexOf($marker)
if ($i -lt 0) { throw "Repère introuvable dans app-claude.html" }
$out = "<!doctype html>`n<html lang=`"fr`">`n<head>`n" + $src.Substring(0, $i + $marker.Length) + "`n" + $head + $src.Substring($i + $marker.Length)
[IO.File]::WriteAllText((Join-Path $here 'index.html'), $out, [Text.UTF8Encoding]::new($false))
Write-Host 'index.html généré'
