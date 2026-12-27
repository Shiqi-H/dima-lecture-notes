"""Bounded PDF alignment."""
import math
import re
from collections import Counter
from typing import Annotated

from fastapi import APIRouter, Form, HTTPException, UploadFile
from pydantic import Field, StringConstraints, TypeAdapter
from pypdf import PdfReader

router = APIRouter()
Text = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=2000)]
Sentences = Annotated[list[Text], Field(min_length=1, max_length=5000)]


def tokens(text):
    return set(re.findall(r"[a-zÀ-ÿ0-9]{3,}|[一-鿿]", text.lower())) - {
        "the", "and", "for", "are", "this", "that", "with", "from", "you",
        "have", "will", "can", "our", "del", "che", "con", "per", "una",
    }


def align(pages: list[str], sentences: list[str]) -> list[int | None]:
    """Maximum-weight ordered matching with free skips on either axis."""
    terms = [tokens(page[:6000]) for page in pages]
    frequency = Counter(word for page in terms for word in page)
    weights = {w: 1 + math.log(len(pages) / count) for w, count in frequency.items()}
    speech = [tokens(s) for s in sentences]
    previous = [0.] * (len(speech) + 1)
    directions = []
    for page in terms:
        row = [0.]
        moves = bytearray(len(previous))
        for j, words in enumerate(speech, 1):
            overlap = words & page
            score = 0.
            if len(overlap) >= 2 or (len(page) == 1 and overlap):
                score = sum(weights[w] for w in overlap) / math.sqrt(len(page))
            best = max(previous[j], row[-1])
            if score and previous[j-1] + score > best:
                moves[j] = 2
                best = previous[j-1] + score
            elif row[-1] >= previous[j]:
                moves[j] = 1
            row.append(best)
        directions.append(moves)
        previous = row
    result = [None] * len(pages)
    i, j = len(pages), len(speech)
    while i and j:
        move = directions[i-1][j]
        if move == 2:
            result[i-1] = j-1
        i -= move != 1
        j -= move != 0
    return result


@router.post("/slides")
def slides(file: UploadFile, sentences: Annotated[str, Form()]):
    if (file.size or 0) > 25000000:
        raise HTTPException(413, "Maximum PDF size is 25 MB")
    try:
        speech = TypeAdapter(Sentences).validate_json(sentences)
        reader = PdfReader(file.file)
        if reader.is_encrypted or not 1 <= len(reader.pages) <= 200:
            raise ValueError()
        pages = [page.extract_text().strip() for page in reader.pages]
    except Exception as exc:
        raise HTTPException(422, "Use an unlocked PDF with 1 to 200 pages and valid sentences") from exc
    return [{"title": text.split("\n")[0][:90], "index": index}
            for text, index in zip(pages, align(pages, speech))]
