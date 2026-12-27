import json
from typing import Annotated
from urllib.error import HTTPError
from urllib.request import Request, urlopen

from fastapi import APIRouter, Header, HTTPException

router = APIRouter()
Key = Annotated[str, Header(alias="X-Provider-Key")]

OLLAMA = "http://127.0.0.1:11434"

# 这些厂商的接口格式都和 OpenAI 一样 (compatible)，加新的就加一行
URLS = {
    "ollama": OLLAMA + "/v1",
    "openai": "https://api.openai.com/v1",
    "deepseek": "https://api.deepseek.com",
    "kimi": "https://api.moonshot.ai/v1",
    "kimi-cn": "https://api.moonshot.cn/v1",
    "qwen": "https://dashscope-intl.aliyuncs.com/compatible-mode/v1",
    "qwen-cn": "https://dashscope.aliyuncs.com/compatible-mode/v1",
    "gemini": "https://generativelanguage.googleapis.com/v1beta/openai",
}

ERRORS = {
    401: "The provider rejected this API key",
    402: "This account has no credit left",
    403: "This API key cannot use this model",
    404: "The provider does not know this model",
    429: "Too many requests or no credit left. Try again later",
}


def send(url, key, body=None, timeout=20):
    headers = {"Content-Type": "application/json"}
    if key != "":
        headers["Authorization"] = "Bearer " + key
    data = None
    if body is not None:
        data = json.dumps(body).encode()

    try:
        with urlopen(Request(url, data, headers), timeout=timeout) as res:
            return json.load(res)
    except HTTPError as e:
        code = e.code
        # Gemini 的 key 错了返回 400，不是 401
        if code == 400 and body is None:
            code = 401
        if code in ERRORS:
            raise HTTPException(code, ERRORS[code])
        raise HTTPException(502, f"The provider answered with an error ({code})")
    except OSError:
        if url.startswith(OLLAMA):
            raise HTTPException(502, "Ollama is not running on the server")
        raise HTTPException(502, "Could not reach the provider")


def ask(provider, key, model, prompt, text, schema):
    body = {"model": model, "stream": False}

    if provider == "ollama":
        body["messages"] = [
            {"role": "system", "content": prompt},
            {"role": "user", "content": text},
        ]
        body["format"] = schema
        body["think"] = False
        # 默认的上下文 (context) 太短，长的课会被截断
        body["options"] = {"num_ctx": 32768, "temperature": 0.2, "num_predict": 8000}
        res = send(OLLAMA + "/api/chat", "", body, 900)
        return res["message"]["content"]

    prompt = prompt + "\nAnswer with JSON that follows this schema:\n" + json.dumps(schema)
    body["messages"] = [
        {"role": "system", "content": prompt},
        {"role": "user", "content": text},
    ]
    body["response_format"] = {"type": "json_object"}
    res = send(URLS[provider] + "/chat/completions", key, body, 600)
    return res["choices"][0]["message"]["content"]


@router.get("/providers/{provider}/models")
def models(provider: str, key: Key = "") -> list[str]:
    if provider not in URLS:
        raise HTTPException(404, "Unknown provider")
    res = send(URLS[provider] + "/models", key)
    names = []
    for m in res["data"] or []:   # Ollama 没有模型时 data 是 null
        names.append(m["id"].replace("models/", ""))
    return sorted(names)
