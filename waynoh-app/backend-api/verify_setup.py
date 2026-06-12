import sys
try:
    import cloudinary
    print("[OK] Cloudinary installed")
except ImportError as e:
    print(f"[ERROR] Cloudinary package NOT INSTALLED: {e}")
    sys.exit(1)

try:
    from config import settings
    print(f"[OK] Settings loaded. Cloud Name: '{settings.CLOUDINARY_CLOUD_NAME}'")
    if not settings.CLOUDINARY_CLOUD_NAME:
        print("[ERROR] CLOUDINARY_CLOUD_NAME is empty!")
except Exception as e:
    print(f"[ERROR] Loading settings failed: {e}")
    sys.exit(1)

try:
    from services.images import image_processor
    print("[OK] Services.images imported successfully")
except Exception as e:
    print(f"[ERROR] Failed to import services.images: {e}")
    sys.exit(1)

print("[SUCCESS] All checks passed.")
