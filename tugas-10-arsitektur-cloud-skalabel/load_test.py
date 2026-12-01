"""
Tugas 10 - Load Test Sederhana

Mengirim banyak request konkuren ke Load Balancer (http://localhost:8080)
dan menghitung berapa kali masing-masing instance app menangani request,
untuk membuktikan distribusi beban.
"""

import urllib.request
import threading
import time
from collections import Counter

TARGET_URL = "http://localhost:8080/"
TOTAL_REQUESTS = 300
CONCURRENCY = 30

hasil = Counter()
lock = threading.Lock()
sem = threading.Semaphore(CONCURRENCY)


def kirim_request():
    with sem:
        try:
            with urllib.request.urlopen(TARGET_URL, timeout=5) as resp:
                body = resp.read().decode("utf-8")
                # Format dari app.py: "Ditangani oleh instance: <INSTANCE_ID>\n"
                if "Ditangani oleh instance:" in body:
                    instance_id = body.split("Ditangani oleh instance:")[1].strip()
                else:
                    instance_id = "UNKNOWN"

                with lock:
                    hasil[instance_id] += 1
        except Exception:
            with lock:
                hasil["ERROR"] += 1


def main():
    print(f"Mengirim {TOTAL_REQUESTS} request dengan concurrency {CONCURRENCY} ...")
    start = time.time()

    threads = []
    for _ in range(TOTAL_REQUESTS):
        t = threading.Thread(target=kirim_request)
        threads.append(t)
        t.start()

    for t in threads:
        t.join()

    durasi = time.time() - start
    print(f"\nSelesai dalam {durasi:.2f} detik")
    print("Distribusi beban per instance:")
    for instance_id, jumlah in hasil.most_common():
        pct = (jumlah / TOTAL_REQUESTS) * 100
        print(f"  {instance_id}: {jumlah} request ({pct:.1f}%)")


if __name__ == "__main__":
    main()
