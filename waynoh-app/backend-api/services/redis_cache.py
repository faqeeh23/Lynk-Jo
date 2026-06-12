try:
    import redis
    REDIS_AVAILABLE = True
except ImportError:
    REDIS_AVAILABLE = False
    print("Warning: Redis not installed. Using in-memory cache.")

import json
import os
from typing import Optional, Any
from dotenv import load_dotenv

load_dotenv()

class MemoryCache:
    """Simple in-memory fallback when Redis is unavailable."""
    def __init__(self):
        self.cache = {}

    def get(self, key):
        return self.cache.get(key)

    def set(self, key, value, nx=False, ex=None):
        """Mimic Redis SET NX: only set if key does not exist when nx=True."""
        if nx and key in self.cache:
            return None
        self.cache[key] = value
        return True

    def setex(self, key, ttl, value):
        self.cache[key] = value

    def delete(self, *keys):
        for k in keys:
            self.cache.pop(k, None)

    def keys(self, pattern):
        import fnmatch
        return [k for k in self.cache if fnmatch.fnmatch(k, pattern)]

    def ping(self):
        return True

# Initialize cache client
if REDIS_AVAILABLE:
    try:
        redis_client = redis.from_url(
            os.getenv("REDIS_URL", "redis://localhost:6379"),
            decode_responses=True,
            socket_connect_timeout=5,
            socket_timeout=5
        )
        redis_client.ping()
        print("Redis connected successfully.")
    except Exception as e:
        print(f"Redis connection failed ({e}). Using in-memory cache.")
        redis_client = MemoryCache()
else:
    redis_client = MemoryCache()

def get_cache(key: str) -> Optional[Any]:
    """Get value from cache"""
    try:
        data = redis_client.get(key)
        return json.loads(data) if data else None
    except Exception as e:
        print(f"Cache get error: {e}")
        return None

# Alias for compatibility with users.py and other modules
get_cached = get_cache

def set_cache(key: str, value: Any, ttl: int = 300):
    """Set value in cache with TTL (seconds). Default TTL: 5 minutes."""
    try:
        redis_client.setex(key, ttl, json.dumps(value, default=str))
        return True
    except Exception as e:
        print(f"Cache set error: {e}")
        return False

# Alias for compatibility
set_cached = set_cache

def delete_cache(pattern: str):
    """Delete cache keys matching pattern"""
    try:
        keys = redis_client.keys(pattern)
        if keys:
            redis_client.delete(*keys)
        return True
    except Exception as e:
        print(f"Cache delete error: {e}")
        return False

# Alias for compatibility
delete_cached = delete_cache

def ping():
    """Health check"""
    try:
        return redis_client.ping()
    except Exception as e:
        print(f"Redis connection error: {e}")
        return False
