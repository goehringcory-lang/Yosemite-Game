"""Paper things: one small family of shapes (page, card, postcard, envelope,
tag, book, photo, map scrap, board) drawn from a shared template, each with
one bold emblem or shape so they tell apart at 16 px. Light from the upper
left: lit top/left edge, shaded bottom/right edge, folded corner top-right."""
from masters._px import Canvas

# paper tones: (lit edge, base, shade, dark shade)
WHITE = ("accent3", "granite5", "granite4", "granite3")
OLD = ("accent3", "tan3", "tan2", "tan1")
SEPIA = ("tan3", "tan3", "tan2", "tan1")
INK = "granite2"  # text lines, never the rim colour


def sheet(c, x, y, w, h, tone=WHITE, fold=False, round_=False):
    lt, base, sh, dk = tone
    c.rect(x, y, w, h, base)
    c.hline(x, x + w - 1, y, lt)
    c.vline(x, y, y + h - 1, lt)
    c.hline(x + 1, x + w - 1, y + h - 1, sh)
    c.vline(x + w - 1, y + 1, y + h - 1, sh)
    c.px(x + w - 1, y + h - 1, dk)
    if fold:
        c.px(x + w - 2, y, None)
        c.px(x + w - 1, y, None)
        c.px(x + w - 1, y + 1, None)
        c.px(x + w - 2, y + 1, dk)
    if round_:
        for cx, cy in ((x, y), (x + w - 1, y), (x, y + h - 1), (x + w - 1, y + h - 1)):
            c.px(cx, cy, None)


def lines(c, x, y, widths, col=INK, gap=2):
    for i, w in enumerate(widths):
        c.hline(x, x + w - 1, y + i * gap, col)


def emb(c, x, y, rows, legend):
    c.grid(x, y, rows, legend)


def page(c, tone=WHITE, w=9, h=11):
    sheet(c, 1, 0, w, h, tone, fold=True)
    return 1


def book(c, x, y, w, h, cover, spine, hi, sh):
    c.rect(x, y, w, h, cover)
    c.hline(x, x + w - 1, y, hi)
    c.vline(x, y, y + h - 1, spine)
    c.vline(x + 1, y + 1, y + h - 2, hi)
    c.hline(x + 1, x + w - 1, y + h - 1, sh)
    c.vline(x + w - 1, y + 1, y + h - 1, sh)
    c.px(x, y, hi)
    # page block peeking under the cover
    c.hline(x + 2, x + w - 2, y + h - 1, "granite5")


def board(c, x, y, w, h):
    c.rect(x, y, w, h, "bark2")
    c.hline(x, x + w - 1, y, "bark3")
    c.vline(x, y, y + h - 1, "bark3")
    c.hline(x + 1, x + w - 1, y + h - 1, "bark1")
    c.vline(x + w - 1, y + 1, y + h - 1, "bark1")


def pic(c, x, y, w, h, sky, ground):
    c.rect(x, y, w, h, sky)
    c.rect(x, y + h - 1, w, 1, ground)


# ---------------------------------------------------------------- rounds
ROUND_TONES = {
    "glen": (("accent3", "merced5", "merced4", "merced3"),
             ["..b..", ".bbb.", "bbwbb", "bbbbb", ".bbb."],
             {"b": "merced2", "w": "merced5"}),
    "may": (("accent3", "tan3", "tan2", "tan1"),
            [".ggg.", "ggGgg", "ggggg", "bbbbb", "bwbwb"],
            {"g": "granite3", "G": "granite5", "b": "merced2", "w": "merced4"}),
    "sunrise": (("accent3", "amber3", "amber2", "amber1"),
                ["..a..", "a.a.a", ".aaa.", "aaaaa", "ggggg"],
                {"a": "amber0", "g": "pine2"}),
    "merced": (("accent3", "meadow3", "meadow2", "meadow1"),
               ["..p..", ".ppp.", "ppppp", "..t..", "..t.."],
               {"p": "pine1", "t": "bark2"}),
    "vogelsang": (("granite5", "granite4", "granite3", "granite2"),
                  ["..u..", ".uuu.", "uuuuu", "uuduu", "uuduu"],
                  {"u": "accent0", "d": "night0"}),
}


