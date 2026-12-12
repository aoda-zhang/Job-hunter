// form-scan.js — deterministic application-form scanner.
// Usage:  browse execute --file .opencode/scripts/form-scan.js --tab <id> --timeoutMs=120000
// Output: JSON { url, overlay, forms, fields, submits, iframes, notes }
// It never writes to the page and never submits. Run it first, then form-fill.sh.

const norm = (s) => (s || "").replace(/\s+/g, " ").trim();

const labelOf = (e) => {
  // 1. explicit label[for]
  if (e.id) {
    const l = document.querySelector(`label[for="${CSS.escape(e.id)}"]`);
    if (l && norm(l.innerText)) return { text: norm(l.innerText), src: "label[for]" };
  }
  // 2. wrapping label
  const wrap = e.closest("label");
  if (wrap && norm(wrap.innerText)) return { text: norm(wrap.innerText), src: "wrapping-label" };
  // 3. aria
  const aria = e.getAttribute("aria-label");
  if (norm(aria)) return { text: norm(aria), src: "aria-label" };
  const byId = e.getAttribute("aria-labelledby");
  if (byId) {
    const t = byId.split(/\s+/).map((id) => norm(document.getElementById(id)?.innerText)).join(" ");
    if (norm(t)) return { text: norm(t), src: "aria-labelledby" };
  }
  // 4. placeholder
  if (norm(e.placeholder)) return { text: norm(e.placeholder), src: "placeholder" };
  // 5. nearest block text (walk up, stop at a short sentence)
  let p = e.parentElement;
  for (let i = 0; i < 4 && p; i++) {
    const t = norm(p.innerText);
    if (t.length > 2) return { text: t.slice(0, 80), src: "block-text" };
    p = p.parentElement;
  }
  // 6. attributes
  const attr = norm(e.name) || norm(e.id);
  if (attr) return { text: attr, src: "name/id" };
  return { text: "", src: "none" };
};

const isRequired = (e, label) => {
  if (e.required) return true;
  if (e.getAttribute("aria-required") === "true") return true;
  const l = (label || "").toLowerCase();
  return /(\*|required|erforderlich|pflichtfeld|obligatoire)/.test(l);
};

