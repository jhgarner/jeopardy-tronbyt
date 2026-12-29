"""
Applet: Jeopardy Daily
Summary: Daily Jeopardy clue
Description: Shows one Jeopardy clue a day from Cluebase, plus yesterday's answer.
Author: jhgarner
"""

load("clues.tsv", clues_file = "file")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

# Day 0. There's no "yesterday's answer" on this day.
FIRST_DAY = "2026-12-26"

BLUE = "#060ce9"
GOLD = "#ffcc33"
WHITE = "#ffffff"

WIDTH = 64
HEIGHT = 32

# Milliseconds per pixel of scrolling. Also the length of every frame.
SCROLL_SPEEDS = {
    "slow": 180,
    "medium": 140,
    "fast": 90,
}
DEFAULT_SPEED = "medium"

def main(config):
    frame_ms = SCROLL_SPEEDS[config.get("speed", DEFAULT_SPEED)]
    day = day_number(config)
    clues = clues_file.readall().strip().split("\n")
    today = get_clue(clues, day)

    scenes = [
        hold(category_card(today), 2500, frame_ms),
        clue_scene(today["clue"], frame_ms),
    ]

    if day > 0:
        yesterday = get_clue(clues, day - 1)
        scenes.append(hold(answer_card(yesterday), 5000, frame_ms))

    return render.Root(
        delay = frame_ms,
        show_full_animation = True,
        child = render.Sequence(children = scenes),
    )

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Dropdown(
                id = "speed",
                name = "Scroll speed",
                desc = "How fast long clues scroll.",
                icon = "gaugeHigh",
                default = DEFAULT_SPEED,
                options = [
                    schema.Option(display = "Slow", value = "slow"),
                    schema.Option(display = "Medium", value = "medium"),
                    schema.Option(display = "Fast", value = "fast"),
                ],
            ),
        ],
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

def hold(widget, ms, frame_ms):
    return render.Animation(children = [widget] * (ms // frame_ms))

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

def clue_scene(text, frame_ms):
    clue = render.WrappedText(
        content = text,
        font = "tb-8",
        color = WHITE,
        align = "center",
        width = WIDTH,
        wordbreak = True,
    )

    # Widgets can't report their size, but a marquee that scrolls its child
    # right off the screen has one frame per pixel of the child's height.
    height = render.Marquee(
        scroll_direction = "vertical",
        height = HEIGHT,
        offset_end = HEIGHT,
        child = clue,
    ).frame_count()
    if height <= HEIGHT:
        return hold(render.Box(color = BLUE, child = clue), 6000, frame_ms)

    # Pause on the first lines, scroll, then pause on the last lines.
    last = height - HEIGHT
    offsets = [0] * (2000 // frame_ms) + list(range(last)) + [last] * (2500 // frame_ms)
    return render.Stack(
        children = [
            render.Box(color = BLUE),
            render.Animation(
                children = [render.Padding(pad = (0, -y, 0, 0), child = clue) for y in offsets],
            ),
        ],
    )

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
