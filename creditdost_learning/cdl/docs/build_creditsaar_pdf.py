from pathlib import Path
from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.platypus import (
    BaseDocTemplate, PageTemplate, Frame, Paragraph, Spacer, PageBreak,
    Table, TableStyle, KeepTogether,
)

ROOT = Path(__file__).parent
OUT = ROOT / "CREDITSAAR_SEO_DOCUMENTATION.pdf"

navy = colors.HexColor("#172033")
gold = colors.HexColor("#C9953D")
muted = colors.HexColor("#5F6B7A")
line = colors.HexColor("#DCE2EA")
soft = colors.HexColor("#F4F6F8")

styles = getSampleStyleSheet()
styles.add(ParagraphStyle(name="CoverTitle", parent=styles["Title"], fontName="Helvetica-Bold", fontSize=30, leading=35, textColor=navy, alignment=TA_CENTER, spaceAfter=12))
styles.add(ParagraphStyle(name="CoverSub", parent=styles["Normal"], fontName="Helvetica", fontSize=13, leading=19, textColor=muted, alignment=TA_CENTER))
styles.add(ParagraphStyle(name="H1Custom", parent=styles["Heading1"], fontName="Helvetica-Bold", fontSize=19, leading=24, textColor=navy, spaceBefore=14, spaceAfter=8))
styles.add(ParagraphStyle(name="H2Custom", parent=styles["Heading2"], fontName="Helvetica-Bold", fontSize=13.5, leading=18, textColor=navy, spaceBefore=10, spaceAfter=5))
styles.add(ParagraphStyle(name="BodyCustom", parent=styles["BodyText"], fontName="Helvetica", fontSize=9.7, leading=15, textColor=colors.HexColor("#293548"), spaceAfter=7))
styles.add(ParagraphStyle(name="BulletCustom", parent=styles["BodyText"], fontName="Helvetica", fontSize=9.5, leading=14, leftIndent=14, firstLineIndent=-8, bulletIndent=2, textColor=colors.HexColor("#293548"), spaceAfter=4))
styles.add(ParagraphStyle(name="Meta", parent=styles["BodyText"], fontName="Helvetica", fontSize=8.5, leading=12, textColor=muted))

def esc(text):
    return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")

def inline(text):
    text = esc(text)
    text = text.replace("**", "")
    return text.replace("`", "")

def footer(canvas, doc):
    canvas.saveState()
    canvas.setStrokeColor(line)
    canvas.line(18*mm, 14*mm, 192*mm, 14*mm)
    canvas.setFont("Helvetica", 8)
    canvas.setFillColor(muted)
    canvas.drawString(18*mm, 8.5*mm, "CreditSaar • Credit education for better decisions")
    canvas.drawRightString(192*mm, 8.5*mm, f"{doc.page}")
    canvas.restoreState()

class Doc(BaseDocTemplate):
    def __init__(self, filename):
        super().__init__(filename, pagesize=A4, rightMargin=18*mm, leftMargin=18*mm, topMargin=18*mm, bottomMargin=21*mm)
        frame = Frame(self.leftMargin, self.bottomMargin, self.width, self.height, id="normal")
        self.addPageTemplates([PageTemplate(id="main", frames=frame, onPage=footer)])

def build():
    lines = (ROOT / "CREDITSAAR_SEO_DOCUMENTATION.md").read_text(encoding="utf-8").splitlines()
    story = []
    story += [Spacer(1, 35*mm), Paragraph("CreditSaar", styles["CoverTitle"]), Paragraph("Credit education for better decisions", styles["CoverSub"]), Spacer(1, 10*mm)]
    story.append(Table([[Paragraph("Learn credit scores • Understand credit reports • Build financial confidence", styles["CoverSub"])]], colWidths=[174*mm], style=TableStyle([("BACKGROUND", (0,0), (-1,-1), soft), ("BOX", (0,0), (-1,-1), 0.5, line), ("LEFTPADDING", (0,0), (-1,-1), 12), ("RIGHTPADDING", (0,0), (-1,-1), 12), ("TOPPADDING", (0,0), (-1,-1), 12), ("BOTTOMPADDING", (0,0), (-1,-1), 12)])))
    story += [Spacer(1, 35*mm), Paragraph("SEO-friendly product and course documentation", styles["Meta"]), Paragraph("Prepared for CreditSaar", styles["Meta"]), PageBreak()]

    for raw in lines:
        line_text = raw.strip()
        if not line_text or line_text == "---":
            continue
        if line_text.startswith("# "):
            title = line_text[2:]
            if title.startswith("CreditSaar:"):
                continue
            story.append(Paragraph(inline(title), styles["H1Custom"]))
        elif line_text.startswith("## "):
            story.append(Paragraph(inline(line_text[3:]), styles["H1Custom"]))
        elif line_text.startswith("### "):
            story.append(Paragraph(inline(line_text[4:]), styles["H2Custom"]))
        elif line_text.startswith("- "):
            story.append(Paragraph("• " + inline(line_text[2:]), styles["BulletCustom"]))
        elif line_text.startswith("**") and line_text.endswith("**"):
            story.append(Paragraph("<b>" + inline(line_text[2:-2]) + "</b>", styles["H2Custom"]))
        else:
            story.append(Paragraph(inline(line_text), styles["BodyCustom"]))
    Doc(str(OUT)).build(story)

if __name__ == "__main__":
    build()
