"""Fill Supabase with made-up reports so the dashboard has something to show.

It plants one outbreak (diarrhea and vomiting in one town, over the alert
threshold), two groups that stay just under the threshold, three urgent cases
from today, and a spread of ordinary reports. Every row is marked
is_synthetic = true, so the dashboard says "test data".

Usage (from the project root, with the virtual environment active):
    python bot/seed_demo_data.py --dry-run     # show what would be added, change nothing
    python bot/seed_demo_data.py               # add the demo reports
    python bot/seed_demo_data.py --replace     # delete old test rows first, then add
    python bot/seed_demo_data.py --clear       # delete all test rows (asks first)

Options: --cluster-town Taveta   the town that gets the outbreak
         --seed 7                same seed gives the same data every time
         --yes                   do not ask before deleting
"""

import argparse
import os
import random
import sys
from collections import Counter
from datetime import datetime, timedelta, timezone
from pathlib import Path

from areas import AREAS, approx_coords

ROOT = Path(__file__).resolve().parent.parent

# Keep these in step with dashboard/lib/analytics.dart.
CLUSTER_THRESHOLD = 5
WINDOW_HOURS = 72

BACKGROUND_TOWNS = {
    "Meru": 5, "Nkubu": 3, "Maua": 3, "Chuka": 3, "Embu": 3, "Nanyuki": 2,
    "Isiolo": 2, "Timau": 1, "Chogoria": 1, "Runyenjes": 1, "Kathwana": 1,
    "Nairobi": 2, "Mombasa": 2, "Kisumu": 1, "Nakuru": 1,
}

BACKGROUND_SYMPTOMS = [
    ["fever", "headache", "body aches"],
    ["cough", "sore throat"],
    ["headache"],
    ["abdominal pain", "nausea"],
    ["rash", "itching"],
    ["fatigue", "dizziness"],
    ["cough", "fever"],
    ["runny nose", "cough"],
    ["eye redness"],
    ["joint pain", "body aches"],
    ["wound or injury"],
    ["loss of appetite", "fatigue"],
]


def pick(rng, weighted):
    names = list(weighted)
    return rng.choices(names, weights=[weighted[n] for n in names])[0]


def make_row(rng, now, town, symptoms, age, urgency, hours_ago, voice_share=0.6):
    lat, lon = approx_coords(town)
    created = now - timedelta(hours=hours_ago)
    return {
        "created_at": created.isoformat(),
        "input_type": "voice" if rng.random() < voice_share else "text",
        "symptoms": symptoms,
        "age_group": age,
        "area": town,
        "latitude": lat,
        "longitude": lon,
        "urgency": urgency,
        "is_synthetic": True,
    }


def outbreak_rows(rng, now, town):
    """14 reports over the last ~60 hours, getting more frequent."""
    rows = []
    for _ in range(14):
        hours_ago = 60 * (rng.random() ** 1.6)  # more recent reports than old ones
        symptoms = ["diarrhea"]
        if rng.random() < 0.85:
            symptoms.append("vomiting")
        if rng.random() < 0.30:
            symptoms.append("abdominal pain")
        if rng.random() < 0.20:
            symptoms.append("fever")
        if rng.random() < 0.15:
            symptoms.append("dehydration")
        age = pick(rng, {"child": 45, "adult": 35, "elderly": 10, "infant": 10})
        if "dehydration" in symptoms or (age == "infant" and "fever" in symptoms):
            urgency = "high"
        elif age in ("child", "elderly", "infant") or hours_ago > 48:
            urgency = "medium"
        else:
            urgency = "low"
        rows.append(make_row(rng, now, town, symptoms, age, urgency, hours_ago))
    return rows


def near_threshold_rows(rng, now, cluster_town):
    """Groups that stay just under the alert threshold."""
    rows = []
    for _ in range(3):
        rows.append(make_row(rng, now, "Chuka", ["cough", "fever"],
                             pick(rng, {"adult": 3, "child": 2}), "medium",
                             rng.uniform(2, 40)))
    for _ in range(4):
        rows.append(make_row(rng, now, "Maua", ["headache", "fever"],
                             "adult", "low", rng.uniform(2, 60)))
    return rows


def urgent_rows(rng, now):
    """Single urgent cases from today (same rules as the bot)."""
    return [
        make_row(rng, now, "Nkubu", ["snake bite"], "adult", "high", 2.0, 1.0),
        make_row(rng, now, "Embu", ["pregnancy complication", "bleeding"],
                 "adult", "high", 5.0, 1.0),
        make_row(rng, now, "Meru", ["fever"], "infant", "high", 1.0, 1.0),
    ]


