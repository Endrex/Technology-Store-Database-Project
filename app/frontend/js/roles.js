// roles.js: Rol yetkileri (yalnızca Admin).
// Liste (GET /api/roles) ve bir rolün dört yetkisini güncelleme (PUT /api/roles/{id}).
// Admin satırı kilitli: backend de Admin rolünün değiştirilmesini 409 ile reddeder.

const message = document.getElementById("message");
const content = document.getElementById("content");
const tableBody = document.getElementById("role-rows");

function createRoleRow(role) {
  const row = document.createElement("tr");
  const isAdmin = role.RolAdi === "Admin";

  const nameCell = document.createElement("td");
  nameCell.textContent = role.RolAdi;
  row.appendChild(nameCell);

  // Her yetki için bir onay kutusu; Kaydet'te hepsi birlikte okunur
  const checkboxes = {};
  for (const [field, label] of PERMISSIONS) {
    const checkbox = document.createElement("input");
    checkbox.type = "checkbox";
    checkbox.checked = role[field];
    checkbox.disabled = isAdmin;
    checkbox.setAttribute("aria-label", role.RolAdi + " - " + label); // Ekran okuyucu için
    checkboxes[field] = checkbox;

    const cell = document.createElement("td");
    cell.appendChild(checkbox);
    row.appendChild(cell);
  }

  const saveButton = document.createElement("button");
  if (isAdmin) {
    saveButton.textContent = "Kilitli";
    saveButton.disabled = true;
    saveButton.title = "Admin rolünün yetkileri değiştirilemez.";
  } else {
    saveButton.textContent = "Kaydet";
    saveButton.addEventListener("click", () => saveRole(role, checkboxes));
  }
  const actionCell = document.createElement("td");
  actionCell.appendChild(saveButton);
  row.appendChild(actionCell);

  return row;
}

async function saveRole(role, checkboxes) {
  // Dört yetki de zorunlu (backend RoleUpdate şeması)
  const data = {};
  for (const [field] of PERMISSIONS) data[field] = checkboxes[field].checked;

  try {
    await apiRequest("/api/roles/" + role.RolID, { method: "PUT", json: data });
    showMessage(message, role.RolAdi + " rolünün yetkileri kaydedildi.", false);
  } catch (error) {
    showMessage(message, error.message, true);
  }
}

async function initRoles() {
  await loadLayout();
  // Admin değilse burada 403 gelir: "Bu işlem için yetkiniz yok."
  const roles = await apiRequest("/api/roles");
  for (const role of roles) tableBody.appendChild(createRoleRow(role));
  content.hidden = false;
}

initRoles().catch((error) => showMessage(message, error.message, true));
