# Output format of a processed lecture

Before building the lecture screen we made study handouts from two of our
recorded lectures. They are the kind of notes we want to study from, so we use
their structure as the target (the handouts themselves stay out of the repo).
This file says which parts of a handout the app can produce on its own and
which parts it can't.

## Structure of a handout

Every handout has the same parts:

1. **Header**: course, date, recording length, slide file and page range.
2. **Time navigation**: one row per section, with time range, title, slide pages
   and labels. Made-up example of the shape:

   | Time | Section | Slides | Labels |
   |---|---|---|---|
   | 12:00–20:30 | §3 Some topic | p10–14 | |
   | 20:30–31:05 | §4 Next topic | p15–19 | emphasis |

3. **Labels summary**: what the professor marked as exam info, important,
   course announcement, "we'll see it later", with the timestamp.
4. **Sections**: explanation in order, with the professor's own words quoted
   with a timestamp, and the slide shown next to it.
5. **Slides not covered**: pages in the range that nobody talked about.
6. **To check**: table of unclear points (time, what is unclear, what to check
   when listening again, priority).
7. **Quick review**: 10–15 questions, each pointing to a section.
8. **Term index**: English term, translation, section where it first appears.

## What the app can generate

| Handout part | In the app | Comes from |
|---|---|---|
| Header | Lecture info | import + slide PDF |
| Time navigation | Slide timeline: each page with the second where it starts, tap to seek | slide alignment |
| Sections | Groups of transcript sentences, one per slide range | slide alignment |
| Slides not covered | Pages with no time assigned | slide alignment |
| To check | List of suspicious words, tap to jump and fix | suspicious words |
| Quick review | Not generated. The app writes an outline and a mind map with timestamps instead | outline (LLM) |
| Term index | Course glossary, each term with the sentences where it appears | glossary |
| Labels summary | Only partly: we can look for phrases like "important" or "in the exam", but not decide what is really important | keyword search, later |

## What it can't generate

- The explanations, "additional notes" and comparisons. These were written by
  people, not taken from the recording.
- The meaning of unclear sentences. The app can only flag them (To check), not
  fix them.
- Where the professor points on the slide. We don't have the video, only audio.

## Data model consequence

The alignment result is a list of `(page, startSec)`, the same as `slides/{page}`
in the Firestore model. Sections and the "not covered" list are computed from it
in the app, so we don't store them twice.

Implementation note: the current study document stores an ordered pages array. Each anchor keeps a sentence index, and the app derives its start time from the transcript. A null index means there was insufficient evidence.
