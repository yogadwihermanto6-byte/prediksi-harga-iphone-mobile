import io
import json
import os
import pickle
import re
from pathlib import Path
from typing import Optional
import cv2
import numpy as np
from PIL import Image

VALID_KONDISI = ["Seperti Baru", "Bagus", "Cukup Bagus", "Lecet"]
URUTAN_SISI = ["Depan", "Belakang", "Atas", "Bawah", "Kanan", "Kiri"]
VISION_MODEL_PATH = Path("models/kondisi_fisik_rf.pkl")

SERI_TO_MODELS = {
    "Seri 11": ["iPhone 11", "iPhone 11 Pro", "iPhone 11 Pro Max"],
    "Seri 12": ["iPhone 12 mini", "iPhone 12", "iPhone 12 Pro", "iPhone 12 Pro Max"],
    "Seri 13": ["iPhone 13 mini", "iPhone 13", "iPhone 13 Pro", "iPhone 13 Pro Max"],
    "Seri 14": ["iPhone 14", "iPhone 14 Plus", "iPhone 14 Pro", "iPhone 14 Pro Max"],
    "Seri 15": ["iPhone 15", "iPhone 15 Plus", "iPhone 15 Pro", "iPhone 15 Pro Max"],
    "Seri 16": ["iPhone 16", "iPhone 16 Plus", "iPhone 16 Pro", "iPhone 16 Pro Max"],
    "Seri 17": ["iPhone 17", "iPhone 17 Pro", "iPhone 17 Pro Max"],
}

ALL_MODELS_SORTED = sorted(
    [(model, seri) for seri, models in SERI_TO_MODELS.items() for model in models],
    key=lambda x: len(x[0]),
    reverse=True,
)

_OCR_ENGINE = None
_TRAINED_VISION_BUNDLE = None


def _get_trained_vision_bundle() -> Optional[dict]:
    global _TRAINED_VISION_BUNDLE
    if _TRAINED_VISION_BUNDLE is None and VISION_MODEL_PATH.exists():
        try:
            with VISION_MODEL_PATH.open("rb") as f:
                _TRAINED_VISION_BUNDLE = pickle.load(f)
            print(f"[Vision ML] Model lokal dimuat dari {VISION_MODEL_PATH}")
        except Exception as e:
            print(f"[Vision ML] Gagal memuat {VISION_MODEL_PATH}: {e}")
            return None
    return _TRAINED_VISION_BUNDLE


def _get_ocr_engine():
    global _OCR_ENGINE
    if _OCR_ENGINE is None:
        try:
            from rapidocr_onnxruntime import RapidOCR
            _OCR_ENGINE = RapidOCR()
        except Exception as e:
            print(f"[Vision] RapidOCR tidak tersedia: {e}")
            return None
    return _OCR_ENGINE


def _normalisasi_label(label: str) -> str:
    text = (label or "").strip().lower()
    if "seperti baru" in text or "mulus" in text or "mint" in text:
        return "Seperti Baru"
    if "cukup" in text or "sedang" in text or "fair" in text:
        return "Cukup Bagus"
    if "lecet" in text or "retak" in text or "rusak" in text or "gores" in text or "penyok" in text:
        return "Lecet"
    if "bagus" in text or "baik" in text or "good" in text:
        return "Bagus"
    return "Bagus"


def _cocokkan_model_iphone(text: str) -> tuple[Optional[str], Optional[str]]:
    if not text:
        return None, None
    cleaned = re.sub(r"\s+", " ", text).strip()
    lower_cleaned = cleaned.lower()

    for model_name, seri_name in ALL_MODELS_SORTED:
        pattern = r"\b" + re.escape(model_name.lower()) + r"\b"
        if re.search(pattern, lower_cleaned):
            return seri_name, model_name

    compact = re.sub(r"[^a-z0-9]", "", lower_cleaned)
    for model_name, seri_name in ALL_MODELS_SORTED:
        compact_model = re.sub(r"[^a-z0-9]", "", model_name.lower())
        if compact_model in compact:
            return seri_name, model_name

    return None, None


