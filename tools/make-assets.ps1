# =============================================================================
#  VB'S OS Beta — génération des assets Windows
#  Créé par vraibledard — GPL-3.0-or-later
# -----------------------------------------------------------------------------
#  Usage (PowerShell 5.1+ sous Windows) :
#      powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/make-assets.ps1
#
#  Ce script NE SUPPRIME rien : il crée ou remplace uniquement les fichiers
#  générés listés ci-dessous. Utilise System.Drawing (fourni avec Windows).
# -----------------------------------------------------------------------------
#  Entrée :
#    branding/wallpapers/_source/vbsos-wallpaper-source.jpg
#  Sorties :
#    branding/wallpapers/vbsos-wallpaper-2560x1440.png
#    branding/wallpapers/vbsos-wallpaper-1920x1080.jpg
#    branding/logo/vbsos-logo-512.png
#    iso/config/includes.chroot/usr/share/wallpapers/VBSOS/contents/images/2560x1440.png
#    iso/config/includes.chroot/etc/calamares/branding/vbsos/logo.png
# =============================================================================

param(
  [string]$Root = (Split-Path -Parent $PSScriptRoot)
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Drawing

$sourceJpg = Join-Path $Root 'branding/wallpapers/_source/vbsos-wallpaper-source.jpg'
if (-not (Test-Path -LiteralPath $sourceJpg)) {
  throw "Source absente : $sourceJpg (télécharger d'abord l'image générée)."
}

function New-CoverBitmap {
  param([System.Drawing.Image]$Image, [int]$Width, [int]$Height)
  $bmp = New-Object System.Drawing.Bitmap $Width, $Height
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $ratio = [Math]::Max($Width / $Image.Width, $Height / $Image.Height)
  $w = [int][Math]::Round($Image.Width * $ratio)
  $h = [int][Math]::Round($Image.Height * $ratio)
  $x = [int](($Width - $w) / 2)
  $y = [int](($Height - $h) / 2)
  $g.DrawImage($Image, $x, $y, $w, $h)
  $g.Dispose()
  return $bmp
}

$src = [System.Drawing.Image]::FromFile($sourceJpg)
try {
  $outDir = Join-Path $Root 'branding/wallpapers'

  # --- 2560x1440 (PNG pour KDE et SDDM) ---------------------------------
  $cover = New-CoverBitmap -Image $src -Width 2560 -Height 1440
  $cover.Save((Join-Path $outDir 'vbsos-wallpaper-2560x1440.png'),
              [System.Drawing.Imaging.ImageFormat]::Png)
  $cover.Dispose()

  # --- 1920x1080 (JPG, plus léger) --------------------------------------
  $fhd = New-CoverBitmap -Image $src -Width 1920 -Height 1080
  $fhd.Save((Join-Path $outDir 'vbsos-wallpaper-1920x1080.jpg'),
            [System.Drawing.Imaging.ImageFormat]::Jpeg)
  $fhd.Dispose()

  Write-Host "[OK] Fonds d'ecran : 2560x1440 PNG + 1920x1080 JPG"
}
finally {
  $src.Dispose()
}

# -----------------------------------------------------------------------------
#  Logo PNG (512x512) — dessine : disque degrade violet -> bleu, texte blanc
# -----------------------------------------------------------------------------
function New-LogoBitmap {
  param([int]$Size = 512, [string]$MainText = "VB'S", [string]$SubText = "OS")

  $bmp = New-Object System.Drawing.Bitmap $Size, $Size,
      ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAlias
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.Clear([System.Drawing.Color]::Transparent)

  $inset = [int]($Size * 0.06)
  $rect = New-Object System.Drawing.Rectangle $inset, $inset, ($Size - 2 * $inset), ($Size - 2 * $inset)

  $from = [System.Drawing.Color]::FromArgb(255, 109, 40, 217)    # violet
  $to   = [System.Drawing.Color]::FromArgb(255, 0, 212, 255)     # bleu electrique
  $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush $rect, $from, $to, 45.0
  $g.FillEllipse($brush, $rect)

  # Contour leger
  $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(60, 232, 230, 240)), 4.0
  $g.DrawEllipse($pen, $rect)
  $pen.Dispose()
  $brush.Dispose()

  $white = [System.Drawing.Brushes]::White

  $mainFont = New-Object System.Drawing.Font 'Segoe UI', ([single]($Size * 0.20)), ([System.Drawing.FontStyle]::Bold),
      ([System.Drawing.GraphicsUnit]::Pixel)
  $subFont  = New-Object System.Drawing.Font 'Segoe UI', ([single]($Size * 0.085)), ([System.Drawing.FontStyle]::Bold),
      ([System.Drawing.GraphicsUnit]::Pixel)

  $fmt = [System.Drawing.StringFormat]::GenericTypographic

  $mainSize  = $g.MeasureString($MainText, $mainFont)
  $subSize   = $g.MeasureString($SubText, $subFont)
  $gap       = [single]($Size * 0.02)
  $blockH    = $mainSize.Height + $gap + $subSize.Height

  $mainX = [single](($Size - $mainSize.Width) / 2)
  $mainY = [single](($Size - $blockH) / 2)
  $subX  = [single](($Size - $subSize.Width) / 2)
  $subY  = [single]($mainY + $mainSize.Height + $gap)

  $g.DrawString($MainText, $mainFont, $white, $mainX, $mainY, $fmt)
  $subBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(235, 232, 230, 240))
  $g.DrawString($SubText, $subFont, $subBrush, $subX, $subY, $fmt)

  $subBrush.Dispose()
  $mainFont.Dispose()
  $subFont.Dispose()
  $g.Dispose()

  return $bmp
}

$logo = New-LogoBitmap -Size 512
$logoPng = Join-Path $Root 'branding/logo/vbsos-logo-512.png'
$logo.Save($logoPng, [System.Drawing.Imaging.ImageFormat]::Png)

# Copies vers les emplacements utilises par le systeme
$kdeWallDir = Join-Path $Root 'iso/config/includes.chroot/usr/share/wallpapers/VBSOS/contents/images'
$calamaresDir = Join-Path $Root 'iso/config/includes.chroot/etc/calamares/branding/vbsos'
New-Item -ItemType Directory -Force -Path $kdeWallDir, $calamaresDir | Out-Null

$logo.Save((Join-Path $calamaresDir 'logo.png'), [System.Drawing.Imaging.ImageFormat]::Png)

$wallPng = Join-Path $Root 'branding/wallpapers/vbsos-wallpaper-2560x1440.png'
if (Test-Path -LiteralPath $wallPng) {
  Copy-Item -LiteralPath $wallPng -Destination (Join-Path $kdeWallDir '2560x1440.png') -Force
  Write-Host "[OK] Fond d'ecran installe dans le paquet KDE VBSOS"
}
else {
  Write-Host "[ATTENTION] Fond 2560x1440 absent : le paquet KDE restera vide."
}

$logo.Dispose()
Write-Host "[OK] Logo : branding/logo/vbsos-logo-512.png + branding Calamares"
Write-Host "Termine. Verifier : ./scripts/check-layout.sh"
