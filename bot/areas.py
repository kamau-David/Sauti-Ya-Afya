"""Approximate coordinates for the towns the bot understands.

Location is deliberately coarse (town level) and each pin gets a small random
offset, so reports never point at a real house and pins don't stack exactly.
"""

import random

# town: (latitude, longitude), approximate town centres
AREAS = {
    "Meru": (0.0470, 37.6559),
    "Maua": (0.2278, 37.9378),
    "Nkubu": (0.1000, 37.6500),
    "Chuka": (-0.3333, 37.6500),
    "Embu": (-0.5389, 37.4596),
    "Isiolo": (0.3546, 37.5822),
    "Nanyuki": (0.0167, 37.0667),
    "Thika": (-1.0332, 37.0693),
    "Nairobi": (-1.2921, 36.8219),
    "Nakuru": (-0.3031, 36.0800),
    "Eldoret": (0.5143, 35.2698),
    "Kisumu": (-0.0917, 34.7680),
    "Mombasa": (-4.0435, 39.6682),
    "Voi": (-3.3961, 38.5561),
    "Taveta": (-3.3996, 37.6786),
    "Garissa": (-0.4532, 39.6461),
}


def match_area(name):
    """Return the canonical town name if `name` is one we know, else None."""
    if not name:
        return None
    key = name.strip().lower()
    for area in AREAS:
        if area.lower() == key:
            return area
    return None


def approx_coords(area):
    """Town centre plus a small random offset (about 2 km)."""
    lat, lon = AREAS[area]
    return (
        round(lat + random.uniform(-0.02, 0.02), 5),
        round(lon + random.uniform(-0.02, 0.02), 5),
    )