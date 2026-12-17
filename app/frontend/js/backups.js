// backups.js: Yedek alma, yedek listesi ve yedekten dönme (yalnızca Admin).
// Uçlar: GET /api/backups, POST /api/backups
//        POST /api/backups/restore   gövde: { DosyaAdi }

const message = document.getElementById("message");
const content = document.getElementById("content");
const tableBody = document.getElementById("backup-rows");

// İşlem sürerken sayfadaki bütün butonları kilitler; ikinci kez basılmasın
function setBusy(busy) {
  for (const button of content.querySelectorAll("button")) button.disabled = busy;
}

async function loadBackups() {
  const backups = await apiRequest("/api/backups");
  resetPage(tableBody); // Yeni yedek en üstte: hep 1. sayfadan başla
  showPagedRows(tableBody, backups, createBackupRow, "Henüz yedek yok.", 4); // 10'arlı sayfalar (layout.js)
}

function createBackupRow(backup) {
  const row = document.createElement("tr");
  addCell(row, backup.DosyaAdi);
  addCell(row, formatDateTime(backup.Tarih));
  addCell(row, backup.BoyutMB + " MB");
  addButton(addCell(row, ""), "Yedekten Dön", () => restoreBackup(backup), "danger");
  return row;
}

async function createBackup() {
  setBusy(true);
  try {
    const backup = await apiRequest("/api/backups", { method: "POST" });
    await loadBackups();
    showMessage(message, "Yedek alındı: " + backup.DosyaAdi, false);
  } catch (error) {
    showMessage(message, error.message, true);
  } finally {
    setBusy(false);
  }
}

async function restoreBackup(backup) {
  const question = formatDateTime(backup.Tarih) + " tarihli yedeğe dönülsün mü?\n" +
    "Bu tarihten sonra yapılan bütün değişiklikler geri alınacak.";
  if (!confirm(question)) return;

  setBusy(true);
  showMessage(message, "Yedekten dönülüyor, lütfen bekleyin...", false);
  try {
    const result = await apiRequest("/api/backups/restore", { method: "POST", json: { DosyaAdi: backup.DosyaAdi } });
    await loadBackups(); // Yeni güvenlik yedeği de listede görünsün
    showMessage(message, result.Mesaj + " Güvenlik yedeği: " + result.GuvenlikYedegi, false);
  } catch (error) {
    showMessage(message, error.message, true);
  } finally {
    setBusy(false);
  }
}

document.getElementById("create-backup").addEventListener("click", createBackup);

async function initBackups() {
  await loadLayout();
  await loadBackups(); // Admin değilse burada 403 gelir: "Bu işlem için yetkiniz yok."
  content.hidden = false;
}

initBackups().catch((error) => showMessage(message, error.message, true));
