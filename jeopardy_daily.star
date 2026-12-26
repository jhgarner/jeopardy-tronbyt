"""
Applet: Jeopardy Daily
Summary: Daily Jeopardy clue
Description: Shows one Jeopardy clue a day from Cluebase, plus yesterday's answer.
Author: jhgarner
"""

load("clues.tsv", clues_file = "file")
load("render.star", "render")
load("time.star", "time")

# Day 0. There's no "yesterday's answer" on this day.
FIRST_DAY = "2026-12-26"

BLUE = "#060ce9"
GOLD = "#ffcc33"
WHITE = "#ffffff"

WIDTH = 64
HEIGHT = 32
FRAME_MS = 90

def main(config):
    day = day_number(config)
    clues = clues_file.readall().strip().split("\n")
    today = get_clue(clues, day)

    scenes = [
        hold(category_card(today), 2500),
        clue_scene(today["clue"]),
    ]

    if day > 0:
        yesterday = get_clue(clues, day - 1)
        scenes.append(hold(answer_card(yesterday), 5000))

    return render.Root(
        delay = FRAME_MS,
        show_full_animation = True,
        child = render.Sequence(children = scenes),
    )

# --- Choosing a clue ---

def day_number(config):
    """Days since FIRST_DAY in the device's timezone, never negative."""

    # "date" (YYYY-MM-DD) is only for previewing other days with pixlet.
    date = config.get("date")
    if not date:
        now = time.now()
        tz = config.get("$tz")
        if tz:
            now = now.in_location(tz)
        date = now.format("2006-01-02")

    # Both parse as midnight UTC, so daylight saving can't skew the count.
    elapsed = time.parse_time(date, "2006-01-02") - time.parse_time(FIRST_DAY, "2006-01-02")
    return max(0, int(elapsed.hours / 24))

def get_clue(clues, day):
    """The clue for a day. Starts over after the last one."""
    category, value, clue, answer = clues[day % len(clues)].split("\t")
    return {"category": category, "value": value, "clue": clue, "answer": answer}

# --- Drawing ---

def hold(widget, ms):
    return render.Animation(children = [widget] * (ms // FRAME_MS))

def fitted_text(text, height, color):
    """Centered text in the regular font, or a tiny one if it wouldn't fit."""
    font = "tb-8" if fits(text, WIDTH // 5, height // 8) else "tom-thumb"
    return render.WrappedText(
        content = text,
        font = font,
        color = color,
        align = "center",
        width = WIDTH,
        wordbreak = True,
    )

def fits(text, columns, rows):
    used = 1
    length = 0
    for word in text.split(" "):
        if len(word) > columns:
            return False
        if length and length + 1 + len(word) > columns:
            used += 1
            length = len(word)
        else:
            length += len(word) + (1 if length else 0)
    return used <= rows

def category_card(clue):
    return render.Box(
        color = BLUE,
        child = render.Column(
            cross_align = "center",
            children = [
                render.Box(
                    height = 24,
                    child = fitted_text(clue["category"], 24, WHITE),
                ),
                render.Text("$" + clue["value"], color = GOLD),
            ],
        ),
    )

def clue_scene(text):
    scroller = render.Marquee(
        scroll_direction = "vertical",
        height = HEIGHT,
        align = "center",
        # Pause on the first lines, then scroll until the clue has left.
        offset_end = HEIGHT,
        delay = 2000 // FRAME_MS,
        child = render.WrappedText(
            content = text,
            font = "tb-8",
            color = WHITE,
            align = "center",
            width = WIDTH,
            wordbreak = True,
        ),
    )
    if scroller.frame_count() == 1:
        return hold(render.Box(color = BLUE, child = scroller), 6000)
    return render.Box(color = BLUE, child = scroller)

def answer_card(clue):
    return render.Column(
        children = [
            render.Box(
                height = 8,
                color = BLUE,
                child = render.Text("YESTERDAY WAS:", font = "tom-thumb"),
            ),
            render.Box(
                height = 24,
                child = fitted_text(clue["answer"], 24, GOLD),
            ),
        ],
    )
