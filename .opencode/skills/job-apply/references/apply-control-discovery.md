# Apply-control discovery

Load when the apply control or destination must be identified, or when a form appears missing or broken. The standard pipeline is conditional on an actual form.

## 4e. Apply-control discovery and landing-page read

A `no application form` / `no apply control` / `empty page` outcome is allowed only after this scan on the vacancy's own page. It is the minimum attempt floor; without it the row is `not_started`.

1. **Wait for render.** After navigation, wait for the page to settle (network idle, or at least 3 s) and for the main heading to appear. Portal and SuccessFactors pages mount their controls late.
2. **Scroll once to the end.** The apply control is often below the fold or lazy-mounted.
3. **Enumerate every control**, not a text search for `bewerben` / `Apply`:
   ```js
   [...document.querySelectorAll('a,button,[role="button"],input[type="submit"]')]
     .map(e => ({text: (e.innerText || e.value || e.getAttribute('aria-label') || e.title || '').replace(/\s+/g,' ').trim(),
                 href: e.getAttribute('href') || ''}))
   ```
   Keep every entry whose text or href matches `/apply|bewerb|jetzt|online|formular|submit|start/i`, and list every `iframe` `src` (ATS forms are often embedded). A control labeled `Apply now!`, `JETZT BEWERBEN`, `APPLY NOW` or an icon-only link to `.../applications/new` counts.
4. **Count form fields:** `document.querySelectorAll('input,select,textarea').length`.
5. **Record the scan** as an `attempts[]` entry (`action: "scan"`, `url`, `applyControls`, `formFields`, `waitedMs`, `result`). Only `applyControls == 0` **and** `formFields == 0` after steps 1–3 permits "no application form"; the note then names the host and the links that were actually present.
6. **After clicking Apply, read the landing page.** Wait for the URL change or the new tab, then repeat steps 3–4 on it and record `formFields`. It is `blocked` only when the page shows a concrete wall — `Sign In`, a password field, an email-code request, an explicit error, or 404. An empty shell with no wall means the page is still rendering: wait and retry once before recording anything.
7. If the complete scan confirms there is no application form or usable Apply control, record `applyStatus: "skipped"`, `applyForm: "not_external"`, `applyAttemptedAt`, `applyNote` and `attemptEvidence` with the exact scan result; add a `Skipped` row to the applications log with the exact scan reason in Notes, set the report Apply form cell to `Not external` and end Notes with the localized not-submitted marker. Do not invent an external application URL.

One snapshot, one text search, or a click followed by immediate navigation away is not evidence and may not produce a `blocked` row.

## 4e-bis. Never call a form broken before this checklist

A form that "does not submit", "has no button" or "resets" is usually a misread, not a defect. Before recording `blocked`/`failed` for a form whose fields you filled, verify **all** of these and record the result:

1. **Multiple forms on the page.** Sites commonly ship a search form before the application form. `document.querySelector("form")` therefore picks the wrong one and `form.submit()` navigates to `/search`. Always resolve the form that **owns the submit control**:
   ```js
   const form = document.querySelector("#the-submit-id")?.closest("form");
   form.requestSubmit(document.getElementById("the-submit-id"));
   ```
   Never call `document.forms[0].submit()` or `form.submit()` without first proving that form contains the application fields.
2. **The submit control may be an anchor, not a button.** Enumerate `a[onclick]`, `a[role=button]`, `a.button`, `span.css_button > a`, and anything whose `onclick` matches `/submit|absenden|senden/`:
   ```js
   [...document.querySelectorAll('a,button,input[type=submit],span[class*=button] > a')]
     .map(e => ({text:(e.innerText||e.value||'').trim(), onclick:e.getAttribute('onclick')||'', cls:e.className}))
   ```
   IVV ships `<a onclick="this.closest('form').submit()">Senden</a>`; scanning only `button` reports a false "no submit control".
