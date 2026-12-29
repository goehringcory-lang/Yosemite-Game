#!/usr/bin/env python3
"""Pacing model: plays the quest list day by day with a simple player and
prints how the story, homestead, rack and food grow from day one.

    godot --headless --path . res://tools/pacing/pacing_dump.tscn
    python3 tools/pacing/pacing_model.py [dump.json] [--player main|steady|all] [--csv out.csv]

The dump has every quest's steps and rewards (tools/pacing/pacing_dump.gd).
The player here is a model, not the game: each step costs hours of a
12-hour day, food comes in from foraging at a rate per season, and the
calendar gates (seasons a quest is offered in, the Tioga Road, the High
Sierra Camps, festivals, the moonbow) are the game's. A game day is about
14 real minutes, so 4 days is roughly an hour's play session.
"""
import json
import os
import sys

DAYS = 28
SEASONS = ["Spring", "Summer", "Fall", "Winter"]
HOURS_A_DAY = 8.0           # hours of a day spent on quests (the rest: walking, cooking, fun)
SESSION_DAYS = 4            # about an hour of play
# Food a player picks up along the way, per day, by season (energy). The
# forage audit has one Valley area growing 140-540 a day; a player crosses
# a few and picks a fraction.
FORAGE_IN = [110, 170, 120, 60]
FOOD_CAP = 400              # most wild food spoils inside a week
ACORNS_A_DAY = [0, 0, 14, 6]

# Gates from the game (GameClock, Park, HighSierraCamps, Festivals, Moonbow).
def tioga_open(s, d):
    return s == 1 or (s == 2 and d <= 23)

# Each camp opens on its own summer day (data/park/high_sierra_camps "opens",
# after the setup crew's been round); all close Fall 10.
HSC_OPENS = {"glen_aulin": 6, "may_lake": 8, "sunrise": 10, "merced_lake": 12, "vogelsang": 14}


def hsc_open(s, d, camp=None):
    first = HSC_OPENS[camp] if camp else min(HSC_OPENS.values())
    return (s == 1 and d >= first) or (s == 2 and d <= 10)


def hsc_all_open(s, d):
    return hsc_open(s, d, "vogelsang")

EVENTS = {
    # ability: (hours, days spent, can happen today?)
    "first_photograph": (0.3, 0, lambda s, d: True),
    "hut_to_hut": (30.0, 4, lambda s, d: s == 3),
    "slackline_gold": (2.0, 0, lambda s, d: True),
    "night_out": (3.0, 1, lambda s, d: s != 3),
    "lnt_camp": (3.0, 1, lambda s, d: s != 3),
    "half_dome_cables": (8.0, 0, lambda s, d: s in (1, 2)),
    "diving_board_light": (5.0, 0, lambda s, d: s != 3),
    "muir_cloud_sea": (8.0, 1, lambda s, d: s in (1, 2)),
    "saw_moonbow": (1.0, 0, lambda s, d: s == 0 and d == 14),
    "saw_firefall": (1.0, 0, lambda s, d: s == 1),
    "saw_dry_mirror_lake": (1.5, 0, lambda s, d: s == 2),
    "saw_horsetail": (1.0, 0, lambda s, d: s == 3 and 17 <= d <= 28),
    "first_rescue": (3.0, 0, lambda s, d: True),
    "talus_gap_visited": (1.0, 0, lambda s, d: True),
    "guardian_found": (4.0, 0, lambda s, d: True),
    "saw_hetchy_dusk": (5.0, 0, lambda s, d: s != 3),
    "hsc_mail_delivered": (8.0, 1, lambda s, d: hsc_open(s, d, "glen_aulin")),
    "hsc_stay_may_lake": (8.0, 1, lambda s, d: hsc_open(s, d, "may_lake")),
    "hsc_dawn_sunrise": (8.0, 1, lambda s, d: hsc_open(s, d, "sunrise")),
    "hsc_merced_log_signed": (8.0, 1, lambda s, d: hsc_open(s, d, "merced_lake")),
    "hsc_stay_vogelsang": (8.0, 1, lambda s, d: hsc_open(s, d, "vogelsang")),
    "hsc_loop": (8.0, 4, hsc_all_open),
    "hsc_sign_hung": (8.0, 1, lambda s, d: hsc_open(s, d, "vogelsang")),
    "hsc_prom_danced": (6.0, 1, lambda s, d: s == 1 and d == 14),
    "hsc_ball_delivered": (6.0, 1, lambda s, d: s == 1 and d == 21),
    "hsc_scope_delivered": (6.0, 1, lambda s, d: s == 1 and d == 27),
    "hsc_megatron_cardboard": (6.0, 1, lambda s, d: s == 2 and d == 9),
    "guardian_rounds_walked": (8.0, 4, hsc_all_open),
    "jmt_through_hike": (8.0, 5, tioga_open),
    # QuestSights: Yosemite Point is a day's walk up the falls trail and back;
    # the Maclure and the three places round Tioga Pass need the road open
    "saw_lost_arrow": (7.0, 0, lambda s, d: s != 3),
    "maclure_line_sighted": (8.0, 1, tioga_open),
    "old_ice_round": (8.0, 1, tioga_open),
    "dana_letter_round": (5.0, 0, tioga_open),
    "wagon_road_round": (8.0, 2, tioga_open),
    "tuolumne_canyon_trip": (8.0, 3, tioga_open),
    "saw_tuolumne_dammed": (4.0, 0, lambda s, d: s != 3),
    "high_lakes_round": (8.0, 3, tioga_open),
    "saw_frog_tarn": (6.0, 0, tioga_open),
    "el_cap_line_sighted": (1.0, 0, lambda s, d: True),
    "north_rim_round": (7.0, 0, lambda s, d: s != 3),
    "tenaya_polish_round": (6.0, 0, tioga_open),
}
# Steps out in the high country need the Tioga Road open.
HIGH_ROUTES = {"cathedral_peak", "lyell_glacier"}
HIGH_HUBS = {"tuolumne_meadows"}
HIGH_ZONES = {"hudsonian", "alpine"}
# Things you carry that aren't forage: hours to come by.
FOUND_ITEM_HOURS = 2.5


