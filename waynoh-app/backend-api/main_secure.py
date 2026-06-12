# -*- coding: utf-8 -*-
"""
Waynoh Backend API - Secured Version
FastAPI + Firebase + CLIP + FAISS

SECURITY UPDATES:
- ✅ Strict CORS policy
- ✅ Rate limiting
- ✅ Input validation with Pydantic
- ✅ Security headers (CSP, HSTS, X-Frame-Options)
- ✅ Protected admin endpoints
- ✅ Environment-based configuration
"""

import json
import os
import uuid
import io
import asyncio
import pickle
from typing import Optional, List
from concurrent.futures import ThreadPoolExecutor
from contextlib import asynccontextmanager
from datetime import timedelta
import logging

from PIL import Image
import numpy as np
import faiss
import torch
import clip
import firebase_admin
from firebase_admin import auth, credentials, firestore, storage
from google.cloud.firestore import FieldFilter

from fastapi import FastAPI, HTTPException, File, UploadFile, Form, Depends, Response, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.middleware.trustedhost import TrustedHostMiddleware
from pydantic import BaseModel, Field, validator

from slowapi import Limiter, _rate_limit_exceeded_handler
from slowapi.util import get_remote_address
from slowapi.errors import RateLimitExceeded

# Import our auth middleware
from auth_middleware import (
    verify_firebase_token,
    get_current_user,
    require_admin,
    require_store,
    require_authenticated,
    get_current_user_optional
)

# ==========================================
# Logging Configuration
# ==========================================
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

# ==========================================
# Environment Variables
# ==========================================
ENVIRONMENT = os.getenv("ENVIRONMENT", "development")
FIREBASE_CREDENTIALS = os.getenv("GOOGLE_APPLICATION_CREDENTIALS", "service-account.json")
ALLOWED_ORIGINS_STR = os.getenv(
    "ALLOWED_ORIGINS",
    "http://localhost:5173,http://localhost:3000"
)
ALLOWED_ORIGINS = [origin.strip() for origin in ALLOWED_ORIGINS_STR.split(",")]

# Validate Firebase credentials exist
if not os.path.exists(FIREBASE_CREDENTIALS):
    raise FileNotFoundError(
        f"Firebase credentials not found at: {FIREBASE_CREDENTIALS}. "
        f"Set GOOGLE_APPLICATION_CREDENTIALS environment variable."
    )

# ==========================================
# Firebase Setup
# ==========================================
if not firebase_admin._apps:
    cred = credentials.Certificate(FIREBASE_CREDENTIALS)
    firebase_admin.initialize_app(cred, {
        "storageBucket": "weynoh.firebasestorage.app"
    })
    logger.info("✅ Firebase initialized")

db = firestore.client()
bucket = storage.bucket()

# ==========================================
# Pydantic Models for Input Validation
# ==========================================

class UserUpdate(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=100)
    phone: Optional[str] = Field(None, regex=r'^\+?[0-9]{10,15}$')
    password: Optional[str] = Field(None, min_length=6)

class CreateUserRequest(BaseModel):
    name: str = Field(..., min_length=1, max_length=100)
    email: str = Field(..., regex=r'^[\w\.-]+@[\w\.-]+\.\w+$')
    password: str = Field(..., min_length=6)
    role: str = Field(default="user")
    
    @validator('role')
    def validate_role(cls, v):
        if v not in ['user', 'store', 'admin']:
            raise ValueError('Invalid role')
        return v

class ProductSearchQuery(BaseModel):
    category: Optional[str] = Field(None, max_length=50)
    min_price: Optional[float] = Field(None, ge=0, le=1000000)
    max_price: Optional[float] = Field(None, ge=0, le=1000000)
    query: Optional[str] = Field(None, max_length=200)
    
    @validator('category')
    def validate_category(cls, v):
        if v is None:
            return v
        allowed = ['رجالي', 'نسائي', 'أطفال', 'أحذية', 'إكسسوارات', 'عبايات', 'هدايا']
        if v not in allowed:
            raise ValueError(f'Category must be one of: {", ".join(allowed)}')
        return v

