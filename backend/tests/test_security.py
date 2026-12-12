import threading
import time
from concurrent.futures import ThreadPoolExecutor

from app import security


def test_password_checks_are_capped(monkeypatch):
    lock = threading.Lock()
    running = peak = 0

    class SlowHasher:
        def verify(self, *_):
            nonlocal running, peak
            with lock:
                running += 1
                peak = max(peak, running)
            time.sleep(0.02)
            with lock:
                running -= 1

    monkeypatch.setattr(security, "_hasher", SlowHasher())
    with ThreadPoolExecutor(20) as pool:
        results = list(pool.map(lambda _: security.verify_password("pw", "hash"), range(20)))

    assert all(results)
    assert peak == security.MAX_CONCURRENT_HASHES
