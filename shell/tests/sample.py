"""Read-only Linux process measurements. CPU is percent of one logical core."""
import argparse
import json
import os
from pathlib import Path
import statistics
import time


def snapshot(pid):
    proc = Path("/proc") / str(pid)
    fields = (proc / "stat").read_text().rsplit(")", 1)[1].split()
    pss = next(line for line in (proc / "smaps_rollup").read_text().splitlines()
               if line.startswith("Pss:"))
    return (int(fields[19]), int(fields[11]) + int(fields[12]), int(pss.split()[1]))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pids", type=int, nargs="+")
    parser.add_argument("--seconds", type=int, default=300)
    parser.add_argument("--interval", type=int, default=10)
    parser.add_argument("--runs", type=int, default=3)
    parser.add_argument("--stop-on-battery", action="store_true")
    args = parser.parse_args()
    if min(args.seconds, args.interval, args.runs) < 1:
        parser.error("All durations and counts must be positive")
    names = {p: Path(f"/proc/{p}/comm").read_text().strip() for p in args.pids}
    first = {p: snapshot(p) for p in names}
    tick_rate = os.sysconf("SC_CLK_TCK")
    started = time.monotonic()
    for run in range(1, args.runs + 1):
        samples = {p: [first[p][2]] for p in names}
        power = set()
        for offset in range(0, args.seconds, args.interval):
            deadline = started + min(offset + args.interval, args.seconds)
            time.sleep(max(0, deadline - time.monotonic()))
            now = {p: snapshot(p) for p in names}
            elapsed = time.monotonic() - started
            for p, (start, ticks, pss) in now.items():
                if start != first[p][0] or ticks < first[p][1]:
                    raise RuntimeError(f"Process changed during sampling: {p}")
                samples[p].append(pss)
            for path in Path("/sys/class/power_supply").glob("BAT*/status"):
                state = path.read_text().strip()
                if args.stop_on_battery and state == "Discharging":
                    raise SystemExit("Stopping benchmark on battery")
                power.add(state)
        for p, name in names.items():
            print(json.dumps(dict(run=run, pid=p, process=name, seconds=round(elapsed, 2),
                                  cpu_percent=round(100 * (now[p][1] - first[p][1]) / tick_rate / elapsed, 3),
                                  median_pss_mib=round(statistics.median(samples[p]) / 1024, 2),
                                  battery_states=sorted(power))), flush=True)
        first = now
        started = time.monotonic()


if __name__ == "__main__":
    main()