class SessionRequest(BaseModel):
    token: str = Field(..., min_length=1)

# ==========================================
# AI / CLIP / FAISS Setup
# ==========================================
DEVICE = "cpu"
CLIP_MODEL = "ViT-B/32"
INDEX_FILE = os.getenv("INDEX_FILE", "faiss.index")
MAP_FILE = os.getenv("MAP_FILE", "id_map.pkl")

model = None
preprocess = None
faiss_index = None
id_map = {}
executor = ThreadPoolExecutor(max_workers=4)

def _serialize(data):
    """تحويل البيانات للـ JSON"""
    if isinstance(data, dict):
        return {k: _serialize(v) for k, v in data.items()}
    if isinstance(data, list):
        return [_serialize(v) for v in data]
    if hasattr(data, "isoformat"):
        return data.isoformat()
    return data

def save_faiss_index():
    """حفظ FAISS index على الـ disk"""
    global faiss_index, id_map
    if faiss_index is not None and id_map:
        try:
            faiss.write_index(faiss_index, INDEX_FILE)
            with open(MAP_FILE, 'wb') as f:
                pickle.dump(id_map, f)
            logger.info(f"💾 Saved {faiss_index.ntotal} vectors")
        except Exception as e:
            logger.error(f"❌ Save error: {e}")

def load_ai_models(force_refresh=False):
    """تحميل CLIP model و FAISS index"""
    global model, preprocess, faiss_index, id_map

    if model is None:
        logger.info("📥 Loading CLIP model...")
        model, preprocess = clip.load(CLIP_MODEL, device=DEVICE)
        model.eval()
        logger.info("✅ CLIP loaded")

    if not force_refresh and os.path.exists(INDEX_FILE) and os.path.exists(MAP_FILE):
        try:
            faiss_index = faiss.read_index(INDEX_FILE)
            with open(MAP_FILE, 'rb') as f:
                id_map = pickle.load(f)
            logger.info(f"📦 Loaded {faiss_index.ntotal} vectors from cache")
            return
        except Exception as e:
            logger.warning(f"⚠️ Cache error: {e}, rebuilding...")

    logger.info("🔨 Building index from Firestore...")
    vectors, ids = [], []

    for doc in db.collection("products").stream():
        data = doc.to_dict()
        vec = data.get("vector_embedding")
        
        if vec and isinstance(vec, list):
            try:
                v = np.asarray(vec, dtype="float32")
                norm = np.linalg.norm(v)
                if norm > 1e-6:
                    vectors.append(v / norm)
                    ids.append(doc.id)
            except Exception as e:
                logger.warning(f"⚠️ Error: {doc.id}: {e}")

    if vectors:
        faiss_index = faiss.IndexFlatIP(512)
        faiss_index.add(np.vstack(vectors).astype("float32"))
        id_map = {i: pid for i, pid in enumerate(ids)}
        save_faiss_index()
        logger.info(f"✅ Built index with {faiss_index.ntotal} products")
    else:
        faiss_index = faiss.IndexFlatIP(512)
        id_map = {}
        logger.warning("⚠️ No vectors found")

async def generate_embedding(image_bytes: bytes) -> np.ndarray:
    """توليد embedding موحّد للصورة"""
    if model is None or preprocess is None:
        load_ai_models()

    def _sync():
        img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        img = img.resize((224, 224))
        img_tensor = preprocess(img).unsqueeze(0).to(DEVICE)
        with torch.no_grad():
            features = model.encode_image(img_tensor)
            features = features / features.norm(dim=-1, keepdim=True)
        return features.cpu().numpy().flatten()

    loop = asyncio.get_event_loop()
    return await loop.run_in_executor(executor, _sync)

