from fastapi import FastAPI, Request, Depends
from auth_middleware import verify_admin_user
from fastapi.middleware.cors import CORSMiddleware
from fastapi.middleware.gzip import GZipMiddleware
from slowapi import _rate_limit_exceeded_handler
from slowapi.errors import RateLimitExceeded
from slowapi.middleware import SlowAPIMiddleware
import threading
import os

# -*- coding: utf-8 -*-
os.environ["KMP_DUPLICATE_LIB_OK"] = "TRUE"

from contextlib import asynccontextmanager
from fastapi.exceptions import RequestValidationError
from starlette.exceptions import HTTPException as StarletteHTTPException
from routers import (
    auth, products, stores, admin, support, users, favorites, chats, 
    orders, addresses, banners, admin_featured_stores, categories, 
    admin_categories, home_config, admin_home_config, admin_stats, 
    inventory, recommended_stores, reviews, coupons, merchant_stats, 
    admin_notifications, bulk_upload, discounts
)
from services import meilisearch_service
from config import settings
from limiter import limiter
from middleware.error_handler import (
    http_exception_handler,
    validation_exception_handler,
    global_exception_handler,
    starlette_http_exception_handler
)

# ═══════════════════════════════════════════════════════════════════════
# BACKGROUND TASKS  (guarded by Redis distributed lock so only ONE
# worker runs the heavy startup jobs — others skip silently)
# ═══════════════════════════════════════════════════════════════════════

def _try_acquire_startup_lock(lock_key: str, ttl: int = 120) -> bool:
    """
    Returns True only if this worker successfully acquired the Redis lock.
    Uses SET NX EX — atomic, no race condition.
    Falls back to True (run anyway) when Redis is unavailable.
    """
    try:
        from services.redis_cache import redis_client
        result = redis_client.set(lock_key, "1", nx=True, ex=ttl)
        return bool(result)
    except Exception:
        return True  # Redis down → allow the task to run


def prewarm_sentiment_model():
    try:
        from services.sentiment import get_sentiment_pipeline
        pipe = get_sentiment_pipeline()
        if pipe:
            pipe("تجربة")
            print("[SENTIMENT] Model pre-warmed")
    except Exception as e:
        print(f"[SENTIMENT] Pre-warm failed: {e}")

def memory_monitor():
    import time
    try:
        import psutil
    except ImportError:
        return
    while True:
        time.sleep(30)
        mem = psutil.virtual_memory()
        if mem.percent > 85:
            try:
                from services import sentiment
                sentiment._sentiment_pipeline = None
                import gc; gc.collect()
                print("[MEMORY] Unloaded models to free RAM")
            except Exception:
                pass

@asynccontextmanager
async def lifespan(app: FastAPI):
    print("[START] Starting worker...")
    meilisearch_service.init_meilisearch()

    # Only ONE worker should run the heavy sync + scheduler at startup.
    # All other workers skip these tasks (Redis NX lock).
    if _try_acquire_startup_lock("startup:meilisearch_sync", ttl=300):
        print("[START] Acquired startup lock — running background tasks")
        threading.Thread(
            target=lambda: meilisearch_service.sync_all_products(),
            daemon=True,
        ).start()
        threading.Thread(target=prewarm_sentiment_model, daemon=True).start()
        threading.Thread(target=memory_monitor, daemon=True).start()

        from services.subscription_scheduler import start_subscription_scheduler
        start_subscription_scheduler()
    else:
        print("[START] Another worker is handling startup tasks — skipping")

    yield
    print("[STOP] Shutting down worker...")

app = FastAPI(lifespan=lifespan)

# ═══════════════════════════════════════════════════════════════════════
# MIDDLEWARES & SECURITY (الترتيب هنا حرج جداً)
# ═══════════════════════════════════════════════════════════════════════

# 1. CORS Middleware (يجب أن يكون أولاً)
allowed_origins = [
    "https://lynkjo.com",
    "https://www.lynkjo.com",
    "https://weynoh.web.app",
    "https://weynoh.firebaseapp.com",
    "http://localhost:5173",
    "http://localhost:3000",
]

env_origins = os.getenv("ALLOWED_ORIGINS", "")
if env_origins:
    allowed_origins.extend([o.strip() for o in env_origins.split(",") if o.strip()])

app.add_middleware(
    CORSMiddleware,
    allow_origins=allowed_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 2. Rate Limiting
app.state.limiter = limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)
app.add_middleware(SlowAPIMiddleware)

# 3. GZip Compression
app.add_middleware(GZipMiddleware, minimum_size=1000)

