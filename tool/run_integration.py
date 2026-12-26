"""Run one integration test file on a device, retrying only launch failures.

`flutter test integration_test/... -d <device>` sometimes fails before any test
runs ("No tests were found", "Failed to start Dart Development Service") when
the device does not hand back the debug service in time. That is a harness
failure, not a product one, so it is retried. A test that actually ran and
failed is reported as a failure and is never retried.

Usage: python tool/run_integration.py <device> [flutter test arguments...]
"""
import argparse
import re
import subprocess
import sys

from prevalidate import ROOT, sdk_tool

LAUNCH_FAILURES = (
    "No tests were found",
    "Failed to start Dart Development Service",
    "Failed to establish connection with the application",
    "Error connecting to the VM Service",
)


def attempt(device, extra):
    print(f"\n$ flutter test integration_test/app_test.dart -d {device} {' '.join(extra)}", flush=True)
    result = subprocess.run(
        [sdk_tool("flutter"), "test", "integration_test/app_test.dart", "-d", device, *extra],
        cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
        encoding="utf-8", errors="replace")
    sys.stdout.write(result.stdout)
    sys.stdout.flush()
    if result.returncode == 0:
        return "passed"
    # A progress line with a failing count ("-1:") means a test ran and failed.
    # Flutter reports a file it could not even load as "0 tests passed, 1
    # failed.": nothing ran, so with a launch marker it is a launch failure.
    a_test_ran = "+1:" in result.stdout or "+1 -" in result.stdout
    a_test_failed = any(f"-{n}:" in result.stdout for n in range(1, 10))
    for passed, _failed in re.findall(r"(\d+) tests? passed, (\d+) failed", result.stdout):
        if int(passed) > 0:
            a_test_ran = True
    if a_test_failed:
        return "failed"
    launch_failed = any(mark in result.stdout for mark in LAUNCH_FAILURES) and not a_test_ran
    return "launch-failed" if launch_failed else "failed"
    launch_failed = any(mark in result.stdout for mark in LAUNCH_FAILURES) and not a_test_ran
    return "launch-failed" if launch_failed else "failed"


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("device")
    parser.add_argument("extra", nargs="*")
    parser.add_argument("--tries", type=int, default=3)
    args = parser.parse_args()
    for left in range(args.tries - 1, -1, -1):
        outcome = attempt(args.device, args.extra)
        if outcome == "passed":
            return 0
        if outcome == "failed":
            print("\n[ÉCHEC] Le test d’intégration a échoué.", file=sys.stderr)
            return 1
        print(f"\nDémarrage du service de débogage nonabouti. {left} essai(s) restant(s).", file=sys.stderr)
    print("\n[ÉCHEC] Le service de débogage n’a pas démarré après "
          f"{args.tries} essais ; aucun test n’a pu être lancé.", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
