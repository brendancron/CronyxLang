const { Plugin, PluginSettingTab, Setting } = require("obsidian");
const { execFile } = require("child_process");
const fs = require("fs");
const os = require("os");
const path = require("path");

const DEFAULTS = {
  cxPath: "cx",
  timeoutSeconds: 10,
};

// An app launched from a desktop entry does not inherit the login shell's
// PATH, so a bare `cx` is not found unless these are added.
const EXTRA_PATH = [
  path.join(os.homedir(), ".cronyx", "bin"),
  path.join(os.homedir(), ".local", "bin"),
  "/home/linuxbrew/.linuxbrew/bin",
  "/opt/homebrew/bin",
  "/usr/local/bin",
];

// `cx run --sections` writes a `-- run --` line on stdout and on stderr just
// before the program runs: before it on either stream is compile time, after it
// is the run. `--show-processed` puts `-- processed --` and the processed code
// at the end of the compile-time stdout, and `--time` puts its line after a
// `-- time --` line on stderr.
const FLAGS = ["--sections", "--show-processed", "--time"];
const RUN_MARK = "-- run --\n";
const PROCESSED_MARK = "-- processed --\n";
const TIME_MARK = "-- time --\n";

// Where [mark] starts a line of [text], or -1.
function lineIndex(text, mark) {
  if (text.startsWith(mark)) return 0;
  const at = text.indexOf("\n" + mark);
  return at < 0 ? -1 : at + 1;
}

function splitAt(text, mark) {
  const at = lineIndex(text, mark);
  return at < 0 ? [text, null] : [text.slice(0, at), text.slice(at + mark.length)];
}

function sections(result) {
  const [compileOut, runOut] = splitAt(result.stdout, RUN_MARK);
  const [compileErr, runErr] = splitAt(result.stderr, RUN_MARK);
  const [comptimeOut, processed] = splitAt(compileOut, PROCESSED_MARK);
  let runtimeErr = runErr;
  let time = null;
  if (runErr !== null) {
    const at = lineIndex(runErr, TIME_MARK);
    if (at >= 0) {
      const rest = runErr.slice(at + TIME_MARK.length);
      const end = rest.indexOf("\n");
      time = (end < 0 ? rest : rest.slice(0, end)).trim();
      runtimeErr = runErr.slice(0, at) + (end < 0 ? "" : rest.slice(end + 1));
    }
  }
  return {
    comptime: { stdout: comptimeOut, stderr: compileErr },
    processed,
    ran: runOut !== null,
    runtime: { stdout: runOut ?? "", stderr: runtimeErr ?? "" },
    time,
  };
}

function runCronyx(source, settings, flags = []) {
  return new Promise((resolve) => {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), "cronyx-obsidian-"));
    const file = path.join(dir, "block.cx");
    fs.writeFileSync(file, source);
    const env = {
      ...process.env,
      PATH: [process.env.PATH, ...EXTRA_PATH].filter(Boolean).join(path.delimiter),
    };
    const started = Date.now();
    execFile(
      settings.cxPath,
      ["run", ...flags, "block.cx"],
      { cwd: dir, env, timeout: settings.timeoutSeconds * 1000, maxBuffer: 4 * 1024 * 1024 },
      (error, stdout, stderr) => {
        fs.rmSync(dir, { recursive: true, force: true });
        let code = 0;
        let note = null;
        if (error) {
          if (error.code === "ENOENT") note = `could not find \`${settings.cxPath}\`; set its path in the plugin settings`;
          else if (error.killed) note = `killed after ${settings.timeoutSeconds}s`;
          code = typeof error.code === "number" ? error.code : null;
        }
        resolve({ stdout, stderr, code, note, ms: Date.now() - started });
      }
    );
  });
}

class CronyxRunner extends Plugin {
  async onload() {
    this.settings = { ...DEFAULTS, ...(await this.loadData()) };
    // Obsidian re-renders a block on every edit elsewhere in the note, so
    // without this each keystroke would wipe the output of every block run.
    this.cache = new Map();
    this.showProcessed = new Set();
    this.addSettingTab(new CronyxSettings(this.app, this));
    this.registerMarkdownCodeBlockProcessor("cronyx", (source, el) => this.render(source, el));
    this.registerMarkdownCodeBlockProcessor("cx", (source, el) => this.render(source, el));
  }

