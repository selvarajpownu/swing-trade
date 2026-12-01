#!/usr/bin/env sh
# Checks, from the machine it runs on, whether swing-trade's data sources answer.
# Run it on a new server before moving the app there:
#   curl -fsSL https://raw.githubusercontent.com/selvarajpownu/swing-trade/main/scripts/check-sources.sh | sh
# Exit code 0 means every required source works.

UA="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0 Safari/537.36"
FAILED=0

# Most recent weekday as DDMMYYYY (tries the last 7 days for a published file).
day() { date -u -d "-$1 day" +%d%m%Y 2>/dev/null || date -u -v-"$1"d +%d%m%Y; }

# check NAME REQUIRED URL EXPECTED_TEXT
check() {
    body=$(curl -sS -L --max-time 25 -A "$UA" -H "Accept: application/json, text/plain, */*" -w '\n%{http_code}' "$3" 2>/dev/null)
    code=$(printf '%s' "$body" | tail -n 1)
    if [ "$code" = "200" ] && printf '%s' "$body" | grep -q "$4"; then
        printf 'OK    %-28s HTTP %s\n' "$1" "$code"
    else
        printf 'FAIL  %-28s HTTP %s%s\n' "$1" "${code:-none}" "$([ "$2" = yes ] && echo '  (required)')"
        [ "$2" = yes ] && FAILED=1
    fi
}

echo "Public IP: $(curl -s --max-time 10 https://api.ipify.org || echo unknown)"

# NSE daily price file: the newest published one in the last week.
found=""
for back in 0 1 2 3 4 5 6; do
    d=$(day "$back")
    code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 25 -A "$UA" \
        "https://nsearchives.nseindia.com/products/content/sec_bhavdata_full_$d.csv")
    if [ "$code" = "200" ]; then found=$d; break; fi
done
if [ -n "$found" ]; then
    check "NSE daily prices ($found)" yes \
        "https://nsearchives.nseindia.com/products/content/sec_bhavdata_full_$found.csv" "SYMBOL"
    check "NSE index closes" no \
        "https://nsearchives.nseindia.com/content/indices/ind_close_all_$found.csv" "Index Name"
else
    echo "FAIL  NSE daily prices             no file in the last 7 days  (required)"
    FAILED=1
fi
check "NSE Nifty 500 list" yes "https://nsearchives.nseindia.com/content/indices/ind_nifty500list.csv" "Symbol"
check "NSE corporate actions API" no "https://www.nseindia.com/api/corporates-corporateActions?index=equities" "symbol"
check "NSE board meetings API" no "https://www.nseindia.com/api/corporate-board-meetings?index=equities" "bm_symbol"
check "NSE surveillance (ASM) API" no "https://www.nseindia.com/api/reportASM" "longterm"
check "Yahoo chart (NSE stock)" yes "https://query1.finance.yahoo.com/v8/finance/chart/COFORGE.NS?interval=1d&range=5d" "regularMarketPrice"
check "Yahoo chart (US stock)" no "https://query1.finance.yahoo.com/v8/finance/chart/AAPL?interval=1d&range=5d" "regularMarketPrice"
check "Google News RSS" no "https://news.google.com/rss/search?q=Coforge&hl=en-IN&gl=IN&ceid=IN:en" "<rss"
check "INDmoney MCP" no "https://mcp.indmoney.com/.well-known/oauth-protected-resource" "authorization_servers"

echo
if [ "$FAILED" = 0 ]; then
    echo "RESULT: required sources work from here. Safe to move swing-trade to this machine."
else
    echo "RESULT: a required source is blocked from here. Keep swing-trade on your PC."
fi
exit "$FAILED"
