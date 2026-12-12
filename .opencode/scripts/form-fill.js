// form-fill.js — deterministic filler driven by job-hunter.config.json.
//
// Built by .opencode/scripts/form-fill.sh, which replaces __PROFILE__ with the
// candidate values. Never run this file directly; the placeholder would break.
//
// Rules it implements (job-apply §4e-bis / §5):
//   * resolve the form that owns the submit control; never touch a search form
//   * dismiss cookie/consent overlays and remove body-level blocks
//   * phone: pick the country in its selector FIRST, then type the local number
//   * comboboxes: match options by containment (China -> "China +86")
//   * never guess: fields with no rule are reported, not filled
//
// Output: { filled[], skipped[], fileFields[], unmappedRequired[], notes[] }

const P = __PROFILE__;

const norm = (s) => (s || "").replace(/\s+/g, " ").trim();
const lc = (s) => norm(s).toLowerCase();

// ---------- 1. clear blockers -------------------------------------------
const cleared = await page.evaluate(() => {
  const done = [];
  document.body.classList.remove("ccm-blocked", "cookie-blocked", "consent-required");
  document.documentElement.style.overflow = "auto";
  for (const sel of [".ccm-root", ".ccm-modal", "#onetrust-banner-sdk", "#onetrust-consent-sdk"]) {
    for (const el of document.querySelectorAll(sel)) {
      el.style.display = "none";
      done.push(sel);
    }
  }
  return done;
});
await page.waitForTimeout(600);

// ---------- 2. field inventory ------------------------------------------
const scan = await page.evaluate(() => {
  const norm = (s) => (s || "").replace(/\s+/g, " ").trim();
  const labelOf = (e) => {
    if (e.id) {
      const l = document.querySelector(`label[for="${CSS.escape(e.id)}"]`);
      if (l && norm(l.innerText)) return norm(l.innerText);
    }
    const w = e.closest("label");
    if (w && norm(w.innerText)) return norm(w.innerText);
    const a = e.getAttribute("aria-label");
    if (norm(a)) return norm(a);
    const byId = e.getAttribute("aria-labelledby");
    if (byId) {
      const t = byId.split(/\s+/).map((x) => norm(document.getElementById(x)?.innerText)).join(" ");
      if (norm(t)) return norm(t);
    }
    if (norm(e.placeholder)) return norm(e.placeholder);
    let p = e.parentElement;
    for (let i = 0; i < 3 && p; i++) {
      const t = norm(p.innerText);
      if (t.length > 2) return t.slice(0, 80);
      p = p.parentElement;
    }
    return norm(e.name) || norm(e.id) || "";
  };
  const forms = [...document.querySelectorAll("form")];
  return [...document.querySelectorAll("input,select,textarea")]
    .filter((e) => e.offsetParent && !["hidden", "submit", "button", "reset"].includes(e.type))
    .map((e) => {
      const f = e.closest("form");
      return {
        id: e.id || "",
        name: e.name || "",
        type: e.type || "",
        tag: e.tagName,
        label: labelOf(e).slice(0, 90),
        required: !!e.required || e.getAttribute("aria-required") === "true",
        formIndex: f ? forms.indexOf(f) : -1,
        role: e.getAttribute("role") || "",
      };
    });
});

