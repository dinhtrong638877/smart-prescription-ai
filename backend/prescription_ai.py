
import os
import json
import time
import logging
from pathlib import Path

from dotenv import load_dotenv
from google import genai
from google.genai import types

# =====================================
# 1. CẤU HÌNH
# =====================================

BASE_DIR = Path(__file__).resolve().parent
load_dotenv(BASE_DIR / ".env")

API_KEY = os.getenv("GEMINI_API_KEY")

if not API_KEY:
    raise ValueError("Không tìm thấy GEMINI_API_KEY trong file .env")

# Model chính và model dự phòng
MODELS = [
    "gemini-3.8-flash",
    "gemini-3.1-flash-lite"
]

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

client = genai.Client(
    api_key=API_KEY,
    http_options=types.HttpOptions(timeout=120000)
)


# =====================================
# 2. PROMPT ĐỌC ĐƠN THUỐC
# =====================================

PROMPT = """
Bạn là hệ thống AI hỗ trợ đọc đơn thuốc.

Hãy phân tích ảnh đơn thuốc và trả về JSON hợp lệ.
Không thêm Markdown, không thêm nội dung bên ngoài JSON.

Cấu trúc JSON:

{
  "patient_name": "",
  "hospital": "",
  "diagnosis": "",
  "medicines": [
    {
      "name": "",
      "strength": "",
      "dosage": "",
      "frequency": "",
      "time": "",
      "duration": "",
      "note": ""
    }
  ],
  "general_notes": ""
}

QUY TẮC:
- Đọc đầy đủ các thuốc nhìn thấy trong ảnh.
- Chỉ ghi thông tin thực sự có trên đơn.
- Không tự đoán tên thuốc hoặc liều lượng.
- Không đọc rõ thì để chuỗi rỗng.
- Giữ nguyên đơn vị và cách ghi trên đơn.
- Không tự đưa ra chỉ định điều trị.
"""


# =====================================
# 3. KIỂM TRA LỖI QUÁ TẢI
# =====================================

def is_temporary_error(error):
    message = str(error).upper()

    keywords = [
        "503",
        "UNAVAILABLE",
        "HIGH DEMAND",
        "429",
        "RESOURCE_EXHAUSTED",
        "500",
        "502",
        "504",
        "INTERNAL"
    ]

    return any(word in message for word in keywords)


# =====================================
# 4. GỌI GEMINI
# =====================================

def call_gemini(model_name, image_bytes, mime_type):

    response = client.models.generate_content(
        model=model_name,
        contents=[
            types.Part.from_bytes(
                data=image_bytes,
                mime_type=mime_type
            ),
            PROMPT
        ],
        config=types.GenerateContentConfig(
            response_mime_type="application/json",
            temperature=0.1
        )
    )

    if not response.text:
        raise ValueError("Gemini không trả về nội dung.")

    return json.loads(response.text)


# =====================================
# 5. PHÂN TÍCH ĐƠN THUỐC
# =====================================

def analyze_prescription(image_bytes: bytes, mime_type: str):

    if not image_bytes:
        return {
            "success": False,
            "message": "Ảnh đơn thuốc đang trống."
        }

    if mime_type not in [
        "image/jpeg",
        "image/png",
        "image/webp"
    ]:
        return {
            "success": False,
            "message": "Định dạng ảnh không được hỗ trợ."
        }

    last_error = None

    # Thử model chính 2 lần,
    # sau đó chuyển sang model dự phòng.
    for model_name in MODELS:

        attempts = 2 if model_name == MODELS[0] else 2

        for attempt in range(1, attempts + 1):

            try:
                logger.info(
                    "DANG GOI MODEL %s - LAN %s/%s",
                    model_name,
                    attempt,
                    attempts
                )

                result = call_gemini(
                    model_name,
                    image_bytes,
                    mime_type
                )

                logger.info(
                    "PHAN TICH THANH CONG VOI MODEL %s",
                    model_name
                )

                return {
                    "success": True,
                    "data": result,
                    "model_used": model_name
                }

            except Exception as exc:

                last_error = exc

                logger.exception(
                    "LOI MODEL %s - LAN %s",
                    model_name,
                    attempt
                )

                if not is_temporary_error(exc):
                    # Không thử model khác nếu lỗi không phải
                    # lỗi tạm thời/quá tải.
                    return {
                        "success": False,
                        "message": (
                            f"Lỗi Gemini ({model_name}): "
                            f"{type(exc).__name__}: {str(exc)}"
                        )
                    }

                if attempt < attempts:
                    wait_seconds = 2 ** attempt

                    logger.warning(
                        "MODEL QUA TAI. THU LAI SAU %s GIAY",
                        wait_seconds
                    )

                    time.sleep(wait_seconds)

        logger.warning(
            "CHUYEN SANG MODEL DU PHONG: %s",
            MODELS[MODELS.index(model_name) + 1]
            if model_name != MODELS[-1]
            else "KHONG CON MODEL"
        )

    return {
        "success": False,
        "message": (
            "Các model Gemini đều đang quá tải hoặc không khả dụng. "
            f"Lỗi cuối cùng: {last_error}"
        )
    }
