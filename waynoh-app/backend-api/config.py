from pydantic_settings import BaseSettings, SettingsConfigDict
from typing import List, Annotated
from pydantic import BeforeValidator
import os

def split_cors(v: str | List[str]) -> List[str]:
    if isinstance(v, str):
        return [i.strip() for i in v.split(",") if i.strip()]
    return v

class Settings(BaseSettings):
    # App Settings
    ENVIRONMENT: str = "development"
    DEBUG: bool = True
    DEV_MODE: bool = False
    
    # Firebase Settings
    FIREBASE_CONFIG_PATH: str = "service-account.json"
    FIREBASE_STORAGE_BUCKET: str = "weynoh.firebasestorage.app"

    # Cloudinary Settings
    CLOUDINARY_CLOUD_NAME: str = ""
    CLOUDINARY_API_KEY: str = ""
    CLOUDINARY_API_SECRET: str = ""
    
    # Security Settings
    # Input as comma-separated string from .env
    ALLOWED_ORIGINS: str = "http://localhost:5173,http://127.0.0.1:5173,http://localhost:4173,http://localhost:3000,https://lynkjo.com,https://www.lynkjo.com,https://lynkjo.vercel.app,https://waynoh-production.up.railway.app,https://waynoh-app.vercel.app"
    
    @property
    def cors_origins(self) -> List[str]:
        """Parse comma-separated origins into a list"""
        return [origin.strip() for origin in self.ALLOWED_ORIGINS.split(",") if origin.strip()]
    
    # AI & Search Settings
    CLIP_DEVICE: str = "cpu"
    CLIP_MODEL_NAME: str = "ViT-B/32"
    YOLO_MODEL_NAME: str = "yolov8n.pt"
    
    # Rate Limiting
    RATE_LIMIT_VISUAL_SEARCH: str = "5/minute"
    
    # Paths for Indices
    FAISS_INDEX_PREFIX: str = "faiss_index"
    ID_MAP_PREFIX: str = "id_map"

    # Email Settings (SMTP) - GoDaddy
    SMTP_SERVER: str = "smtpout.secureserver.net"
    SMTP_PORT: int = 465
    SMTP_USER: str = ""
    SMTP_PASSWORD: str = ""
    SMTP_FROM_EMAIL: str = "info@lynkjo.com"

    # Meilisearch Settings
    MEILISEARCH_URL: str = "http://localhost:7700"
    MEILISEARCH_API_KEY: str = ""

    # Hybrid Search Controls
    SEMANTIC_MIN_QUERY_LEN: int = 3

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        case_sensitive=True,
        extra="ignore" # Ignore unknown env vars
    )

# Create singleton instance
settings = Settings()
