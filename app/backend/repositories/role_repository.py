# Rol tablosuna giden SQL sorgulari.

def list_roles(connection):
    """Tum rolleri yetkileriyle getirir."""
    cursor = connection.cursor()
    cursor.execute(
        """
        SELECT RolID, RolAdi, OkumaYetkisi, EklemeYetkisi, GuncellemeYetkisi, SilmeYetkisi
        FROM dbo.Rol
        ORDER BY RolID
        """
    )
    return cursor.fetchall()


def get_role_by_id(connection, role_id: int):
    """RolID'ye gore tek rolu getirir. Yoksa None."""
    cursor = connection.cursor()
    cursor.execute(
        """
        SELECT RolID, RolAdi, OkumaYetkisi, EklemeYetkisi, GuncellemeYetkisi, SilmeYetkisi
        FROM dbo.Rol
        WHERE RolID = ?
        """,
        role_id,
    )
    return cursor.fetchone()


def update_role(connection, role_id: int, can_read: bool, can_insert: bool,
                can_update: bool, can_delete: bool):
    """Rolun dort yetkisini gunceller. commit'i cagiran yapar."""
    cursor = connection.cursor()
    cursor.execute(
        """
        UPDATE dbo.Rol
        SET OkumaYetkisi = ?, EklemeYetkisi = ?, GuncellemeYetkisi = ?, SilmeYetkisi = ?
        WHERE RolID = ?
        """,
        can_read, can_insert, can_update, can_delete, role_id,
    )
