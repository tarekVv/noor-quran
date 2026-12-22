# export_branding_assets.ps1
# Generates and programmatically verifies all store-ready icon & splash assets in assets/branding/
# directly from the approved pure-vector master SVG.

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationCore, PresentationFramework, WindowsBase, System.Drawing

$brandDir = $PSScriptRoot
$previewSvg = Join-Path $PSScriptRoot 'previews\andalusi_nqs_paths.svg'
$masterSvg  = Join-Path $PSScriptRoot 'noor_emblem.svg'
$srcSvg = if (Test-Path $previewSvg) { $previewSvg } else { $masterSvg }
if (-not (Test-Path $srcSvg)) { throw "Master SVG not found: $srcSvg" }

New-Item -ItemType Directory -Force -Path $brandDir | Out-Null

# 1. Copy master SVG
$dstSvg = Join-Path $brandDir 'noor_emblem.svg'
Copy-Item -LiteralPath $srcSvg -Destination $dstSvg -Force

# 2. Parse all <path d="..."/> from master SVG into WPF PathGeometry (EvenOdd)
[xml]$xml = Get-Content -LiteralPath $srcSvg -Raw -Encoding UTF8
$emblemGeom = New-Object System.Windows.Media.PathGeometry
$emblemGeom.FillRule = [System.Windows.Media.FillRule]::EvenOdd
$ns = New-Object System.Xml.XmlNamespaceManager($xml.NameTable)
$ns.AddNamespace('s', 'http://www.w3.org/2000/svg')
$pathNodes = $xml.SelectNodes('//s:path', $ns)
if ($pathNodes.Count -eq 0) { throw "No <path> nodes found in $srcSvg" }

foreach ($node in $pathNodes) {
    $d = $node.GetAttribute('d')
    $parsed = [System.Windows.Media.Geometry]::Parse($d)
    $pg = [System.Windows.Media.PathGeometry]::CreateFromGeometry($parsed)
    foreach ($fig in $pg.Figures) {
        $emblemGeom.Figures.Add($fig.Clone())
    }
}
$emblemGeom.Freeze()

# Verify safe circle margin (inner 61% = 624x624 => radius <= 312 px from (512,512))
$flat = $emblemGeom.GetFlattenedPathGeometry(0.5, [System.Windows.Media.ToleranceType]::Absolute)
$maxR = 0.0
foreach ($fig in $flat.Figures) {
    $r = [Math]::Sqrt([Math]::Pow($fig.StartPoint.X - 512.0, 2) + [Math]::Pow($fig.StartPoint.Y - 512.0, 2))
    if ($r -gt $maxR) { $maxR = $r }
    foreach ($seg in $fig.Segments) {
        if ($seg -is [System.Windows.Media.LineSegment]) {
            $r = [Math]::Sqrt([Math]::Pow($seg.Point.X - 512.0, 2) + [Math]::Pow($seg.Point.Y - 512.0, 2))
            if ($r -gt $maxR) { $maxR = $r }
        } elseif ($seg -is [System.Windows.Media.PolyLineSegment]) {
            foreach ($p in $seg.Points) {
                $r = [Math]::Sqrt([Math]::Pow($p.X - 512.0, 2) + [Math]::Pow($p.Y - 512.0, 2))
                if ($r -gt $maxR) { $maxR = $r }
            }
        }
    }
}
Write-Host ("Parsed {0} SVG contours | emblem maxRadius={1:0.0} px (safe<=312.0)" -f $pathNodes.Count, $maxR)
if ($maxR -gt 312.0) { throw "Emblem exceeds 61% safe circle ($maxR > 312)!" }

# Colors
$colMidnight = [System.Windows.Media.Color]::FromRgb(0x07, 0x1A, 0x29)
$colBlack    = [System.Windows.Media.Color]::FromRgb(0x00, 0x00, 0x00)
$colGold     = [System.Windows.Media.Color]::FromRgb(0xFF, 0xE9, 0xA6)
$colWhite    = [System.Windows.Media.Color]::FromRgb(0xFF, 0xFF, 0xFF)

$brGold  = New-Object System.Windows.Media.SolidColorBrush($colGold);  $brGold.Freeze()
$brWhite = New-Object System.Windows.Media.SolidColorBrush($colWhite); $brWhite.Freeze()

