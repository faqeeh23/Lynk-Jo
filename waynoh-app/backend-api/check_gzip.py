try:
    from fastapi.middleware.gzip import GzipMiddleware
    print("FASTAPI_OK")
except ImportError as e:
    print(f"FASTAPI_FAIL: {e}")

try:
    from starlette.middleware.gzip import GzipMiddleware
    print("STARLETTE_OK")
except ImportError as e:
    print(f"STARLETTE_FAIL: {e}")
