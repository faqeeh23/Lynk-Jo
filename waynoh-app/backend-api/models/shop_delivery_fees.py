from pydantic import BaseModel, Field
from typing import Dict, Optional, ClassVar, List

class ShopDeliveryFees(BaseModel):
    """Delivery fees per governorate for a shop"""
    shop_id: str
    fees: Dict[str, float] = Field(default_factory=dict)  # {"عمان": 2.0, "إربد": 3.5, ...}
    default_fee: float = 3.0  # Fallback if governorate not found
    
    # Jordanian governorates
    GOVERNORATES: ClassVar[List[str]] = [
        "عمان", "إربد", "الزرقاء", "المفرق", "جرش", "عجلون",
        "الكرك", "الطفيلة", "معان", "العقبة", "مادبا", "البلقاء"
    ]
    
    def get_fee_for_governorate(self, governorate: str) -> float:
        """Get delivery fee for a specific governorate"""
        return self.fees.get(governorate, self.default_fee)
    
    def to_dict(self) -> dict:
        """Convert to dictionary for Firestore"""
        return {
            "shop_id": self.shop_id,
            "fees": self.fees,
            "default_fee": self.default_fee,
        }
    
    @classmethod
    def from_dict(cls, data: dict) -> "ShopDeliveryFees":
        """Create instance from Firestore document"""
        return cls(
            shop_id=data.get("shop_id", ""),
            fees=data.get("fees", {}),
            default_fee=data.get("default_fee", 3.0),
        )


class UpdateDeliveryFeesRequest(BaseModel):
    """Request model for updating delivery fees"""
    fees: Dict[str, float]
    default_fee: float = 3.0
