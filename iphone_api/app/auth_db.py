import hashlib
import hmac
import os
import secrets
from typing import Optional
import pymysql
from pymysql.cursors import DictCursor

MYSQL_HOST = os.getenv("MYSQL_HOST", "127.0.0.1")
MYSQL_PORT = int(os.getenv("MYSQL_PORT", "3306"))
MYSQL_USER = os.getenv("MYSQL_USER", "root")
MYSQL_PASSWORD = os.getenv("MYSQL_PASSWORD", "")
MYSQL_DB = os.getenv("MYSQL_DB", "db_prediksi_iphone")


def get_mysql_connection(use_db: bool = True):
    kwargs = {
        "host": MYSQL_HOST,
        "port": MYSQL_PORT,
        "user": MYSQL_USER,
        "password": MYSQL_PASSWORD,
        "charset": "utf8mb4",
        "cursorclass": DictCursor,
        "connect_timeout": 5,
    }
    if use_db:
        kwargs["database"] = MYSQL_DB
    return pymysql.connect(**kwargs)


def hash_password(password: str) -> str:
    salt = secrets.token_hex(16)
    dk = hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), salt.encode("utf-8"), 100_000)
    return f"pbkdf2${salt}${dk.hex()}"


def verify_password(plain_password: str, stored_password: str) -> bool:
    if not stored_password:
        return False

    if stored_password.startswith("pbkdf2$"):
        parts = stored_password.split("$")
        if len(parts) != 3:
            return False
        _, salt, expected_hex = parts
        dk = hashlib.pbkdf2_hmac("sha256", plain_password.encode("utf-8"), salt.encode("utf-8"), 100_000)
        return hmac.compare_digest(dk.hex(), expected_hex)

    if len(stored_password) == 64 and all(c in "0123456789abcdefABCDEF" for c in stored_password):
        sha_hex = hashlib.sha256(plain_password.encode("utf-8")).hexdigest()
        return hmac.compare_digest(sha_hex.lower(), stored_password.lower())

    return hmac.compare_digest(plain_password, stored_password)


def init_mysql_auth():
    try:
        conn = get_mysql_connection(use_db=False)
        with conn.cursor() as cur:
            cur.execute(f"CREATE DATABASE IF NOT EXISTS `{MYSQL_DB}`")
            cur.execute(f"USE `{MYSQL_DB}`")
            cur.execute(
                """
                CREATE TABLE IF NOT EXISTS users (
                    id INT AUTO_INCREMENT PRIMARY KEY,
                    nama_lengkap VARCHAR(100) NOT NULL,
                    username VARCHAR(50) NOT NULL UNIQUE,
                    password VARCHAR(255) NOT NULL,
                    foto_profil LONGTEXT NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                )
                """
            )

            # Tambahkan kolom foto_profil otomatis jika tabel sudah dibuat sebelumnya
            cur.execute("SHOW COLUMNS FROM users LIKE 'foto_profil'")
            if not cur.fetchone():
                cur.execute("ALTER TABLE users ADD COLUMN foto_profil LONGTEXT NULL AFTER password")

            cur.execute("SELECT COUNT(*) AS total FROM users")
            if cur.fetchone()["total"] == 0:
                cur.execute(
                    "INSERT INTO users (nama_lengkap, username, password) VALUES (%s, %s, %s)",
                    ("Administrator", "admin", hash_password("admin123")),
                )
        conn.commit()
        conn.close()
        print(f"[Auth MySQL] Terhubung ke database '{MYSQL_DB}' (phpMyAdmin).")
    except Exception as e:
        print(f"[Auth MySQL] Peringatan: Belum terhubung ke MySQL ({e}). Pastikan XAMPP MySQL sudah aktif.")


def authenticate_user(username: str, password: str) -> Optional[dict]:
    conn = get_mysql_connection(use_db=True)
    try:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT id, nama_lengkap, username, password, foto_profil FROM users WHERE username = %s LIMIT 1",
                (username.strip(),),
            )
            user = cur.fetchone()
            if not user:
                return None
            if not verify_password(password, user["password"]):
                return None
            return {
                "id": user["id"],
                "nama_lengkap": user["nama_lengkap"],
                "username": user["username"],
                "foto_profil": user.get("foto_profil"),
            }
    finally:
        conn.close()


def register_user(nama_lengkap: str, username: str, password: str) -> dict:
    clean_username = username.strip()
    clean_name = nama_lengkap.strip()
    hashed = hash_password(password)

    conn = get_mysql_connection(use_db=True)
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT id FROM users WHERE username = %s LIMIT 1", (clean_username,))
            if cur.fetchone():
                raise ValueError("Username sudah terdaftar. Silakan gunakan username lain.")

            cur.execute(
                "INSERT INTO users (nama_lengkap, username, password) VALUES (%s, %s, %s)",
                (clean_name, clean_username, hashed),
            )
            new_id = cur.lastrowid
        conn.commit()
        return {
            "id": new_id,
            "nama_lengkap": clean_name,
            "username": clean_username,
            "foto_profil": None,
        }
    finally:
        conn.close()


def update_user_profile(
    username: str,
    nama_lengkap: str,
    new_password: Optional[str] = None,
    foto_profil: Optional[str] = None,
) -> dict:
    clean_username = username.strip()
    clean_name = nama_lengkap.strip()

    conn = get_mysql_connection(use_db=True)
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT id, foto_profil FROM users WHERE username = %s LIMIT 1", (clean_username,))
            existing = cur.fetchone()
            if not existing:
                raise ValueError("Akun tidak ditemukan di database.")

            # Jika foto_profil == "" artinya hapus foto; jika None pertahankan foto lama
            if foto_profil is None:
                final_photo = existing.get("foto_profil")
            elif foto_profil == "":
                final_photo = None
            else:
                final_photo = foto_profil

            if new_password and len(new_password.strip()) > 0:
                hashed = hash_password(new_password)
                cur.execute(
                    "UPDATE users SET nama_lengkap = %s, password = %s, foto_profil = %s WHERE username = %s",
                    (clean_name, hashed, final_photo, clean_username),
                )
            else:
                cur.execute(
                    "UPDATE users SET nama_lengkap = %s, foto_profil = %s WHERE username = %s",
                    (clean_name, final_photo, clean_username),
                )
        conn.commit()
        return {
            "id": existing["id"],
            "nama_lengkap": clean_name,
            "username": clean_username,
            "foto_profil": final_photo,
        }
    finally:
        conn.close()