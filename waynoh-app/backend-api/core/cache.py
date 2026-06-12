# backend-api/core/cache.py
# Redis Cache Manager for Admin Dashboard Statistics

from redis import Redis
from typing import Optional
import json
import os
import logging

logger = logging.getLogger(__name__)

class CacheManager:
    """
    Redis cache manager with automatic fallback to no-cache on errors.
    Provides get/set/delete operations with JSON serialization.
    """
    
    def __init__(self):
        try:
            redis_url = os.getenv('REDIS_URL', 'redis://localhost:6379')
            self.redis = Redis.from_url(
                redis_url,
                decode_responses=True,
                socket_connect_timeout=5,
                socket_timeout=5
            )
            # Test connection
            self.redis.ping()
            self.enabled = True
            logger.info(f"✅ Redis connected: {redis_url}")
        except Exception as e:
            logger.warning(f"⚠️ Redis unavailable, caching disabled: {e}")
            self.redis = None
            self.enabled = False
    
    def get(self, key: str) -> Optional[dict]:
        """
        Get cached data by key.
        Returns None if key doesn't exist or Redis is unavailable.
        """
        if not self.enabled:
            return None
        
        try:
            data = self.redis.get(key)
            if data:
                logger.debug(f"✅ Cache HIT: {key}")
                return json.loads(data)
            logger.debug(f"❌ Cache MISS: {key}")
            return None
        except Exception as e:
            logger.error(f"Redis GET error for {key}: {e}")
            return None
    
    def set(self, key: str, value: dict, ttl: int = 300):
        """
        Cache data with TTL (Time To Live) in seconds.
        Default: 5 minutes (300 seconds)
        """
        if not self.enabled:
            return
        
        try:
            self.redis.setex(
                key,
                ttl,
                json.dumps(value)
            )
            logger.debug(f"💾 Cached: {key} (TTL: {ttl}s)")
        except Exception as e:
            logger.error(f"Redis SET error for {key}: {e}")
    
    def delete(self, key: str):
        """Invalidate a single cache key"""
        if not self.enabled:
            return
        
        try:
            self.redis.delete(key)
            logger.debug(f"🗑️ Invalidated: {key}")
        except Exception as e:
            logger.error(f"Redis DELETE error for {key}: {e}")
    
    def delete_pattern(self, pattern: str):
        """
        Invalidate multiple cache keys matching a pattern.
        Example: delete_pattern("admin:*") clears all admin caches
        """
        if not self.enabled:
            return
        
        try:
            keys = self.redis.keys(pattern)
            if keys:
                self.redis.delete(*keys)
                logger.debug(f"🗑️ Invalidated {len(keys)} keys: {pattern}")
        except Exception as e:
            logger.error(f"Redis DELETE_PATTERN error for {pattern}: {e}")

# Global cache instance
cache = CacheManager()
