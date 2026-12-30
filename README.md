# Jeopardy Daily for Tronbyt

Shows one Jeopardy clue a day on a 64x32 Tronbyt display, using
[Cluebase](https://github.com/lukelavin/cluebase). Each loop shows:

1. Today's category and dollar value
2. Today's clue, scrolling if it's long
3. Yesterday's answer

The first day is December 26, 2026, so the first answer appears on the 27th.
The date changes at midnight in the timezone set for your device.

## Install

1. Build the upload file (needs Python 3.9 or newer):

   ```sh
   python3 build.py
   ```

2. In your Tronbyt server, open your device, choose **Add App**, and upload
   `jeopardy_daily.zip`.
3. Add the uploaded app to the device and set its **Display Time** to 10 seconds.
   Leave **Show Full Animation** on Auto.

Display Time is a minimum: the Tronbyt firmware only checks it between loops, so
a loop always finishes, but another full one starts if there's any time left. A
loop lasts 12 to 22 seconds, so 10 plays it exactly once.

**Scroll speed** can be slow, medium (the default) or fast. The speed is the same
every day, so longer clues take longer to show.

## Where the clues come from

The public Cluebase API is offline, so `build.py` takes the clues from the
database dump in Cluebase's GitHub repository (games up to 2019) and bundles ten
years' worth into the zip. The app never needs the internet. After December 25,
2036 it starts again from the first clue.

Clues that need a picture or video, or are too long to read comfortably, are
skipped. The date alone decides the clue, so every device shows the same one.
Rebuilding gives the same clues unless you change `SEED` or the filters in
`build.py`.

The clue text belongs to its owners, so the generated files are left out of git.

## Preview another day

With [pixlet](https://github.com/tronbyt/pixlet) installed, after running
`build.py`:

```sh
pixlet render . date=2026-12-27 -m 8 -o preview.webp
```
