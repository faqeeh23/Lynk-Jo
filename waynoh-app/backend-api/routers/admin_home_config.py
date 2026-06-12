# backend-api/routers/admin_home_config.py
# Admin endpoints for Home Screen Configuration

from fastapi import APIRouter, HTTPException, Depends
from datetime import datetime

from models.home_config import HomeConfig, HomeConfigUpdate, SectionConfig
from services.firebase import db
from services.redis_cache import delete_cached
from auth_middleware import verify_admin_user

router = APIRouter(
    prefix="/admin/home-config",
    tags=["Admin - Home Config"],
    dependencies=[Depends(verify_admin_user)]  # ✅ Admin only
)

HOME_CONFIG_DOC_ID = "main_config"
CACHE_KEY = "home:config"

# ═══════════════════════════════════════════════════════════════════════
# HELPER FUNCTIONS
# ═══════════════════════════════════════════════════════════════════════

def get_config_ref():
    """Get Firestore reference for home config"""
    return db.collection('home_config').document(HOME_CONFIG_DOC_ID)

def get_default_config() -> HomeConfig:
    """Get default configuration"""
    return HomeConfig(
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

# ═══════════════════════════════════════════════════════════════════════
# ENDPOINTS
# ═══════════════════════════════════════════════════════════════════════

@router.get("", response_model=HomeConfig)
async def get_home_config(current_user: dict = Depends(verify_admin_user)):
    """
    Get current home screen configuration
    """
    try:
        doc = get_config_ref().get()
        
        if not doc.exists:
            # Create default config
            default_config = get_default_config()
            config_data = default_config.model_dump()
            config_data['updated_at'] = datetime.utcnow()
            config_data['updated_by'] = current_user.get('uid', '')
            
            get_config_ref().set(config_data)
            return default_config
        
        data = doc.to_dict()
        return HomeConfig(**data)
    
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch config: {str(e)}")


@router.put("", response_model=HomeConfig)
async def update_home_config(
    config_update: HomeConfigUpdate,
    current_user: dict = Depends(verify_admin_user)
):
    """
    Update home screen configuration
    """
    try:
        # Prepare update data
        update_data = {
            'sections': {
                name: section.model_dump() 
                for name, section in config_update.sections.items()
            },
            'updated_at': datetime.utcnow(),
            'updated_by': current_user.get('uid', '')
        }
        
        # Update in Firestore
        get_config_ref().set(update_data, merge=True)
        
        # Invalidate cache
        delete_cached(CACHE_KEY)
        
        # Get updated document
        doc = get_config_ref().get()
        data = doc.to_dict()
        
        return HomeConfig(**data)
    
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to update config: {str(e)}")


@router.post("/reset")
async def reset_to_default(current_user: dict = Depends(verify_admin_user)):
    """
    Reset configuration to default values
    """
    try:
        default_config = get_default_config()
        config_data = default_config.model_dump()
        config_data['updated_at'] = datetime.utcnow()
        config_data['updated_by'] = current_user.get('uid', '')
        
        get_config_ref().set(config_data)
        
        # Invalidate cache
        delete_cached(CACHE_KEY)
        
        return {
            "success": True,
            "message": "Configuration reset to default",
            "config": default_config
        }
    
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to reset config: {str(e)}")