class Player:
    def __init__(self, dump, policy):
        self.d = dump
        self.policy = policy
        self.quests = {q["id"]: q for q in dump["quests"]}
        self.order = [q["id"] for q in dump["quests"]]
        self.routes = {r["id"]: r for r in dump["routes"]}
        self.forage = dump["forage"]
        self.home = {}
        self.keepsakes = {}
        for h in dump["home"]:
            (self.keepsakes if h.get("keepsake") else self.home).setdefault(h["quest"], []).append(h["id"])
        self.done = []
        self.done_day = {}
        self.done_year = {}     # quest id -> the year it was last done
        self.active = {}        # quest id -> step index
        self.unlocks = set()
        self.recipes = set()
        self.gear = {}
        self.food = 0.0
        self.food_in = 0.0
        self.food_out = 0.0
        self.reward_value = 0.0
        self.acorns = 0
        self.chuckahs = 0
        self.counts = {"pressed": 0, "logged": 0, "photographed": 0}
        self.progress = {}      # (quest, step) -> hours spent so far
        self.log = []

    # ------------------------------------------------------------ helpers
    def day_of(self, t):
        y, s, d = t
        return (y - 1) * 4 * DAYS + s * DAYS + d

    def offered(self, q, s, d=1):
        if q.get("camps_open") and not hsc_open(s, d):
            return False
        return q["offered_in"] == 0 or q["offered_in"] & (1 << s)

    def high(self, q, step):
        t = step["type"]
        if t == "climbed" and step["route"] in HIGH_ROUTES:
            return True
        if t == "pressed" and (step.get("hub") in HIGH_HUBS or step.get("zone") in HIGH_ZONES or set(step.get("zones", [])) & HIGH_ZONES):
            return True
        if t == "logged" and (step.get("zone") in HIGH_ZONES or set(step.get("zones", [])) & HIGH_ZONES):
            return True
        if t == "photographed" and (step.get("group") == "Wilderness" or step.get("shots") and q["id"] == "ansel_muir_trail"):
            return True
        if t == "have" and step["item"] in ("whitebark_pine_nuts", "pine_nuts", "sierra_bilberry"):
            return False
        if t in ("talk", "return") and q["giver"] in ("john_muir", "carrie_bethel", "michael_kochakji"):
            return True
        if t == "unlocked" and (step["ability"].startswith("hsc_") or step["ability"] in ("guardian_rounds_walked", "jmt_through_hike")):
            return True
        return False

    _req_cache = {}
    def requires_all(self, qid):
        if qid in self._req_cache:
            return self._req_cache[qid]
        out = set()
        for r in self.quests[qid]["requires"]:
            out.add(r)
            out |= self.requires_all(r)
        self._req_cache[qid] = out
        return out

    def in_season(self, item, s):
        f = self.forage.get(item)
        if f is None:
            return None
        return bool((f["seasons"] | f["lean"]) & (1 << s))

    # ------------------------------------------------------------ steps
    def step_cost(self, q, step, t):
        """Hours this step takes today, or None if it can't be done today."""
        y, s, d = t
        typ = step["type"]
        if self.high(q, step) and not tioga_open(s, d):
            return None
        if typ in ("talk", "return"):
            return 1.25
        if typ == "time":
            return 1.25
        if typ == "have":
            item, n = step["item"], int(step.get("count", 1))
            if item in self.forage:
                return 0.8 + 0.25 * n if self.in_season(item, s) else None
            if item == "acorn_cake":
                return 0.5 if "acorn_cake" in self.recipes and self.acorns >= 8 * n else None
            if item == "acorn_flour":
                return 0.5 if self.acorns >= 4 * n else None
            return FOUND_ITEM_HOURS
        if typ in ("have_food", "pay"):
            return 0.5 if self.food >= int(step["energy"]) else None
        if typ == "chuckah":
            return 1.0
        if typ == "stored":
            return 0.3 if self.acorns >= int(step["count"]) else None
        if typ == "made":
            return 1.0 if self.acorns >= 8 * int(step.get("count", 1)) + 20 else None
        if typ == "climbed":
            r = self.routes[step["route"]]
            if self.food < r["food"] * 0.7:
                return None
            grade_hard = any(g in r["grade"] for g in ("5.11", "5.12", "5.13", "V8"))
            return (2.0 + 1.0 * r["pitches"]) * (1.5 if grade_hard else 1.0)
        if typ in ("pressed", "logged", "photographed"):
            need = int(step.get("count", 0)) + len(step.get("plants", [])) + len(step.get("animals", [])) + len(step.get("shots", []))
            need += 3 * len(step.get("zones", [])) if typ == "pressed" else len(step.get("zones", []))
            need += int(step.get("zone_count", 0))
            have = self.counts[typ]
            return max(1.0, (need - min(have, need // 2)) * 0.6)
        if typ == "work":
            return 0.75 * int(step.get("count", 1))
        if typ == "unlocked":
            ev = EVENTS.get(step["ability"])
            if ev is None:
                return 1.0
            hours, days, ok = ev
            return hours if ok(s, d) else None
        return 1.0

    def finish_step(self, q, step):
        typ = step["type"]
        if typ == "pay":
            self.food -= int(step["energy"])
            self.food_out += int(step["energy"])
        if typ == "climbed":
            r = self.routes[step["route"]]
            self.food -= r["food"] * 0.7
            self.food_out += r["food"] * 0.7
            if r["hub"]:
                self.unlocks.add("hub:" + r["hub"])
        if typ == "have" and step["item"] in ("acorn_cake", "acorn_flour"):
            self.acorns -= (8 if step["item"] == "acorn_cake" else 4) * int(step.get("count", 1))
        if typ == "made":
            self.acorns -= 8 * int(step.get("count", 1))
        if typ == "chuckah":
            self.chuckahs = max(self.chuckahs, int(step.get("count", 1)))
        if typ in ("pressed", "logged", "photographed"):
            self.counts[typ] += int(step.get("count", 0)) // 2 + 2
        for g, n in step.get("gear", {}).items():
            self.gear[g] = self.gear.get(g, 0) + int(n)

    def extra_days(self, step):
        if step["type"] == "unlocked" and step["ability"] in EVENTS:
            return EVENTS[step["ability"]][1]
        if step["type"] == "climbed":
            return self.routes[step["route"]]["nights"]
        return 0

    def give_rewards(self, q, t):
        for g, n in q["reward_gear"].items():
            self.gear[g] = self.gear.get(g, 0) + int(n)
        for i, v in q["reward_items"].items():
            self.reward_value += v["value"] * v["count"]
            if v["food"]:
                self.food += v["energy"] * v["count"]
                self.food_in += v["energy"] * v["count"]
        self.done_year[q["id"]] = t[0]
        if q["id"] in self.done:
            return      # come round again: nothing new to hand over
        self.recipes |= set(q["reward_recipes"])
        self.unlocks |= set(q["reward_unlocks"])
        self.done.append(q["id"])
        self.done_day[q["id"]] = self.day_of(t)

    # ------------------------------------------------------------ choosing
    def available(self, t):
        y, s, d = t
        out = []
        for qid in self.order:
            q = self.quests[qid]
            if qid in self.active:
                continue
            # yearly work comes round again the next year
            if qid in self.done and not (q.get("yearly") and y > self.done_year[qid]):
                continue
            if not all(r in self.done for r in q["requires"]):
                continue
            if not self.offered(q, s, d):
                continue
            out.append(qid)
        return out

    def priority(self, qid):
        q = self.quests[qid]
        line = 0 if q["main"] else 1 if q["press"] else 2
        return (line, self.order.index(qid))

    def wants(self, qid):
        """The player's taste: which offered quests they pick up."""
        q = self.quests[qid]
        if self.policy == "main":
            return q["main"] or q["press"] or qid in TRUNK_SIDE
        return True

    def day(self, t):
        y, s, d = t
        hours = HOURS_A_DAY
        earned = []
        self.food = min(FOOD_CAP, self.food + FORAGE_IN[s])
        self.food_in += FORAGE_IN[s]
        if "chuckah" in self.unlocks or self.chuckahs:
            cap = 60 * max(1, self.chuckahs)
            self.acorns = min(cap, self.acorns + ACORNS_A_DAY[s])
        elif "tabuce_acorns" in self.active:
            self.acorns = min(30, self.acorns + ACORNS_A_DAY[s])
        for qid in self.available(t):
            if self.wants(qid):
                self.active[qid] = 0
                q = self.quests[qid]
                for g, n in {}.items():
                    pass
        busy_days = 0
        progressed = True
        while hours > 0.25 and progressed:
            progressed = False
            for qid in sorted(self.active, key=self.priority):
                q = self.quests[qid]
                i = self.active[qid]
                if i >= len(q["steps"]):
                    continue
                step = q["steps"][i]
                cost = self.step_cost(q, step, t)
                if cost is None:
                    continue
                key = (qid, i)
                spent = self.progress.get(key, 0.0)
                use = min(hours, cost - spent)
                self.progress[key] = spent + use
                hours -= use
                progressed = True
                if self.progress[key] + 1e-6 >= cost:
                    self.finish_step(q, step)
                    busy_days = max(busy_days, self.extra_days(step))
                    self.active[qid] = i + 1
                    if i + 1 >= len(q["steps"]):
                        del self.active[qid]
                        self.give_rewards(q, t)
                        earned.append(qid)
                        # a finished quest can open the next one the same day
                        for nid in self.available(t):
                            if self.wants(nid):
                                self.active[nid] = 0
                    if busy_days:
                        hours = 0
                break
        return earned, busy_days


TRUNK_SIDE = {"tabuce_acorns", "tabuce_chuckah", "tenaya_ahwahnee", "lebrado_villages", "lucy_basket",
              "clark_asking_after", "clark_under_arches", "lamon_orchard"}


def run(dump, policy, years=4):
    p = Player(dump, policy)
    rows = []
    t = (1, 0, 3)
    skip = 0
    last_earned = p.day_of(t)
    while t[0] <= years:
        y, s, d = t
        if skip:
            skip -= 1
            earned = []
        else:
            earned, skip = p.day(t)
        day_no = p.day_of(t) - 2
        home = sum(len(p.home.get(q, [])) for q in p.done)
        res = 0
        for i, r in enumerate(dump["residency"]):
            if home >= r["need"] and (not r.get("winter") or y > 1 or s == 3):
                res = i
        rows.append({
            "day": day_no, "date": "Y%d %s %d" % (y, SEASONS[s], d), "earned": earned,
            "done": len(p.done), "active": len(p.active), "home": home,
            "residency": dump["residency"][res]["name"], "cams": p.gear.get("cam", 0),
            "gear": sum(p.gear.values()), "food": int(p.food), "food_in": int(p.food_in),
            "food_out": int(p.food_out), "main_done": sum(1 for q in p.done if p.quests[q]["main"]),
            "finale": "lost_guardian" in p.done, "available": len(p.available(t)),
        })
        d += 1
        if d > DAYS:
            d = 1
            s += 1
            if s > 3:
                s = 0
                y += 1
        t = (y, s, d)
        yearly = any(q.get("yearly") for q in p.quests.values())
        if len(p.done) == len(p.quests) and not skip and not yearly:
            break
    return p, rows


def report(dump, policy, csv_path=None):
    p, rows = run(dump, policy)
    print("\n=== player: %s ===" % policy)
    print("Finished %d of %d quests by %s (day %d)." % (len(p.done), len(p.quests), rows[-1]["date"], rows[-1]["day"]))
    if "lost_guardian" in p.done:
        fin = p.done_day["lost_guardian"] - 2
        print("Finale (lost_guardian) on day %d, %s." % (fin, next(r["date"] for r in rows if r["day"] == fin)))
    # residency steps
    seen = None
    for r in rows:
        if r["residency"] != seen:
            seen = r["residency"]
            print("  %-15s from day %3d (%s), %d home things" % (seen, r["day"], r["date"], r["home"]))
    # dry spells: days in a row with nothing earned, while quests remain
    spells = []
    start = None
    for r in rows:
        if r["earned"]:
            if start is not None and r["day"] - start >= SESSION_DAYS * 2:
                spells.append((start, r["day"], rows[start - 1]["date"] if start >= 1 else "", r["date"]))
            start = r["day"]
    print("Dry spells (8+ days with no quest finished):")
    for a, b, da, db in spells:
        print("  day %3d to %3d (%d days): %s -> %s" % (a, b, b - a, da, db))
    sessions = [rows[i:i + SESSION_DAYS] for i in range(0, len(rows), SESSION_DAYS)]
    empty = sum(1 for sess in sessions if not any(r["earned"] for r in sess))
    print("Hour-long sessions (4 days) with nothing finished: %d of %d" % (empty, len(sessions)))
    print("Food: %d in (forage + rewards), %d out (pay + climbs)." % (rows[-1]["food_in"], rows[-1]["food_out"]))
    print("\nBy season: quests finished, home things, main line, cams, quests on offer at season end")
    by = {}
    for r in rows:
        key = r["date"].rsplit(" ", 1)[0]
        by.setdefault(key, []).append(r)
    for key, rs in by.items():
        n = sum(len(r["earned"]) for r in rs)
        print("  %-12s +%2d quests (total %3d)  home %2d  main %2d  cams %2d  offered %2d  %s" % (
            key, n, rs[-1]["done"], rs[-1]["home"], rs[-1]["main_done"], rs[-1]["cams"], rs[-1]["available"],
            ", ".join(q for r in rs for q in r["earned"])[:150]))
    if csv_path:
        import csv
        with open(csv_path, "w", newline="") as f:
            w = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
            w.writeheader()
            for r in rows:
                r = dict(r)
                r["earned"] = " ".join(r["earned"])
                w.writerow(r)
    return p, rows


def main():
    global HOURS_A_DAY
    args = sys.argv[1:]
    path = next((a for a in args if a.endswith(".json")), os.path.expanduser("~/.local/share/godot/app_userdata/Valley Days/pacing_dump.json"))
    dump = json.load(open(path))
    if "--hours" in args:
        HOURS_A_DAY = float(args[args.index("--hours") + 1])
    policies = ["main", "all"]
    if "--player" in args:
        policies = [args[args.index("--player") + 1]]
    csv_path = args[args.index("--csv") + 1] if "--csv" in args else None
    for pol in policies:
        report(dump, pol, csv_path.replace(".csv", "_%s.csv" % pol) if csv_path else None)


if __name__ == "__main__":
    main()