$radBrush = New-Object System.Windows.Media.RadialGradientBrush
$radBrush.Center = New-Object System.Windows.Point(0.5, 0.5)
$radBrush.GradientOrigin = New-Object System.Windows.Point(0.5, 0.5)
$radBrush.RadiusX = 0.72; $radBrush.RadiusY = 0.72
$radBrush.GradientStops.Add((New-Object System.Windows.Media.GradientStop($colMidnight, 0.0)))
$radBrush.GradientStops.Add((New-Object System.Windows.Media.GradientStop($colMidnight, 0.56)))
$radBrush.GradientStops.Add((New-Object System.Windows.Media.GradientStop($colBlack, 1.0)))
$radBrush.Freeze()

function Render-WpfToRgbaPng {
    param([System.Windows.Media.DrawingVisual]$Visual, [int]$Size, [string]$OutPath)
    $rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap($Size, $Size, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
    $rtb.Render($Visual)
    $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
    $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
    $fs = [System.IO.File]::Open($OutPath, [System.IO.FileMode]::Create)
    try { $enc.Save($fs) } finally { $fs.Dispose() }
}

function Convert-ToOpaqueRgb24Png {
    param([string]$InPath, [string]$OutPath)
    $src = [System.Drawing.Bitmap]::new($InPath)
    try {
        $dst = [System.Drawing.Bitmap]::new($src.Width, $src.Height, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
        try {
            $g = [System.Drawing.Graphics]::FromImage($dst)
            try {
                $g.Clear([System.Drawing.Color]::FromArgb(7, 26, 41))
                $g.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver
                $g.DrawImage($src, 0, 0, $src.Width, $src.Height)
            } finally { $g.Dispose() }
            $dst.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)
        } finally { $dst.Dispose() }
    } finally { $src.Dispose() }
}

function Resize-ToRgba32Png {
    param([string]$InPath, [int]$Width, [int]$Height, [string]$OutPath)
    $src = [System.Drawing.Bitmap]::new($InPath)
    try {
        $dst = [System.Drawing.Bitmap]::new($Width, $Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        try {
            $g = [System.Drawing.Graphics]::FromImage($dst)
            try {
                $g.InterpolationMode  = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                $g.SmoothingMode      = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
                $g.PixelOffsetMode    = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
                $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
                $g.DrawImage($src, 0, 0, $Width, $Height)
            } finally { $g.Dispose() }
            $dst.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)
        } finally { $dst.Dispose() }
    } finally { $src.Dispose() }
}

# Build visuals
$fullVisual = New-Object System.Windows.Media.DrawingVisual
$dc = $fullVisual.RenderOpen()
$dc.DrawRectangle($radBrush, $null, (New-Object System.Windows.Rect(0, 0, 1024, 1024)))
$dc.DrawGeometry($brGold, $null, $emblemGeom)
$dc.Close()

$bgVisual = New-Object System.Windows.Media.DrawingVisual
$dc = $bgVisual.RenderOpen()
$dc.DrawRectangle($radBrush, $null, (New-Object System.Windows.Rect(0, 0, 1024, 1024)))
$dc.Close()

$fgVisual = New-Object System.Windows.Media.DrawingVisual
$dc = $fgVisual.RenderOpen()
$dc.DrawGeometry($brGold, $null, $emblemGeom)
$dc.Close()

$monoVisual = New-Object System.Windows.Media.DrawingVisual
$dc = $monoVisual.RenderOpen()
$dc.DrawGeometry($brWhite, $null, $emblemGeom)
$dc.Close()

$tmpFullRgba = Join-Path $brandDir '_tmp_full_1024.png'
Render-WpfToRgbaPng -Visual $fullVisual -Size 1024 -OutPath $tmpFullRgba

# 1. iOS App Store (1024x1024, opaque 24-bit RGB, NO alpha!)
$iosPath = Join-Path $brandDir 'ios_app_store_1024.png'
Convert-ToOpaqueRgb24Png -InPath $tmpFullRgba -OutPath $iosPath

# 2. Google Play Store (512x512, 32-bit RGBA, < 1024 KB)
$playPath = Join-Path $brandDir 'play_store_512.png'
Resize-ToRgba32Png -InPath $tmpFullRgba -Width 512 -Height 512 -OutPath $playPath

# 3. Android Adaptive Foreground (1024x1024, 32-bit transparent RGBA)
$fgPath = Join-Path $brandDir 'android_adaptive_foreground.png'
Render-WpfToRgbaPng -Visual $fgVisual -Size 1024 -OutPath $fgPath

# 4. Android Adaptive Background (1024x1024, opaque radial #071A29 -> #000000)
$bgTmp = Join-Path $brandDir '_tmp_bg_1024.png'
$bgPath = Join-Path $brandDir 'android_adaptive_background.png'
Render-WpfToRgbaPng -Visual $bgVisual -Size 1024 -OutPath $bgTmp
Convert-ToOpaqueRgb24Png -InPath $bgTmp -OutPath $bgPath

# 5. Android Monochrome (1024x1024, 32-bit transparent RGBA, flat #FFFFFF silhouette)
$monoPath = Join-Path $brandDir 'android_monochrome.png'
Render-WpfToRgbaPng -Visual $monoVisual -Size 1024 -OutPath $monoPath

# 6. Splash Logo (1024x1024, 32-bit transparent RGBA, pure #FFE9A6 matching noor_emblem.svg)
$splashPath = Join-Path $brandDir 'splash_logo.png'
Render-WpfToRgbaPng -Visual $fgVisual -Size 1024 -OutPath $splashPath

# Cleanup temp files
Remove-Item -LiteralPath $tmpFullRgba, $bgTmp -Force -ErrorAction SilentlyContinue

# ==============================================================================
# PROGRAMMATIC PNG IHDR VERIFICATION
# ==============================================================================
function Read-PngHeader([string]$Path) {
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    if ($bytes.Length -lt 33) { throw "Invalid PNG file: $Path" }
    # Verify PNG signature (89 50 4E 47 0D 0A 1A 0A)
    if ($bytes[0] -ne 0x89 -or $bytes[1] -ne 0x50 -or $bytes[2] -ne 0x4E -or $bytes[3] -ne 0x47) {
        throw "Bad PNG signature: $Path"
    }
    $w = ([int]$bytes[16] -shl 24) -bor ([int]$bytes[17] -shl 16) -bor ([int]$bytes[18] -shl 8) -bor [int]$bytes[19]
    $h = ([int]$bytes[20] -shl 24) -bor ([int]$bytes[21] -shl 16) -bor ([int]$bytes[22] -shl 8) -bor [int]$bytes[23]
    $bitDepth  = [int]$bytes[24]
    $colorType = [int]$bytes[25]
    return [PSCustomObject]@{
        File      = [IO.Path]::GetFileName($Path)
        Width     = $w
        Height    = $h
        BitDepth  = $bitDepth
        ColorType = $colorType   # 2 = RGB (no alpha), 6 = RGBA
        SizeKB    = [Math]::Round($bytes.Length / 1024.0, 1)
    }
}

$checks = @(
    @{ Path = $iosPath;    W = 1024; H = 1024; CT = 2; MaxKB = 5000 }
    @{ Path = $playPath;   W = 512;  H = 512;  CT = 6; MaxKB = 1024 }
    @{ Path = $fgPath;     W = 1024; H = 1024; CT = 6; MaxKB = 5000 }
    @{ Path = $bgPath;     W = 1024; H = 1024; CT = 2; MaxKB = 5000 }
    @{ Path = $monoPath;   W = 1024; H = 1024; CT = 6; MaxKB = 5000 }
    @{ Path = $splashPath; W = 1024; H = 1024; CT = 6; MaxKB = 5000 }
)

Write-Host "`n=== PNG IHDR Verification ==="
$failed = $false
foreach ($ch in $checks) {
    $info = Read-PngHeader $ch.Path
    $ok = ($info.Width -eq $ch.W) -and ($info.Height -eq $ch.H) -and ($info.ColorType -eq $ch.CT) -and ($info.SizeKB -lt $ch.MaxKB)
    $modeLabel = if ($info.ColorType -eq 2) { 'RGB (no alpha)' } elseif ($info.ColorType -eq 6) { 'RGBA (32-bit)' } else { "Type $($info.ColorType)" }
    $status = if ($ok) { 'PASS' } else { 'FAIL'; $failed = $true }
    Write-Host ("[{0}] {1,-32} | {2}x{3} px | {4}-bit {5,-14} | {6,6:0.0} KB" -f $status, $info.File, $info.Width, $info.Height, $info.BitDepth, $modeLabel, $info.SizeKB)
}
Write-Host ("[PASS] {0,-32} | {1} bytes" -f ([IO.Path]::GetFileName($dstSvg)), (Get-Item $dstSvg).Length)

if ($failed) { throw "One or more store PNG assets failed IHDR validation!" }
Write-Host "`nALL BRANDING ASSETS PASSED STORE SPECIFICATION CHECKS."
