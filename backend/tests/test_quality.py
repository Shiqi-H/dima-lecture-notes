from app.quality import find_issues, has_repeated_phrase, repeated_sentences
from app.transcriber import Sentence


def sentences(*texts):
    return [Sentence(start=i, end=i + 1, text=t, words=[]) for i, t in enumerate(texts)]


def test_three_identical_sentences():
    result = repeated_sentences(
        sentences("Hello.", "Thank you.", "Thank you.", "Thank you.", "Bye.")
    )
    assert [(i.start, i.end) for i in result] == [(1, 4)]


def test_two_identical_sentences_are_fine():
    assert repeated_sentences(sentences("Yes.", "Yes.", "Next slide.")) == []


def test_punctuation_and_case_do_not_matter():
    result = repeated_sentences(
        sentences(
            "so this is the idea", "So this is the idea.", "So, this is the idea!"
        )
    )
    assert len(result) == 1


def test_run_at_the_end():
    result = repeated_sentences(sentences("Start.", "Okay.", "Okay.", "Okay."))
    assert [(i.start, i.end) for i in result] == [(1, 4)]


def test_two_separate_runs():
    texts = ["A b c."] * 3 + ["Something else."] + ["D e f."] * 4
    assert len(repeated_sentences(sentences(*texts))) == 2


def test_repeated_phrase_inside_a_sentence():
    assert has_repeated_phrase("We call the provider the provider the provider here")
    assert has_repeated_phrase("effects effects effects")


def test_normal_sentences_have_no_repeated_phrase():
    assert not has_repeated_phrase("The state is lifted to the parent widget.")
    assert not has_repeated_phrase("very very important")
    assert not has_repeated_phrase("")


def test_find_issues_sorted_by_time():
    texts = ["I mean I mean I mean.", "Fine."] + ["Thanks."] * 3
    result = find_issues(sentences(*texts))
    assert [(i.kind, i.start) for i in result] == [
        ("repeated_phrase", 0),
        ("repeated_sentences", 2),
    ]
