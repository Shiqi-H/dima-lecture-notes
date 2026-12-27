# 生成设计文档，在 docs 文件夹里运行：
#   pip install reportlab
#   python design_document.py
from reportlab.lib.colors import HexColor
from reportlab.lib.utils import simpleSplit
from reportlab.pdfgen import canvas

TEAL = HexColor("#01685D")
DARK = HexColor("#073E3A")
TEXT = HexColor("#152F30")

TEAM = "Shiqi Huang  /  Samuele Segrini  /  Xinyue Zhang"
SUB = "Lecture Notes  /  iPhone, iPad and Android"

# 每一页：大标题，副标题，然后是 (小标题, 正文)
# 正文是列表 (list) 的话就按流程图来画
PAGES = [
    ("Product and interaction", TEAM, [
        ("Finding a passage in a long recording",
         "A student remembers a discussion about state but cannot place it in a 90-minute lecture. "
         "The outline lists what was taught, and tapping a point plays the recording from there. The "
         "course glossary and the term index lead to the same place from a single word. Students can "
         "correct the wording while preserving its link to the audio."),
        ("One lecture on two devices",
         "Below 600 logical pixels, selecting a lecture opens its own route. At 600 or above, a "
         "320-pixel library stays visible beside the selected lecture. A separate glossary switches "
         "from one column to two. The importing device owns the audio and PDF. Other signed-in "
         "devices can still show the text, the outline and page references."),
        ("Design contract",
         "Flutter Material components use the platform typeface and a teal seed (#00685C). The "
         "reading surface is #F6F7F2 in light mode and #101B19 in dark mode. Shared list tiles "
         "and cards use 16-pixel content insets. A highlighted sentence tracks playback. Text and "
         "icons identify edit, play and preview actions."),
        ("Interaction limits",
         "The app uses the system picker for import and requests notification permission only after a "
         "reminder request. Screens use English. Outlines and glossary content can be in English, "
         "Italian or Chinese. The outline, the mind map and the player are tested with 200% text at "
         "375 by 667 logical pixels. VoiceOver and device orientation still have to be checked."),
    ]),
    ("Architecture and data flow", SUB, [
        ("A recording crosses three boundaries",
         "The diagram traces the dependencies. Riverpod owns the state and go_router controls "
         "navigation. A repository scopes Firestore paths to the current user. The processing client "
         "is the only class that talks to our Python service."),
        ("", [
            "HomeScreen / LectureView / OutlineView / Settings",
            "  | watches and invokes",
            "Transcription, Outline and AiSettings notifiers",
            "  |-- RecordingStorage --> device files",
            "  |-- AiSettingsStore  --> Keychain / Keystore",
            "  |-- UserRepository   --> Auth-scoped Firestore",
            "  +-- ProcessingApi    --> FastAPI --> Whisper",
            "                                   --> LLM provider",
        ]),
        ("Why the interface remains responsive",
         "FastAPI returns a job identifier after upload. A single worker thread consumes the queue "
         "to limit simultaneous model memory use. The client polls every second, retries short "
         "failures and remembers the job ID. Restarting the service loses its in-memory queue. The "
         "student can retry from the device that owns the file."),
        ("Storage and deletion",
         "Firestore stores lecture metadata separately from sentence text, checks and times. A "
         "study document stores page links, the outline and the exam date. Course terms survive "
         "lecture deletion. A batch deletes the lecture, transcript and study document. Device "
         "cleanup removes the local recording, PDF and reminder. API keys never reach Firestore."),
    ]),
    ("From speech to study material", SUB, [
        ("Speech recognition and correction",
         "Whisper returns word timings. The server groups up to 40 words per sentence and "
         "preserves punctuation boundaries. Course terms provide spelling hints. Repeated "
         "phrases and near matches are suggestions. Only a user edit changes a saved sentence. "
         "The client stores sentence times to limit Firestore document size."),
        ("Matching a PDF to the transcript",
         "The service extracts page text with pypdf and weights shared tokens by inverse page "
         "frequency. A dynamic program chooses the highest total score while keeping page and "
         "sentence order. Each step skips a page, skips a sentence or accepts a match. "
         "Backtracking produces page anchors. Work scales with the product of page and "
         "sentence counts, plus token comparisons."),
        ("What an unmatched page means",
         "In the widget example, page 3 concerns accessibility. No sentence discusses it, so it "
         "remains unmatched. A scan, a paraphrase or a lecturer revisiting an earlier page can "
         "also produce a miss. Students can still open that page. PDF processing accepts up to "
         "200 pages and 25 MB."),
        ("Reminder before the exam",
         "The student can request one local notification per lecture. It is set for 9:00 on the day "
         "before the exam. If that moment has passed, it comes one hour later. Without an exam "
         "date, or after the exam, it comes the next day."),
    ]),
    ("Outline and language models", SUB, [
        ("One request, one structure",
         "The service sends the numbered sentences of the lecture to a language model and asks for "
         "JSON: sections, points and technical terms. Every entry carries the number of the sentence "
         "where it starts, so the list and the mind map can both play the recording. New terms go "
         "to the course glossary."),
        ("The glossary gives the context",
         "In a six-sentence demo the local model took \"breakpoint\" for a debugger breakpoint. Asking it "
         "to mind the context changed nothing in three attempts. With the course glossary in the "
         "request it was right three times out of three."),
        ("Validation happens once",
         "A model can invent a sentence number, and a tap would then play the wrong passage. The "
         "service drops entries that do not point to a real sentence, restores the order and "
         "rejects malformed JSON. The app relies on this and does not repeat the checks."),
        ("Interchangeable providers",
         "Ollama runs on our own server. GPT, DeepSeek, Kimi, Qwen and Gemini share the same "
         "protocol, so one client and a table of addresses cover them all. The list of models comes "
         "from the provider. A wrong key, missing credit and an unreachable service each have "
         "their own message."),
        ("Keys and privacy",
         "The key is saved per account in the Keychain or Keystore. It travels in a header and the "
         "service does not store it. The app asks before the transcript and the glossary go to a cloud "
         "provider. The connection to our service is plain HTTP, so it needs a trusted network."),
        ("Slow answers",
         "An outline can take minutes. Its state lives in a Riverpod notifier and not in the page, so "
         "the work goes on when the student leaves the lecture, and the result is saved."),
    ]),
    ("Testing and release decisions", SUB, [
        ("Automated campaign on 27 December 2026",
         "All 85 Flutter tests and 54 Python tests passed on macOS. Flutter analysis reported no "
         "issues. Dart LCOV recorded 1,305 of 1,570 lines (83.1%) and 424 of 582 branches (72.9%). Python coverage "
         "recorded 382 of 402 statements (95.0%) and 92 of 100 branches (92.0%)."),
        ("Defects and regression tests",
         "The spelling matcher flagged the correct phrase \"in React Native\": exact glossary phrases "
         "are now reserved first. Without internet a progress bar never stopped, because the page "
         "waited for Firestore to confirm a write. The player bar did not fit on a small phone with "
         "200% text. Each case now has a regression test."),
        ("Conditions and integrations",
         "The reminder is tested with no exam, an exam that is over, one tomorrow and a later one. "
         "Firebase emulator checks allowed the owner and denied another user and an anonymous "
         "reader for three collections. Eight of nine slides matched, with the deliberately omitted "
         "page left unassigned. A real 97-minute lecture was transcribed in 9.5 minutes on an M5 "
         "Mac, with 514 sentences. From corrected subtitles of the same lecture, a local 9B model wrote "
         "an outline of 7 sections and 23 points in 79 seconds. The 14 points that we compared with "
         "the subtitles were right."),
        ("Release boundary",
         "This version passed the workflow from import to deletion on an iPhone 17 simulator, with "
         "the real Keychain and a local model. The iPad Air and Pixel 9 runs used earlier versions, before the outline. "
         "Cloud providers were only checked with a rejected key. An outline from an uncorrected long "
         "transcript, alert delivery, signing and physical devices remain open. Keep the service private until access "
         "and retention controls are in place."),
    ]),
]

