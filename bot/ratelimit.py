"""A tiny in-memory rate limiter (sliding window). Nothing is written to disk."""

import time
from collections import deque


class RateLimiter:
    """Allow at most `max_events` per `per_seconds` for each key (for example a chat id)."""

    def __init__(self, max_events: int, per_seconds: float, clock=time.monotonic):
        self.max_events = max_events
        self.per_seconds = per_seconds
        self._clock = clock
        self._events = {}

    def allow(self, key) -> bool:
        now = self._clock()
        if len(self._events) > 1000:
            self._prune(now)
        queue = self._events.setdefault(key, deque())
        while queue and now - queue[0] >= self.per_seconds:
            queue.popleft()
        if len(queue) >= self.max_events:
            return False
        queue.append(now)
        return True

    def _prune(self, now: float) -> None:
        for key in list(self._events):
            queue = self._events[key]
            while queue and now - queue[0] >= self.per_seconds:
                queue.popleft()
            if not queue:
                del self._events[key]