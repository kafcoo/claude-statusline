#!/bin/bash
# Claude Code status line: model | folder | ctx NN% (used/total) | 5h / week limits | cost
# Reads the statusline JSON from stdin. Needs python3 only (no jq).
input=$(cat)
printf '%s' "$input" | python3 -c '
import json, os, sys

try:
    d = json.load(sys.stdin)
except Exception:
    d = {}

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

cw = d.get("context_window") or {}
size = cw.get("context_window_size") or 200000

used_tok = cw.get("total_input_tokens")
if used_tok is None and isinstance(cw.get("current_usage"), dict):
    used_tok = usage_sum(cw["current_usage"])
if used_tok is None:
    used_tok = transcript_tokens(d.get("transcript_path"))

pct = cw.get("used_percentage")
if pct is None and used_tok is not None and size:
    pct = used_tok * 100.0 / size

if pct is not None and used_tok is not None:
    ctx = "ctx %d%% (%s/%s)" % (round(pct), fmt(used_tok), fmt(size))
elif pct is not None:
    ctx = "ctx %d%%" % round(pct)
else:
    ctx = "ctx --"

parts = [model, folder, ctx]

# Plan limits (5h / weekly), shown only when Claude Code provides them.
rl = d.get("rate_limits") or {}
lim = []
for key, label in (("five_hour", "5h"), ("seven_day", "week")):
    w = rl.get(key)
    if isinstance(w, dict):
        p = w.get("used_percentage", w.get("utilization"))
        if isinstance(p, (int, float)):
            s = "%s %d%%" % (label, round(p))
            r = w.get("resets_at")
            if key == "five_hour" and isinstance(r, (int, float)):
                import time
                s += " (reset %s)" % time.strftime("%H:%M", time.localtime(r))
            lim.append(s)
if lim:
    parts.append(" · ".join(lim))

cost = (d.get("cost") or {}).get("total_cost_usd")
if isinstance(cost, (int, float)):
    parts.append("$%.2f" % cost)

print(" | ".join(parts))
' 2>/dev/null || printf 'statusline error\n'