c = canvas.Canvas("Design-and-testing.pdf", pagesize=(595, 842))
c.setTitle("Lecture Notes | Design and testing")
c.setAuthor("Shiqi Huang, Samuele Segrini, Xinyue Zhang")


def line(x, y, text, font, size, color):
    c.setFont(font, size)
    c.setFillColor(color)
    c.drawString(x, y, text)


for n, (title, sub, parts) in enumerate(PAGES, 1):
    c.setFillColor(HexColor("#F6F7F2"))
    c.rect(0, 0, 595, 842, stroke=0, fill=1)
    line(48, 795, "DIMA  /  LECTURE NOTES", "Helvetica-Bold", 11, TEAL)
    line(415, 795, "DESIGN AND TESTING", "Helvetica-Bold", 11, TEAL)
    line(48, 34, "POLITECNICO DI MILANO  /  2026-27", "Helvetica-Bold", 10, TEAL)
    line(519, 34, f"0{n}", "Helvetica-Bold", 11, TEAL)
    line(48, 738, title, "Helvetica-Bold", 28, DARK)
    line(48, 705, sub, "Helvetica", 12, TEAL)

    y = 665
    for name, body in parts:
        if name:
            line(48, y, name, "Helvetica-Bold", 16, DARK)
            y -= 22
        if type(body) == list:
            for row in body:
                line(48, y, row, "Courier-Bold", 13, TEAL)
                y -= 17
            y -= 14
        else:
            for row in simpleSplit(body, "Helvetica", 12.5, 499):
                line(48, y, row, "Helvetica", 12.5, TEXT)
                y -= 16
            y -= 16
    assert y > 40, title  # 超出一页了
    c.showPage()

c.save()