def _extract_cv_features(image_bytes: bytes) -> np.ndarray:
    pil_img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
    img_bgr = cv2.cvtColor(np.array(pil_img), cv2.COLOR_RGB2BGR)
    img = cv2.resize(img_bgr, (256, 256))
    h, w = img.shape[:2]
    crop = img[int(h * 0.12):int(h * 0.88), int(w * 0.12):int(w * 0.88)]

    gray = cv2.cvtColor(crop, cv2.COLOR_BGR2GRAY)
    blurred = cv2.GaussianBlur(gray, (5, 5), 0)

    edges_low = cv2.Canny(blurred, 50, 150)
    edges_high = cv2.Canny(blurred, 100, 220)
    edge_d1 = float(np.count_nonzero(edges_low)) / float(edges_low.size)
    edge_d2 = float(np.count_nonzero(edges_high)) / float(edges_high.size)
    lap_var = float(cv2.Laplacian(gray, cv2.CV_64F).var())

    median = cv2.medianBlur(gray, 9)
    diff = cv2.absdiff(gray, median)
    scratch_20 = float(np.count_nonzero(diff > 20)) / float(diff.size)
    scratch_35 = float(np.count_nonzero(diff > 35)) / float(diff.size)
    scratch_50 = float(np.count_nonzero(diff > 50)) / float(diff.size)

    gx = cv2.Sobel(gray, cv2.CV_64F, 1, 0, ksize=3)
    gy = cv2.Sobel(gray, cv2.CV_64F, 0, 1, ksize=3)
    mag = np.sqrt(gx ** 2 + gy ** 2)

    hsv = cv2.cvtColor(crop, cv2.COLOR_BGR2HSV)
    hist_h = cv2.calcHist([hsv], [0], None, [8], [0, 180]).flatten()
    hist_s = cv2.calcHist([hsv], [1], None, [8], [0, 256]).flatten()
    hist_v = cv2.calcHist([hsv], [2], None, [8], [0, 256]).flatten()
    hist_h /= (hist_h.sum() + 1e-6)
    hist_s /= (hist_s.sum() + 1e-6)
    hist_v /= (hist_v.sum() + 1e-6)

    return np.concatenate([
        [
            edge_d1, edge_d2, lap_var,
            scratch_20, scratch_35, scratch_50,
            float(mag.mean()), float(mag.std()),
            float(gray.mean()), float(gray.std()),
        ],
        hist_h, hist_s, hist_v,
    ])


# =============================================================================
# 1. DETEKSI KONDISI FISIK 6 SISI (GEMINI -> MODEL TRAINING FOTO -> OPENCV)
# =============================================================================
def _deteksi_6_sisi_gemini(images: list[tuple[bytes, str]]) -> Optional[dict]:
    api_key = os.getenv("GEMINI_API_KEY", "").strip()
    if not api_key:
        return None

    try:
        from google import genai
        from google.genai import types

        client = genai.Client(api_key=api_key)
        contents = []
        for idx, (img_bytes, mime_type) in enumerate(images):
            sisi = URUTAN_SISI[idx] if idx < len(URUTAN_SISI) else f"Sisi {idx + 1}"
            contents.append(f"Foto {idx + 1} - Sisi {sisi}:")
            contents.append(types.Part.from_bytes(data=img_bytes, mime_type=mime_type))

        prompt = (
            "Kamu adalah inspektor kualitas fisik smartphone iPhone bekas. "
            "Periksa seluruh 6 foto sisi iPhone di atas (Depan, Belakang, Atas, Bawah, Kanan, Kiri) secara menyeluruh. "
            "Jika ada satu sisi saja yang penyok parah, retak, atau lecet dalam, turunkan grade sesuai kondisi terburuk. "
            "Klasifikasikan kondisi fisiknya ke SALAH SATU dari 4 kategori persis berikut:\n"
            "1. 'Seperti Baru' -> ke-6 sisi sangat mulus, tanpa goresan, penyok, atau retak.\n"
            "2. 'Bagus' -> pemakaian wajar sangat minim pada ke-6 sisi, hanya micro-scratch halus.\n"
            "3. 'Cukup Bagus' -> ada beberapa goresan tipis/bekas casing di bezel (atas/bawah/kanan/kiri) atau backdoor, tapi tidak retak.\n"
            "4. 'Lecet' -> ada lecet jelas, dent/penyok sudut, goresan dalam, atau kaca/layar retak.\n\n"
            "Jawab HANYA dalam format JSON valid tanpa markdown dengan struktur:\n"
            '{"kondisi_fisik": "...", "confidence": 93.5, "catatan": "ringkasan kondisi dari ke-6 sisi dalam 1-2 kalimat bahasa Indonesia"}'
        )
        contents.append(prompt)

        response = client.models.generate_content(
            model="gemini-2.5-flash",
            contents=contents,
            config=types.GenerateContentConfig(
                response_mime_type="application/json",
                temperature=0.1,
            ),
        )

        data = json.loads(response.text)
        kondisi = _normalisasi_label(data.get("kondisi_fisik", "Bagus"))
        confidence = float(data.get("confidence", 90.0))
        confidence = max(60.0, min(99.0, round(confidence, 1)))
        catatan = str(data.get("catatan", "Analisis 6 sisi iPhone selesai dilakukan oleh AI Vision."))

        return {
            "kondisi_fisik": kondisi,
            "confidence": confidence,
            "metode": "Gemini Vision AI (6 Sisi)",
            "catatan": catatan,
        }
    except Exception as e:
        print(f"[Vision 6 Sisi] Gemini fallback ke Model Lokal: {e}")
        return None


