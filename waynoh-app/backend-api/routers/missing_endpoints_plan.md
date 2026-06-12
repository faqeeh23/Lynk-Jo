# Missing Backend Endpoints - Implementation Plan

## Endpoints to Add

### 1. POST /products/search (Text Search)
**Currently**: GET /products?q=... exists
**Needed**: Dedicated POST endpoint for explicit search

```python
@router.post("/products/search")
async def search_products_text(
    request: Request,
    query: str,
    limit: int = 20,
    category: Optional[str] = None,
    shop_id: Optional[str] = None
):
    # Reuse existing GET /products logic
    # Call get_products() with q parameter
```

### 2. GET /products/trending
**Logic**: Sort by view count or popularity metric

```python
@router.get("/products/trending")
async def get_trending_products(
    limit: int = 10,
    category: Optional[str] = None
):
    # Query products
    # Sort by view_count descending
    # Return top N
```

### 3. GET /products/new
**Logic**: Sort by creation date

```python
@router.get("/products/new")
async def get_new_products(
    limit: int = 10,
    category: Optional[str] = None
):
    # Query products
    # Order by created_at descending
    # Return top N
```

## Implementation Strategy

1. Add after line 209 (after /products/{id} endpoint)
2. Reuse existing filtering logic from get_products()
3. Add caching for performance
4. Keep consistent error handling
