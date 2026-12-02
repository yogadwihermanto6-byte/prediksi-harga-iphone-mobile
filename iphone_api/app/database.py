import sqlite3
from datetime import datetime

DB_NAME = "prediksi_iphone.db"

def init_db():
    conn = sqlite3.connect(DB_NAME)
    cursor = conn.cursor()
    
    # Cek apakah tabel riwayat_prediksi masih versi lama (belum punya kolom 'model')
    cursor.execute("PRAGMA table_info(riwayat_prediksi)")
    columns = [col[1] for col in cursor.fetchall()]
    if columns and "model" not in columns:
        cursor.execute("DROP TABLE riwayat_prediksi")
        
    # Buat tabel riwayat_prediksi dengan struktur baru sesuai Excel
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS riwayat_prediksi (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            model TEXT,
            seri TEXT,
            storage TEXT,
            battery_health INTEGER,
            kondisi_fisik TEXT,
            kelengkapan TEXT,
            status_garansi TEXT,
            sisa_garansi INTEGER,
            harga_min REAL,
            estimasi_harga REAL,
            harga_max REAL,
            waktu TEXT
        )
    """)
    conn.commit()
    conn.close()

def simpan_riwayat(data: dict, hasil: dict):
    conn = sqlite3.connect(DB_NAME)
    cursor = conn.cursor()
    waktu_sekarang = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    cursor.execute("""
        INSERT INTO riwayat_prediksi (
            model, seri, storage, battery_health, kondisi_fisik,
            kelengkapan, status_garansi, sisa_garansi,
            harga_min, estimasi_harga, harga_max, waktu
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    """, (
        data['model'], data['seri'], data['storage'], data['battery_health'],
        data['kondisi_fisik'], data['kelengkapan'], data['status_garansi'], data['sisa_garansi'],
        hasil['harga_min'], hasil['estimasi_harga'], hasil['harga_max'], waktu_sekarang
    ))
    conn.commit()
    conn.close()

def ambil_riwayat():
    conn = sqlite3.connect(DB_NAME)
    conn.row_factory = sqlite3.Row
    cursor = conn.cursor()
    cursor.execute("SELECT * FROM riwayat_prediksi ORDER BY id DESC LIMIT 10")
    rows = [dict(row) for row in cursor.fetchall()]
    conn.close()
    return rows

def ambil_dataset_excel(model: str = None, limit: int = 15):
    conn = sqlite3.connect(DB_NAME)
    conn.row_factory = sqlite3.Row
    cursor = conn.cursor()
    try:
        if model:
            cursor.execute("SELECT * FROM dataset_iphone WHERE model = ? LIMIT ?", (model, limit))
        else:
            cursor.execute("SELECT * FROM dataset_iphone LIMIT ?", (limit,))
        rows = [dict(row) for row in cursor.fetchall()]
    except Exception:
        rows = []
    conn.close()
    return rows