def rounds(key):
    def paint():
        tone, rows, leg = ROUND_TONES[key]
        c = Canvas(12, 12)
        page(c, tone)
        emb(c, 3, 2, rows, leg)
        lines(c, 2, 8, [6, 4], tone[3] if False else INK)
        return c.done()
    return paint


# ------------------------------------------------------------------ items
def wilderness_permit():
    c = Canvas(12, 12)
    page(c)
    c.rect(2, 1, 6, 3, "pine2")
    c.hline(2, 7, 1, "pine3")
    emb(c, 4, 1, [".p.", "ppp"], {"p": "meadow2"})
    lines(c, 2, 5, [6, 5])
    c.rect(6, 8, 3, 2, "accent2")
    c.px(6, 8, "accent1")
    lines(c, 2, 9, [3], INK)
    return c.done()


def postcard(c, x=0, y=2, w=12, h=8, tone=WHITE):
    sheet(c, x, y, w, h, tone)


def hiker_postcard():
    c = Canvas(12, 12)
    postcard(c)
    c.rect(1, 3, 6, 6, "merced4")
    c.hline(1, 6, 8, "meadow1")
    c.hline(1, 6, 7, "meadow0")
    emb(c, 2, 4, ["..G.", ".GGg", "GGGg"], {"G": "granite3", "g": "granite2"})
    c.px(3, 4, "granite5")
    c.rect(9, 3, 2, 2, "accent2")
    lines(c, 8, 6, [3, 3], INK)
    return c.done()


def old_village_postcard():
    c = Canvas(12, 12)
    postcard(c, tone=OLD)
    c.rect(1, 3, 10, 6, "tan3")
    c.hline(1, 10, 8, "tan2")
    emb(c, 1, 4, ["....tt...tt.", "...tttt.tttt", ".bbbbbbbbbbb"][0:0] or [], {})
    # sepia hills and two village houses with red roofs
    c.hline(1, 10, 5, "tan3")
    emb(c, 1, 5, ["tt.....ttt", "TTT..tTTTT", "TTTTTTTTTT"], {"t": "tan2", "T": "tan1"})
    emb(c, 2, 5, ["rr", "ww"], {"r": "accent2", "w": "accent3"})
    emb(c, 6, 6, ["rrr", "www"], {"r": "accent2", "w": "accent3"})
    return c.done()


def union_firefall_postcard():
    c = Canvas(12, 12)
    postcard(c)
    c.rect(1, 3, 10, 6, "night0")
    c.rect(1, 3, 10, 2, "night1")
    c.rect(1, 7, 10, 2, "granite1")
    emb(c, 1, 4, ["..gg.....", ".ggg.aa.g"][0:0] or [], {})
    c.rect(1, 5, 4, 3, "granite1")
    c.rect(8, 5, 3, 3, "granite1")
    # the fall of fire pouring off the cliff
    c.vline(5, 4, 8, "amber2")
    c.vline(6, 5, 8, "amber1")
    c.vline(5, 4, 5, "amber3")
    c.px(4, 8, "amber2")
    c.px(7, 8, "amber2")
    c.px(2, 3, "granite5")
    return c.done()


def hsc_patrol_log():
    c = Canvas(12, 12)
    book(c, 1, 0, 10, 12, "pine2", "pine1", "pine3", "pine1")
    emb(c, 4, 2, ["aaaaa", "aAAAa", "aAAAa", ".aAa.", "..a.."],
        {"a": "oak2", "A": "oak3"})
    lines(c, 4, 8, [5], "pine3")
    return c.done()


def hsc_vogelsang_sign():
    c = Canvas(12, 12)
    c.rect(5, 6, 2, 5, "bark2")
    c.vline(5, 6, 10, "bark3")
    c.vline(6, 6, 10, "bark1")
    board(c, 0, 0, 12, 6)
    for x in (1, 2, 4, 6, 7, 9, 10):
        c.px(x, 2, "bark1")
    for x in (1, 4, 6, 9):
        c.px(x, 3, "bark1")
    c.hline(2, 4, 4, "bark3")
    c.hline(7, 9, 4, "bark3")
    c.px(1, 1, "granite3")
    c.px(10, 1, "granite3")
    return c.done()


