from app.transcriber import MAX_TERMS, MAX_WORDS, Word, hotwords, split_sentences


def words(*texts):
    return [Word(start=i, end=i + 0.5, text=t) for i, t in enumerate(texts)]


def test_splits_at_the_end_of_a_sentence():
    result = split_sentences(words(" Hello", " everyone.", " Any", " questions?"))
    assert [s.text for s in result] == ["Hello everyone.", "Any questions?"]
    assert (result[1].start, result[1].end) == (2, 3.5)
    assert len(result[1].words) == 2


def test_chinese_has_no_spaces():
    result = split_sentences(words("大家", "好。", "开始", "上课。"))
    assert [s.text for s in result] == ["大家好。", "开始上课。"]


def test_keeps_text_without_final_punctuation():
    assert [s.text for s in split_sentences(words(" See", " you"))] == ["See you"]


def test_decimals_do_not_end_a_sentence():
    assert len(split_sentences(words(" About", " 3.5", " seconds."))) == 1


def test_cuts_very_long_sentences():
    result = split_sentences(words(*[" word"] * (MAX_WORDS + 1)))
    assert [len(s.words) for s in result] == [MAX_WORDS, 1]


def test_silence():
    assert split_sentences([]) == []


def test_hotwords_keep_order_and_drop_duplicates():
    assert hotwords(["Riverpod", " setState ", "", "Riverpod"]) == "Riverpod, setState"


def test_no_hotwords_without_terms():
    assert hotwords([]) is None
    assert hotwords(["  "]) is None


def test_hotwords_are_limited():
    terms = [f"term{i}" for i in range(MAX_TERMS + 5)]
    assert hotwords(terms).split(", ") == terms[:MAX_TERMS]
