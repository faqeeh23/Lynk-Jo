# backend-api/core/cloudinary_config.py
# Cloudinary CDN Configuration for Image Storage

import cloudinary
import cloudinary.uploader
import cloudinary.api
import os
import logging

logger = logging.getLogger(__name__)

class CloudinaryManager:
    """
    Cloudinary image upload and management with auto-optimization.
    Provides CDN delivery, responsive images, and auto-format conversion.
    """
    
    def __init__(self):
        try:
            cloudinary.config(
                cloud_name=os.getenv("CLOUDINARY_CLOUD_NAME"),
                api_key=os.getenv("CLOUDINARY_API_KEY"),
                api_secret=os.getenv("CLOUDINARY_API_SECRET"),
                secure=True
            )
            self.enabled = True
            logger.info(f"✅ Cloudinary initialized: {os.getenv('CLOUDINARY_CLOUD_NAME')}")
        except Exception as e:
            logger.warning(f"⚠️ Cloudinary unavailable, falling back to Firebase Storage: {e}")
            self.enabled = False
    
    def upload_image(self, file_content, folder="products", public_id=None):
        """
        Upload image to Cloudinary with auto-optimization.
        
        Args:
            file_content: Image bytes
            folder: Cloudinary folder (products, banners, stores, etc.)
            public_id: Optional custom filename
        
        Returns:
            str: Secure HTTPS URL with CDN
        """
        if not self.enabled:
            raise Exception("Cloudinary not configured. Check environment variables.")
        
        try:
            result = cloudinary.uploader.upload(
                file_content,
                folder=folder,
                public_id=public_id,
                
                # Auto-optimization settings
                format="auto",  # Auto-convert to WebP/AVIF when supported
                quality="auto:best",  # Smart compression (80-90% quality)
                fetch_format="auto",  # Serve best format per browser
                
                # Responsive settings
                responsive_breakpoints={
                    "create_derived": True,
                    "bytes_step": 20000,
                    "min_width": 200,
                    "max_width": 1000,
                    "transformation": {
                        "quality": "auto:good"
                    }
                },
                
                # Metadata
                context=f"uploaded_from=waynoh_backend",
                
                # Never overwrite existing images (each upload gets unique ID)
                overwrite=False,
                invalidate=False
            )
            
            logger.info(f"📸 Uploaded to Cloudinary: {result['secure_url']}")
            return result['secure_url']
            
        except Exception as e:
            logger.error(f"Cloudinary upload failed: {e}")
            raise
    
    def delete_image(self, image_url):
        """
        Delete image from Cloudinary by URL.
        
        Args:
            image_url: Full Cloudinary URL
        """
        if not self.enabled or "cloudinary" not in image_url:
            return
        
        try:
            # Extract public_id from URL
            # https://res.cloudinary.com/waynoh/image/upload/v123/banners/abc.jpg
            # -> banners/abc
            parts = image_url.split('/upload/')[-1].split('/')
            public_id = '/'.join(parts[1:]).rsplit('.', 1)[0]  # Remove extension
            
            result = cloudinary.uploader.destroy(public_id)
            logger.info(f"🗑️ Deleted from Cloudinary: {public_id}")
            return result
            
        except Exception as e:
            logger.error(f"Cloudinary delete failed: {e}")
    
    def get_responsive_url(self, base_url, width=None, height=None, crop="fill"):
        """
        Generate responsive image URL with transformations.
        
        Args:
            base_url: Original Cloudinary URL
            width: Target width
            height: Target height
            crop: Crop mode (fill, thumb, scale, etc.)
        
        Returns:
            str: Transformed URL
        
        Example:
            get_responsive_url(url, width=300, height=300, crop='thumb')
        """
        if "cloudinary" not in base_url:
            return base_url
        
        # Build transformation string
        transforms = []
        if width:
            transforms.append(f"w_{width}")
        if height:
            transforms.append(f"h_{height}")
        if crop:
            transforms.append(f"c_{crop}")
        transforms.append("q_auto")  # Auto quality
        transforms.append("f_auto")  # Auto format
        
        transform_str = ','.join(transforms)
        
        # Insert transformation after /upload/
        return base_url.replace('/upload/', f'/upload/{transform_str}/')

# Global instance
cloudinary_manager = CloudinaryManager()