def faded_letter():
    c = Canvas(12, 12)
    sheet(c, 0, 2, 12, 8, OLD)
    for i in range(5):
        c.px(1 + i, 3 + i // 2 * 1 if False else 3 + (i * 3) // 5, "tan2")
        c.px(10 - i, 3 + (i * 3) // 5, "tan2")
    c.rect(5, 5, 3, 3, "accent2")
    c.px(5, 5, "accent1")
    c.px(7, 7, "amber0")
    return c.done()


def evies_recipe_card():
    c = Canvas(12, 12)
    sheet(c, 0, 2, 12, 8, WHITE)
    c.hline(1, 11, 2, "accent2")
    c.hline(0, 0, 2, "accent2")
    emb(c, 1, 4, [".bbb.", "bBBBb", "bBBBb", ".ooo."],
        {"b": "oak2", "B": "oak3", "o": "amber1"})
    lines(c, 7, 4, [4, 4, 3])
    return c.done()


def sparrows_trail_tag():
    c = Canvas(12, 12)
    # string loop and a tag with its corners cut
    emb(c, 4, 0, [".ss.", "s..s", "s..s"], {"s": "bark3"})
    c.px(5, 3, "bark3")
    c.px(6, 3, "bark3")
    sheet(c, 2, 3, 7, 9, ("accent3", "tan3", "tan2", "tan1"))
    for cx, cy in ((2, 3), (8, 3)):
        c.px(cx, cy, None)
    c.px(5, 4, "tan1")
    emb(c, 3, 6, ["..m..", "...m.", "mmmmm", "...m.", "..m.."],
        {"m": "meadow0"})
    return c.done()


def repeat_photograph():
    c = Canvas(12, 12)
    # then (sepia) and now (colour)
    sheet(c, 0, 1, 6, 7, ("granite5", "granite5", "granite4", "granite3"))
    c.rect(1, 2, 4, 5, "tan3")
    emb(c, 1, 3, ["..G.", ".GGG", "GGGG", "tttt"], {"G": "tan1", "t": "tan2"})
    c.px(2, 3, "accent3")
    sheet(c, 6, 4, 6, 7, ("accent3", "granite5", "granite4", "granite3"))
    c.rect(7, 5, 4, 5, "merced4")
    emb(c, 7, 6, ["..W.", ".WWW", "WWWW", "gggg"], {"W": "granite5", "g": "meadow1"})
    c.px(8, 6, "granite3")
    return c.done()


def chongo_book():
    c = Canvas(12, 12)
    book(c, 1, 0, 10, 12, "accent2", "amber0", "accent1", "amber0")
    emb(c, 4, 3, [".aaa.", "a...a", "a.a.a", "a...a", ".aaa."], {"a": "amber3"})
    return c.done()


def crows_book_cover():
    c = Canvas(12, 12)
    book(c, 1, 0, 10, 12, "merced2", "merced0", "merced3", "merced1")
    emb(c, 3, 3, ["bkk....", "kkkkk..", ".kkkkkk", "..kkkk.", "...k.k."],
        {"k": "night0", "b": "amber2"})
    c.px(2, 4, "granite5")
    return c.done()


def crows_prayer_flag():
    c = Canvas(12, 12)
    cols = ["merced3", "granite5", "accent2", "meadow1"]
    c.hline(0, 1, 1, "bark3")
    c.hline(2, 9, 2, "bark3")
    c.hline(10, 11, 1, "bark3")
    c.hline(0, 11, 1, "bark3")
    c.hline(2, 9, 2, "bark3")
    c.hline(0, 11, 0, None) if False else None
    for i, col in enumerate(cols):
        x = i * 3
        c.rect(x, 2 if 1 <= x <= 8 else 2, 2, 6, col)
        c.px(x + 1, 7, None)
        c.px(x + 1, 6, col)
    c.rect(11, 2, 1, 1, None)
    return c.done()


def southside_bird_list():
    c = Canvas(12, 12)
    page(c)
    emb(c, 2, 2, ["..rr.", ".rrrb", "yyyyb", ".yyb.", "..a.."][0:0] or
        ["..rr...", ".rrrr..", "yyyyyyg", ".yyyyg.", "..o.o.."], {"r": "accent2", "y": "oak3", "g": "granite1", "o": "amber1"})
    lines(c, 2, 8, [6, 4])
    return c.done()


def housekeeping_iou():
    c = Canvas(12, 12)
    sheet(c, 0, 1, 12, 10, OLD)
    emb(c, 1, 3, ["XXXX.X.X.X.X", "X...X.X.X"][0:0] or [], {})
    emb(c, 2, 3, ["X.XXX.X.X", "X.X.X.X.X", "X.X.X.X.X", "X.X.X.X.X", "X.XXX.XXX"],
        {"X": "accent2"})
    c.hline(2, 9, 9, "tan1")
    # torn lower right
    c.px(11, 10, None)
    c.px(10, 10, None)
    c.px(11, 9, None)
    return c.done()


def tenaya_map_scrap():
    c = Canvas(12, 12)
    sheet(c, 0, 1, 12, 10, OLD)
    # torn edge on the right and bottom
    for yy in (2, 4, 7, 9):
        c.px(11, yy, None)
    for xx in (3, 6, 10):
        c.px(xx, 10, None)
    emb(c, 2, 3, [".bbbb.", "bBBBBb", "bBBBBb", ".bbbb."], {"b": "merced2", "B": "merced3"})
    c.px(3, 4, "merced5")
    emb(c, 2, 8, ["mm.mm"], {"m": "meadow1"})
    c.rect(9, 6, 2, 2, "accent2")
    return c.done()


def el_portal_timetable():
    c = Canvas(12, 12)
    sheet(c, 2, 0, 8, 12, WHITE)
    c.rect(3, 1, 6, 3, "night1")
    c.px(4, 2, "amber2")
    c.px(6, 2, "amber2")
    c.px(8, 2, "amber2")
    c.hline(3, 8, 3, "night0")
    lines(c, 3, 5, [5, 5, 5])
    c.vline(5, 5, 9, "granite3")
    c.rect(7, 9, 2, 1, "accent2")
    return c.done()


def illilouette_watercolor():
    c = Canvas(12, 12)
    sheet(c, 1, 0, 10, 12, WHITE)
    c.rect(2, 1, 8, 9, "merced5")
    c.rect(2, 1, 3, 8, "granite3")
    c.rect(8, 1, 2, 8, "granite3")
    c.vline(2, 1, 8, "granite4")
    c.vline(9, 1, 8, "granite2")
    c.vline(5, 1, 7, "granite5")
    c.vline(6, 1, 7, "merced4")
    c.vline(7, 2, 7, "merced5")
    c.rect(5, 8, 3, 1, "merced3")
    c.rect(2, 9, 8, 1, "meadow0")
    c.px(3, 9, "meadow1")
    return c.done()


def mcgurk_owl_card():
    c = Canvas(12, 12)
    sheet(c, 1, 0, 10, 12, WHITE, round_=True)
    emb(c, 2, 1, ["b......b", "bbbbbbbb", "bYnbbnYb", "bbbaabbb", ".bttttb.", ".bttttb.", "..tttt..", "..a..a.."],
        {"b": "bark3", "Y": "oak3", "n": "night0", "a": "amber1", "t": "tan2"})
    c.px(2, 1, "bark2")
    lines(c, 3, 10, [5], INK)
    return c.done()


def badger_lift_ticket():
    c = Canvas(12, 12)
    emb(c, 4, 0, [".ww.", "w..w", "w..w"], {"w": "granite3"})
    c.px(5, 3, "granite3")
    c.px(6, 3, "granite3")
    sheet(c, 2, 3, 8, 9, WHITE)
    c.px(5, 4, "granite2")
    c.rect(3, 5, 6, 4, "merced2")
    emb(c, 3, 5, ["..WW..", ".WWWW.", "WWWWWW"][0:0] or ["..W...", ".WWW..", "WWWWW."],
        {"W": "granite5"})
    c.hline(3, 8, 9, "accent2")
    c.hline(3, 8, 10, "accent2")
    return c.done()


def sunrise_cook_card():
    c = Canvas(12, 12)
    sheet(c, 0, 1, 12, 10, WHITE)
    c.hline(1, 11, 1, "oak2")
    c.hline(0, 0, 1, "oak2")
    emb(c, 1, 3, ["..g...", "gGGGGg", "gGGGGg", ".gggg.", "a.a.a."][0:0] or
        ["..hh....", "GGGGGG..", "gGGGGg..", "gGGGGg..", ".gggg...", ".a.a.a.."],
        {"h": "granite4", "G": "granite3", "g": "granite2", "a": "accent2"})
    lines(c, 8, 3, [3, 3, 3])
    return c.done()


def yosemite_point_note():
    c = Canvas(12, 12)
    sheet(c, 1, 1, 10, 10, ("oak3", "oak3", "oak2", "amber0"))
    c.rect(5, 0, 3, 3, "accent2")
    c.px(5, 0, "accent1")
    lines(c, 3, 4, [6, 5, 6], "oak1", gap=2)
    return c.done()


def gaylor_pika_card():
    c = Canvas(12, 12)
    sheet(c, 1, 0, 10, 12, WHITE, round_=True)
    c.hline(2, 9, 1, "meadow1")
    c.hline(2, 9, 2, "meadow1")
    emb(c, 3, 4, ["..tt....", ".tgggg..", "nggggggg", ".gGGGGg.", "..gggg.."][0:0] or
        ["..tt...", ".tgg...", "ggggggg", "gGGGGGg", ".gGGGg.", "..t.t.."],
        {"t": "tan2", "g": "bark3", "G": "granite4", "n": "night0"})
    c.px(1 + 3 + 0, 6, "night0")
    lines(c, 3, 10, [5])
    return c.done()


def tioga_hitch_sign():
    c = Canvas(12, 12)
    c.rect(1, 1, 2, 11, "bark1")
    c.vline(1, 1, 11, "bark2")
    # arrow board pointing right
    c.rect(3, 2, 8, 6, "bark2")
    c.hline(3, 10, 2, "bark3")
    c.hline(3, 10, 7, "bark1")
    c.px(11, 4, "bark2")
    c.px(11, 5, "bark1")
    c.px(10, 3, "bark2")
    c.px(10, 6, "bark1")
    emb(c, 4, 3, ["g.g", "g.g", "ggg"], {"g": "granite4"})
    c.px(4, 6, "granite5")
    return c.done()


def yosemite_creek_drawing():
    c = Canvas(12, 12)
    sheet(c, 1, 0, 10, 12, WHITE)
    # pencil creek: an S of water between two banks
    emb(c, 2, 2, ["..GG....", "..GG....", "...GG...", "....GG..", "....GG..", "...GG...", "..GG....",
                  "..GG....", "...GG..."][0:0] or
        ["..gg....", ".gGG....", ".gG.....", "..gGG...", "...gGG..", "...GGg..", "..GGg...", ".GGg....", ".Gg.....",
         ],
        {"g": "granite2", "G": "granite4"})
    emb(c, 7, 2, ["..g", ".ggg", "gggg"][0:0] or [".g", "ggg"], {"g": "granite2"})
    c.vline(9, 4, 4, "granite2")
    return c.done()


MASTERS = {
    "wilderness_permit": wilderness_permit,
    "hiker_postcard": hiker_postcard,
    "rounds_page_glen_aulin": rounds("glen"),
    "rounds_page_may_lake": rounds("may"),
    "rounds_page_sunrise": rounds("sunrise"),
    "rounds_page_merced_lake": rounds("merced"),
    "rounds_page_vogelsang": rounds("vogelsang"),
    "hsc_patrol_log": hsc_patrol_log,
    "hsc_vogelsang_sign": hsc_vogelsang_sign,
    "faded_letter": faded_letter,
    "evies_recipe_card": evies_recipe_card,
    "sparrows_trail_tag": sparrows_trail_tag,
    "repeat_photograph": repeat_photograph,
    "chongo_book": chongo_book,
    "crows_book_cover": crows_book_cover,
    "crows_prayer_flag": crows_prayer_flag,
    "old_village_postcard": old_village_postcard,
    "southside_bird_list": southside_bird_list,
    "housekeeping_iou": housekeeping_iou,
    "tenaya_map_scrap": tenaya_map_scrap,
    "el_portal_timetable": el_portal_timetable,
    "union_firefall_postcard": union_firefall_postcard,
    "illilouette_watercolor": illilouette_watercolor,
    "mcgurk_owl_card": mcgurk_owl_card,
    "badger_lift_ticket": badger_lift_ticket,
    "sunrise_cook_card": sunrise_cook_card,
    "yosemite_point_note": yosemite_point_note,
    "gaylor_pika_card": gaylor_pika_card,
    "tioga_hitch_sign": tioga_hitch_sign,
    "yosemite_creek_drawing": yosemite_creek_drawing,
}
