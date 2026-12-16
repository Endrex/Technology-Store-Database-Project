import pyodbc
from fastapi import APIRouter, Depends, HTTPException

from dependencies import require_admin
from schemas.backups import BackupCreated, BackupOut, RestoreIn, RestoreResult
from services import backup_service

# Yedekleme yalnizca Admin icindir
router = APIRouter(
    prefix="/api/backups",
    tags=["Backups"],
    dependencies=[Depends(require_admin)],
)


@router.get("", response_model=list[BackupOut])
def list_backups():
    """Yedek dosyalarini listeler."""
    return backup_service.list_backups()


@router.post("", response_model=BackupCreated, status_code=201)
def create_backup():
    """Veritabaninin yedegini alir."""
    try:
        return {"DosyaAdi": backup_service.create_backup()}
    except pyodbc.Error:
        raise HTTPException(status_code=500, detail="Yedek alınamadı. Yedek klasörünün izinlerini kontrol edin.")


@router.post("/restore", response_model=RestoreResult)
def restore_backup(data: RestoreIn):
    """Secilen yedege doner. Yedekten sonra yapilan degisiklikler kaybolur."""
    # Yalnizca listedeki dosyalar kabul edilir; kullanici baska bir yol veremez
    filenames = [backup["DosyaAdi"] for backup in backup_service.list_backups()]
    if data.DosyaAdi not in filenames:
        raise HTTPException(status_code=404, detail="Yedek dosyası bulunamadı.")

    try:
        safety_file = backup_service.restore_backup(data.DosyaAdi)
    except pyodbc.Error:
        raise HTTPException(status_code=500, detail="Yedekten dönülemedi.")
    return {"Mesaj": "Yedekten dönüldü.", "GuvenlikYedegi": safety_file}
