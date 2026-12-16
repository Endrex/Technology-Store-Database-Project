# Yedek dosyalarinin adlari ve listesi. SQL komutlari backup_repository'de.
from datetime import datetime
from pathlib import Path

from config import BACKUP_DIR, DB_NAME
from repositories import backup_repository

BACKUP_FOLDER = Path(BACKUP_DIR)


def list_backups() -> list[dict]:
    """Yedek klasorundeki .bak dosyalari, en yenisi basta."""
    backups = []
    for file in BACKUP_FOLDER.glob("*.bak"):
        info = file.stat()
        backups.append({
            "DosyaAdi": file.name,
            "Tarih": datetime.fromtimestamp(info.st_mtime),
            "BoyutMB": round(info.st_size / 1024 / 1024, 2),
        })
    return sorted(backups, key=lambda backup: backup["Tarih"], reverse=True)


def create_backup(label: str = "") -> str:
    """Yedek alir ve dosya adini dondurur. Adi kullanici degil sunucu belirler."""
    BACKUP_FOLDER.mkdir(exist_ok=True)  # klasor yoksa olustur
    time = datetime.now().strftime("%Y%m%d_%H%M%S")
    filename = f"{DB_NAME}_{label}{time}.bak"
    backup_repository.backup_database(str(BACKUP_FOLDER / filename))
    return filename


def restore_backup(filename: str) -> str:
    """Once simdiki halin guvenlik yedegini alir, sonra secilen yedege doner."""
    safety_file = create_backup("guvenlik_")
    backup_repository.restore_database(str(BACKUP_FOLDER / filename))
    return safety_file