def background_rows(rng, now, planned, count=38):
    """Ordinary reports. Never lets an ordinary pair of town and symptom reach the
    alert threshold by accident."""
    window_start = now - timedelta(hours=WINDOW_HOURS)
    counts = Counter()
    for row in planned:
        if datetime.fromisoformat(row["created_at"]) > window_start:
            for s in set(row["symptoms"]):
                counts[(row["area"], s)] += 1

    rows = []
    attempts = 0
    while len(rows) < count and attempts < 2000:
        attempts += 1
        town = pick(rng, BACKGROUND_TOWNS)
        symptoms = list(rng.choice(BACKGROUND_SYMPTOMS))
        hours_ago = rng.uniform(0, 120)
        if hours_ago <= WINDOW_HOURS:
            keys = [(town, s) for s in set(symptoms)]
            if any(counts[k] + 1 >= CLUSTER_THRESHOLD for k in keys):
                continue
            for k in keys:
                counts[k] += 1
        age = pick(rng, {"adult": 55, "child": 30, "elderly": 10})
        urgency = "medium" if (age != "adult" or rng.random() < 0.2) else "low"
        rows.append(make_row(rng, now, town, symptoms, age, urgency, hours_ago, 0.55))
    return rows


def build_rows(rng, now, cluster_town):
    planned = (outbreak_rows(rng, now, cluster_town)
               + near_threshold_rows(rng, now, cluster_town)
               + urgent_rows(rng, now))
    return planned + background_rows(rng, now, planned)


def find_clusters(rows, now):
    """The same rule as the dashboard: this many reports of one symptom from one
    town within the window."""
    window_start = now - timedelta(hours=WINDOW_HOURS)
    counts = Counter()
    for row in rows:
        if datetime.fromisoformat(row["created_at"]) > window_start:
            for s in set(row["symptoms"]):
                if s != "other":
                    counts[(row["area"], s)] += 1
    return {k: v for k, v in counts.items() if v >= CLUSTER_THRESHOLD}


def summarise(rows, now):
    window_start = now - timedelta(hours=WINDOW_HOURS)
    recent = [r for r in rows if datetime.fromisoformat(r["created_at"]) > window_start]
    print(f"{len(rows)} reports in total, {len(recent)} inside the last {WINDOW_HOURS} hours.")
    clusters = find_clusters(rows, now)
    if clusters:
        for (town, symptom), n in sorted(clusters.items(), key=lambda kv: -kv[1]):
            print(f"  Outbreak signal: {n} reports of {symptom} in {town}")
    else:
        print("  No outbreak signal.")


def connect():
    from dotenv import load_dotenv
    from supabase import create_client

    load_dotenv(ROOT / ".env")
    url = os.getenv("SUPABASE_URL")
    key = os.getenv("SUPABASE_SECRET_KEY")
    if not url or not key:
        sys.exit("Missing SUPABASE_URL or SUPABASE_SECRET_KEY in your .env file.")
    return create_client(url, key)


def clear_synthetic(client, assume_yes):
    if not assume_yes:
        answer = input("This deletes every report marked as test data. Type YES to continue: ")
        if answer.strip() != "YES":
            sys.exit("Cancelled. Nothing was deleted.")
    client.table("reports").delete().eq("is_synthetic", True).execute()
    print("Deleted all test reports.")


def main():
    parser = argparse.ArgumentParser(description="Add made-up demo reports to Supabase.")
    parser.add_argument("--dry-run", action="store_true", help="show the summary, change nothing")
    parser.add_argument("--replace", action="store_true", help="delete old test rows first")
    parser.add_argument("--clear", action="store_true", help="delete all test rows and stop")
    parser.add_argument("--cluster-town", default="Taveta", help="town that gets the outbreak")
    parser.add_argument("--seed", type=int, default=None, help="repeatable random data")
    parser.add_argument("--yes", action="store_true", help="do not ask before deleting")
    args = parser.parse_args()

    if args.cluster_town not in AREAS:
        sys.exit(f"{args.cluster_town} is not in bot/areas.py. Choose one of: {', '.join(AREAS)}")

    if args.seed is not None:
        random.seed(args.seed)
    rng = random.Random(args.seed)

    if args.clear:
        clear_synthetic(connect(), args.yes)
        return

    now = datetime.now(timezone.utc)
    rows = build_rows(rng, now, args.cluster_town)
    summarise(rows, now)

    if args.dry_run:
        print("Dry run: nothing was saved.")
        return

    client = connect()
    if args.replace:
        clear_synthetic(client, args.yes)
    client.table("reports").insert(rows).execute()
    print(f"Added {len(rows)} test reports. Open the dashboard to see them.")


if __name__ == "__main__":
    main()