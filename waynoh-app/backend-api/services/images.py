import io
import uuid
import base64
import hashlib
import time
import requests
from PIL import Image
from config import settings

class ImageProcessor:
    def __init__(self, quality=80, max_dimension=1200, thumb_dimension=300):
        self.quality = quality
        self.max_dimension = max_dimension
        self.thumb_dimension = thumb_dimension
        
        self._load_config()

    def _load_config(self):
        from config import settings
        self.cloud_name = settings.CLOUDINARY_CLOUD_NAME
        self.api_key = settings.CLOUDINARY_API_KEY
        self.api_secret = settings.CLOUDINARY_API_SECRET
        self.upload_url = f"https://api.cloudinary.com/v1_1/{self.cloud_name}/image/upload"
        if self.cloud_name:
            print(f"[CLOUDINARY] Configured for cloud: {self.cloud_name}")

    def _resize_and_convert(self, image_bytes: bytes, target_size: int) -> bytes:
        """Resizes image maintaining aspect ratio and converts to WebP."""
        try:
            with Image.open(io.BytesIO(image_bytes)) as img:
                img = img.convert("RGB")
                
                width, height = img.size
                if width > target_size or height > target_size:
                    if width > height:
                        new_width = target_size
                        new_height = int(height * (target_size / width))
                    else:
                        new_height = target_size
                        new_width = int(width * (target_size / height))
                    img = img.resize((new_width, new_height), Image.Resampling.LANCZOS)
                
                buf = io.BytesIO()
                img.save(buf, format="WEBP", quality=self.quality, optimize=True)
                return buf.getvalue()
        except Exception as e:
            print(f"[ERROR] Image processing failed: {e}")
            raise e

    def optimize(self, image_bytes: bytes) -> bytes:
        """Optimization for main product image (Max 1200px)"""
        return self._resize_and_convert(image_bytes, self.max_dimension)

    def create_thumbnail(self, image_bytes: bytes) -> bytes:
        """Create small thumbnail (Max 300px)"""
        return self._resize_and_convert(image_bytes, self.thumb_dimension)

    def _generate_signature(self, params: dict) -> str:
        """Generate SHA-1 signature for Cloudinary signed upload"""
        # Sort params alphabetically and create string to sign
        sorted_params = "&".join(
            f"{k}={v}" for k, v in sorted(params.items())
        )
        to_sign = sorted_params + self.api_secret
        return hashlib.sha1(to_sign.encode("utf-8")).hexdigest()

    def upload_to_cloudinary(self, file_bytes: bytes, public_id: str, folder: str = "waynoh_products", overwrite: bool = True) -> str:
        """Uploads bytes to Cloudinary using signed upload (REST API)"""
        try:
            # Fallback for stale instances
            if not self.cloud_name:
                self._load_config()
                
            if not self.cloud_name:
                raise ValueError("Cloudinary Cloud Name is not configured")

            # Convert bytes to base64 data URI
            b64_data = base64.b64encode(file_bytes).decode("utf-8")
            data_uri = f"data:image/webp;base64,{b64_data}"

            # Params that need to be signed
            timestamp = str(int(time.time()))
            sign_params = {
                "folder": folder,
                "overwrite": str(overwrite).lower(),
                "public_id": public_id,
                "timestamp": timestamp,
            }
            
            signature = self._generate_signature(sign_params)

            # Full POST data (includes file, api_key, signature)
            post_data = {
                "file": data_uri,
                "folder": folder,
                "overwrite": str(overwrite).lower(),
                "public_id": public_id,
                "timestamp": timestamp,
                "api_key": self.api_key,
                "signature": signature,
            }

            response = requests.post(self.upload_url, data=post_data, timeout=60)

            if response.status_code == 200:
                result = response.json()
                print(f"[OK] Cloudinary upload: {result['secure_url']}")
                return result['secure_url']
            else:
                error_text = response.text
                print(f"[ERROR] Cloudinary API {response.status_code}: {error_text}")
                raise Exception(f"Cloudinary upload failed: {error_text}")

        except Exception as e:
            print(f"[ERROR] Cloudinary Upload Failed for {public_id}: {e}")
            raise e

    def delete_from_cloudinary(self, image_url: str) -> bool:
        """Delete a single image from Cloudinary by its URL using signed REST API"""
        try:
            if not image_url or "cloudinary" not in image_url:
                return False

            # Extract public_id from URL
            # Example: https://res.cloudinary.com/xxx/image/upload/v123/waynoh/stores/abc_logo.webp
            # -> waynoh/stores/abc_logo
            parts = image_url.split('/upload/')
            if len(parts) < 2:
                print(f"[WARN] Cannot parse Cloudinary URL: {image_url}")
                return False

            path_after_upload = parts[1]
            # Remove version prefix (v123456789/)
            path_parts = path_after_upload.split('/')
            if path_parts[0].startswith('v') and path_parts[0][1:].isdigit():
                path_parts = path_parts[1:]

            public_id = '/'.join(path_parts)
            # Remove file extension
            public_id = public_id.rsplit('.', 1)[0]

            timestamp = str(int(time.time()))
            sign_params = {
                "public_id": public_id,
                "timestamp": timestamp,
            }
            signature = self._generate_signature(sign_params)

            destroy_url = f"https://api.cloudinary.com/v1_1/{self.cloud_name}/image/destroy"
            post_data = {
                "public_id": public_id,
                "timestamp": timestamp,
                "api_key": self.api_key,
                "signature": signature,
            }

            response = requests.post(destroy_url, data=post_data, timeout=30)
            if response.status_code == 200:
                result = response.json()
                print(f"[OK] Cloudinary delete: {public_id} -> {result.get('result')}")
                return result.get('result') == 'ok'
            else:
                print(f"[ERROR] Cloudinary delete failed {response.status_code}: {response.text}")
                return False

        except Exception as e:
            print(f"[ERROR] Cloudinary delete error for {image_url}: {e}")
            return False

    def delete_multiple_from_cloudinary(self, image_urls: list) -> int:
        """Delete multiple images from Cloudinary. Returns count of successful deletions."""
        deleted = 0
        for url in image_urls:
            if self.delete_from_cloudinary(url):
                deleted += 1
        return deleted

    async def process_and_upload(self, context_id: str, image_bytes: bytes, is_main: bool = False):
        """
        Orchestrates processing and uploading.
        Returns dict with urls and optimized bytes (for AI embedding).
        """
        optimized_bytes = self.optimize(image_bytes)
        
        unique_id = str(uuid.uuid4())
        public_id = f"{context_id}_{unique_id}"
        
        main_url = self.upload_to_cloudinary(
            optimized_bytes, public_id, folder=f"waynoh/products/{context_id}"
        )
        
        result = {
            "url": main_url,
            "optimized_bytes": optimized_bytes,
            "thumbnail_url": None
        }

        if is_main:
            thumb_bytes = self.create_thumbnail(image_bytes)
            thumb_public_id = f"{context_id}_{unique_id}_thumb"
            thumb_url = self.upload_to_cloudinary(
                thumb_bytes, thumb_public_id, folder=f"waynoh/products/{context_id}"
            )
            result["thumbnail_url"] = thumb_url
            
        return result

# Singleton instance
image_processor = ImageProcessor()
