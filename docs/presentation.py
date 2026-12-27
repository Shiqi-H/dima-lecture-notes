# 生成展示稿，在 docs 文件夹里运行：
#   pip install reportlab
#   python presentation.py
from reportlab.lib.colors import HexColor, white
from reportlab.lib.utils import simpleSplit
from reportlab.pdfgen import canvas

TEAL = HexColor("#01685D")
DARK = HexColor("#073E3A")
TEXT = HexColor("#152F30")
MINT = HexColor("#BAF4D6")
LIGHT = HexColor("#F6F7F2")

# (右上角, 标题, 正文, 底部小字)
SLIDES = [
    ("LECTURE NOTES", "Finding the right minute in a lecture",
     "A student remembers the term \"state\". How can they hear the "
     "explanation again without replaying the whole class?",
     "Shiqi Huang / Samuele Segrini / Xinyue Zhang"),
    ("INTERACTION", "One timestamp connects three tasks",
     "A sentence starts playback. A slide points to a group of sentences. "
     "A point of the outline plays the same recording from there.",
     "On iPad the course list stays visible while the student listens."),
    ("ARCHITECTURE", "Transcription runs on the Mac",
     "Flutter saves the recording and requests a job. FastAPI queues "
     "Whisper on a worker thread. Riverpod tracks progress while the "
     "student keeps using the app.",
     "The job ID survives an app restart. The server queue lives in memory."),
    ("DATA", "What follows the student to an iPad?",
     "Firestore syncs lecture text, course terms, slide references and "
     "the outline. The original audio and PDF stay on the importing device. "
     "So do the API keys, in the Keychain or Keystore.",
     "The backend receives a processing copy. Playback needs the local file."),
    ("ALIGNMENT", "Why page 3 has no timestamp",
     "The matcher rewards distinctive shared words and preserves "
     "page order. It can skip a slide when the speech offers too little "
     "evidence.",
     "Widget demo / Page 1 to sentence 1 / Page 2 to sentence 2 / Page 3 unmatched"),
    ("LIVE DEMO", "From a slide to the speaker",
     "Open the widget lecture, expand the tablet section and play its first "
     "sentence. Preview the page, then check the unmatched slide.",
     "Next, open the outline, then the mind map, and tap a point to hear it."),
    ("OUTLINE", "The model writes, the server checks",
     "The course glossary tells the model what our terms mean. The server "
     "drops every point whose sentence does not exist.",
     "Ollama, GPT, DeepSeek, Kimi, Qwen or Gemini. The app asks before a transcript goes to the cloud."),
    ("TESTING", "A correct phrase triggered a warning",
     "The matcher treated \"in React Native\" as a misspelling of \"React "
     "Native\". A regression test caught it. The matcher now protects "
     "exact phrases first.",
     "85 Flutter tests and 54 Python tests passed. The current version passed the workflow on an iPhone simulator."),
    ("EVIDENCE", "What we measured",
     "A real 97-minute lecture became 514 sentences in 9.5 minutes on an M5 Mac. "
     "A local model outlined its corrected subtitles in 79 seconds. The slide that "
     "nobody explained stayed unassigned.",
     "Still open: outlines from uncorrected transcripts, cloud models, scanned slides and out-of-order explanations."),
]

c = canvas.Canvas("Presentation.pdf", pagesize=(960, 540))
c.setTitle("Lecture Notes | DIMA technical presentation")
c.setAuthor("Shiqi Huang, Samuele Segrini, Xinyue Zhang")


def line(x, y, text, font, size, color):
    c.setFont(font, size)
    c.setFillColor(color)
    c.drawString(x, y, text)


def box(x, y, w, text, color, text_color):
    c.setFillColor(color)
    c.roundRect(x, y, w, 30, 8, stroke=0, fill=1)
    line(x + 12, y + 10, text, "Helvetica", 14, text_color)


# 第 7 页的小思维导图 (mind map)
def mind_map():
    c.translate(0, 10)
    c.setStrokeColor(TEAL)
    c.setLineWidth(1.5)
    c.line(180, 180, 210, 180)
    c.line(210, 140, 210, 220)
    for y in [140, 180, 220]:
        c.line(210, y, 230, y)
    c.line(410, 180, 440, 180)
    c.line(440, 160, 440, 200)
    c.line(440, 160, 460, 160)
    c.line(440, 200, 460, 200)

    box(50, 165, 130, "Flutter widgets", TEAL, white)
    box(230, 205, 180, "Widget tree", MINT, DARK)
    box(230, 165, 180, "State changes", MINT, DARK)
    box(230, 125, 180, "Tablet layout", MINT, DARK)
    box(460, 185, 330, "setState rebuilds the widget  >  12:40", white, TEXT)
    box(460, 145, 330, "Hoist state to share it  >  15:05", white, TEXT)
    line(810, 175, "Example", "Helvetica", 12, TEAL)
    c.translate(0, -10)


for n, (label, title, body, note) in enumerate(SLIDES, 1):
    back, main, text, small = LIGHT, DARK, TEXT, TEAL
    if n in [1, 6, 9]:   # 深色的页
        back, main, text, small = DARK, MINT, white, MINT

    c.setFillColor(back)
    c.rect(0, 0, 960, 540, stroke=0, fill=1)
    line(48, 493, "DIMA  /  LECTURE NOTES", "Helvetica-Bold", 11, small)
    c.drawRightString(912, 493, label)
    line(48, 34, "POLITECNICO DI MILANO  /  2026-27", "Helvetica-Bold", 10, small)
    line(884, 34, f"0{n}", "Helvetica-Bold", 11, small)
    line(48, 405, title, "Helvetica-Bold", 46, main)

    y = 321
    for row in simpleSplit(body, "Helvetica", 28, 840):
        line(50, y, row, "Helvetica", 28, text)
        y -= 37
    if n == 7:
        mind_map()
    line(50, 93, note, "Helvetica", 17, small)
    c.showPage()

c.save()
