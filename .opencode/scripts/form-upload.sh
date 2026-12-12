#!/bin/zsh
# form-upload.sh — attach a document to a form whose upload widget hides the real input.
#
# Usage:  .opencode/scripts/form-upload.sh <tab-id> <file-abs-path> [label-regex]
#
# Why: many ATS (Phenom/CACI, TKMS, SuccessFactors) render a styled "Upload"
# button over a hidden input[type=file] and replace that input after every
# change. Setting files on the first hidden input silently does nothing, and the
# submit then fails with "Upload your resume cannot be left blank".
#
# Steps: reveal the widget -> find the live input -> mount -> verify.
# Never clicks Submit.
set -u
setopt NULL_GLOB

TAB="${1:-}"
FILE="${2:-}"
LABEL="${3:-upload|attach|datei|auswählen|auswaehlen|hochladen|hinzufügen|hinzufuegen|choose|browse|dokument|laden}"

if [ -z "$TAB" ] || [ -z "$FILE" ]; then
  print -u2 -- "usage: form-upload.sh <tab-id> <file-abs-path> [label-regex]"
  exit 2
fi
if [ ! -f "$FILE" ]; then
  print -u2 -- "form-upload: file not found: $FILE"
  exit 2
fi

REVEAL="$(mktemp "${TMPDIR:-/tmp}/upload-reveal.XXXXXX.js")"
PICK="$(mktemp "${TMPDIR:-/tmp}/upload-pick.XXXXXX.js")"
VERIFY="$(mktemp "${TMPDIR:-/tmp}/upload-verify.XXXXXX.js")"
trap 'rm -f "$REVEAL" "$PICK" "$VERIFY"' EXIT

cat > "$REVEAL" <<'JS'
const src = "__LABEL__";
const re = new RegExp(src, "i");
const clicked = await page.evaluate((pattern) => {
  const rx = new RegExp(pattern, "i");
  const ctrls = [...document.querySelectorAll('button,a,[role="button"],label,span[class*="upload"],div[class*="drop"]')]
    .filter((e) => e.offsetParent);
  const hit = ctrls.find((e) => rx.test((e.innerText || e.getAttribute("aria-label") || "").trim()));
  if (hit) {
    hit.click();
    return (hit.innerText || hit.getAttribute("aria-label") || "").trim().slice(0, 40);
  }
  return "";
}, src);
await page.waitForTimeout(1500);
const inputs = await page.evaluate(() =>
  [...document.querySelectorAll('input[type=file]')].map((f, i) => ({
    i, id: f.id || "", name: f.name || "", visible: !!f.offsetParent, files: f.files.length,
  })),
);
return { clicked, inputs };
JS
python3 - "$REVEAL" "$LABEL" <<'PY'
import sys
path, label = sys.argv[1], sys.argv[2].replace('"', '')
s = open(path).read().replace("__LABEL__", label)
open(path, "w").write(s)
PY

browse execute --file "$REVEAL" --tab "$TAB" --timeoutMs=90000 2>&1 | tail -2

cat > "$PICK" <<'JS'
return await page.evaluate(() => {
  const inputs = [...document.querySelectorAll('input[type=file]')];
  if (!inputs.length) return { selector: "" };
  const pick = inputs.find((f) => f.offsetParent) || inputs[0];
  const idx = inputs.indexOf(pick);
  if (pick.id) return { selector: "input#" + pick.id };
  if (pick.name) return { selector: 'input[name="' + pick.name + '"]' };
  return { selector: "input[type=file] >> nth=" + idx };
});
JS

SEL="$(browse execute --file "$PICK" --tab "$TAB" --timeoutMs=60000 2>/dev/null | tail -1 | python3 -c 'import sys,json;s=sys.stdin.read();i=s.find("{");print(json.loads(s[i:s.rindex("}")+1]).get("selector","") if i>=0 else "")')"

if [ -z "$SEL" ]; then
  print -u2 -- "form-upload: no file input found on the page"
  exit 3
fi

print -- "form-upload: mounting on $SEL"
UPLOAD_JSON="$(python3 -c 'import json,sys;print(json.dumps({"tab":int(sys.argv[1]),"files":[sys.argv[2]],"selector":sys.argv[3]}))' "$TAB" "$FILE" "$SEL")"
browse upload --json "$UPLOAD_JSON" 2>&1 | tail -2

cat > "$VERIFY" <<'JS'
await page.waitForTimeout(2000);
const base = "__BASE__";
return await page.evaluate((name) => {
  const inputs = [...document.querySelectorAll('input[type=file]')];
  return {
    attached: inputs.some((f) => f.files.length > 0),
    shownOnPage:
      document.body.innerText.includes(name) ||
      document.body.innerText.includes(name.replace(/\.[^.]+$/, "")),
    fileInputs: inputs.length,
  };
}, base);
JS
python3 - "$VERIFY" "$(basename "$FILE")" <<'PY'
import sys
path, base = sys.argv[1], sys.argv[2].replace('"', '')
text = open(path).read().replace("__BASE__", base)
open(path, "w").write(text)
PY

browse execute --file "$VERIFY" --tab "$TAB" --timeoutMs=60000 2>&1 | tail -2