  render(source, el) {
    el.addClass("cronyx-block");
    el.createEl("pre", { cls: "language-cronyx" }).createEl("code", { text: source });

    const bar = el.createDiv({ cls: "cronyx-bar" });
    const runButton = bar.createEl("button", { text: "Run" });
    const toggle = bar.createEl("label", { cls: "cronyx-toggle" });
    const checkbox = toggle.createEl("input", { type: "checkbox" });
    toggle.appendText("Metaprocess");
    checkbox.checked = this.showProcessed.has(source);
    const status = bar.createSpan({ cls: "cronyx-status" });
    const output = el.createDiv({ cls: "cronyx-output" });

    const redraw = async () => {
      const pending = this.cache.get(source);
      if (!pending) return;
      runButton.disabled = true;
      status.setText("running…");
      status.toggleClass("cronyx-failed", false);
      const result = await pending;
      runButton.disabled = false;
      this.show(result, checkbox.checked, status, output);
    };

    runButton.addEventListener("click", () => {
      this.cache.set(source, runCronyx(source, this.settings, FLAGS));
      redraw();
    });
    // Every run asks for the processed code, so the box is only shown or hidden.
    checkbox.addEventListener("change", () => {
      if (checkbox.checked) this.showProcessed.add(source);
      else this.showProcessed.delete(source);
      redraw();
    });
    redraw();
  }

  show(result, withProcessed, status, output) {
    output.empty();
    const parts = sections(result);
    const failed = result.code !== 0 || !!result.note;
    const outcome = result.note ?? (result.code === 0 ? "ok" : `exit ${result.code}`);
    status.setText(`${outcome} · ${parts.time ?? `${result.ms} ms`}`);
    status.toggleClass("cronyx-failed", failed);

    this.box(output, "comptime", parts.comptime, "(no output)");
    if (withProcessed) {
      output.createDiv({ cls: "cronyx-label", text: "processed" });
      if (parts.processed !== null) {
        output
          .createEl("pre", { cls: "cronyx-processed language-cronyx" })
          .createEl("code", { text: parts.processed });
      } else {
        output.createEl("pre", { cls: "cronyx-empty", text: "(not reached)" });
      }
    }
    this.box(output, "runtime", parts.runtime, parts.ran ? "(no output)" : "(not run)");
  }

  box(output, label, { stdout, stderr }, empty) {
    output.createDiv({ cls: "cronyx-label", text: label });
    if (stdout) output.createEl("pre", { cls: "cronyx-stdout", text: stdout });
    if (stderr) output.createEl("pre", { cls: "cronyx-stderr", text: stderr });
    if (!stdout && !stderr) output.createEl("pre", { cls: "cronyx-empty", text: empty });
  }

  onunload() {
    this.cache.clear();
    this.showProcessed.clear();
  }
}

class CronyxSettings extends PluginSettingTab {
  constructor(app, plugin) {
    super(app, plugin);
    this.plugin = plugin;
  }

  display() {
    const { containerEl } = this;
    const save = () => this.plugin.saveData(this.plugin.settings);
    containerEl.empty();

    new Setting(containerEl)
      .setName("cx executable")
      .setDesc("A name on PATH, or an absolute path.")
      .addText((t) =>
        t.setValue(this.plugin.settings.cxPath).onChange((v) => {
          this.plugin.settings.cxPath = v.trim() || DEFAULTS.cxPath;
          this.plugin.cache.clear();
          save();
        })
      );

    new Setting(containerEl)
      .setName("Timeout (seconds)")
      .addText((t) =>
        t.setValue(String(this.plugin.settings.timeoutSeconds)).onChange((v) => {
          const n = Number(v);
          if (n > 0) {
            this.plugin.settings.timeoutSeconds = n;
            save();
          }
        })
      );
  }
}

module.exports = CronyxRunner;
module.exports.runCronyx = runCronyx;
module.exports.sections = sections;