def search_similar(query_vec, top_k=10, min_score=0.15):
    """البحث عن منتجات مشابهة"""
    if faiss_index is None or faiss_index.ntotal == 0:
        return []
    
    query_vec = query_vec / np.linalg.norm(query_vec)
    query_vec = query_vec.astype("float32").reshape(1, -1)
    
    D, I = faiss_index.search(query_vec, min(top_k * 2, faiss_index.ntotal))
    
    results = []
    for score, idx in zip(D[0], I[0]):
        if idx == -1:
            continue
        if score < min_score:
            continue
        
        product_id = id_map.get(int(idx))
        if product_id:
            quality = "excellent" if score > 0.4 else ("good" if score > 0.25 else "fair")
            results.append({
                "product_id": product_id,
                "score": float(score),
                "quality": quality
            })
    
    return results[:top_k]

# ==========================================
# Rate Limiting
# ==========================================
limiter = Limiter(key_func=get_remote_address)

# ==========================================
# FastAPI App Initialization
# ==========================================
@asynccontextmanager
async def lifespan(app: FastAPI):
    """Load AI models on startup"""
    logger.info("🚀 Starting application...")
    load_ai_models()
    yield
    logger.info("👋 Shutting down...")

app = FastAPI(
    title="Waynoh API",
    version="2.0.0-secure",
    lifespan=lifespan
)

app.state.limiter = limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)

# ==========================================
# CORS Middleware (STRICT)
# ==========================================
app.add_middleware(
    CORSMiddleware,
    allow_origins=ALLOWED_ORIGINS,  # ✅ Only specific domains
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "DELETE"],
    allow_headers=["Content-Type", "Authorization"],
    max_age=3600
)

logger.info(f"✅ CORS configured for: {ALLOWED_ORIGINS}")

# ==========================================
# Security Headers Middleware
# ==========================================
@app.middleware("http")
async def add_security_headers(request: Request, call_next):
    """Add security headers to all responses"""
    response = await call_next(request)
    
    # Prevent MIME type sniffing
    response.headers["X-Content-Type-Options"] = "nosniff"
    
    # Prevent clickjacking
    response.headers["X-Frame-Options"] = "DENY"
    
    # Enable XSS protection
    response.headers["X-XSS-Protection"] = "1; mode=block"
    
    # HSTS (Force HTTPS)
    if ENVIRONMENT == "production":
        response.headers["Strict-Transport-Security"] = "max-age=31536000; includeSubDomains"
    
    # Content Security Policy
    response.headers["Content-Security-Policy"] = (
        "default-src 'self'; "
        "script-src 'self' 'unsafe-inline' https://www.googletagmanager.com; "
        "style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; "
        "img-src 'self' data: https:; "
        "font-src 'self' https://fonts.gstatic.com; "
        "connect-src 'self' https://firestore.googleapis.com https://firebase.googleapis.com;"
    )
    
    return response

# ==========================================
# Session Management Endpoints
# ==========================================

@app.post("/auth/session")
async def create_session(session_req: SessionRequest, response: Response):
    """
    Create HttpOnly cookie session after Firebase auth
    Security: Stores token in HttpOnly cookie (not accessible to JavaScript)
    """
    try:
        # Verify the Firebase token
        decoded_token = auth.verify_id_token(session_req.token)
        user_id = decoded_token['uid']
        
        # Set HttpOnly cookie
        response.set_cookie(
            key="session_token",
            value=session_req.token,
            httponly=True,  # ✅ Not accessible to JavaScript (XSS protection)
            secure=ENVIRONMENT == "production",  # ✅ HTTPS only in production
            samesite="strict",  # ✅ CSRF protection
            max_age=3600 * 24 * 7  # 7 days
        )
        
        logger.info(f"✅ Session created for user: {user_id}")
        return {"success": True, "message": "Session created"}
        
    except Exception as e:
        logger.error(f"❌ Session creation failed: {str(e)}")
        raise HTTPException(status_code=401, detail="Invalid token")

@app.post("/auth/logout")
async def logout(response: Response):
    """Clear session cookie"""
    response.delete_cookie("session_token")
    return {"success": True, "message": "Logged out"}

# ==========================================
# Health Check
# ==========================================
@app.get("/")
async def root():
    return {
        "message": "Waynoh API - Secured",
        "version": "2.0.0",
        "environment": ENVIRONMENT,
        "status": "healthy"
    }

# Remaining endpoints will follow in the next continuation...
