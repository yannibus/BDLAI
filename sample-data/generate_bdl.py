#!/usr/bin/env python3
"""Génère des bons de livraison fictifs (PDF + PNG) pour la démo BDLAI."""
import os
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import mm
from reportlab.pdfgen import canvas
import fitz  # PyMuPDF

OUT = os.path.join(os.path.dirname(__file__), "output")
os.makedirs(OUT, exist_ok=True)

CARRIER = {
    "name": "Transports Armor Logistique",
    "addr": "ZI de la Turbanière, 35530 Noyal-sur-Vilaine",
    "siret": "38299110400021",
}

BDLS = [
    {"num": "BL-2026-04812", "date": "18/07/2026",
     "company": "Brossard Distribution", "siret": "39215800100025",
     "site": "Entrepôt Rennes-Sud", "street": "3 Rue de la Rigourdière",
     "cp": "35510", "city": "Cesson-Sévigné", "contact": "M. Le Guen",
     "phone": "02 99 83 45 10",
     "lines": [("Palette Europe 80x120", "4", "320 kg"),
               ("Colis messagerie", "12", "85 kg")]},
    {"num": "BL-2026-04813", "date": "18/07/2026",
     "company": "Brossard Distribution", "siret": "39215800100025",
     "site": "Plateforme Nantes", "street": "8 Boulevard de Doulon",
     "cp": "44300", "city": "Nantes", "contact": "Mme Riou",
     "phone": "02 40 12 33 09",
     "lines": [("Palette Europe 80x120", "2", "160 kg")]},
    {"num": "BL-2026-04901", "date": "19/07/2026",
     "company": "Brossard Distribution", "siret": "39215800100025",
     "site": "Entrepôt Rennes-Sud", "street": "3 r. de la Rigourdière",
     "cp": "35510", "city": "CESSON SEVIGNE", "contact": "M. Le Guen",
     "phone": "02 99 83 45 10",
     "lines": [("Rolls conteneurs", "3", "210 kg")]},
    {"num": "BL-2026-04915", "date": "19/07/2026",
     "company": "Menuiseries de l'Ouest", "siret": "44017122000038",
     "site": "Atelier Vannes", "street": "12 Rue du Commerce",
     "cp": "56000", "city": "Vannes", "contact": "M. Tanguy",
     "phone": "02 97 47 20 55",
     "lines": [("Fardeau profilés alu", "8", "540 kg")]},
    {"num": "BL-2026-04930", "date": "20/07/2026",
     "company": "Cavaillé Primeurs", "siret": "51288099700017",
     "site": "MIN de Rungis", "street": "1 Rue de Perpignan",
     "cp": "94150", "city": "Rungis", "contact": "M. Cavaillé",
     "phone": "01 46 87 30 12",
     "lines": [("Palette fruits (frais 2-4°C)", "6", "480 kg")]},
]

def draw_bdl(c, b):
    w, h = A4
    y = h - 20 * mm
    c.setFont("Helvetica-Bold", 16)
    c.drawString(20 * mm, y, CARRIER["name"])
    c.setFont("Helvetica", 9)
    c.drawString(20 * mm, y - 6 * mm, CARRIER["addr"])
    c.drawString(20 * mm, y - 11 * mm, f"SIRET {CARRIER['siret']}")
    c.setFont("Helvetica-Bold", 20)
    c.drawRightString(w - 20 * mm, y, "BON DE LIVRAISON")
    c.setFont("Helvetica", 10)
    c.drawRightString(w - 20 * mm, y - 7 * mm, f"N° {b['num']}")
    c.drawRightString(w - 20 * mm, y - 12 * mm, f"Date : {b['date']}")

    by = y - 30 * mm
    c.setStrokeColorRGB(0.2, 0.2, 0.2)
    c.rect(20 * mm, by - 34 * mm, 80 * mm, 34 * mm)
    c.setFont("Helvetica-Bold", 10)
    c.drawString(23 * mm, by - 6 * mm, "LIVRER À :")
    c.setFont("Helvetica-Bold", 11)
    c.drawString(23 * mm, by - 12 * mm, b["company"])
    c.setFont("Helvetica", 9)
    c.drawString(23 * mm, by - 17 * mm, f"SIRET {b['siret']}")
    c.drawString(23 * mm, by - 22 * mm, b["site"])
    c.drawString(23 * mm, by - 27 * mm, b["street"])
    c.drawString(23 * mm, by - 32 * mm, f"{b['cp']} {b['city']}")
    c.setFont("Helvetica", 9)
    c.drawString(105 * mm, by - 12 * mm, f"Contact : {b['contact']}")
    c.drawString(105 * mm, by - 17 * mm, f"Tél : {b['phone']}")

    ty = by - 48 * mm
    c.setFont("Helvetica-Bold", 9)
    c.drawString(20 * mm, ty, "Désignation")
    c.drawString(120 * mm, ty, "Qté")
    c.drawString(150 * mm, ty, "Poids")
    c.line(20 * mm, ty - 2 * mm, w - 20 * mm, ty - 2 * mm)
    c.setFont("Helvetica", 9)
    for i, (d, q, p) in enumerate(b["lines"]):
        ly = ty - (8 + i * 6) * mm
        c.drawString(20 * mm, ly, d)
        c.drawString(120 * mm, ly, q)
        c.drawString(150 * mm, ly, p)
    c.setFont("Helvetica-Oblique", 8)
    c.drawString(20 * mm, 25 * mm,
        "Marchandise vérifiée au départ. Réserves à formuler à la livraison. Signature du destinataire obligatoire.")

def main():
    for b in BDLS:
        pdf_path = os.path.join(OUT, f"{b['num']}.pdf")
        c = canvas.Canvas(pdf_path, pagesize=A4)
        draw_bdl(c, b)
        c.showPage()
        c.save()
        doc = fitz.open(pdf_path)
        pix = doc[0].get_pixmap(dpi=200)
        pix.save(os.path.join(OUT, f"{b['num']}.png"))
        doc.close()
        print("généré:", b["num"])

if __name__ == "__main__":
    main()
