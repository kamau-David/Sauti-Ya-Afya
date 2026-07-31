"""Approximate coordinates for the towns the bot understands.

Location is deliberately coarse (town level) and each pin gets a small random
offset, so reports never point at a real house and pins don't stack exactly.

To add a town: find it in Google Maps, right-click the town centre, click the
coordinates to copy them, and add a line below as "Name": (latitude, longitude).
Keep the name exactly as people spell it.
"""

import random

# town: (latitude, longitude), town centres checked against Wikipedia, GeoNames,
# Mapcarta or similar sources in Nov 2026. A pin is shifted by up to ~2 km anyway.
AREAS = {
    # Meru County
    "Meru": (0.0500, 37.6500),
    "Nkubu": (-0.0670, 37.6670),
    "Timau": (0.0835, 37.2392),
    "Mitunguu": (-0.1089, 37.7826),
    "Laare": (0.3373, 37.9375),
    "Maua": (0.2332, 37.9409),
    # Tharaka-Nithi County
    "Chuka": (-0.3332, 37.6459),
    "Chogoria": (-0.2295, 37.6273),
    "Marimanti": (-0.1544, 37.9761),
    "Kathwana": (-0.3170, 37.8670),
    # Embu, Isiolo and Laikipia
    "Embu": (-0.5389, 37.4583),
    "Runyenjes": (-0.4224, 37.5721),
    "Isiolo": (0.3546, 37.5822),
    "Nanyuki": (0.0140, 37.0746),
    # Taita-Taveta County
    "Taveta": (-3.3956, 37.6761),
    "Voi": (-3.3961, 38.5561),
    "Wundanyi": (-3.3983, 38.3603),
    "Mwatate": (-3.5047, 38.3778),
    # Major cities (well-known centres, not re-checked in Nov 2026)
    "Nairobi": (-1.2921, 36.8219),
    "Thika": (-1.0332, 37.0693),
    "Nakuru": (-0.3031, 36.0800),
    "Eldoret": (0.5143, 35.2698),
    "Kisumu": (-0.0917, 34.7680),
    "Mombasa": (-4.0435, 39.6682),
    "Garissa": (-0.4532, 39.6461),
}

# Other spellings that map to a town above (lowercase).
ALIASES = {
    "meru town": "Meru",
    "chuka town": "Chuka",
    "taveta town": "Taveta",
    "lare": "Laare",
    "nanyuki town": "Nanyuki",
}


def match_area(name):
    """Return the canonical town name if `name` is one we know, else None."""
    if not name:
        return None
    key = " ".join(str(name).strip().lower().split())
    key = ALIASES.get(key, key).lower()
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