def _deteksi_6_sisi_model_terlatih(images: list[tuple[bytes, str]]) -> Optional[dict]:
    bundle = _get_trained_vision_bundle()
    if bundle is None:
        return None

    try:
        clf = bundle["model"]
        classes = list(clf.classes_)

        X_batch = np.array([_extract_cv_features(img_bytes) for img_bytes, _ in images])
        probas = clf.predict_proba(X_batch)  # shape: (6, n_classes)

        # Jika salah satu sisi terdeteksi 'Lecet' kuat (>= 45%), prioritaskan Lecet
        if "Lecet" in classes:
            lecet_idx = classes.index("Lecet")
            max_lecet_side = int(np.argmax(probas[:, lecet_idx]))
            max_lecet_prob = float(probas[max_lecet_side, lecet_idx])
            if max_lecet_prob >= 0.45:
                sisi_lecet = URUTAN_SISI[max_lecet_side] if max_lecet_side < len(URUTAN_SISI) else "Bodi"
                return {
                    "kondisi_fisik": "Lecet",
                    "confidence": round(max(65.0, min(96.0, max_lecet_prob * 100)), 1),
                    "metode": "Random Forest + OpenCV (Model Dataset Foto Lokal)",
                    "catatan": f"Terdeteksi indikasi lecet pada sisi {sisi_lecet} berdasarkan pencocokan model dataset foto lokal.",
                }

        # Agregasi probabilitas rata-rata dari ke-6 sisi
        avg_proba = np.mean(probas, axis=0)
        best_idx = int(np.argmax(avg_proba))
        best_label = _normalisasi_label(classes[best_idx])
        best_conf = round(max(60.0, min(97.0, float(avg_proba[best_idx]) * 100)), 1)

        ringkasan_sisi = [
            f"{URUTAN_SISI[i]}: {classes[int(np.argmax(probas[i]))]}"
            for i in range(min(len(images), len(URUTAN_SISI)))
        ]

        return {
            "kondisi_fisik": best_label,
            "confidence": best_conf,
            "metode": "Random Forest + OpenCV (Model Dataset Foto Lokal)",
            "catatan": f"Prediksi gabungan 6 sisi ({', '.join(ringkasan_sisi)}).",
        }
    except Exception as e:
        print(f"[Vision ML] Gagal prediksi model lokal, fallback ke OpenCV manual: {e}")
        return None