// Which config key a label maps to. Keys are resolved to values outside the page.
const RULES = [
  [/\b(vorname|first\s*name|given\s*name)\b/i, "first_name"],
  [/(chinese|cjk).*(given|vorname)|vorname.*(chinesisch|中文)/i, "native_first_name"],
  [/(chinese|cjk).*(family|last|nachname|surname)|nachname.*(chinesisch|中文)/i, "native_last_name"],
  [/\b(nachname|last\s*name|family\s*name|surname)\b/i, "last_name"],
  [/\b(e-?mail|mail)\b/i, "email"],
  [/\b(telefon|phone|mobil|handy|mobile)\b/i, "phone"],
  [/\b(strasse|straße|street|address\s*line\s*1|adresse)\b/i, "street"],
  [/\b(plz|postal|postcode|zip)\b/i, "postal_code"],
  [/\b(ort|stadt|city|wohnort|location|place of residence|current location)\b/i, "city"],
  [/(jahresgehalt|gehaltsvorstellung|gehaltswunsch|salary\s*(expectation|expectations|range)|expected\s*salary|vergütung|compensation\s*(expectation|package))/i, "salary"],
  [/\b(start|verfügbar|available|eintritt|eintrittsdatum|frühestens)\b/i, "start_date"],
  [/(deutsch|german).*(kenntnis|level|niveau|sprache)|deutschkenntnisse/i, "german_level"],
  [/(englisch|english).*(kenntnis|level|niveau|sprache)/i, "english_level"],
  [/(arbeitserlaubnis|work\s*permit|work\s*authori|berechtigt|right\s*to\s*work)/i, "work_permit"],
  [/(wie|how).*(aufmerksam|hear|found\s*us|gefunden)/i, "how_did_you_hear"],
  [/\b(linkedin)\b/i, "linkedin"],
  [/\b(github|portfolio|website|homepage)\b/i, "portfolio"],
  [/\b(geburtsdatum|date\s*of\s*birth|birthday|geburtstag)\b/i, "date_of_birth"],
  [/\b(geburtsort|place\s*of\s*birth)\b/i, "place_of_birth"],
  [/\b(staatsangehörigkeit|nationality|citizenship)\b/i, "nationality"],
  [/\b(anrede|salutation|salutation|gender|geschlecht)\b/i, "salutation"],
  [/\b(kuendigung|kündigung|notice\s*period)\b/i, "notice_period"],
  [/\b(lebenslauf|resume|cv|bewerbungsunterlagen)\b/i, "cv_file"],
  [/\b(anschreiben|cover\s*letter|motivation)\b/i, "cover_letter"],
  [/^\s*country\b|\bcountry\s*\*|land\s*\*/i, "country"],
  [/(currently\s+reside|reside\s+in\s+germany|wohnhaft|leben\s+sie\s+in\s+deutschland)/i, "resides_in_germany"],
  [/(visa\s*sponsor|sponsorship|arbeitserlaubnis\s+benötig)/i, "visa_sponsorship"],
  [/(relatives|verwandte|previously\s+worked|schon\s+.*gearbeitet|worked\s+at)/i, "worked_at_company"],
  [/(years?\s+of\s+experience|jahre\s+erfahrung)/i, "years_experience"],
  [/(current|derzeit).*(employee|mitarbeiter)|employee\s+at\s+(caci|us)/i, "current_employee"],
  [/(u\.s\.\s*person|us\s*person|us\s*citizen)/i, "us_person"],
  [/(security\s*clearance|sicherheitsüberprüfung|clearance)/i, "security_clearance"],
  [/\b(datenschutz|privacy|consent|einverständnis|terms|agb)\b/i, "consent"],
  [/\b(anmerkung|kommentar|nachricht|message|anschreiben\s*text|additional|sonstige)\b/i, "message"],
];

const guessKey = (label) => {
  for (const [re, key] of RULES) if (re.test(label)) return key;
  return "";
};

