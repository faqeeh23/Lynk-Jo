# middleware/error_handler.py
"""
Global Error Handler Middleware
Provides comprehensive error handling with Arabic support
"""

from fastapi import Request, HTTPException
from fastapi.responses import JSONResponse
from fastapi.exceptions import RequestValidationError
from starlette.exceptions import HTTPException as StarletteHTTPException
import traceback
import logging

logger = logging.getLogger(__name__)

# Arabic error messages mapping
ARABIC_ERRORS = {
    400: "طلب غير صحيح",
    401: "يرجى تسجيل الدخول للمتابعة",
    403: "غير مصرح لك بهذا الإجراء",
    404: "لم يتم العثور على البيانات المطلوبة",
    409: "البيانات موجودة بالفعل",
    422: "البيانات المدخلة غير صحيحة",
    429: "تم تجاوز عدد الطلبات المسموح. يرجى المحاولة لاحقاً",
    500: "خطأ في الخادم. يرجى المحاولة لاحقاً",
    502: "خطأ في الاتصال بالخادم",
    503: "الخدمة غير متاحة مؤقتاً",
}

async def http_exception_handler(request: Request, exc: HTTPException):
    """Handle HTTP exceptions with Arabic support"""
    status_code = exc.status_code
    
    return JSONResponse(
        status_code=status_code,
        content={
            "success": False,
            "error": {
                "code": f"HTTP_{status_code}",
                "message": exc.detail,
                "message_ar": ARABIC_ERRORS.get(status_code, "حدث خطأ غير متوقع"),
                "status_code": status_code
            }
        }
    )

async def validation_exception_handler(request: Request, exc: RequestValidationError):
    """Handle validation errors"""
    errors = []
    for error in exc.errors():
        field = " -> ".join(str(loc) for loc in error["loc"])
        errors.append({
            "field": field,
            "message": error["msg"],
            "type": error["type"]
        })
    
    return JSONResponse(
        status_code=422,
        content={
            "success": False,
            "error": {
                "code": "VALIDATION_ERROR",
                "message": "Invalid input data",
                "message_ar": "البيانات المدخلة غير صحيحة",
                "details": errors
            }
        }
    )

async def global_exception_handler(request: Request, exc: Exception):
    """Catch-all exception handler"""
    logger.error(f"Unhandled exception: {exc}")
    logger.error(traceback.format_exc())
    
    return JSONResponse(
        status_code=500,
        content={
            "success": False,
            "error": {
                "code": "INTERNAL_ERROR",
                "message": "An unexpected error occurred",
                "message_ar": "حدث خطأ غير متوقع",
                "details": str(exc) if logger.level == logging.DEBUG else None
            }
        }
    )

async def starlette_http_exception_handler(request: Request, exc: StarletteHTTPException):
    """Handle Starlette HTTP exceptions"""
    return JSONResponse(
        status_code=exc.status_code,
        content={
            "success": False,
            "error": {
                "code": f"HTTP_{exc.status_code}",
                "message": exc.detail,
                "message_ar": ARABIC_ERRORS.get(exc.status_code, "حدث خطأ غير متوقع")
            }
        }
    )
