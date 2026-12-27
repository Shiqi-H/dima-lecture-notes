# Lecture Notes for iOS

The assessment criteria are in the course introduction, pages 6–9. The team must present in person on an official date unless an exception applies. Use a running app on a real device or simulator. The lab weather app illustrates framework patterns.

- [Design and testing](Design-and-testing.pdf) covers architecture, interaction, storage, tests and limitations. To change it, edit `design_document.py` and run it. The slides work the same way, with `presentation.py`.
- [Technical presentation](Presentation.pdf) accompanies the live demo.
- [Storage decisions](storage.md), [handout target](note-format.md) and [original checklist](requirements-checklist.md) preserve the design context.
- [Verification output](evidence.txt) records the automated run. Reproduction commands are in the root README.

## Rehearse on iOS

1. Follow the root README. Run `./scripts/ios-demo.sh audio` on macOS to generate two synthetic recordings from the supplied scripts. Copy the WAV files and corresponding PDFs from docs/demo into Files on the simulator or device. Use only material you have permission to process.
2. Register a disposable account. Import storage.wav and widgets.wav as DIMA lectures before the talk. Wait for transcription on the Mac. Use Notes to align each matching PDF. Open the eye icon and verify the renderer. Tap a timestamp and verify playback through the device speaker.
3. Choose Chinese or Italian in Settings. Open the course glossary, search for Widget and edit a term. From a sentence menu add a term with the quoted example. Prepare the outline before the talk. Open Outline, tap a point to hear it, then open the mind map. Set an exam date, schedule a reminder, then check permission denial and cancellation.
4. Sign in on an iPad or resize the simulator. Check the two-pane library. Device-local files require the importing device. Rehearse offline with already loaded transcripts. Keep the two prepared lectures available if a new transcription takes longer than the demo.

## Speaking plan

| Minutes | Presenter | Content |
|---|---|---|
| 0–3 | 1 | Explain the search problem and trace a recording through the architecture. |
| 3–6 | 2 | Explain storage boundaries, the ordered alignment algorithm and the unmatched page. |
| 6–9 | 3 | Demonstrate a real seek, page preview, correction, outline and mind map in the running app. |
| 9–12 | Team | Explain coverage, the regression and outstanding device checks. |
| 12–15 | Team | Questions. |

## Acceptance still requiring hardware or services

See the [iOS test record](ios-testing.md) for completed checks. Verify manual iOS Files import, PDF pinch zoom, VoiceOver, local network consent, reminder delivery, rotation and split view. Verify a signed build before a physical-device demo. Record any defects and rerun after changes. Cloud providers were tested with fixtures and rejected keys only. The outlines were tried with `qwen3.5:9b` on Ollama: about 20 seconds for a demo recording. Read them before the talk, a model can be wrong. No cloud deployment is required for the local demo.