def _hitung_skor_satu_gambar(image_bytes: bytes) -> tuple[float, float]:
    pil_img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
    img = cv2.cvtColor(np.array(pil_img), cv2.COLOR_RGB2BGR)
    img = cv2.resize(img, (400, 400))

    h, w = img.shape[:2]
    crop = img[int(h * 0.15):int(h * 0.85), int(w * 0.15):int(w * 0.85)]

    gray = cv2.cvtColor(crop, cv2.COLOR_BGR2GRAY)
    blurred = cv2.GaussianBlur(gray, (5, 5), 0)

    edges = cv2.Canny(blurred, 60, 160)
    edge_density = float(np.count_nonzero(edges)) / float(edges.size)
    lap_var = float(cv2.Laplacian(gray, cv2.CV_64F).var())

    median = cv2.medianBlur(gray, 9)
    diff = cv2.absdiff(gray, median)
    scratch_ratio = float(np.count_nonzero(diff > 28)) / float(diff.size)

    damage_score = (edge_density * 100.0) * 0.55 + (scratch_ratio * 100.0) * 0.45
    return damage_score, lap_var


def _deteksi_6_sisi_opencv(images: list[tuple[bytes, str]]) -> dict:
    scores = []
    laps = []
    for img_bytes, _ in images:
        sc, lv = _hitung_skor_satu_gambar(img_bytes)
        scores.append(sc)
        laps.append(lv)

    avg_score = float(np.mean(scores))
    max_score = float(np.max(scores))
    combined_score = avg_score * 0.65 + max_score * 0.35
    avg_lap = float(np.mean(laps))

    sisi_terburuk = URUTAN_SISI[int(np.argmax(scores))] if len(scores) <= 6 else "Bodi"

    if combined_score < 3.0 and avg_lap < 230:
        kondisi = "Seperti Baru"
        confidence = 89.0
        catatan = "Ke-6 sisi (depan, belakang, atas, bawah, kanan, kiri) tampak sangat bersih dan mulus (Analisis OpenCV)."
    elif combined_score < 6.8:
        kondisi = "Bagus"
        confidence = 85.5
        catatan = f"Keseluruhan 6 sisi dalam kondisi baik; variasi tekstur tertinggi terpantau pada sisi {sisi_terburuk} (Analisis OpenCV)."
    elif combined_score < 11.8:
        kondisi = "Cukup Bagus"
        confidence = 82.0
        catatan = f"Terdeteksi goresan tipis/bekas pemakaian terutama di area sisi {sisi_terburuk} (Analisis OpenCV)."
    else:
        kondisi = "Lecet"
        confidence = 83.5
        catatan = f"Terdeteksi anomali garis tajam/lecet signifikan pada sisi {sisi_terburuk} (Analisis OpenCV)."

    return {
        "kondisi_fisik": kondisi,
        "confidence": confidence,
        "metode": "OpenCV 6-Side Analysis (Lokal)",
        "catatan": catatan,
    }


def analyze_iphone_multi_condition(images: list[tuple[bytes, str]]) -> dict:
    # Prioritas 1: Gemini Vision AI (jika GEMINI_API_KEY aktif)
    gemini_result = _deteksi_6_sisi_gemini(images)
    if gemini_result is not None:
        return gemini_result

    # Prioritas 2: Model Random Forest hasil training dari folder 'training/foto ip'
    trained_result = _deteksi_6_sisi_model_terlatih(images)
    if trained_result is not None:
        return trained_result

    # Prioritas 3: Fallback rumus OpenCV manual
    return _deteksi_6_sisi_opencv(images)


