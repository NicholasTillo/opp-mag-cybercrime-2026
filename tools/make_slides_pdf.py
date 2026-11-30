"""Builds docs/slides-review.pdf from story.json: every slide in show order, packed to fill each page (a decision keeps its question and grid whole; other slides may continue onto the next), in the style of
docs/decisions-review.pdf (SuspiciousChestStudios). Run: python tools/make_slides_pdf.py
"""
import json, os, re
from xml.sax.saxutils import escape
from reportlab.lib.pagesizes import landscape, letter
from reportlab.lib.units import inch
from reportlab.platypus import BaseDocTemplate, Frame, PageTemplate, Paragraph, Spacer, Table, TableStyle, KeepInFrame, KeepTogether, HRFlowable, CondPageBreak
import make_decisions_pdf as m  # fonts, colours, styles and the option cards

OUT = os.path.join(m.ROOT, "docs", "slides-review.pdf")
S, P = m.S, m.P
STYLE = {"good": "good", "bad": "warn", "warn": "warn", "alert": "warn", "dim": "meta", "huge": "q"}


def lines_flow(lines):
	"""story.json 'style|text' lines as paragraphs; tag and head are handled by the caller."""
	out = []
	for line in lines:
		kind, text = m.clean(line)
		if kind == "tag":
			out += [Spacer(1, 8), P(text.upper(), "label")]
		elif kind in ("head", "title"):
			out.append(P(text, "cardhead"))
		else:
			out += [P(text, STYLE.get(kind, "body")), Spacer(1, 4)]
	return out


def split_head(lines):
	"""(tag, head, rest): the first tag and head lines become the page's kicker and header."""
	tag = head = None
	rest = []
	for line in lines:
		kind, text = m.clean(line)
		if kind == "tag" and tag is None and head is None:
			tag = text
		elif kind in ("head", "title") and head is None:
			head = text
		else:
			rest.append(line)
	return tag, head, rest


def when_flow(when, flag_from):
	out = []
	for flag, extra in when.items():
		out += [Spacer(1, 6), P("ONLY %s" % flag_from.get(flag, "if an earlier choice").upper(), "label")] + lines_flow(extra)
	return out


def page(kicker, header, body, big=False):
	"""One slide: kept whole, with a rule after it. A decision's grid can shrink to fit one page."""
	flow = [P(kicker, "kicker"), Spacer(1, 2)]
	if header:
		flow += [P(header, "q"), Spacer(1, 10)]
	if big:
		need = min(7.1 * inch, sum(f.wrap(9.6 * inch, 99 * inch)[1] for f in flow + body) + 12)
		blocks = [CondPageBreak(need), KeepInFrame(9.6 * inch, 7.1 * inch, flow + body, mode="shrink")]  # whole, on a new page only if it does not fit
	else:  # may run onto the next page, but never leaves its heading behind
		blocks = [KeepTogether(flow + body[:4])] + body[4:]
	return blocks + [Spacer(1, 14), HRFlowable(width="100%", thickness=0.6, color=m.RULE), Spacer(1, 14)]


