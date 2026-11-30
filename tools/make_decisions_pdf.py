"""Builds docs/decisions-review.pdf from story.json: one page per decision: the question,
then each option with its on-screen RESULT and OUTSTANDING ISSUE. For a consultant to check the facts (SuspiciousChestStudios).
Run: python tools/make_decisions_pdf.py   (needs: python -m pip install reportlab)
"""
import json, os, datetime
from xml.sax.saxutils import escape
from reportlab.lib.pagesizes import landscape, letter
from reportlab.lib.units import inch
from reportlab.lib import colors
from reportlab.lib.styles import ParagraphStyle
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import (BaseDocTemplate, Frame, PageTemplate, Paragraph, Spacer, Table,
	TableStyle, KeepTogether, PageBreak, KeepInFrame)

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "docs", "decisions-review.pdf")
FONTS = "C:/Windows/Fonts/"
pdfmetrics.registerFont(TTFont("Sans", FONTS + "segoeui.ttf"))
pdfmetrics.registerFont(TTFont("Sans-Bold", FONTS + "segoeuib.ttf"))
pdfmetrics.registerFont(TTFont("Sans-Italic", FONTS + "segoeuii.ttf"))
pdfmetrics.registerFontFamily("Sans", normal="Sans", bold="Sans-Bold", italic="Sans-Italic", boldItalic="Sans-Bold")

NAVY = colors.HexColor("#0f1a2e")
ACCENT = colors.HexColor("#2f6fd0")
INK = colors.HexColor("#1b2230")
DIM = colors.HexColor("#5b6578")
RULE = colors.HexColor("#d5dbe5")
SOFT = colors.HexColor("#f3f5f9")
GREEN = colors.HexColor("#1f7a4d")
AMBER = colors.HexColor("#a35f00")
RED = colors.HexColor("#b3261e")
STATUS_COL = {"green": GREEN, "amber": AMBER, "red": RED}


def st(name, size, color=INK, font="Sans", lead=None, **kw):
	return ParagraphStyle(name, fontName=font, fontSize=size, leading=lead or size * 1.38, textColor=color, **kw)


S = {
	"cover": st("cover", 34, NAVY, "Sans-Bold"),
	"sub": st("sub", 15, DIM),
	"kicker": st("kicker", 11, ACCENT, "Sans-Bold"),
	"q": st("q", 22, NAVY, "Sans-Bold", 28),
	"h": st("h", 13, NAVY, "Sans-Bold", spaceBefore=10, spaceAfter=4),
	"ctx": st("ctx", 12, colors.HexColor("#353e50"), lead=17),
	"ctxhead": st("ctxhead", 11.5, INK, "Sans-Bold", 15.5),
	"opt": st("opt", 13, INK, lead=18),
	"label": st("label", 9.5, ACCENT, "Sans-Bold"),
	"body": st("body", 13, INK, lead=18.5),
	"good": st("good", 12, GREEN, lead=16.5),
	"warn": st("warn", 12, AMBER, lead=16.5),
	"meta": st("meta", 11, DIM, lead=15.5),
	"cardhead": st("cardhead", 12.5, NAVY, "Sans-Bold", 19),
}


def clean(line):
	"""story.json lines are 'style|text'; returns (style, text)."""
	parts = line.split("|", 1)
	return (parts[0], parts[1].strip()) if len(parts) == 2 and parts[0] in (
		"tag", "head", "title", "body", "good", "bad", "warn", "dim", "alert", "huge") else ("body", line.strip())


def P(text, style):
	return Paragraph(escape(text).replace("\n", "<br/>"), S[style])


def context_block(cards, flag_from):
	rows = []  # one table row per screen, so a long briefing can split across pages
	for b in cards:
		cell = []
		rows.append([cell])
		for line in b.get("lines", []):
			kind, text = clean(line)
			if kind == "tag":
				cell.append(P(text.upper(), "label"))
			elif kind in ("head", "title"):
				cell.append(P(text, "ctxhead"))
			else:
				cell.append(P(text, "ctx"))
		for flag, extra in b.get("when", {}).items():
			who = flag_from.get(flag, "an earlier choice")
			cell.append(P("Only if %s: %s" % (who, " ".join(extra)), "ctx"))
	t = Table(rows, colWidths=[9.6 * inch])
	t.setStyle(TableStyle([("BACKGROUND", (0, 0), (-1, -1), SOFT), ("BOX", (0, 0), (-1, -1), 0.6, RULE),
		("LEFTPADDING", (0, 0), (-1, -1), 14), ("RIGHTPADDING", (0, 0), (-1, -1), 14),
		("TOPPADDING", (0, 0), (-1, -1), 10), ("BOTTOMPADDING", (0, 0), (-1, -1), 8),
		("LINEBELOW", (0, 0), (-1, -2), 0.5, RULE)]))
	return t