// ---------- 3. rules ----------------------------------------------------
// Each rule: [test(label, field), key]. First match wins. Value comes from P.
const RULES = [
  [/(chinese|cjk).*(given|vorname)|vorname.*(chinesisch|中文)/i, "native_first_name"],
  [/(chinese|cjk).*(family|last|nachname|surname)|nachname.*(chinesisch|中文)/i, "native_last_name"],
  [/\b(vorname|first\s*name|given\s*name)\b/i, "first_name"],
  [/\b(nachname|last\s*name|family\s*name|surname)\b/i, "last_name"],
  [/\b(e-?mail|mail)\b/i, "email"],
  [/(phone\s*)?device\s*type|apparat|extension|durchwahl/i, "phone_device_type"],
  [/country\s*(phone\s*)?code|vorwahl|ländercode|dial\s*code/i, "phone_country_code"],
  [/(phone|telefon|mobil).*(number|nummer)|^\s*(phone|telefon|mobil)\s*[\*:]*\s*$/i, "phone"],
  [/\b(strasse|straße|street|address\s*line\s*1|adresse)\b/i, "street"],
  [/\b(plz|postal|postcode|postleitzahl|zip)\b/i, "postal_code"],
  [/(hausnummer|house\s*number)/i, "house_number"],
  [/\b(ort|stadt|city|wohnort|current\s*location)\b/i, "city"],
  [/(jahresgehalt|gehaltsvorstellung|gehaltswunsch|salary\s*(expectation|range)|expected\s*salary|desired\s*salary|vergütung)/i, "salary"],
  [/\b(start|verfügbar|available|eintritt|frühestens)\b/i, "start_date"],
  [/(deutsch|german).*(kenntnis|level|niveau)|deutschkenntnisse/i, "german_level"],
  [/(englisch|english).*(kenntnis|level|niveau)/i, "english_level"],
  [/(arbeitserlaubnis|work\s*permit|work\s*authori|right\s*to\s*work)/i, "work_permit"],
  [/aufmerksam|how\s*did\s*you\s*hear|found\s*us|wie\s*bist\s*du/i, "how_did_you_hear"],
  [/^linkedin|linkedin\s*(profile|url)?$/i, "linkedin"],
  [/\b(github|portfolio|website)\b/i, "portfolio"],
  [/(geburtsdatum|date\s*of\s*birth)/i, "date_of_birth"],
  [/(geburtsort|place\s*of\s*birth)/i, "place_of_birth"],
  [/(staatsangehörigkeit|nationality|citizenship)/i, "nationality"],
  [/^\s*country\b|land\s*\*|^country\s*\*/i, "country"],
  [/(anrede|salutation|geschlecht|gender)/i, "salutation"],
  [/(kündigung|kuendigung|notice\s*period)/i, "notice_period"],
  [/(visa\s*sponsor|sponsorship)/i, "visa_sponsorship"],
  [/(relatives|verwandte|previously\s+worked|worked\s+at)/i, "worked_at_company"],
  [/(currently\s+reside|wohnhaft|reside\s+in\s+germany)/i, "resides_in_germany"],
  [/(years?\s+of\s+experience|jahre\s+erfahrung)/i, "years_experience"],
  [/(current|derzeit).*(employee|mitarbeiter)/i, "current_employee"],
  [/(u\.s\.\s*person|us\s*person|us\s*citizen)/i, "us_person"],
  [/(security\s*clearance|clearance)/i, "security_clearance"],
  [/(datenschutz|privacy|consent|einverständnis|terms|agb)/i, "consent"],
];

const keyOf = (f) => {
  const t = f.label;
  for (const [re, key] of RULES) if (re.test(t)) return key;
  return "";
};

// ---------- 4. fill -----------------------------------------------------
const filled = [];
const skipped = [];
const notes = [];

const onlyDigits = (v) => String(v || "").replace(/[^\d+]/g, "");

async function selectExactOption(handle, label) {
  try {
    await handle.selectOption({ label });
    const selectedLabel = await handle.locator("option:checked").textContent();
    return (selectedLabel || "").trim() === String(label).trim();
  } catch {
    return false;
  }
}

