import pickle
from pathlib import Path
import pandas as pd

MODEL_PATH = Path('models/iphone_xgb.pkl')

with MODEL_PATH.open('rb') as f:
    model = pickle.load(f)


def parse_storage_gb(storage_str: str) -> int:
    text = str(storage_str).strip().upper()
    if 'TB' in text:
        return int(float(text.replace('TB', '').strip()) * 1024)
    return int(float(text.replace('GB', '').strip()))


def bulatkan_50rb(nilai: float) -> float:
    return float(round(nilai / 50000) * 50000)


def hitung_persentase_keberhasilan(data: dict, harga_min: float, estimasi: float, harga_max: float) -> float:
    skor = 86.0

    bh = data['battery_health']
    if bh >= 85:
        skor += 4.5
    elif bh >= 78:
        skor += 2.5
    elif bh < 71:
        skor -= 5.0

    kondisi_map = {
        'Seperti Baru': 4.0,
        'Bagus': 3.0,
        'Cukup Bagus': 1.5,
        'Lecet': -1.0
    }
    skor += kondisi_map.get(data['kondisi_fisik'], 0.0)

    if data['kelengkapan'] == 'Fullset':
        skor += 2.5
    else:
        skor -= 1.0

    if 'Resmi Indonesia' in data['status_garansi']:
        skor += 1.5

    skor_akhir = max(75.0, min(98.5, skor))
    return round(skor_akhir, 1)


def predict_price(data: dict) -> dict:
    input_df = pd.DataFrame([{
        'Model': data['model'],
        'Seri': data['seri'],
        'Kondisi Fisik': data['kondisi_fisik'],
        'Kelengkapan': data['kelengkapan'],
        'Status Garansi': data['status_garansi'],
        'Storage_GB': parse_storage_gb(data['storage']),
        'Battery Health (%)': data['battery_health'],
        'Sisa_Garansi_Bln': data['sisa_garansi'],
    }])

    preds = model.predict(input_df)[0]

    harga_min = bulatkan_50rb(preds[0])
    estimasi_harga = bulatkan_50rb(preds[1])
    harga_max = bulatkan_50rb(preds[2])

    # Jaga konsistensi urutan harga (Min <= Estimasi <= Max)
    if harga_min > estimasi_harga:
        harga_min = estimasi_harga
    if harga_max < estimasi_harga:
        harga_max = estimasi_harga

    persentase = hitung_persentase_keberhasilan(data, harga_min, estimasi_harga, harga_max)

    return {
        'harga_min': harga_min,
        'estimasi_harga': estimasi_harga,
        'harga_max': harga_max,
        'persentase_keberhasilan': persentase
    }