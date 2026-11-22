from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import joblib

app = FastAPI(title="API Analisis Sentimen FTL Gym")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

model = joblib.load('model_naive_bayes_ftl.pkl')
vectorizer = joblib.load('vectorizer_ftl.pkl')

class ReviewRequest(BaseModel):
    komentar: str

@app.post("/predict")
def predict_sentiment(data: ReviewRequest):
    teks_vector = vectorizer.transform([data.komentar])
    prediksi = model.predict(teks_vector)[0]

    akurasi = None
    if hasattr(model, "predict_proba"):
        proba = model.predict_proba(teks_vector)[0]
        akurasi = round(float(max(proba)) * 100, 1)

    return {
        "komentar": data.komentar,
        "sentimen": prediksi,
        "akurasi": akurasi
    }

@app.get("/")
def root():
    return {"message": "API FastAPI FTL Gym Berjalan dengan Baik!"}