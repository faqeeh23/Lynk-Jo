# backend-api/routers/home_config.py
# Public endpoint for Home Configuration

from fastapi import APIRouter, HTTPException
from models.home_config import HomeConfig, SectionConfig
from services.firebase import db
from services.redis_cache import get_cached, set_cached

router = APIRouter(
    prefix="/home-config",
    tags=["Home Config"]
)

HOME_CONFIG_DOC_ID = "main_config"
CACHE_KEY = "home:config"
CACHE_TTL = 3600  # 1 hour

@router.get("", response_model=HomeConfig)
async def get_public_home_config():
    """
    Get home screen configuration for public display
    Cached for 1 hour
    """
    # Try cache first
    cached = get_cached(CACHE_KEY)
    if cached:
        return HomeConfig(**cached)
    
    try:
        doc = db.collection('home_config').document(HOME_CONFIG_DOC_ID).get()
        
        if not doc.exists:
            # Return default config
            default_config = HomeConfig(
                sections={
                    "recommended_stores": SectionConfig(enabled=True, order=0),
                    "categories": SectionConfig(enabled=True, order=1),
                    "featured_stores": SectionConfig(enabled=True, order=2),
                    "banners": SectionConfig(enabled=True, order=3),
                    "flash_sales": SectionConfig(enabled=False, order=4),
                    "new_arrivals": SectionConfig(enabled=True, order=5),
                    "trending": SectionConfig(enabled=True, order=6),
                }
            )
            
            # Cache it
            set_cached(CACHE_KEY, default_config.model_dump(), CACHE_TTL)
            return default_config
        
        data = doc.to_dict()
        
        # Merge defaults for missing sections
        default_sections = {
            "recommended_stores": {"enabled": True, "order": 0},
            "categories": {"enabled": True, "order": 1},
            "featured_stores": {"enabled": True, "order": 2},
            "banners": {"enabled": True, "order": 3},
            "flash_sales": {"enabled": False, "order": 4},
            "new_arrivals": {"enabled": True, "order": 5},
            "trending": {"enabled": True, "order": 6},
        }
        
        if "sections" not in data:
            data["sections"] = default_sections
        else:
            for key, val in default_sections.items():
                if key not in data["sections"]:
                    data["sections"][key] = val
        
        config = HomeConfig(**data)
        
        # Cache the result
        set_cached(CACHE_KEY, config.model_dump(), CACHE_TTL)
        
        return config
    
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch config: {str(e)}")
