#!/bin/bash
# Claude Code status line, one row:
#   model | folder | ctx bar | 5h bar | week bar | cost
# Bars: orange = fill, grey = track, blue marker = "now" (share of the window's time left).
# Reads the statusline JSON from stdin. Needs python3 only (no jq).
input=$(cat)
printf '%s' "$input" | python3 -c '
import json, os, sys, time

try:
    d = json.load(sys.stdin)
except Exception:
    d = {}

# 256-colour ANSI: orange, blue, grey (track), dim (labels).
ORANGE, BLUE, GREY, DIM = "38;5;173", "38;5;75", "38;5;240", "2"
RESET = "\033[0m"
CELLS = 10
MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
WINDOW = {"five_hour": 5 * 3600, "seven_day": 7 * 86400}

def c(code, text):
    return "\033[%sm%s%s" % (code, text, RESET)

def clamp(p):
    return max(0.0, min(100.0, p))

def bar(fill, mark=None):
    filled = int(round(clamp(fill) / 100.0 * CELLS))
    at = -1 if mark is None else min(CELLS - 1, int(clamp(mark) / 100.0 * CELLS))
    out = []
    for i in range(CELLS):
        if i == at:
            out.append(c(BLUE, "┃"))
        elif i < filled:
            out.append(c(ORANGE, "━"))
        else:
            out.append(c(GREY, "━"))
    return "".join(out)

def fmt(n):
    if n is None:
        return "?"
    if n >= 1000000:
        return "%.1fM" % (n / 1000000.0)
    return "%dk" % round(n / 1000.0)

USAGE_KEYS = ("input_tokens", "cache_read_input_tokens", "cache_creation_input_tokens")

def usage_sum(u):
    return sum(int(u.get(k) or 0) for k in USAGE_KEYS)

def transcript_tokens(path):
    if not path or not os.path.isfile(path):
        return None
    last = None
    try:
        with open(path, encoding="utf-8", errors="ignore") as f:
            for line in f:
                try:
                    o = json.loads(line)
                except Exception:
                    continue
                msg = o.get("message") or {}
                if o.get("type") == "assistant" and isinstance(msg.get("usage"), dict):
                    last = msg["usage"]
    except Exception:
        return None
    return usage_sum(last) if last else None

model_obj = d.get("model") or {}
model = model_obj.get("display_name") or model_obj.get("id") or "Claude"

ws = d.get("workspace") or {}
cwd = ws.get("current_dir") or d.get("cwd") or os.getcwd()
folder = os.path.basename(cwd.rstrip("/")) or cwd

# Context
cw = d.get("context_window") or {}
size = cw.get("context_window_size") or 200000
used_tok = cw.get("total_input_tokens")
if used_tok is None and isinstance(cw.get("current_usage"), dict):
    used_tok = usage_sum(cw["current_usage"])
if used_tok is None:
    used_tok = transcript_tokens(d.get("transcript_path"))
# Percent from the tokens themselves, so it always agrees with the "132k/1.0M" figure.
# (The used_percentage field Claude Code sends is not tokens / window size.)
pct = None
if used_tok is not None and size:
    pct = used_tok * 100.0 / size
if pct is None:
    pct = cw.get("used_percentage")

if pct is not None:
    tone = ORANGE + ";1" if pct > 80 else "0"
    ctx = "%s %s %s" % (c(DIM, "ctx"), bar(pct), c(tone, "%d%%" % round(pct)))
    if used_tok is not None:
        ctx += " " + c(DIM, "%s/%s" % (fmt(used_tok), fmt(size)))
else:
    ctx = c(DIM, "ctx --")

parts = [model, folder, ctx]

# Plan limits (5h / week), only when Claude Code provides them.
now = time.time()
rl = d.get("rate_limits") or {}
for key, label in (("five_hour", "5h"), ("seven_day", "week")):
    w = rl.get(key)
    if not isinstance(w, dict):
        continue
    used = w.get("used_percentage", w.get("utilization"))
    if not isinstance(used, (int, float)):
        continue
    left = clamp(100 - used)
    reset = w.get("resets_at")
    mark = None
    soon = False
    reset_txt = ""
    if isinstance(reset, (int, float)):
        mark = clamp((reset - now) / WINDOW[key] * 100.0)
        soon = 0 < reset - now <= 1800
        lt = time.localtime(reset)
        reset_txt = (time.strftime("↻ %H:%M", lt) if key == "five_hour"
                     else "↻ %s %d" % (MONTHS[lt.tm_mon - 1], lt.tm_mday))
    if used >= 90 or soon:
        tone = ORANGE + ";1"
    elif mark is not None and left < mark:
        tone = BLUE
    else:
        tone = "0"
    seg = "%s %s %s" % (c(DIM, label), bar(left, mark), c(tone, "%d%% left" % round(left)))
    if reset_txt:
        seg += " " + c(DIM, reset_txt)
    parts.append(seg)

cost = (d.get("cost") or {}).get("total_cost_usd")
if isinstance(cost, (int, float)):
    parts.append("$%.2f" % cost)

print(c(DIM, " | ").join(parts))
' 2>/dev/null || printf 'statusline error\n'