def option_card(letter_, o, flag_from, width):
	issue = " ".join([o.get("problem", "")])
	rows = [[Paragraph('<font color="%s">%s</font>&nbsp;&nbsp;%s' % (ACCENT.hexval().replace("0x", "#"), letter_, escape(o["text"])), S["cardhead"])],
		[P("RESULT", "label")], [P(o.get("happened", ""), "good")],
		[P("OUTSTANDING ISSUE", "label")], [P(issue, "warn")]]
	for flag, extra in o.get("when", {}).items():
		rows.append([P("(%s) %s" % (flag_from.get(flag, "if an earlier choice"), " ".join(extra)), "warn")])
	t = Table(rows, colWidths=[width])
	t.setStyle(TableStyle([("BOX", (0, 0), (-1, -1), 0.8, RULE), ("LINEBEFORE", (0, 0), (0, -1), 4, ACCENT),
		("BACKGROUND", (0, 0), (-1, 0), SOFT), ("LEFTPADDING", (0, 0), (-1, -1), 12),
		("RIGHTPADDING", (0, 0), (-1, -1), 12), ("TOPPADDING", (0, 0), (-1, -1), 2),
		("BOTTOMPADDING", (0, 0), (-1, -1), 2), ("TOPPADDING", (0, 0), (-1, 0), 8),
		("BOTTOMPADDING", (0, 0), (-1, 0), 8), ("TOPPADDING", (0, 1), (-1, 1), 8),
		("BOTTOMPADDING", (0, -1), (-1, -1), 10), ("VALIGN", (0, 0), (-1, -1), "TOP")]))
	return t


def main():
	story = json.load(open(os.path.join(ROOT, "story.json"), encoding="utf-8"))
	polls = [b for b in story["beats"] if b["type"] == "poll" and any("happened" in o for o in b["options"])]
	flag_from = {}  # flag -> "if 2B": lines that show only after that choice
	for d, b in enumerate(polls, 1):
		for k, o in enumerate(b["options"]):
			if o.get("flag"):
				flag_from.setdefault(o["flag"], []).append("%d%s" % (d, "ABCDE"[k]))
	flag_from = {f: "if " + " or ".join(v) for f, v in flag_from.items()}

	flow = []
	half = 4.7 * inch
	for d, b in enumerate(polls, 1):
		cards = [option_card("ABCDE"[k], o, flag_from, half) for k, o in enumerate(b["options"])]
		grid = Table([cards[i:i + 2] for i in range(0, len(cards), 2)], colWidths=[half + 0.2 * inch] * 2)
		grid.setStyle(TableStyle([("VALIGN", (0, 0), (-1, -1), "TOP"), ("LEFTPADDING", (0, 0), (-1, -1), 0),
			("RIGHTPADDING", (0, 0), (-1, -1), 0.2 * inch), ("BOTTOMPADDING", (0, 0), (-1, -1), 0.15 * inch)]))
		page = [P("DECISION %d OF %d" % (d, len(polls)), "kicker"), Spacer(1, 2), P(b["question"], "q"),
			Spacer(1, 10), grid]
		if d > 1:
			flow.append(PageBreak())
		flow.append(KeepInFrame(9.6 * inch, 7.1 * inch, page, mode="shrink"))  # one decision per page

	def frame_page(canvas, doc):
		w, h = landscape(letter)
		canvas.saveState()
		canvas.setFillColor(NAVY)
		canvas.rect(0, h - 0.32 * inch, w, 0.32 * inch, stroke=0, fill=1)
		canvas.setFont("Sans", 9)
		canvas.setFillColor(DIM)
		canvas.drawString(0.7 * inch, 0.4 * inch, "Operation Skeleton Key  ·  decisions and results")
		canvas.drawRightString(w - 0.7 * inch, 0.4 * inch, "Page %d" % doc.page)
		canvas.restoreState()

	doc = BaseDocTemplate(OUT, pagesize=landscape(letter), title="Operation Skeleton Key: decisions and results",
		author="SuspiciousChestStudios", leftMargin=0.7 * inch, rightMargin=0.7 * inch,
		topMargin=0.6 * inch, bottomMargin=0.7 * inch)
	frame = Frame(doc.leftMargin, doc.bottomMargin, doc.width, doc.height, id="f")
	doc.addPageTemplates([PageTemplate(id="p", frames=[frame], onPage=frame_page)])
	doc.build(flow)
	print("wrote", os.path.normpath(OUT))


if __name__ == "__main__":
	main()
