// users.js: Kullanıcı yönetimi (yalnızca Admin).
// Liste (GET /api/users), ekleme (POST), ad/rol/aktiflik düzenleme (PUT /api/users/{id})
// ve şifre sıfırlama (PUT /api/users/{id}/password).
// Kullanıcı silme yok; pasifleştirme var (Aktif: false).

const message = document.getElementById("message");
const content = document.getElementById("content");
const tableBody = document.getElementById("user-rows");
const createForm = document.getElementById("create-form");
const editDialog = document.getElementById("edit-dialog");
const dialogMessage = document.getElementById("dialog-message");
const editForm = document.getElementById("edit-form");
const passwordForm = document.getElementById("password-form");

let editingUser = null; // Düzenleme penceresinde açık olan kullanıcı

// Rol listesini bir <select> kutusuna seçenek olarak ekler (roller GET /api/roles'tan gelir)
function fillRoleSelect(select, roles) {
  for (const role of roles) {
    const option = document.createElement("option");
    option.value = role.RolID;
    option.textContent = role.RolAdi;
    select.appendChild(option);
  }
}

// Tablo satırına bir hücre ekler; metin textContent ile yazılır (innerHTML yok)
function addCell(row, text) {
  const cell = document.createElement("td");
  cell.textContent = text;
  row.appendChild(cell);
  return cell;
}

async function loadUsers() {
  const users = await apiRequest("/api/users");
  tableBody.replaceChildren(); // Eski satırları temizle

  for (const user of users) {
    const row = document.createElement("tr");
    if (!user.Aktif) row.className = "inactive";

    addCell(row, user.KullaniciAdi);
    addCell(row, user.AdSoyad);
    addCell(row, user.RolAdi);
    addCell(row, user.Aktif ? "Aktif" : "Pasif");
    addCell(row, new Date(user.OlusturmaTarihi).toLocaleDateString("tr-TR"));

    const editButton = document.createElement("button");
    editButton.textContent = "Düzenle";
    editButton.addEventListener("click", () => openEditDialog(user));
    addCell(row, "").appendChild(editButton);

    tableBody.appendChild(row);
  }
}

// ---------- Ekleme ----------
createForm.addEventListener("submit", async (event) => {
  event.preventDefault();

  // Backend'in istediği alanlar; fazlası gönderilirse 422 döner
  const data = {
    KullaniciAdi: createForm.KullaniciAdi.value.trim(),
    AdSoyad: createForm.AdSoyad.value.trim(),
    RolID: Number(createForm.RolID.value),
    password: createForm.password.value,
  };

  if (!data.KullaniciAdi || !data.AdSoyad || !data.RolID || !data.password) {
    showMessage(message, "Tüm alanları doldurun.", true);
    return;
  }
  if (data.password.length < 8) {
    showMessage(message, "Şifre en az 8 karakter olmalı.", true);
    return;
  }

  try {
    await apiRequest("/api/users", { method: "POST", json: data });
    createForm.reset();
    showMessage(message, data.KullaniciAdi + " kullanıcısı eklendi.", false);
    await loadUsers();
  } catch (error) {
    showMessage(message, error.message, true); // ör. 409 "Bu kullanıcı adı zaten kayıtlı."
  }
});

// ---------- Düzenleme penceresi ----------
function openEditDialog(user) {
  editingUser = user;
  document.getElementById("edit-title").textContent = "Düzenle: " + user.KullaniciAdi; // Kullanıcı adı değiştirilemez, sadece gösterilir
  editForm.AdSoyad.value = user.AdSoyad;
  editForm.RolID.value = user.RolID;
  editForm.Aktif.checked = user.Aktif;
  passwordForm.reset();
  dialogMessage.hidden = true;
  editDialog.showModal(); // Pencereyi aç, arka planı kilitle
}

document.getElementById("cancel-edit").addEventListener("click", () => editDialog.close());

editForm.addEventListener("submit", async (event) => {
  event.preventDefault();

  // Üç alan da zorunlu (backend UserUpdate şeması)
  const data = {
    AdSoyad: editForm.AdSoyad.value.trim(),
    RolID: Number(editForm.RolID.value),
    Aktif: editForm.Aktif.checked,
  };

  if (!data.AdSoyad) {
    showMessage(dialogMessage, "Ad Soyad boş bırakılamaz.", true);
    return;
  }

  try {
    await apiRequest("/api/users/" + editingUser.KullaniciID, { method: "PUT", json: data });
    editDialog.close();
    showMessage(message, editingUser.KullaniciAdi + " güncellendi.", false);
    await loadUsers();
  } catch (error) {
    // ör. 409 "Son aktif Admin pasifleştirilemez veya rolü değiştirilemez."
    showMessage(dialogMessage, error.message, true);
  }
});

passwordForm.addEventListener("submit", async (event) => {
  event.preventDefault();

  const password = passwordForm.password.value;
  if (password.length < 8) {
    showMessage(dialogMessage, "Şifre en az 8 karakter olmalı.", true);
    return;
  }

  try {
    // Başarılı cevap 204 (gövde yok); apiRequest null döndürür
    await apiRequest("/api/users/" + editingUser.KullaniciID + "/password", {
      method: "PUT",
      json: { password },
    });
    editDialog.close();
    showMessage(message, editingUser.KullaniciAdi + " kullanıcısının şifresi sıfırlandı.", false);
  } catch (error) {
    showMessage(dialogMessage, error.message, true);
  }
});

// ---------- Sayfa açılışı ----------
async function initUsers() {
  await loadLayout();
  // Admin değilse burada 403 gelir: "Bu işlem için yetkiniz yok." (asıl kontrol backend'de)
  const roles = await apiRequest("/api/roles");
  fillRoleSelect(createForm.RolID, roles);
  fillRoleSelect(editForm.RolID, roles);
  await loadUsers();
  content.hidden = false;
}

initUsers().catch((error) => showMessage(message, error.message, true));
