# backend-api/models/category.py
# Category Model for Product Organization

from pydantic import BaseModel, Field
from typing import Optional
from datetime import datetime

class Category(BaseModel):
    """Category model for organizing products"""
    id: Optional[str] = None
    name_ar: str = Field(..., min_length=2, max_length=50)
    name_en: Optional[str] = Field(None, max_length=50)
    description_ar: Optional[str] = Field(None, max_length=200)
    description_en: Optional[str] = Field(None, max_length=200)
    icon_url: Optional[str] = None
    order: int = Field(default=0, ge=0)  # للترتيب
    priority_score: int = Field(default=0, ge=0)  # للأولوية في العرض
    is_active: bool = True
    product_count: int = Field(default=0, ge=0)  # عدد المنتجات
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None

    class Config:
        json_schema_extra = {
            "example": {
                "name_ar": "ملابس",
                "name_en": "Clothes",
                "description_ar": "ملابس رجالية ونسائية",
                "icon_url": "https://example.com/icon.png",
                "order": 1,
                "priority_score": 100,
                "is_active": True,
                "product_count": 150
            }
        }

class CategoryCreate(BaseModel):
    """Schema for creating a new category"""
    name_ar: str = Field(..., min_length=2, max_length=50)
    name_en: Optional[str] = Field(None, max_length=50)
    description_ar: Optional[str] = Field(None, max_length=200)
    description_en: Optional[str] = Field(None, max_length=200)
    order: int = Field(default=0, ge=0)
    priority_score: int = Field(default=0, ge=0)
    is_active: bool = True

class CategoryUpdate(BaseModel):
    """Schema for updating a category"""
    name_ar: Optional[str] = Field(None, min_length=2, max_length=50)
    name_en: Optional[str] = Field(None, max_length=50)
    description_ar: Optional[str] = Field(None, max_length=200)
    description_en: Optional[str] = Field(None, max_length=200)
    order: Optional[int] = Field(None, ge=0)
    priority_score: Optional[int] = Field(None, ge=0)
    is_active: Optional[bool] = None
