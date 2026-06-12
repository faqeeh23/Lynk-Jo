# Fix imports script - تحديث الاستيرادات في جميع ملفات Flutter
$files = Get-ChildItem -Path "lib" -Include "*.dart" -Recurse

foreach ($file in $files) {
    $content = Get-Content $file.FullName -Raw
    $modified = $false
    
    # تحقق إذا كان الملف يستخدم AppColors أو AppShadows أو AppDecorations
    if ($content -match 'AppColors\.|AppShadows\.|AppDecorations\.') {
        
        # تحقق إذا كان يستورد app_theme فقط
        if ($content -match "import '.*app_theme\.dart';" -and 
            $content -notmatch "import '.*app_colors\.dart';" -and
            $content -notmatch "import '.*app_decorations\.dart';") {
            
            # أضف الاستيرادات المطلوبة بعد استيراد app_theme
            $content = $content -replace "(import '(.*)app_theme\.dart';)", "`$1`nimport '`$2app_colors.dart';`nimport '`$2app_decorations.dart';`nimport '`$2app_text_styles.dart';"
            $modified = $true
        }
        
        # استبدل AppShadows بـ AppDecorations
        if ($content -match 'AppShadows\.') {
            $content = $content -replace 'AppShadows\.sm', 'AppDecorations.shadowLight'
            $content = $content -replace 'AppShadows\.md', 'AppDecorations.shadowMedium'
            $content = $content -replace 'AppShadows\.lg', 'AppDecorations.shadowLarge'
            $content = $content -replace 'AppShadows\.xl', 'AppDecorations.shadowGlow'
            $modified = $true
        }
    }
    
    if ($modified) {
        Set-Content -Path $file.FullName -Value $content -NoNewline
        Write-Host "✅ تم تحديث: $($file.FullName)"
    }
}

Write-Host "`n✨ تم الانتهاء من تحديث الاستيرادات!"