3. **A confirm dialog about uploads.** `Das Hochladen von Dateien ist im Gange … klicken Sie OK um das Formular abzuschicken` means the file is still uploading: **dismiss** it, wait for the upload to finish (the file chip shows the filename and the progress indicator disappears), then submit. Accepting submits without the document.
4. **An overlay covering the button.** A cookie/consent `<aside>` or modal sits on top of the real control. Accept/dismiss it first, then use a normal click; `force: true` bypasses the check but can also miss the handler — prefer dismissing the overlay.
5. **Silent validation failure.** After a submit that returns to the same URL, re-read the page: Drupal/Phenom forms re-render with a status region and clear the file input. Empty file input after submit means the post was rejected — find the message, fix the field, retry once.
6. **Custom comboboxes.** Match the option by **containment**, not equality: `China` must match `China +86`, `No` must match `No` inside `No, I am legally entitled…`. Type, wait for the listbox, then click the option node (`[role=option]`); if the widget still does not commit after a real click plus a `pointerdown`/`mousedown` dispatch, that is a genuine widget limit — record it as such, naming the widget and the option text you tried.
7. **Cookie-dependent forms.** `Die Cookie-Funktion Ihres Browsers ist deaktiviert` / `cookies are disabled` means the site refuses the POST from this browser profile. Record `blocked: site requires cookies` — never "no submit button".
8. **Multi-step submits.** A button labelled `Prüfen und Absenden`, `Review`, `Check`, `Continue` or `Weiter` often only moves to a confirmation step; the real control appears there (`Absenden`, `Submit application`, `Bewerbung absenden`). After such a click, re-scan the page for a second submit control before concluding "no response" — Finanz Informatik hides its真正的 submit exactly this way.
9. **Give the page time.** Portal forms mount late; a 3-second look is not evidence. After a click that appears to do nothing, wait at least 8 s and re-read before concluding anything.

Only after 1–7 pass may the row be recorded as a form defect, and the note must name which checks were performed and what the page actually returned.

## 4e-ter. Standard form pipeline (scan → fill → verify → submit)

Use the repository scripts instead of improvising JavaScript. They remove most of the run-to-run variance.

```bash
# 1. read the page deterministically (never submits anything)
browse execute --file .opencode/scripts/form-scan.js --tab <tab> --timeoutMs=120000

# 2. fill from job-hunter.config.json (never submits; clears cookie overlays)
.opencode/scripts/form-fill.sh <tab> [<run>/<Company>-<JobTitle>]
```

- `form-scan.js` returns `{forms, fields[{label, labelSource, required, guessKey}], submits[{text, onclick, formIndex}], overlays, bodyBlocked, unmappedRequired, notes}`. Read `unmappedRequired` before filling: those are the questions the config cannot answer.
- `form-fill.sh` builds the profile from `applicant` + `applications.screening` (earliest start = today + `noticePeriod`), dismisses consent overlays, sets the phone **country selector first and then the local number**, matches combobox options by containment, and returns `{filled, skipped, fileFields, submits, unmappedRequired, notes}`.
- For a file field, use `.opencode/scripts/form-upload.sh <tab> <file> [label-regex]`: it clicks the styled upload control, finds the live `input[type=file]`, mounts the file and verifies (`attached`, `shownOnPage`). Use it whenever a plain `browse.upload` leaves `files.length === 0` — that is the signature of a Phenom/CACI/TKMS-style widget. If the helper also reports `attached: false`, the widget only accepts a real file-chooser event: record `blocked: upload widget requires native file chooser` and stop retrying it.
- After it runs: upload every file in `fileFields` with `browse.upload` (CV, plus this vacancy's cover letter when a cover-letter field exists), then run the verification checklist in `verification-recovery.md` on the live page, then submit once via the control whose `formIndex` matches the application form.
- If `bodyBlocked` is true or `overlays` lists a covering layer, clear it before step 2; a page that still refuses input is `blocked: site requires cookies`, never "no form".
- Only when the scripts cannot express a step fall back to hand-written `page.evaluate`, and record why in the job's `fields.json`.