const scan = await page.evaluate(() => {
  const norm = (s) => (s || "").replace(/\s+/g, " ").trim();
  const labelOf = (e) => {
    if (e.id) {
      const l = document.querySelector(`label[for="${CSS.escape(e.id)}"]`);
      if (l && norm(l.innerText)) return { text: norm(l.innerText), src: "label[for]" };
    }
    const wrap = e.closest("label");
    if (wrap && norm(wrap.innerText)) return { text: norm(wrap.innerText), src: "wrapping-label" };
    const aria = e.getAttribute("aria-label");
    if (norm(aria)) return { text: norm(aria), src: "aria-label" };
    const byId = e.getAttribute("aria-labelledby");
    if (byId) {
      const t = byId.split(/\s+/).map((id) => norm(document.getElementById(id)?.innerText)).join(" ");
      if (norm(t)) return { text: norm(t), src: "aria-labelledby" };
    }
    if (norm(e.placeholder)) return { text: norm(e.placeholder), src: "placeholder" };
    let p = e.parentElement;
    for (let i = 0; i < 4 && p; i++) {
      const t = norm(p.innerText);
      if (t.length > 2) return { text: t.slice(0, 80), src: "block-text" };
      p = p.parentElement;
    }
    const attr = norm(e.name) || norm(e.id);
    if (attr) return { text: attr, src: "name/id" };
    return { text: "", src: "none" };
  };

  const forms = [...document.querySelectorAll("form")].map((f, i) => ({
    index: i,
    id: f.id || "",
    action: (f.getAttribute("action") || "").slice(0, 120),
    method: (f.method || "").toUpperCase(),
    fields: f.querySelectorAll("input,select,textarea").length,
    hasSubmit: !!f.querySelector('input[type=submit],button[type=submit]'),
  }));

  const fields = [...document.querySelectorAll("input,select,textarea")]
    .filter((e) => e.offsetParent && !["hidden", "submit", "button", "reset"].includes(e.type))
    .map((e) => {
      const lab = labelOf(e);
      const form = e.closest("form");
      return {
        tag: e.tagName,
        type: e.type || "",
        id: e.id || "",
        name: e.name || "",
        label: lab.text.slice(0, 90),
        labelSource: lab.src,
        required: !!e.required || e.getAttribute("aria-required") === "true" || /(\*|required|erforderlich|pflichtfeld)/i.test(lab.text),
        value: (e.value || "").slice(0, 60),
        formIndex: form ? [...document.querySelectorAll("form")].indexOf(form) : -1,
        role: e.getAttribute("role") || "",
        maxLength: e.maxLength > 0 ? e.maxLength : null,
        options: e.tagName === "SELECT" ? [...e.options].map((o) => norm(o.text)).slice(0, 12) : null,
      };
    });

  const submits = [...document.querySelectorAll('a,button,[role="button"],input[type="submit"],input[type="button"],span[class*="button"] > a')]
    .map((e) => {
      const form = e.closest("form");
      return {
        tag: e.tagName,
        text: norm(e.innerText || e.value || e.getAttribute("aria-label") || "").slice(0, 40),
        onclick: (e.getAttribute("onclick") || "").slice(0, 80),
        href: (e.getAttribute("href") || "").slice(0, 80),
        type: e.getAttribute("type") || "",
        formIndex: form ? [...document.querySelectorAll("form")].indexOf(form) : -1,
        visible: !!e.offsetParent,
        disabled: !!e.disabled || e.getAttribute("aria-disabled") === "true",
      };
    })
    .filter((x) => /apply|bewerb|jetzt|online|formular|submit|absenden|senden|weiter|next/i.test(`${x.text} ${x.onclick} ${x.href}`));

  const overlaySelectors = [".ccm-root", ".ccm-modal", "#onetrust-banner-sdk", "#onetrust-consent-sdk", "[id*=cookie][class*=banner]", "[class*=cookie-consent]", ".modal.show", "[role=dialog][open]"];
  const overlays = overlaySelectors
    .map((sel) => {
      const el = document.querySelector(sel);
      if (!el) return null;
      const r = el.getBoundingClientRect();
      return { selector: sel, visible: !!el.offsetParent, covers: r.width * r.height > window.innerWidth * window.innerHeight * 0.15 };
    })
    .filter(Boolean);

  const bodyBlocked = /ccm-blocked|cookie-blocked|consent-required/i.test(document.body.className || "");

  return {
    url: location.href,
    title: document.title,
    forms,
    fields,
    submits,
    overlays,
    bodyBlocked,
    iframes: [...document.querySelectorAll("iframe")].map((f) => ({ src: (f.src || "").slice(0, 160) })),
    fieldCount: document.querySelectorAll("input,select,textarea").length,
  };
});

const fields = scan.fields.map((f) => ({ ...f, guessKey: guessKey(f.label) }));
const byKey = {};
for (const f of fields) {
  if (!f.guessKey) continue;
  byKey[f.guessKey] = byKey[f.guessKey] || [];
  byKey[f.guessKey].push(f.id || f.name || f.label);
}

return {
  url: scan.url,
  title: scan.title,
  bodyBlocked: scan.bodyBlocked,
  overlays: scan.overlays,
  forms: scan.forms,
  submits: scan.submits,
  iframes: scan.iframes,
  fieldCount: scan.fieldCount,
  fields,
  mapped: byKey,
  unmappedRequired: fields.filter((f) => f.required && !f.guessKey).map((f) => ({ label: f.label, id: f.id, type: f.type })),
  notes: [
    scan.bodyBlocked ? "body is blocked by a cookie/consent layer — dismiss it before interacting" : null,
    scan.overlays.some((o) => o.covers) ? "an overlay covers >15% of the viewport" : null,
    scan.forms.length > 1 ? `${scan.forms.length} forms on the page — resolve the one that owns the submit control` : null,
    scan.fields.some((f) => f.labelSource === "none") ? "some fields have no discoverable label" : null,
  ].filter(Boolean),
};
