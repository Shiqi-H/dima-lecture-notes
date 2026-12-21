from app.suspicious import find_suspects, similarity

TERMS = ["Riverpod", "Widget", "setState", "Firestore"]


def test_similarity():
    assert similarity("Widget", "widget") == 1
    assert similarity("abc", "xyz") == 0
    assert similarity("", "") == 1
    assert 0.7 < similarity("widgett", "widget") < 1


def test_single_word():
    [s] = find_suspects("we wrap it in a Widgit".split(), TERMS)
    assert (s.start, s.length, s.suggestion) == (5, 1, "Widget")


def test_words_joined():
    # the speech service often splits a term in two
    [s] = find_suspects("then call set states here".split(), TERMS)
    assert (s.text, s.suggestion) == ("set states", "setState")


def test_split_term():
    [s] = find_suspects("save it in fire store".split(), TERMS)
    assert (s.text, s.suggestion, s.score) == ("fire store", "Firestore", 1)


def test_three_words():
    [s] = find_suspects("we use river pot now".split(), TERMS + ["React Native"])
    assert s.suggestion == "Riverpod"
    [s] = find_suspects("in re act native".split(), ["React Native"])
    assert (s.length, s.suggestion) == (3, "React Native")


def test_correct_terms_are_not_flagged():
    assert find_suspects("Riverpod and Firestore and setState".split(), TERMS) == []


def test_short_and_unrelated_words_are_ignored():
    assert find_suspects("the river is a nice place to walk".split(), TERMS) == []


def test_threshold():
    words = ["Riverpot"]
    assert find_suspects(words, TERMS, threshold=0.9) == []
    assert find_suspects(words, TERMS, threshold=0.8)[0].suggestion == "Riverpod"


def test_empty_glossary():
    assert find_suspects(["anything"], []) == []


def test_correct_phrase_does_not_absorb_previous_word():
    assert not find_suspects("in React Native".split(), ["React Native"])
