from typing import Optional
from pydantic import BaseModel, Field


class IphoneRequest(BaseModel):
    model: str = Field(min_length=3, max_length=50)
    seri: str = Field(min_length=3, max_length=30)
    storage: str = Field(min_length=2, max_length=20)
    battery_health: int = Field(ge=50, le=100)
    kondisi_fisik: str = Field(min_length=3, max_length=30)
    kelengkapan: str = Field(min_length=3, max_length=30)
    status_garansi: str = Field(min_length=3, max_length=40)
    sisa_garansi: int = Field(ge=0, le=24)


class IphoneResponse(BaseModel):
    harga_min: float
    estimasi_harga: float
    harga_max: float
    persentase_keberhasilan: float


class VisionConditionResponse(BaseModel):
    kondisi_fisik: str
    confidence: float
    metode: str
    catatan: str


class BatteryHealthVisionResponse(BaseModel):
    battery_health: Optional[int] = None
    confidence: float
    metode: str
    catatan: str


class DeviceInfoVisionResponse(BaseModel):
    seri: Optional[str] = None
    model: Optional[str] = None
    confidence: float
    metode: str
    catatan: str


class LoginRequest(BaseModel):
    username: str = Field(min_length=3, max_length=50)
    password: str = Field(min_length=3, max_length=100)


class RegisterRequest(BaseModel):
    nama_lengkap: str = Field(min_length=2, max_length=100)
    username: str = Field(min_length=3, max_length=50)
    password: str = Field(min_length=4, max_length=100)


class UpdateProfileRequest(BaseModel):
    username: str = Field(min_length=3, max_length=50)
    nama_lengkap: str = Field(min_length=2, max_length=100)
    new_password: Optional[str] = Field(default=None, max_length=100)
    foto_profil: Optional[str] = None


class AuthResponse(BaseModel):
    success: bool
    message: str
    username: str
    nama_lengkap: str
    foto_profil: Optional[str] = None