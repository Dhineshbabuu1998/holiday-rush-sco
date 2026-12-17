import csv, math, os, random
from datetime import datetime, timedelta

random.seed(42)  # same output every run

LOCATION = "LOC-WARE-001"
start = datetime(2026, 12, 1, 0, 0)
end = datetime(2026, 12, 11, 23, 0)          # snapshot: Dec 11, 2026
storm_start = datetime(2026, 12, 8, 12, 0)   # winter storm brings damp air
storm_end = datetime(2026, 12, 10, 18, 0)

os.makedirs("data", exist_ok=True)
with open("data/humidity_LOC-WARE-001.csv", "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["uid", "locationId", "observedAt", "relativeHumidity", "source"])
    t = start
    while t <= end:
        # normal daily cycle: driest mid-afternoon, dampest at night
        h = 58 - 8 * math.cos(2 * math.pi * (t.hour - 15) / 24)
        if storm_start <= t <= storm_end:
            progress = (t - storm_start) / (storm_end - storm_start)
            h += 22 * math.sin(math.pi * progress)
        h += random.uniform(-2, 2)
        h = max(20, min(100, h))
        w.writerow([f"{LOCATION}-{t.strftime('%Y-%m-%dT%H:%M:%S')}", LOCATION, t.strftime("%Y-%m-%d %H:%M:%S"), round(h, 1), "mock-weather"])
        t += timedelta(hours=1)
print("done")