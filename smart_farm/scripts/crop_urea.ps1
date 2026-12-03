Add-Type -AssemblyName System.Drawing

$sourcePath = "c:\Users\likhi\Downloads\a\a\smart_farm\temp_urea_1.jpg"
$destPath = "c:\Users\likhi\Downloads\a\a\smart_farm\assets\images\fertilizers\urea_fertilizer.jpg"

$srcImage = [System.Drawing.Image]::FromFile($sourcePath)
$width = $srcImage.Width
$height = $srcImage.Height
Write-Host "Source image size: $width x $height"

# We want a beautiful square or 4:3 agricultural photo of the urea prills, excluding the bottom timestamp
# Let's crop from x: 0, y: 150 to width: $width, height: ($height - 500)
# Or a centered square of width 960x960 from upper-mid portion
$cropWidth = [Math]::Min($width, [int]($height * 0.72))
$cropHeight = $cropWidth
$cropX = [int](($width - $cropWidth) / 2)
$cropY = [int]($height * 0.15)

Write-Host "Cropping rect: X=$cropX, Y=$cropY, W=$cropWidth, H=$cropHeight"

$rect = New-Object System.Drawing.Rectangle($cropX, $cropY, $cropWidth, $cropHeight)
$bmp = New-Object System.Drawing.Bitmap($cropWidth, $cropHeight)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

$destRect = New-Object System.Drawing.Rectangle(0, 0, $cropWidth, $cropHeight)
$g.DrawImage($srcImage, $destRect, $rect, [System.Drawing.GraphicsUnit]::Pixel)

$srcImage.Dispose()
$g.Dispose()

# Save with high JPEG quality
$codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq "image/jpeg" }
$encoderParams = New-Object System.Drawing.Imaging.EncoderParameters(1)
$encoderParams.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, [long]92)

$bmp.Save($destPath, $codec, $encoderParams)
$bmp.Dispose()

Write-Host "Saved high-quality cropped real urea image to $destPath"
