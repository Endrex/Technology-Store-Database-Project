from pathlib import Path  # Dosya yollarini isletim sisteminden bagimsiz kurmak icin

from fastapi import Depends, FastAPI
from fastapi.staticfiles import StaticFiles  # Klasordeki HTML/CSS/JS dosyalarini sunar

from database import get_db
from routers import auth, backups, brands, campaigns, categories, customers, deleted, import_export, products, reports, roles, sales, users

app = FastAPI(title="Technology Store API")

# Router'lari uygulamaya bagla
app.include_router(auth.router)
app.include_router(users.router)
app.include_router(roles.router)
app.include_router(categories.router)
app.include_router(brands.router)
app.include_router(products.router)
app.include_router(customers.router)
app.include_router(campaigns.router)
app.include_router(deleted.router)
app.include_router(sales.router)
app.include_router(reports.router)
app.include_router(import_export.router)
app.include_router(backups.router)


@app.get("/api/health", tags=["System"])
def health(connection=Depends(get_db)):
    """Uygulamanin ve veritabani baglantisinin calistigini gosterir."""
    cursor = connection.cursor()
    cursor.execute("SELECT DB_NAME()")
    database = cursor.fetchone()[0]
    return {"status": "ok", "database": database}


@app.middleware("http")
async def no_cache(request, call_next):
    """Tarayici, sakladigi dosyayi kullanmadan once degisip degismedigini sorsun.
    Yoksa guncellemeden sonra eski CSS/JS gorunebilir."""
    response = await call_next(request)
    response.headers["Cache-Control"] = "no-cache"
    if request.url.path == "/home.html":  # Ana sayfa acilinca tarayicidaki eski kopyalari sildir
        response.headers["Clear-Site-Data"] = '"cache"'
    return response


# On yuz dosyalarini sun: http://127.0.0.1:8000/
# API yollarindan SONRA gelmeli; yoksa "/" her istegi yakalar ve /api/... calismaz.
FRONTEND_DIR = Path(__file__).resolve().parents[1] / "frontend"  # main.py -> app/ -> app/frontend
app.mount("/", StaticFiles(directory=FRONTEND_DIR, html=True), name="frontend")  # html=True: "/" acilinca index.html gelir
