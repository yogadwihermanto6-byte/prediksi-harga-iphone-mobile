import pickle
import sqlite3
from pathlib import Path
import numpy as np
import pandas as pd
from sklearn.pipeline import Pipeline
from sklearn.compose import ColumnTransformer
from sklearn.preprocessing import OneHotEncoder
from sklearn.multioutput import MultiOutputRegressor
from sklearn.metrics import mean_absolute_error, mean_absolute_percentage_error, r2_score
from xgboost import XGBRegressor

TRAIN_EXCEL_PATH = Path('training/iphone_data_80_persen.xlsx')
TEST_EXCEL_PATH = Path('training/iphone_data_20_persen.xlsx')


def parse_storage_gb(value) -> int:
    text = str(value).strip().upper()
    if 'TB' in text:
        return int(float(text.replace('TB', '').strip()) * 1024)
    return int(float(text.replace('GB', '').strip()))


def siapkan_dataframe(df: pd.DataFrame) -> pd.DataFrame:
    data = df.copy()
    if 'Sisa_Garansi_Bln' not in data.columns:
        data['Sisa_Garansi_Bln'] = (
            pd.to_numeric(data['Sisa Garansi (bln)'].replace('-', 0), errors='coerce')
            .fillna(0)
            .astype(int)
        )
    else:
        data['Sisa_Garansi_Bln'] = (
            pd.to_numeric(data['Sisa_Garansi_Bln'], errors='coerce')
            .fillna(0)
            .astype(int)
        )

    if 'Storage_GB' not in data.columns:
        data['Storage_GB'] = data['Storage'].apply(parse_storage_gb)
    else:
        data['Storage_GB'] = pd.to_numeric(data['Storage_GB'], errors='coerce').astype(int)

    return data


print("1. Membaca dataset 80% (Training) dan 20% (Testing)...")
df_train = siapkan_dataframe(pd.read_excel(TRAIN_EXCEL_PATH))
df_test = siapkan_dataframe(pd.read_excel(TEST_EXCEL_PATH))

cat_features = ['Model', 'Seri', 'Kondisi Fisik', 'Kelengkapan', 'Status Garansi']
num_features = ['Storage_GB', 'Battery Health (%)', 'Sisa_Garansi_Bln']
features = cat_features + num_features
targets = ['Harga Min (Rp)', 'Estimasi Harga (Rp)', 'Harga Max (Rp)']

X_train, y_train = df_train[features], df_train[targets]
X_test, y_test = df_test[features], df_test[targets]

preprocessor = ColumnTransformer(
    transformers=[
        ('cat', OneHotEncoder(handle_unknown='ignore'), cat_features),
        ('num', 'passthrough', num_features),
    ]
)

# Menggunakan hyperparameter optimal dari Colab + MultiOutputRegressor untuk 3 target harga
pipeline = Pipeline([
    ('preprocessor', preprocessor),
    ('model', MultiOutputRegressor(
        XGBRegressor(
            n_estimators=300,
            learning_rate=0.05,
            max_depth=6,
            subsample=0.8,
            colsample_bytree=0.8,
            objective='reg:squarederror',
            random_state=42,
        )
    )),
])

print(f"2. Melatih model XGBoost dengan {len(df_train)} data (80%)...")
pipeline.fit(X_train, y_train)

print(f"\n3. Evaluasi akurasi pada {len(df_test)} data uji (20%) yang belum pernah dilihat model:")
preds = pipeline.predict(X_test)
for idx, target_name in enumerate(targets):
    y_true = y_test.iloc[:, idx].values
    y_pred = preds[:, idx]
    mae = mean_absolute_error(y_true, y_pred)
    rmse = float(np.sqrt(np.mean((y_true - y_pred) ** 2)))
    mape = mean_absolute_percentage_error(y_true, y_pred) * 100
    r2 = r2_score(y_true, y_pred)
    print(f"   - {target_name:22s} | MAE: Rp {mae:10,.0f} | RMSE: Rp {rmse:10,.0f} | MAPE: {mape:.2f}% | R2: {r2:.4f}")

# Simpan model hasil training 80% ke models/iphone_xgb.pkl
Path('models').mkdir(exist_ok=True)
with open('models/iphone_xgb.pkl', 'wb') as f:
    pickle.dump(pipeline, f)
print("\n4. Model berhasil disimpan di models/iphone_xgb.pkl")

# Simpan data proyek (80% = 1.600 baris) ke SQLite agar data uji 20% tetap terpisah bersih
print("5. Menyalin data proyek (80%) ke Database SQLite (prediksi_iphone.db)...")
conn = sqlite3.connect('prediksi_iphone.db')
df_db = df_train[[
    'No', 'Model', 'Seri', 'Storage', 'Battery Health (%)',
    'Kondisi Fisik', 'Kelengkapan', 'Status Garansi', 'Sisa_Garansi_Bln',
    'Harga Min (Rp)', 'Estimasi Harga (Rp)', 'Harga Max (Rp)'
]].rename(columns={
    'No': 'no',
    'Model': 'model',
    'Seri': 'seri',
    'Storage': 'storage',
    'Battery Health (%)': 'battery_health',
    'Kondisi Fisik': 'kondisi_fisik',
    'Kelengkapan': 'kelengkapan',
    'Status Garansi': 'status_garansi',
    'Sisa_Garansi_Bln': 'sisa_garansi',
    'Harga Min (Rp)': 'harga_min',
    'Estimasi Harga (Rp)': 'estimasi_harga',
    'Harga Max (Rp)': 'harga_max',
})
df_db.to_sql('dataset_iphone', conn, if_exists='replace', index=False)
conn.close()
print("Selesai! Model XGBoost baru dan Database SQLite siap digunakan.")