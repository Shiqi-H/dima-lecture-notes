from io import BytesIO

from fastapi.testclient import TestClient
from pypdf import PdfWriter

from app.main import app
from app.study import align

client = TestClient(app)


def test_matching_skips_pages_and_preserves_order():
    assert align(["State changes", "Geometry", "Widget tree"],
                 ["Hello", "State changes on tap", "Flutter widget tree"]) == [1, None, 2]
    assert align(["Widgets", "Widgets"], ["Widgets"]) == [0, None]


def test_empty_slide_and_invalid_pdf():
    data = BytesIO()
    writer = PdfWriter()
    writer.add_blank_page(150, 100)
    writer.write(data)
    def post(content):
        return client.post("/slides", files={"file": ("demo.pdf", content)},
                           data={"sentences": '["Hello"]'})
    assert post(data.getvalue()).json() == [{"title": "", "index": None}]
    assert post(b"invalid").status_code == 422
