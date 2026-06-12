# backend-api/models/home_config.py
# Home Screen Configuration Model

from pydantic import BaseModel, Field
from typing import Dict, Optional
from datetime import datetime

class SectionConfig(BaseModel):
    """Configuration for a single home screen section"""
    enabled: bool = True
    order: int = Field(ge=0)  # Display order
    
class HomeConfig(BaseModel):
    """Home screen configuration - controls what sections are shown"""
    sections: Dict[str, SectionConfig] = Field(
        default_factory=lambda: {
            "recommended_stores": SectionConfig(enabled=True, order=0),
            "categories": SectionConfig(enabled=True, order=1),
            "featured_stores": SectionConfig(enabled=True, order=2),
            "banners": SectionConfig(enabled=True, order=3),
            "flash_sales": SectionConfig(enabled=False, order=4),
            "new_arrivals": SectionConfig(enabled=True, order=5),
            "trending": SectionConfig(enabled=True, order=6),
        }
    )
    updated_at: Optional[datetime] = None
    updated_by: Optional[str] = None  # Admin UID
    
    class Config:
        json_schema_extra = {
            "example": {
                "sections": {
                    "categories": {"enabled": True, "order": 1},
                    "featured_stores": {"enabled": True, "order": 2},
                    "banners": {"enabled": True, "order": 3},
                    "flash_sales": {"enabled": False, "order": 4}
                }
            }
        }

class HomeConfigUpdate(BaseModel):
    """Schema for updating home configuration"""
    sections: Dict[str, SectionConfig]
