
import logging

from fastapi import FastAPI, UploadFile, File, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from starlette.concurrency import run_in_threadpool

from prescription_ai import analyze_prescription

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(
    title="Smart Prescription AI",
    version="1.0.0"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


def detect_image_type(data: bytes):
    """Nhận diện định dạng ảnh từ nội dung thực tế."""

    if data.startswith(b"\xff\xd8\xff"):
        return "image/jpeg"

    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return "image/png"

    if (
        len(data) >= 12
        and data[:4] == b"RIFF"
        and data[8:12] == b"WEBP"
    ):
        return "image/webp"

    return None


@app.get("/")
async def home():
    return {
        "success": True,
        "message": "Smart Prescription AI Backend is running."
    }


@app.get("/health")
async def health():
    return {
        "success": True,
        "message": "Backend hoạt động bình thường."
    }


@app.post("/analyze-prescription")
async def analyze_prescription_api(
    file: UploadFile = File(...)
):
    logger.info("BACKEND DA NHAN DUOC ANH")

    try:
        image_bytes = await file.read()

        if not image_bytes:
            raise HTTPException(
                status_code=400,
                detail="Ảnh đang trống."
            )

        if len(image_bytes) > 15 * 1024 * 1024:
            raise HTTPException(
                status_code=413,
                detail="Ảnh vượt quá 15 MB."
            )

        # Ưu tiên nhận diện bằng nội dung ảnh,
        # không phụ thuộc MIME type do điện thoại gửi lên.
        mime_type = detect_image_type(image_bytes)

        if not mime_type:
            raise HTTPException(
                status_code=400,
                detail=(
                    "Định dạng ảnh không được hỗ trợ. "
                    "Vui lòng chọn ảnh JPG, JPEG, PNG hoặc WEBP."
                )
            )

        logger.info("TEN FILE: %s", file.filename)
        logger.info("MIME TYPE: %s", mime_type)
        logger.info("DANG GUI ANH LEN GEMINI")

        result = await run_in_threadpool(
            analyze_prescription,
            image_bytes,
            mime_type
        )

        if not result.get("success"):
            return {
                "success": False,
                "message": result.get(
                    "message",
                    "Gemini không phân tích được ảnh."
                )
            }

        logger.info("PHAN TICH THANH CONG")

        return {
            "success": True,
            "message": "Phân tích đơn thuốc thành công.",
            "data": result.get("data", {})
        }

    except HTTPException:
        raise

    except Exception as exc:
        logger.exception("BACKEND ERROR")

        raise HTTPException(
            status_code=500,
            detail=f"{type(exc).__name__}: {str(exc)}"
        )

    finally:
        await file.close()
