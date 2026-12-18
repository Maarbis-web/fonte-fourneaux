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

# version.json : liste des fichiers et empreintes pour l'appli Android (mise à jour du contenu sans réinstaller).
# Les fichiers texte sont comptés avec des fins de ligne LF, comme ils sont servis par GitHub Pages.
$v = [int][regex]::Match([IO.File]::ReadAllText((Join-Path $here 'sw.js')), "ff-v(\d+)").Groups[1].Value
$files = [ordered]@{}
$names = @('index.html', 'manifest.webmanifest', 'icon-192.png', 'icon-512.png') + @(Get-ChildItem (Join-Path $here 'img/exos') -File | Sort-Object Name | ForEach-Object { 'img/exos/' + $_.Name })
foreach ($n in $names) {
  $b = [IO.File]::ReadAllBytes((Join-Path $here $n))
  if ($n -match '\.(html|json|webmanifest)$') { $b = [Text.Encoding]::UTF8.GetBytes([Text.Encoding]::UTF8.GetString($b).Replace("`r`n", "`n")) }
  $files[$n] = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($b)).ToLower()
}
[IO.File]::WriteAllText((Join-Path $here 'version.json'), (([ordered]@{ v = $v; minApp = 1; files = $files } | ConvertTo-Json) -replace "`r`n", "`n") + "`n", [Text.UTF8Encoding]::new($false))
Write-Host "version.json : v$v, $($files.Count) fichiers"
