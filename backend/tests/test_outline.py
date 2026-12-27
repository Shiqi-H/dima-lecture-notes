import json
from io import BytesIO
from urllib.error import HTTPError, URLError

import pytest
from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)
LINES = ["Good morning.", "State changes on tap.", "Then the widget is built again."]


def section(index, *points, title="State"):
    return {"index": index, "title": title, "points": [{"index": i, "text": "A point"} for i in points]}


def answer(sections, terms=()):
    return json.dumps({"title": "Widgets", "sections": sections, "terms": list(terms)})


@pytest.fixture
def provider(monkeypatch):
    # 假的网络 (fake)：reply 可以是文字、dict 或者异常
    class Fake:
        reply = answer([section(1, 1, 2)])

    fake = Fake()
    fake.requests = []

    def urlopen(request, timeout):
        fake.requests.append(request)
        if isinstance(fake.reply, Exception):
            raise fake.reply
        body = fake.reply
        if isinstance(body, str):
            message = {"content": body}
            body = {"message": message, "choices": [{"message": message}]}
        return BytesIO(json.dumps(body).encode())

    monkeypatch.setattr("app.llm.urlopen", urlopen)
    return fake


def post(**changes):
    body = {"sentences": LINES, "language": "it", "provider": "deepseek", "model": "m"} | changes
    return client.post("/outline", json=body, headers={"X-Provider-Key": "secret"})


def test_cloud_request(provider):
    assert post().json()["sections"][0]["points"][1]["index"] == 2
    request = provider.requests[0]
    sent = json.loads(request.data)
    assert request.full_url == "https://api.deepseek.com/chat/completions"
    assert request.get_header("Authorization") == "Bearer secret"
    assert sent["response_format"] == {"type": "json_object"}
    assert "Italian" in sent["messages"][0]["content"]
    assert sent["messages"][1]["content"].startswith("0 Good morning.\n1 State")


def test_local_request_sets_the_context_and_never_sends_the_key(provider):
    assert post(provider="ollama").status_code == 200
    request = provider.requests[0]
    assert request.full_url == "http://127.0.0.1:11434/api/chat"
    assert request.get_header("Authorization") is None
    assert json.loads(request.data)["options"]["num_ctx"] == 32768


def test_entries_without_a_real_sentence_are_dropped(provider):
    term = {"translation": "stato", "definition": "dati"}
    provider.reply = answer(
        [section(2, 2, 99, title="Second"), section(-1, 1, 0, title="First"), section(1, 50, title="Invented")],
        [{"index": 1, "term": "state"} | term, {"index": 0, "term": "state"} | term, {"index": 9, "term": "x"} | term])
    result = post().json()
    assert [(s["title"], s["index"], [p["index"] for p in s["points"]]) for s in result["sections"]] == [
        ("First", 0, [0, 1]), ("Second", 2, [2])]
    assert [t["index"] for t in result["terms"]] == [1]


def test_glossary_goes_to_the_model(provider):
    post(terms=["Breakpoint: a screen width"] + ["x: y"] * 100)
    prompt = json.loads(provider.requests[0].data)["messages"][0]["content"]
    assert "in this course:\nBreakpoint: a screen width\n" in prompt
    assert prompt.count("x: y") == 59
    post()
    assert "in this course" not in json.loads(provider.requests[1].data)["messages"][0]["content"]


def test_markdown_block_is_accepted(provider):
    provider.reply = f"```json\n{provider.reply}\n```"
    assert post().status_code == 200


@pytest.mark.parametrize("reply", ["", "Sorry, I can't", '{"title": "x"}', answer([]), answer([section(0, 77)])])
def test_useless_answers(provider, reply):
    provider.reply = reply
    assert post().status_code == 502


@pytest.mark.parametrize("code,status,text", [(401, 401, "key"), (402, 402, "credit"), (429, 429, "credit"),
                                              (404, 404, "model"), (400, 502, "400"), (500, 502, "500")])
def test_provider_errors_are_explained(provider, code, status, text):
    provider.reply = HTTPError("url", code, "secret detail", {}, None)
    response = post()
    assert response.status_code == status
    assert text in response.json()["detail"]
    assert "secret" not in response.text


def test_unreachable(provider):
    provider.reply = URLError("refused")
    assert "Ollama" in post(provider="ollama").json()["detail"]
    assert "provider" in post().json()["detail"]


def test_invalid_input(provider):
    assert post(provider="http://evil").status_code == 404
    assert post(language="xx").status_code == 422
    assert post(sentences=[]).status_code == 422
    assert provider.requests == []


def test_models(provider):
    provider.reply = {"data": [{"id": "models/b"}, {"id": "a"}]}
    assert client.get("/providers/gemini/models", headers={"X-Provider-Key": "k"}).json() == ["a", "b"]
    assert provider.requests[0].get_header("Authorization") == "Bearer k"
    assert client.get("/providers/other/models").status_code == 404
    provider.reply = {"data": None}
    assert client.get("/providers/ollama/models").json() == []
    provider.reply = HTTPError("url", 400, "", {}, None)
    assert client.get("/providers/gemini/models").status_code == 401
