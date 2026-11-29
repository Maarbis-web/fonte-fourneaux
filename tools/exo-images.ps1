# Prépare les images d'exercices de l'appli à partir de free-exercise-db (domaine public, Unlicense) :
# https://github.com/yuhonas/free-exercise-db
# Télécharge les 2 photos (départ / arrivée) de chaque exercice listé dans exo-images-map.json,
# les redimensionne (largeur 360 px, JPEG qualité 72) dans img/exos/<id>-0.jpg et -1.jpg,
# et écrit img/exos/index.json (nom de l'exercice dans l'appli -> id).
# Utilisation : pwsh -File tools/exo-images.ps1
param([int]$Width = 360, [long]$Quality = 72, [string]$SourceDir = (Join-Path ([IO.Path]::GetTempPath()) 'fedb-src'))
Add-Type -AssemblyName System.Drawing
$root = Split-Path $PSScriptRoot -Parent
$map = Get-Content (Join-Path $PSScriptRoot 'exo-images-map.json') -Raw -Encoding utf8 | ConvertFrom-Json -AsHashtable
$out = Join-Path $root 'img/exos'
New-Item -ItemType Directory -Force $out | Out-Null
$tmp = $SourceDir
New-Item -ItemType Directory -Force $tmp | Out-Null
$codec = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'
$ep = [Drawing.Imaging.EncoderParameters]::new(1)
$ep.Param[0] = [Drawing.Imaging.EncoderParameter]::new([Drawing.Imaging.Encoder]::Quality, $Quality)
foreach ($id in ($map.Values | Sort-Object -Unique)) {
  foreach ($i in 0, 1) {
    $src = Join-Path $tmp "$id-$i.jpg"
    if (-not (Test-Path $src)) { curl.exe -sfL -o $src "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises/$id/$i.jpg" }
    $img = [Drawing.Image]::FromFile($src)
    try {
      $h = [int]($img.Height * $Width / $img.Width)
      $bmp = [Drawing.Bitmap]::new($Width, $h)
      $g = [Drawing.Graphics]::FromImage($bmp)
      $g.InterpolationMode = 'HighQualityBicubic'; $g.SmoothingMode = 'HighQuality'; $g.PixelOffsetMode = 'HighQuality'
      $g.DrawImage($img, 0, 0, $Width, $h)
      $bmp.Save((Join-Path $out "$id-$i.jpg"), $codec, $ep)
      $g.Dispose(); $bmp.Dispose()
    } finally { $img.Dispose() }
  }
}
$sorted = [ordered]@{}; $map.Keys | Sort-Object | ForEach-Object { $sorted[$_] = $map[$_] }
[IO.File]::WriteAllText((Join-Path $out 'index.json'), ($sorted | ConvertTo-Json -Compress), [Text.UTF8Encoding]::new($false))
$files = Get-ChildItem $out -Filter *.jpg
"{0} images, {1:N2} Mo" -f $files.Count, (($files | Measure-Object Length -Sum).Sum / 1MB)
