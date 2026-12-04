#!/bin/bash
# valid_*.dojo : must exit 0 and print exactly "OK"
# err_*.dojo   : must exit 1; every "-- EXPECT: ..." header line must appear in the output
cd "$(dirname "$0")/.."
pass=0; fail=0
for f in tests/valid_*.dojo; do
    out=$(./dojo "$f" 2>&1); code=$?
    if [ $code -eq 0 ] && [ "$out" = "OK" ]; then pass=$((pass+1))
    else echo "FAIL $f (exit $code): $out"; fail=$((fail+1)); fi
done
for f in tests/err_*.dojo; do
    out=$(./dojo "$f" 2>&1); code=$?
    ok=1
    [ $code -eq 1 ] || ok=0
    while IFS= read -r exp; do
        echo "$out" | grep -qF -- "$exp" || ok=0
    done < <(grep '^-- EXPECT:' "$f" | sed 's/^-- EXPECT: //')
    if [ $ok -eq 1 ]; then pass=$((pass+1))
    else echo "FAIL $f (exit $code)"; echo "$out" | sed 's/^/    got: /'; fail=$((fail+1)); fi
done
echo "passed $pass, failed $fail"
[ $fail -eq 0 ]