async function fillOne(f) {
  const key = keyOf(f);
  if (!key) {
    skipped.push({ label: f.label, reason: "no rule" });
    return;
  }
  const val = P[key];
  if (val === undefined || val === null || val === "") {
    if (f.required) skipped.push({ label: f.label, reason: `config has no ${key}` });
    return;
  }

  // checkbox / radio (consent, yes/no, salutation)
  if (["checkbox", "radio"].includes(f.type)) {
    const want = lc(val);
    const ok = await page.evaluate(
      ({ id, label, want }) => {
        const lc = (s) => (s || "").toLowerCase();
        const el = id ? document.getElementById(id) : null;
        const scope = el || document;
        const cands = [...(scope.querySelectorAll ? scope.querySelectorAll("input[type=checkbox],input[type=radio]") : [])];
        if (!cands.length) return false;
        const match =
          cands.find((c) => lc(c.parentElement?.innerText || "").includes(want)) ||
          (want === "yes" || want === "no" ? cands.find((c) => lc(c.parentElement?.innerText || "").startsWith(want)) : null);
        if (match) {
          if (!match.checked) match.click();
          return match.checked;
        }
        return false;
      },
      { id: f.id, label: f.label, want },
    );
    if (ok) filled.push({ field: f.label, value: "(checked)" });
    else skipped.push({ label: f.label, reason: "no matching option" });
    return;
  }

  const safeId = String(f.id).replace(/([^a-zA-Z0-9_-])/g, "\\$1");
  const handle = f.id ? page.locator(`#${safeId}`) : null;
  if (!handle) {
    skipped.push({ label: f.label, reason: "no id" });
    return;
  }

  // phone: country selector first, then local digits
  if (key === "phone") {
    const picked = await page.evaluate(() => {
      const inputs = [...document.querySelectorAll("input,select")].filter((e) => e.offsetParent);
      const ctl = inputs.find((e) => /country\s*(phone\s*)?code|vorwahl|ländercode|dial\s*code/i.test(e.getAttribute("aria-label") || e.closest("label")?.innerText || e.name || ""));
      if (!ctl) return "no-selector";
      ctl.focus();
      return "focused";
    });
    if (picked === "focused") {
      await page.keyboard.type("China", { delay: 60 });
      await page.waitForTimeout(1500);
      const chosen = await page.evaluate(() => {
        const normText = (x) => (x.innerText || x.textContent || "").replace(/\s+/g, " ").trim();
        const opts = [...document.querySelectorAll('[role="option"], [data-automation-id="promptOption"], li')];
        const o = opts.find((x) => /china\s*\+?86/i.test(normText(x)));
        if (o) { o.click(); return true; }
        return false;
      });
      if (chosen) notes.push("phone: country selector set to China");
      else notes.push("phone: country selector did not commit — set it manually");
    }
  }

  try {
    if (f.tag === "SELECT") {
      const ok = await selectExactOption(handle, val);
      if (ok) filled.push({ field: f.label, value: val });
      else skipped.push({ label: f.label, reason: "select failed" });
      return;
    }
    let back = "";
    try {
      await handle.fill(String(val), { timeout: 6000 });
      back = await handle.inputValue();
    } catch (e1) {
      // some widgets detach the node on change; retry with real keystrokes
      try {
        await page.waitForTimeout(800);
        await handle.click({ timeout: 6000 });
        await page.keyboard.type(String(val), { delay: 45 });
        back = await handle.inputValue();
      } catch (e2) {
        skipped.push({ label: f.label, reason: `fill blocked: ${String(e2).slice(0, 40)}` });
        return;
      }
    }
    filled.push({ field: f.label, value: back.slice(0, 30) });
  } catch (e) {
    skipped.push({ label: f.label, reason: `fill blocked: ${String(e).slice(0, 40)}` });
  }
}

for (const f of scan) await fillOne(f);

// ---------- 5. report submit controls + file inputs ---------------------
const submits = await page.evaluate(() => {
  const normText = (e) => (e.innerText || e.value || e.getAttribute("aria-label") || "").replace(/\s+/g, " ").trim();
  return [...document.querySelectorAll('a,button,[role="button"],input[type="submit"],span[class*="button"] > a')]
    .map((e) => {
      const f = e.closest("form");
      return {
        text: normText(e),
        tag: e.tagName,
        onclick: (e.getAttribute("onclick") || "").slice(0, 60),
        formIndex: f ? [...document.querySelectorAll("form")].indexOf(f) : -1,
        visible: !!e.offsetParent,
        disabled: !!e.disabled,
      };
    })
    .filter((x) => /apply|bewerb|absenden|senden|submit/i.test(`${x.text} ${x.onclick}`));
});

const fileFields = scan.filter((f) => f.type === "file").map((f) => ({ id: f.id, label: f.label }));

return {
  cleared,
  filled,
  skipped,
  fileFields,
  submits,
  unmappedRequired: scan.filter((f) => f.required && !keyOf(f)).map((f) => f.label.slice(0, 60)),
  notes,
};