# =============================================================================
# 2. DETEKSI SCREENSHOT BATTERY HEALTH (%)
# =============================================================================
def _deteksi_bh_gemini(image_bytes: bytes, mime_type: str) -> Optional[dict]:
    api_key = os.getenv("GEMINI_API_KEY", "").strip()
    if not api_key:
        return None

    try:
        from google import genai
        from google.genai import types

        client = genai.Client(api_key=api_key)
        prompt = (
            "Kamu adalah sistem OCR untuk membaca screenshot pengaturan 'Kesehatan Baterai' / 'Battery Health' iPhone. "
            "Cari angka persentase pada baris 'Kapasitas Maksimum' atau 'Maximum Capacity' (nilai antara 50 sampai 100). "
            "ABAIKAN ikon persentase baterai di pojok kanan atas status bar layar! "
            "Jika gambar bukan screenshot Battery Health atau angka tidak terbaca, isi battery_health dengan null.\n"
            "Jawab HANYA dalam format JSON valid tanpa markdown:\n"
            '{"battery_health": 86, "confidence": 96.0, "catatan": "Kapasitas Maksimum terbaca 86% dari screenshot."}'
        )

        response = client.models.generate_content(
            model="gemini-2.5-flash",
            contents=[
                types.Part.from_bytes(data=image_bytes, mime_type=mime_type),
                prompt,
            ],
            config=types.GenerateContentConfig(
                response_mime_type="application/json",
                temperature=0.0,
            ),
        )

        data = json.loads(response.text)
        bh_raw = data.get("battery_health")
        bh_val = int(round(float(bh_raw))) if bh_raw is not None else None
        if bh_val is not None and not (50 <= bh_val <= 100):
            bh_val = None

        confidence = float(data.get("confidence", 94.0))
        confidence = max(50.0, min(99.5, round(confidence, 1)))
        catatan = str(data.get("catatan", "Analisis screenshot Battery Health selesai."))

        return {
            "battery_health": bh_val,
            "confidence": confidence if bh_val is not None else 0.0,
            "metode": "Gemini Vision OCR",
            "catatan": catatan,
        }
    except Exception as e:
        print(f"[Vision BH] Gemini fallback ke OCR lokal: {e}")
        return None


def _deteksi_bh_ocr_lokal(image_bytes: bytes) -> dict:
    engine = _get_ocr_engine()
    if engine is None:
        return {
            "battery_health": None,
            "confidence": 0.0,
            "metode": "OCR Lokal (Belum Terpasang)",
            "catatan": "Library rapidocr-onnxruntime belum terpasang dan GEMINI_API_KEY tidak aktif.",
        }

    pil_img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
    img_np = np.array(pil_img)
    img_h = img_np.shape[0]

    ocr_result, _ = engine(img_np)
    if not ocr_result:
        return {
            "battery_health": None,
            "confidence": 0.0,
            "metode": "RapidOCR Lokal",
            "catatan": "Teks tidak terbaca dari screenshot. Pastikan gambar jelas dan menampilkan layar Kesehatan Baterai.",
        }

    body_items = []
    for box, text, score in ocr_result:
        y_center = sum(pt[1] for pt in box) / 4.0
        if y_center > img_h * 0.10:
            body_items.append((y_center, text, float(score)))

    anchor_y = None
    for y_center, text, _ in body_items:
        low = text.lower()
        if "kapasitas" in low or "maximum" in low or "capacity" in low or "maksimum" in low:
            anchor_y = y_center
            break

    candidates = []
    for y_center, text, score in body_items:
        matches = re.findall(r"(\d{2,3})\s*%", text)
        for m in matches:
            val = int(m)
            if 50 <= val <= 100:
                dist = abs(y_center - anchor_y) if anchor_y is not None else y_center
                candidates.append((dist, val, score))

    if candidates:
        candidates.sort(key=lambda x: x[0])
        best_val = candidates[0][1]
        best_score = max(75.0, min(98.0, round(candidates[0][2] * 100, 1)))
        return {
            "battery_health": best_val,
            "confidence": best_score,
            "metode": "RapidOCR Lokal",
            "catatan": f"Kapasitas Maksimum terdeteksi {best_val}% dari screenshot Kesehatan Baterai.",
        }

    return {
        "battery_health": None,
        "confidence": 0.0,
        "metode": "RapidOCR Lokal",
        "catatan": "Angka persentase Kapasitas Maksimum (50%-100%) tidak ditemukan pada screenshot.",
    }


def analyze_battery_health_screenshot(image_bytes: bytes, mime_type: str = "image/jpeg") -> dict:
    gemini_res = _deteksi_bh_gemini(image_bytes, mime_type)
    if gemini_res is not None:
        return gemini_res
    return _deteksi_bh_ocr_lokal(image_bytes)


