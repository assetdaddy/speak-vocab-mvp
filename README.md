# Speak Vocab (Flutter MVP)

Ad-free, kid-friendly "말해보카" style SRS vocabulary app.

## Run

```bash
flutter pub get
flutter run
```

## What works

- Loads `assets/words.csv`
- Simple session: due + 15 new cards
- Leitner SRS 1→5 (0/1/3/7/14 days)
- In-session re-try for wrong answers

## Next steps (optional)

- Swap in SQLite persistence
- Add speech recognition (speech_to_text)
- Add audio playback (just_audio)
- Parent dashboard
- Import your own CSV

## CSV schema

```
word,meaning_ko,pos,phonics,example_en,example_ko,image_asset,audio_asset,grade_level
```