from fastapi import Depends, FastAPI

from database import get_db

app = FastAPI(title="Technology Store API")


@app.get("/api/health", tags=["System"])
def health(connection=Depends(get_db)):
    """Uygulamanin ve veritabani baglantisinin calistigini gosterir."""
    cursor = connection.cursor()
    cursor.execute("SELECT DB_NAME()")
    database = cursor.fetchone()[0]
    return {"status": "ok", "database": database}