# =============================================================================
# 3. DETEKSI SCREENSHOT MENGENAI / ABOUT (SERI & MODEL IPHONE)
# =============================================================================
def _deteksi_device_gemini(image_bytes: bytes, mime_type: str) -> Optional[dict]:
    api_key = os.getenv("GEMINI_API_KEY", "").strip()
    if not api_key:
        return None

    try:
        from google import genai
        from google.genai import types

        daftar_model = ", ".join([m for m, _ in ALL_MODELS_SORTED])
        client = genai.Client(api_key=api_key)
        prompt = (
            "Kamu adalah sistem OCR untuk membaca screenshot halaman 'Mengenai' / 'About' pada pengaturan iPhone. "
            "Cari 'Nama Model' atau 'Model Name' iPhone (contoh: iPhone 13 Pro, iPhone 15 Pro Max, iPhone 11, dll). "
            f"Cocokkan dengan salah satu model valid berikut: [{daftar_model}]. "
            "Jika gambar bukan screenshot Mengenai/About iPhone atau modelnya di luar seri 11-17, isi model dengan null.\n"
            "Jawab HANYA dalam format JSON valid tanpa markdown:\n"
            '{"model": "iPhone 13 Pro", "confidence": 96.5, "catatan": "Nama Model terbaca iPhone 13 Pro pada halaman Mengenai."}'
        )

        response = client.models.generate_content(
            model="gemini-2.5-flash",
            contents=[
                types.Part.from_bytes(data=image_bytes, mime_type=mime_type),
                prompt,
            ],
            config=types.GenerateContentConfig(
                response_mime_type="application/json",
                temperature=0.0,
            ),
        )

        data = json.loads(response.text)
        raw_model = str(data.get("model") or "")
        seri, model = _cocokkan_model_iphone(raw_model)

        confidence = float(data.get("confidence", 94.0))
        confidence = max(50.0, min(99.5, round(confidence, 1)))
        catatan = str(data.get("catatan", "Analisis screenshot Mengenai/About selesai."))

        return {
            "seri": seri,
            "model": model,
            "confidence": confidence if model is not None else 0.0,
            "metode": "Gemini Vision OCR",
            "catatan": catatan if model is not None else "Model iPhone (Seri 11-17) tidak ditemukan pada screenshot.",
        }
    except Exception as e:
        print(f"[Vision Device] Gemini fallback ke OCR lokal: {e}")
        return None


def _deteksi_device_ocr_lokal(image_bytes: bytes) -> dict:
    engine = _get_ocr_engine()
    if engine is None:
        return {
            "seri": None,
            "model": None,
            "confidence": 0.0,
            "metode": "OCR Lokal (Belum Terpasang)",
            "catatan": "Library rapidocr-onnxruntime belum terpasang dan GEMINI_API_KEY tidak aktif.",
        }

    pil_img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
    img_np = np.array(pil_img)

    ocr_result, _ = engine(img_np)
    if not ocr_result:
        return {
            "seri": None,
            "model": None,
            "confidence": 0.0,
            "metode": "RapidOCR Lokal",
            "catatan": "Teks tidak terbaca dari screenshot. Pastikan gambar menampilkan layar Pengaturan > Umum > Mengenai.",
        }

    all_texts = [text for _, text, _ in ocr_result]
    full_text = " ".join(all_texts)

    for _, text, score in ocr_result:
        seri, model = _cocokkan_model_iphone(text)
        if seri and model:
            conf = max(78.0, min(98.5, round(float(score) * 100, 1)))
            return {
                "seri": seri,
                "model": model,
                "confidence": conf,
                "metode": "RapidOCR Lokal",
                "catatan": f"Terdeteksi {model} ({seri}) dari screenshot halaman Mengenai/About.",
            }

    seri, model = _cocokkan_model_iphone(full_text)
    if seri and model:
        return {
            "seri": seri,
            "model": model,
            "confidence": 86.0,
            "metode": "RapidOCR Lokal",
            "catatan": f"Terdeteksi {model} ({seri}) dari screenshot halaman Mengenai/About.",
        }

    return {
        "seri": None,
        "model": None,
        "confidence": 0.0,
        "metode": "RapidOCR Lokal",
        "catatan": "Tipe/Model iPhone (Seri 11 s/d 17) tidak terbaca pada screenshot. Pastikan kolom 'Nama Model' terlihat jelas.",
    }


def analyze_device_info_screenshot(image_bytes: bytes, mime_type: str = "image/jpeg") -> dict:
    gemini_res = _deteksi_device_gemini(image_bytes, mime_type)
    if gemini_res is not None:
        return gemini_res
    return _deteksi_device_ocr_lokal(image_bytes)