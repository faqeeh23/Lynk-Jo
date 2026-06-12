from fastapi import APIRouter, HTTPException, Header
from pydantic import BaseModel
from typing import Optional
from services.firebase import db
from google.cloud import firestore
import time

router = APIRouter(prefix="/support", tags=["support"])

class ReportModel(BaseModel):
    type: str  # 'bug', 'account', 'suggestion', 'other'
    description: str
    user_id: Optional[str] = None
    contact_info: Optional[str] = None
    url: Optional[str] = None
    user_agent: Optional[str] = None

@router.post("/report")
async def create_report(report: ReportModel):
    try:
        report_data = report.dict()
        report_data["timestamp"] = firestore.SERVER_TIMESTAMP
        report_data["status"] = "pending"
        report_data["created_at_unix"] = time.time()
        
        doc_ref = db.collection("reports").document()
        doc_ref.set(report_data)
        
        return {"success": True, "id": doc_ref.id, "message": "Report submitted successfully"}
    except Exception as e:
        print(f"Error submitting report: {e}")
        raise HTTPException(status_code=500, detail=str(e))


# ==========================================
# Dynamic Content Endpoints
# ==========================================

@router.get("/faq")
async def get_faqs():
    """Fetches all FAQs categorized."""
    try:
        faq_docs = db.collection("faqs").order_by("order").stream()
        faqs = []
        for doc in faq_docs:
            faqs.append(doc.to_dict())
        return {"success": True, "faqs": faqs}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/team")
async def get_team():
    """Fetches all team members."""
    try:
        member_docs = db.collection("team_members").stream()
        team = []
        for doc in member_docs:
            team.append(doc.to_dict())
        return {"success": True, "team": team}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/info/{key}")
async def get_app_info(key: str):
    """Fetches specific app info by key."""
    try:
        doc = db.collection("app_info").document(key).get()
        if not doc.exists:
            raise HTTPException(status_code=404, detail="Info not found")
        return {"success": True, "data": doc.to_dict()}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/info")
async def get_all_app_info():
    """Fetches all app info."""
    try:
        info_docs = db.collection("app_info").stream()
        info = {}
        for doc in info_docs:
            data = doc.to_dict()
            info[data['key']] = data['values']
        return {"success": True, "info": info}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

