import json
from io import BytesIO

import pytest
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


def test_unconfigured_model(monkeypatch):
    monkeypatch.delenv("STUDY_MODEL", raising=False)
    assert client.post("/study", json={"language": "it", "sentences": ["Hi"]}).status_code == 503
    assert client.post("/study", json={"language": "x", "sentences": []}).status_code == 422


@pytest.mark.parametrize("index,term,status", [(0, "state", 200), (1, "state", 502), (0, "unknown", 502)])
def test_model_requires_evidence(monkeypatch, index, term, status):
    monkeypatch.setenv("STUDY_MODEL", "fake")
    item = dict(index=index, term=term, translation="stato", definition="dati",
                question="What changes?", answer="State")
    result = json.dumps({"response": json.dumps({"items": [item]})}).encode()
    monkeypatch.setattr("app.study.urlopen", lambda *a, **k: BytesIO(result))
    response = client.post("/study", json={"language": "it", "sentences": ["State changes"]})
    assert response.status_code == status
