import pickle
from collections import Counter
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import accuracy_score, classification_report
from sklearn.model_selection import StratifiedKFold, cross_val_predict

# Mendukung nama folder 'training/foto ip' maupun 'training/foto_ip'
CANDIDATE_DIRS = [
    Path("training/foto ip"),
    Path("training/foto_ip"),
]
MODEL_OUTPUT_PATH = Path("models/kondisi_fisik_rf.pkl")
VALID_EXTS = {".jpg", ".jpeg", ".png", ".webp"}


def normalisasi_label_folder(folder_name: str):
    text = folder_name.strip().lower()
    if "-" in text:
        text = text.split("-", 1)[1].strip()
    if "seperti baru" in text or "mint" in text or "mulus" in text:
        return "Seperti Baru"
    if "cukup" in text:
        return "Cukup Bagus"
    if "lecet" in text or "retak" in text or "rusak" in text:
        return "Lecet"
    if "bagus" in text:
        return "Bagus"
    return None


def extract_cv_features_from_bgr(img_bgr: np.ndarray) -> np.ndarray:
    img = cv2.resize(img_bgr, (256, 256))
    h, w = img.shape[:2]
    crop = img[int(h * 0.12):int(h * 0.88), int(w * 0.12):int(w * 0.88)]

    gray = cv2.cvtColor(crop, cv2.COLOR_BGR2GRAY)
    blurred = cv2.GaussianBlur(gray, (5, 5), 0)

    # Fitur tepi, ketajaman, dan anomali goresan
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

    # Fitur gradien Sobel
    gx = cv2.Sobel(gray, cv2.CV_64F, 1, 0, ksize=3)
    gy = cv2.Sobel(gray, cv2.CV_64F, 0, 1, ksize=3)
    mag = np.sqrt(gx ** 2 + gy ** 2)

    # Histogram warna HSV (ternormalisasi)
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


def augment_bgr(img_bgr: np.ndarray) -> list[np.ndarray]:
    # Perbanyak variasi data latih (asli, flip horizontal, terang, redup)
    return [
        img_bgr,
        cv2.flip(img_bgr, 1),
        cv2.convertScaleAbs(img_bgr, alpha=1.1, beta=10),
        cv2.convertScaleAbs(img_bgr, alpha=0.9, beta=-10),
    ]


def main():
    dataset_dir = next((p for p in CANDIDATE_DIRS if p.exists()), None)
    if dataset_dir is None:
        raise FileNotFoundError(
            "Folder dataset foto tidak ditemukan. Ekstrak 'foto ip.zip' ke dalam folder 'iphone_api/training/'."
        )

    print(f"1. Membaca foto dari: {dataset_dir}")
    raw_images = []
    raw_labels = []

    for img_path in sorted(dataset_dir.rglob("*")):
        if not img_path.is_file() or img_path.suffix.lower() not in VALID_EXTS:
            continue
        label = normalisasi_label_folder(img_path.parent.name)
        if label is None:
            continue
        try:
            pil_img = Image.open(img_path).convert("RGB")
            img_bgr = cv2.cvtColor(np.array(pil_img), cv2.COLOR_RGB2BGR)
            raw_images.append(img_bgr)
            raw_labels.append(label)
        except Exception as e:
            print(f"   [Skip] Gagal baca {img_path.name}: {e}")

    if len(raw_images) < 10:
        raise ValueError(f"Jumlah foto terlalu sedikit ({len(raw_images)} foto).")

    dist = Counter(raw_labels)
    print(f"   -> Total foto valid: {len(raw_images)} foto")
    for k, v in sorted(dist.items()):
        print(f"      - {k:15s}: {v} foto")

    missing_classes = [c for c in ["Seperti Baru", "Bagus", "Cukup Bagus", "Lecet"] if c not in dist]
    if missing_classes:
        print(f"   [Catatan] Kategori yang belum memiliki foto: {', '.join(missing_classes)}")

    # Evaluasi jujur dengan Stratified K-Fold pada gambar asli (tanpa data leakage)
    print("\n2. Mengevaluasi model dengan Cross-Validation...")
    X_orig = np.array([extract_cv_features_from_bgr(im) for im in raw_images])
    y_orig = np.array(raw_labels)
    min_count = min(dist.values())
    if min_count >= 2:
        n_splits = min(5, min_count)
        skf = StratifiedKFold(n_splits=n_splits, shuffle=True, random_state=42)
        eval_clf = RandomForestClassifier(
            n_estimators=250,
            class_weight="balanced",
            random_state=42,
        )
        y_pred = cross_val_predict(eval_clf, X_orig, y_orig, cv=skf)
        print(f"   -> Akurasi ({n_splits}-Fold CV): {accuracy_score(y_orig, y_pred) * 100:.2f}%")
        print(classification_report(y_orig, y_pred, zero_division=0))
    else:
        print("   -> Skip CV karena ada kelas dengan kurang dari 2 foto.")

    # Training model final dengan augmentasi 4x agar lebih tahan perubahan sudut/cahaya
    print("3. Melatih model final dengan augmentasi data (4x variasi per foto)...")
    X_aug, y_aug = [], []
    for im, lbl in zip(raw_images, raw_labels):
        for var in augment_bgr(im):
            X_aug.append(extract_cv_features_from_bgr(var))
            y_aug.append(lbl)

    final_clf = RandomForestClassifier(
        n_estimators=300,
        class_weight="balanced",
        random_state=42,
    )
    final_clf.fit(np.array(X_aug), np.array(y_aug))

    MODEL_OUTPUT_PATH.parent.mkdir(exist_ok=True)
    bundle = {
        "model": final_clf,
        "classes": list(final_clf.classes_),
        "train_counts": dict(dist),
        "augmented_samples": len(X_aug),
    }
    with MODEL_OUTPUT_PATH.open("wb") as f:
        pickle.dump(bundle, f)

    print(f"4. Selesai! Model foto tersimpan di: {MODEL_OUTPUT_PATH}")
    print(f"   Kelas yang dikenali: {bundle['classes']} (total {len(X_aug)} sampel teraugmentasi)")


if __name__ == "__main__":
    main()