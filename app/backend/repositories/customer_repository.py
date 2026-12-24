# Musteri ve MusteriTelefon tablolarina giden SQL sorgulari.

def search_customers(connection, first_name: str | None, last_name: str | None):
    """Musterileri usp_MusteriAra procedure'u ile arar. None olan parametre filtrelenmez."""
    cursor = connection.cursor()
    cursor.execute("EXEC dbo.usp_MusteriAra @Ad = ?, @Soyad = ?", first_name, last_name)
    return cursor.fetchall()


def get_customer_by_id(connection, customer_id: int):
    """MusteriID'ye gore tek musteriyi getirir (telefonlar haric). Yoksa None."""
    cursor = connection.cursor()
    cursor.execute(
        """
        SELECT MusteriID, Ad, Soyad, Email, Il, Ilce, KayitTarihi
        FROM dbo.Musteri
        WHERE MusteriID = ?
        """,
        customer_id,
    )
    return cursor.fetchone()


def get_customer_by_email(connection, email: str):
    """E-postaya gore musteri getirir (ayni e-posta var mi kontrolu icin). Yoksa None."""
    cursor = connection.cursor()
    cursor.execute("SELECT MusteriID FROM dbo.Musteri WHERE Email = ?", email)
    return cursor.fetchone()


def create_customer(connection, first_name: str, last_name: str, email: str | None,
                    city: str, district: str) -> int:
    """Yeni musteri ekler, yeni MusteriID'yi dondurur."""
    cursor = connection.cursor()
    cursor.execute(
        """
        INSERT INTO dbo.Musteri (Ad, Soyad, Email, Il, Ilce)
        OUTPUT INSERTED.MusteriID
        VALUES (?, ?, ?, ?, ?)
        """,
        first_name, last_name, email, city, district,
    )
    return cursor.fetchone()[0]


def update_customer(connection, customer_id: int, first_name: str, last_name: str,
                    email: str | None, city: str, district: str):
    """Musterinin bilgilerini gunceller (telefonlar haric)."""
    cursor = connection.cursor()
    cursor.execute(
        """
        UPDATE dbo.Musteri
        SET Ad = ?, Soyad = ?, Email = ?, Il = ?, Ilce = ?
        WHERE MusteriID = ?
        """,
        first_name, last_name, email, city, district, customer_id,
    )


def count_sales(connection, customer_id: int) -> int:
    """Bu musterinin kac satisi var?"""
    cursor = connection.cursor()
    cursor.execute("SELECT COUNT(*) FROM dbo.Satis WHERE MusteriID = ?", customer_id)
    return cursor.fetchone()[0]


def delete_customer(connection, customer_id: int):
    """Musteriyi siler. Arsive yazma isini trg_Musteri_Sil trigger'i yapar."""
    cursor = connection.cursor()
    cursor.execute("DELETE FROM dbo.Musteri WHERE MusteriID = ?", customer_id)


# Telefonlar (MusteriTelefon tablosu)

def list_phones(connection, customer_id: int) -> list[str]:
    """Musterinin telefonlarini liste olarak getirir."""
    cursor = connection.cursor()
    cursor.execute("SELECT Telefon FROM dbo.MusteriTelefon WHERE MusteriID = ?", customer_id)
    return [row.Telefon for row in cursor.fetchall()]


def get_phone_owner(connection, phone: str):
    """Bu telefon hangi musteride kayitli? Kimsede yoksa None."""
    cursor = connection.cursor()
    cursor.execute("SELECT MusteriID FROM dbo.MusteriTelefon WHERE Telefon = ?", phone)
    return cursor.fetchone()


def replace_phones(connection, customer_id: int, phones: list[str]):
    """Musterinin eski telefonlarini siler, yeni listeyi yazar."""
    cursor = connection.cursor()
    cursor.execute("DELETE FROM dbo.MusteriTelefon WHERE MusteriID = ?", customer_id)
    for phone in phones:
        cursor.execute(
            "INSERT INTO dbo.MusteriTelefon (MusteriID, Telefon) VALUES (?, ?)",
            customer_id, phone,
        )
