import os
from slowapi import Limiter
from slowapi.util import get_remote_address

# Use Redis in production for shared rate limiting across workers.
# Falls back to in-memory (single-worker safe) in development.
_redis_url = os.getenv("REDIS_URL", "")
_storage = _redis_url if _redis_url else "memory://"

limiter = Limiter(
    key_func=get_remote_address,
    default_limits=["60/minute"],  # Global safety net for all endpoints
    storage_uri=_storage,
)
