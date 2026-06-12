# Remove unused imports script - إزالة الاستيرادات غير المستخدمة
$files = Get-ChildItem -Path "lib" -Include "*.dart" -Recurse

foreach ($file in $files) {
    $content = Get-Content $file.FullName -Raw
    $modified = $false
    
    # Check if file has new design system imports but doesn الا يستخدمها
    $lines = Get-Content $file.FullName
    $newlines = @()
    $skipNext = $false
    
    foreach ($line in $lines) {
        # Check if this is app_theme import and the file has app_colors import
        if ($line -match "import '.*app_theme\.dart';") {
            if ($content -match "import '.*app_colors\.dart';") {
                # Skip this line - don't add it
                $modified = $true
                continue
            }
        }
        
        # Check if this is app_text_styles import but not used in file
        if ($line -match "import '.*app_text_styles\.dart';") {
            if ($content -notmatch 'AppTextStyles\.') {
                # Skip this line - don't add it
                $modified = $true
                continue
            }
        }
        
        # Check if this is app_decorations import but not used in file
        if ($line -match "import '.*app_decorations\.dart';") {
            if ($content -notmatch 'AppDecorations\.') {
                # Skip this line - don't add it
                $modified = $true
                continue
            }
        }
        
        $newlines += $line
    }
    
    if ($modified) {
        $newContent = $newlines -join "`r`n"
        Set-Content -Path $file.FullName -Value $newContent
        Write-Host "✅ تم تنظيف: $($file.FullName)"
    }
}

Write-Host "`n✨ تم الانتهاء من تنظيف الاستيرادات!"
