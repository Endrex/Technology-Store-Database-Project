# Rapor sonucundan PDF, Excel ve CSV dosyasi uretir.
# columns: [("UrunAdi", "Ürün Adı"), ...]  ->  (veritabanindaki sutun, gorunen baslik)
import csv
from datetime import date, datetime
from decimal import Decimal
from io import BytesIO, StringIO
from xml.sax.saxutils import escape

from openpyxl import Workbook
from openpyxl.styles import Font
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4, landscape
from reportlab.lib.styles import ParagraphStyle
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle

# PDF'in standart fontlari ş, ğ, ı, İ harflerini gostermez; Windows'taki Arial gosterir
pdfmetrics.registerFont(TTFont("Arial", r"C:\Windows\Fonts\arial.ttf"))
pdfmetrics.registerFont(TTFont("Arial-Bold", r"C:\Windows\Fonts\arialbd.ttf"))

TITLE_STYLE = ParagraphStyle("title", fontName="Arial-Bold", fontSize=16, leading=20)
HEADER_STYLE = ParagraphStyle("header", fontName="Arial-Bold", fontSize=9, textColor=colors.white)
CELL_STYLE = ParagraphStyle("cell", fontName="Arial", fontSize=9)


def format_value(value) -> str:
    """Degeri PDF'te gorunecek metne cevirir."""
    if value is None:
        return "-"
    if isinstance(value, datetime):
        return value.strftime("%d.%m.%Y %H:%M")
    if isinstance(value, date):
        return value.strftime("%d.%m.%Y")
    if isinstance(value, Decimal):
        # 1234.50 -> 1,234.50 -> 1.234,50 (Turkce yazim)
        return f"{value:,.2f}".replace(",", "_").replace(".", ",").replace("_", ".")
    return str(value)


def create_pdf(title: str, columns, rows) -> bytes:
    """Baslik ve tablodan olusan yatay A4 PDF uretir."""
    # Tablonun ilk satiri basliklar, sonrakiler veriler
    table_data = [[Paragraph(header, HEADER_STYLE) for field, header in columns]]
    for row in rows:
        table_data.append([
            Paragraph(escape(format_value(getattr(row, field))), CELL_STYLE)
            for field, header in columns
        ])

    buffer = BytesIO()  # dosya diske degil bellege yazilir
    document = SimpleDocTemplate(buffer, pagesize=landscape(A4), title=title)
    column_width = document.width / len(columns)
    table = Table(table_data, colWidths=[column_width] * len(columns), repeatRows=1)
    table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#1f4e79")),  # baslik satiri
        ("GRID", (0, 0), (-1, -1), 0.5, colors.grey),
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
    ]))

    created = "Oluşturma: " + format_value(datetime.now()) + f"  |  Kayıt sayısı: {len(rows)}"
    document.build([
        Paragraph(title, TITLE_STYLE),
        Paragraph(created, CELL_STYLE),
        Spacer(1, 12),
        table,
    ])
    return buffer.getvalue()


def create_excel(title: str, columns, rows) -> bytes:
    """Ilk satiri kalin baslik olan Excel dosyasi uretir."""
    workbook = Workbook()
    sheet = workbook.active
    sheet.title = title

    sheet.append([header for field, header in columns])
    for cell in sheet[1]:
        cell.font = Font(bold=True)

    for row in rows:
        sheet.append([getattr(row, field) for field, header in columns])

    # Tarih ve para bicimleri, sutun genislikleri
    for column in sheet.columns:
        for cell in column:
            if isinstance(cell.value, datetime):
                cell.number_format = "DD.MM.YYYY HH:MM"
            elif isinstance(cell.value, date):
                cell.number_format = "DD.MM.YYYY"
            elif isinstance(cell.value, Decimal):
                cell.number_format = "#,##0.00"
        longest = max(len(format_value(cell.value)) for cell in column)
        sheet.column_dimensions[column[0].column_letter].width = longest + 3

    buffer = BytesIO()
    workbook.save(buffer)
    return buffer.getvalue()


def create_csv(columns, rows) -> bytes:
    """Noktali virgulle ayrilmis CSV uretir."""
    text = StringIO(newline="")
    writer = csv.writer(text, delimiter=";")
    writer.writerow([header for field, header in columns])
    for row in rows:
        writer.writerow([getattr(row, field) for field, header in columns])
    # utf-8-sig: dosyanin basina BOM koyar, Excel Turkce harfleri dogru acar
    return text.getvalue().encode("utf-8-sig")
