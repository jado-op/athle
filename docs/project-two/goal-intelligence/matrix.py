"""The invented athletes of the goal comparison. Every variant of one athlete keeps the same id (the engine's random seed),
schedule, age and season: only the named thing changes. Nothing here describes a real person."""

# All 15 goals the app offers (`Struggle`, app/Shared/Sources/ProgressModels.swift).
GOALS = ["acceleration", "strength", "verticalJump", "conditioning", "movementQuality", "sportSkill", "maxSpeed", "agility",
         "relativeStrength", "power", "aerobicFitness", "mobility", "recovery", "confidence", "focus"]

# 280 days: 84 off-season, 56 pre-season, 112 in season, 28 after the season.
DAYS, SEASON_START, SEASON_END = 280, 140, 251
WINDOWS = {"week1": (0, 7), "weeks4": (0, 28), "weeks12": (0, 84), "inSeason12": (140, 224), "season40": (0, 280)}

# sport: practice weekdays (1 = Monday), weekly game day (None: no weekly game)
SPORTS = {
    "soccer": ([1, 2, 4], 6), "basketball": ([1, 3, 4], 5), "swimming-diving": ([1, 2, 3, 4, 5], None),
    "track-and-field": ([1, 2, 4], None), "tennis": ([1, 3, 5], 6), "skiing": ([3, 6], 7),
    "powerlifting": ([], None), "cross-country": ([1, 2, 3, 4, 5], None),
}
LEVELS = {"beginner": 15, "intermediate": 16, "experienced": 17}
EQUIPMENT = ["fullGym", "bodyweight"]


def request(sport, level, equipment, goals=None, position=None, fmt=None, seed="1", days=DAYS, schedule_of=None):
    practice, game = SPORTS.get(schedule_of or sport, ([1, 2, 4], 6))
    athlete = {"id": "goal-study", "sport": sport, "age": LEVELS[level], "experience": level, "equipment": equipment}
    if goals:
        athlete["goals"] = goals
    if position:
        athlete["position"] = position
    if fmt:
        athlete["format"] = fmt
    schedule = {"practiceDays": practice, "seasonStartDay": SEASON_START, "seasonEndDay": SEASON_END}
    if game:
        # The weekly game exists in the season only.
        schedule["gameDays"] = [game]
        weeks = -(-days // 7)
        schedule["noGamesWeeks"] = [w for w in range(weeks) if w * 7 < SEASON_START or w * 7 > SEASON_END]
    return {"athlete": athlete, "schedule": schedule, "days": days, "seed": seed}


def matrix():
    """name -> request"""
    out = {}
    for sport in SPORTS:
        for level in LEVELS:
            for eq in EQUIPMENT:
                base = f"{sport}|{level}|{eq}"
                out[f"{base}|none|1"] = request(sport, level, eq)
                for goal in GOALS:
                    out[f"{base}|{goal}|1"] = request(sport, level, eq, [goal])
                # Exercise rotation alone (another random seed, nothing else changed).
                for seed in ("2", "3"):
                    out[f"{base}|none|{seed}"] = request(sport, level, eq, seed=seed)
    return out


# Scale: one other thing changed on the same athlete (same practice week for "sport").
def controls():
    out = {}
    for sport in ("soccer", "tennis"):
        for other in ("basketball", "swimming-diving", "powerlifting", "skiing"):
            out[f"sport:{sport}>{other}"] = (f"{sport}|experienced|fullGym", request(other, "experienced", "fullGym", schedule_of=sport))
    return out


POSITIONS = {
    "soccer": ["goalkeeper", "defender", "midfielder", "forward"], "basketball": ["guard", "forward", "center"],
    "swimming-diving": ["sprinter", "distance", "diver"], "track-and-field": ["sprints", "distance", "jumps", "throws"],
}


def positions():
    return {f"position:{s}:{p}:{level}": request(s, level, "fullGym", position=p)
            for s, ps in POSITIONS.items() for p in ps for level in LEVELS}


def combos():
    """Three goals at once; and two goals the planner ranks against each other, in both orders (does "first" count?)."""
    out = {}
    for sport in SPORTS:
        for name, goals in {"three": ["strength", "acceleration", "conditioning"], "powerFirst": ["power", "acceleration"],
                            "accelerationFirst": ["acceleration", "power"]}.items():
            out[f"combo:{sport}:{name}"] = request(sport, "experienced", "fullGym", goals)
    return out
