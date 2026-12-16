from fastapi import Depends, FastAPI

from database import get_db
from routers import auth, brands, categories, products, roles, users

app = FastAPI(title="Technology Store API")

# Router'lari uygulamaya bagla
app.include_router(auth.router)
app.include_router(users.router)
app.include_router(roles.router)
app.include_router(categories.router)
app.include_router(brands.router)
app.include_router(products.router)


@app.get("/api/health", tags=["System"])
def health(connection=Depends(get_db)):
    """Uygulamanin ve veritabani baglantisinin calistigini gosterir."""
    cursor = connection.cursor()
    cursor.execute("SELECT DB_NAME()")
    database = cursor.fetchone()[0]
    return {"status": "ok", "database": database}