# 4. Custom Security Headers + short HTTP cache for public catalogue GETs
# (Complements Redis: browsers may reuse JSON for a few seconds between navigations.)
_PUBLIC_CACHE_PATHS_EXACT = frozenset({
    "/stores",
    "/products",
    "/categories/main",
    "/home-config",
})
_PUBLIC_CACHE_PATH_PREFIXES = (
    "/stores/trending",
    "/stores/featured",
    "/support/info",
    "/api/banners",
    "/products/code/",
    "/products/flash-sales",
    "/products/deals",
    "/products/trending",
    "/products/new",
    "/categories/",  # subcategories under /categories/{id}/sub
)
_PUBLIC_CACHE_CONTROL = "public, max-age=30, stale-while-revalidate=120"


def _should_set_public_http_cache(method: str, path: str) -> bool:
    if method != "GET":
        return False
    if path in _PUBLIC_CACHE_PATHS_EXACT:
        return True
    if path.startswith("/stores/owner") or path.startswith("/stores/my-store"):
        return False
    return any(path.startswith(p) for p in _PUBLIC_CACHE_PATH_PREFIXES)


@app.middleware("http")
async def add_security_headers(request: Request, call_next):
    response = await call_next(request)
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["X-Frame-Options"] = "DENY"
    response.headers["Referrer-Policy"] = "strict-origin-when-cross-origin"
    
    # ✅ تحديث الـ CSP ليسمح باتصالات Firebase و Google الخارجية + صور Cloudinary
    csp_policy = (
        "default-src 'self'; "
        "connect-src 'self' https://*.googleapis.com https://*.firebaseio.com wss://*.firebaseio.com; "
        "script-src 'self' 'unsafe-inline' https://apis.google.com https://www.gstatic.com; "
        "img-src 'self' data: https://*.googleusercontent.com "
        "https://firebasestorage.googleapis.com https://res.cloudinary.com "
        "https://placehold.co https://ui-avatars.com; "
        "frame-ancestors 'none'"
    )
    response.headers["Content-Security-Policy"] = csp_policy

    if (
        response.status_code == 200
        and "Cache-Control" not in response.headers
        and _should_set_public_http_cache(request.method, request.url.path)
    ):
        response.headers["Cache-Control"] = _PUBLIC_CACHE_CONTROL
    
    if settings.ENVIRONMENT == "production":
        response.headers["Strict-Transport-Security"] = "max-age=31536000; includeSubDomains; preload"
    return response

# ═══════════════════════════════════════════════════════════════════════
# EXCEPTION HANDLERS
# ═══════════════════════════════════════════════════════════════════════
from fastapi import HTTPException
app.add_exception_handler(HTTPException, http_exception_handler)
app.add_exception_handler(RequestValidationError, validation_exception_handler)
app.add_exception_handler(StarletteHTTPException, starlette_http_exception_handler)
app.add_exception_handler(Exception, global_exception_handler)

# ═══════════════════════════════════════════════════════════════════════
# ROUTES
# ═══════════════════════════════════════════════════════════════════════

@app.get("/")
async def root():
    return {"message": "Waynoh Backend API", "status": "running"}

@app.get("/health")
async def health_check():
    from services.redis_cache import ping as redis_ping
    from services import ai_client
    ai_status = await ai_client.get_status()
    return {
        "status": "ok",
        "redis": "connected" if redis_ping() else "disconnected",
        "meilisearch": "connected" if meilisearch_service.client else "disconnected",
        "ai_service": "connected" if ai_status.get("loaded") else "disconnected",
        "ai_total_indexed": ai_status.get("total_indexed", 0),
    }

@app.post("/admin/reindex")
async def admin_reindex(token: dict = Depends(verify_admin_user)):
    p = meilisearch_service.sync_all_products()
    s = meilisearch_service.sync_all_stores()
    return {"success": True, "products": p, "stores": s}

# Include all routers
routers = [
    auth, users, products, stores, favorites, chats, orders, 
    addresses, banners, categories, home_config, admin, 
    admin_featured_stores, admin_categories, admin_home_config,
    admin_stats, inventory, recommended_stores, support, 
    reviews, coupons, merchant_stats, admin_notifications, 
    bulk_upload, discounts
]

for r in routers:
    if hasattr(r, "router"): app.include_router(r.router)
    if r == admin and hasattr(r, "public_router"): app.include_router(r.public_router)
    if r == admin_featured_stores and hasattr(r, "router_featured"): app.include_router(r.router_featured)
    if r == admin_categories and hasattr(r, "store_categories_router"): app.include_router(r.store_categories_router)

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)