def main():
	story = json.load(open(os.path.join(m.ROOT, "story.json"), encoding="utf-8"))
	beats = story["beats"]
	polls = [b for b in beats if b["type"] == "poll" and any("happened" in o for o in b["options"])]
	flag_from = {}
	for d, b in enumerate(polls, 1):
		for k, o in enumerate(b["options"]):
			if o.get("flag"):
				flag_from.setdefault(o["flag"], []).append("%d%s" % (d, "ABCDE"[k]))
	flag_from = {f: "if " + " or ".join(v) for f, v in flag_from.items()}
	flag_from["soured"] = "if partners soured"

	pages = []
	n_calls = 0
	half = 4.7 * inch
	for n, b in enumerate(beats, 1):
		where = "SLIDE %d OF %d" % (n, len(beats))
		part = ("  ·  " + b["part"][0]) if b.get("part") else ""
		t = b["type"]
		if t == "title":
			body = []
			if b.get("join"):
				body.append(P("Join the Slido Here:  slido.com  ·  %s" % story["slido"], "body"))
			pages.append(page(where + "  ·  TITLE", b["text"].replace("\n", " "), body))
		elif t == "call":
			n_calls += 1
			script = [re.sub(r"^[\d.]+\|", "", l) for l in b["lines"]]
			body = [P(b["caller"][1], "meta"), Spacer(1, 8), P("SCRIPT (HEARD, NOT SHOWN)", "label")]
			for l in script:
				who, _, said = l.partition(":")
				body += [Paragraph("<b>%s:</b>%s" % (escape(who), escape(said)), S["body"]), Spacer(1, 5)]
			pages.append(page("%s  ·  911 CALL %d OF 4" % (where, n_calls), b["caller"][0].title(), body))
		elif t == "poll":
			if b in polls:
				cards = [m.option_card("ABCDE"[k], o, flag_from, half) for k, o in enumerate(b["options"])]
				grid = Table([cards[i:i + 2] for i in range(0, len(cards), 2)], colWidths=[half + 0.2 * inch] * 2)
				grid.setStyle(TableStyle([("VALIGN", (0, 0), (-1, -1), "TOP"), ("LEFTPADDING", (0, 0), (-1, -1), 0),
					("RIGHTPADDING", (0, 0), (-1, -1), 0.2 * inch), ("BOTTOMPADDING", (0, 0), (-1, -1), 0.15 * inch)]))
				body = [grid]
			else:
				body = [P("%s.  %s" % ("ABCDE"[k], o["text"]), "opt") for k, o in enumerate(b["options"])]
			pages.append(page("%s  ·  DECISION %s" % (where, b["id"]), b["question"], body, big=b in polls))
		elif t in ("card", "inject", "final"):
			tag, head, rest = split_head(b["lines"])
			if t == "inject":
				tag = "SITUATION UPDATE  ·  " + b["title"]
			body = lines_flow(rest) + when_flow(b.get("when", {}), flag_from)
			pages.append(page("%s  ·  %s%s" % (where, tag or t.upper(), part if t != "card" or not tag else ""), head, body))
		elif t == "ending":
			body = [P(b["tally"].replace("%d", "N") + "  (N = %d days plus days lost to the room's choices)" % b["base"], "meta")]
			for name, e in b["endings"].items():
				body += [Spacer(1, 10), P("%s ENDING  ·  %s" % (name.upper(), e.get("tag", "")), "label"), P(e["head"], "cardhead")] + lines_flow(e["lines"])
			body += [Spacer(1, 10), P("The partial ending also lists the defence challenges from the room's riskier choices.", "meta")]
			pages.append(page(where + "  ·  ENDING (ONE OF TWO, FROM THE ROOM'S CHOICES)", None, body))

	flow = [f for pg in pages for f in pg][:-3]  # no rule after the last slide

	def frame_page(canvas, doc):
		w, h = landscape(letter)
		canvas.saveState()
		canvas.setFillColor(m.NAVY)
		canvas.rect(0, h - 0.32 * inch, w, 0.32 * inch, stroke=0, fill=1)
		canvas.setFont("Sans", 9)
		canvas.setFillColor(m.DIM)
		canvas.drawString(0.7 * inch, 0.4 * inch, "Operation Skeleton Key  ·  every slide, in show order")
		canvas.drawRightString(w - 0.7 * inch, 0.4 * inch, "Page %d" % doc.page)
		canvas.restoreState()

	doc = BaseDocTemplate(OUT, pagesize=landscape(letter), title="Operation Skeleton Key: every slide",
		author="SuspiciousChestStudios", leftMargin=0.7 * inch, rightMargin=0.7 * inch, topMargin=0.6 * inch, bottomMargin=0.7 * inch)
	doc.addPageTemplates([PageTemplate(id="p", frames=[Frame(doc.leftMargin, doc.bottomMargin, doc.width, doc.height, id="f")], onPage=frame_page)])
	doc.build(flow)
	print("wrote", os.path.normpath(OUT), len(pages), "pages")


if __name__ == "__main__":
	main()
