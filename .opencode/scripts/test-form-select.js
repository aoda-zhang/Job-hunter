const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const source = fs.readFileSync(path.join(__dirname, "form-fill.js"), "utf8");
const match = source.match(/async function selectExactOption\(handle, label\) \{[\s\S]*?\n\}/);
assert.ok(match, "selectExactOption helper must exist");

const sandbox = {};
vm.runInNewContext(`${match[0]}; this.selectExactOption = selectExactOption;`, sandbox);
const selectExactOption = sandbox.selectExactOption;

(async () => {
  {
    const calls = [];
    const handle = {
      async selectOption(option) { calls.push(option); },
      locator(selector) {
        assert.equal(selector, "option:checked");
        return { async textContent() { return "Germany"; } };
      },
    };

    assert.equal(await selectExactOption(handle, "Germany"), true);
    assert.equal(JSON.stringify(calls), JSON.stringify([{ label: "Germany" }]));
  }

  {
    const calls = [];
    const handle = {
      async selectOption(option) { calls.push(option); throw new Error("No exact option"); },
      locator() { throw new Error("must not inspect after failed selection"); },
    };

    assert.equal(await selectExactOption(handle, "Germany"), false);
    assert.equal(JSON.stringify(calls), JSON.stringify([{ label: "Germany" }]));
  }

  {
    const handle = {
      async selectOption() {},
      locator() { return { async textContent() { return "Austria"; } }; },
    };

    assert.equal(await selectExactOption(handle, "Germany"), false);
  }

  process.stdout.write("PASS: dropdown selection verifies the exact configured label and never falls back.\n");
})().catch((error) => {
  process.stderr.write(`${error.stack || error}\n`);
  process.exitCode = 1;
});
