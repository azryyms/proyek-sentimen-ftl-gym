from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import joblib

# Inisialisasi FastAPI
app = FastAPI(title="API Analisis Sentimen FTL Gym")

# Konfigurasi CORS agar Flutter Web (Chrome) diizinkan mengakses API
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Mengizinkan semua domain/origin
    allow_credentials=True,
    allow_methods=["*"],  # Mengizinkan semua method (GET, POST, dll)
    allow_headers=["*"],  # Mengizinkan semua header
)

# Load Model Naive Bayes dan Vectorizer yang sudah diexport dari Colab
model = joblib.load('model_naive_bayes_ftl.pkl')
vectorizer = joblib.load('vectorizer_ftl.pkl')

# Format data masuk (JSON) dari Flutter
class ReviewRequest(BaseModel):
    komentar: str

@app.post("/predict")
def predict_sentiment(data: ReviewRequest):
    # Ubah teks ulasan menggunakan vectorizer
    teks_vector = vectorizer.transform([data.komentar])
    
    # Lakukan prediksi sentimen dengan model Naive Bayes
    prediksi = model.predict(teks_vector)[0]
    
    return {
        "komentar": data.komentar,
        "sentimen": prediksi
    }

@app.get("/")
def root():
    return {"message": "API FastAPI FTL Gym Berjalan dengan Baik!"}