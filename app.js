// Surfaces any uncaught error directly on the page as a visible banner.
// Without this, a script error on a device we can't attach devtools to
// (e.g. a phone) just looks like "nothing happens" with no way to diagnose it.
function showFatalError(message) {
  let banner = document.getElementById("fatalErrorBanner");
  if (!banner) {
    banner = document.createElement("div");
    banner.id = "fatalErrorBanner";
    banner.style.cssText =
      "position:fixed;top:0;left:0;right:0;background:#c1402e;color:#fff;" +
      "padding:0.75rem 1rem;font:13px/1.4 monospace;z-index:9999;white-space:pre-wrap;";
    document.body.prepend(banner);
  }
  banner.textContent = String(message);
}
window.addEventListener("error", (e) => {
  showFatalError(`${e.message} (${(e.filename || "").split("/").pop()}:${e.lineno})`);
});

const MASTERY_KEY = "conjuga_mastery_v1";
const STREAK_KEY = "conjuga_streak_v1";
const STRICT_KEY = "conjuga_strict_v1";
const VOSOTROS_KEY = "conjuga_vosotros_v1";
// Shared (not "conjuga_"-prefixed) across all language pages on purpose --
// it's a UI preference about how the drill behaves, not per-language data,
// so setting it once should carry over when switching languages.
const TIER_KEY = "verb_tier_v1";
const DEFAULT_TIER = 50;

// v1 drills the 5 simple indicative tenses only. The data file already holds
// every mood/tense in the source dataset, so widening this list later is a
// config change, not a data-pipeline change.
const ACTIVE_MOOD = "Indicativo";
const ACTIVE_TENSES = ["Presente", "Pretérito", "Imperfecto", "Futuro", "Condicional"];

// Gerund/participle don't conjugate by pronoun, so they're not part of the
// per-pronoun forms table — each verb just carries a single string for each,
// looked up directly off the verb object rather than through ACTIVE_MOOD.
const EXTRA_FORMS = [
  { key: "gerund", label: "Gerundio" },
  { key: "participle", label: "Participio" },
];

const PRONOUNS = [
  { key: "1s", label: "yo" },
  { key: "2s", label: "tú" },
  { key: "3s", label: "él / ella / usted" },
  { key: "1p", label: "nosotros" },
  { key: "2p", label: "vosotros" },
  { key: "3p", label: "ellos / ellas / ustedes" },
];

// Vowel-accent folding only — ñ is a distinct letter, not a decoration, so it
// must never fold to "n" even in lenient mode.
const ACCENT_FOLD = { á: "a", é: "e", í: "i", ó: "o", ú: "u", ü: "u" };
function foldAccents(s) {
  return s.replace(/[áéíóúü]/g, (c) => ACCENT_FOLD[c]);
}

// Some browsers block localStorage entirely on file:// origins (the
// standalone build is opened by double-clicking, not served), so every
// access is wrapped rather than left to throw.
function safeGet(key) {
  try {
    return localStorage.getItem(key);
  } catch {
    return null;
  }
}
function safeSet(key, value) {
  try {
    localStorage.setItem(key, value);
  } catch {
    // progress just won't persist this session
  }
}

function loadMastery() {
  try {
    return JSON.parse(safeGet(MASTERY_KEY)) || {};
  } catch {
    return {};
  }
}
function saveMastery(m) {
  safeSet(MASTERY_KEY, JSON.stringify(m));
}
function recordResult(infinitive, correct) {
  const m = loadMastery();
  const entry = m[infinitive] || { correct: 0, incorrect: 0 };
  if (correct) entry.correct++;
  else entry.incorrect++;
  m[infinitive] = entry;
  saveMastery(m);
}

function getStreak() {
  return parseInt(safeGet(STREAK_KEY) || "0", 10);
}
function setStreak(n) {
  safeSet(STREAK_KEY, String(n));
  document.getElementById("streak").textContent = `🔥 ${n}`;
}

let allVerbs = [];
let verbs = []; // allVerbs filtered down to the selected tier size
let round = null; // { verb, pronoun, tenseIndex, correctCount }
let waitingToAdvance = false;
let reviewPass = null; // { prevTier, done:Set, cleared } while a review pass is running
let lastTier = null; // the verb-list choice to return to after a review pass

const els = {
  headerVerb: document.getElementById("headerVerb"),
  headerPronoun: document.getElementById("headerPronoun"),
  headerEnglish: document.getElementById("headerEnglish"),
  startRoundBtn: document.getElementById("startRoundBtn"),
  roundIntro: document.getElementById("roundIntro"),
  drill: document.getElementById("drill"),
  tenseLabel: document.getElementById("tenseLabel"),
  answerForm: document.getElementById("answerForm"),
  answerInput: document.getElementById("answerInput"),
  feedback: document.getElementById("feedback"),
  progressDots: document.getElementById("progressDots"),
  roundSummary: document.getElementById("roundSummary"),
  summaryLine: document.getElementById("summaryLine"),
  nextRoundBtn: document.getElementById("nextRoundBtn"),
  retryBtn: document.getElementById("retryBtn"),
  summaryTitle: document.getElementById("summaryTitle"),
  reviewBanner: document.getElementById("reviewBanner"),
  reviewCount: document.getElementById("reviewCount"),
  reviewBtn: document.getElementById("reviewBtn"),
  strictAccents: document.getElementById("strictAccents"),
  includeVosotros: document.getElementById("includeVosotros"),
  checkBtn: document.getElementById("checkBtn"),
  langSwitch: document.getElementById("langSwitch"),
  verbListSize: document.getElementById("verbListSize"),
  optionsToggle: document.getElementById("optionsToggle"),
  optionsPanel: document.getElementById("optionsPanel"),
};

function closeOptionsPanel() {
  els.optionsPanel.classList.add("hidden");
  els.optionsToggle.setAttribute("aria-expanded", "false");
}

function applyTierSize() {
  verbs = DrillSettings.filter(allVerbs);
}

function pickWeightedVerb(excludeInfinitive) {
  const mastery = loadMastery();
  const weights = verbs.map((v) => {
    const m = mastery[v.infinitive] || { correct: 0, incorrect: 0 };
    const total = m.correct + m.incorrect;
    const errorRate = total ? m.incorrect / total : 0.5;
    let w = 1 + errorRate * 4;
    if (v.infinitive === excludeInfinitive) w *= 0.15;
    return w;
  });
  const totalWeight = weights.reduce((a, b) => a + b, 0);
  let r = Math.random() * totalWeight;
  for (let i = 0; i < verbs.length; i++) {
    r -= weights[i];
    if (r <= 0) return verbs[i];
  }
  return verbs[verbs.length - 1];
}

// A pronoun is only offered if the verb has a form for it in every drilled tense
// (an impersonal verb such as "ocurrir" only exists in the third person).
function pickPronoun(verb) {
  const base = els.includeVosotros.checked ? PRONOUNS : PRONOUNS.filter((p) => p.key !== "2p");
  const usable = base.filter((p) =>
    ACTIVE_TENSES.every((t) => verb.forms[ACTIVE_MOOD][t][p.key])
  );
  const pool = usable.length ? usable : base;
  return pool[Math.floor(Math.random() * pool.length)];
}

function isReview() {
  return els.verbListSize.value === "review";
}

// Next verb from the to-review list that this pass hasn't covered yet.
function nextReviewVerb() {
  const left = verbs.filter(
    (v) => Progress.hasReview(v.infinitive) && !(reviewPass && reviewPass.done.has(v.infinitive))
  );
  return left.length ? left[Math.floor(Math.random() * left.length)] : null;
}

// Returns false when a review pass has just ended (the results card is showing).
function prepareRound(forced) {
  const prevVerb = round ? round.verb.infinitive : null;
  let verb;
  let kind = "normal";
  let repeatStage;
  if (forced) {
    verb = forced;
  } else if (isReview()) {
    verb = nextReviewVerb();
    if (!verb) {
      finishReviewPass();
      return false;
    }
    kind = "review";
  } else {
    // A verb missed earlier comes back after a few others (see progress.js).
    const rep = Progress.takeRepeat(verbs.map((v) => v.infinitive), prevVerb);
    if (rep) {
      verb = verbs.find((v) => v.infinitive === rep.verb);
      repeatStage = rep.stage;
    } else {
      verb = pickWeightedVerb(prevVerb);
    }
  }
  const pronoun = pickPronoun(verb);
  round = {
    verb,
    pronoun,
    kind,
    mode: kind,
    repeatStage,
    tenseIndex: 0,
    correctCount: 0,
    missed: [],
  };

  els.headerVerb.textContent = verb.infinitive;
  els.headerPronoun.textContent = pronoun.label;
  setHeaderTag();
  updateReviewBanner();

  els.roundSummary.classList.add("hidden");
  els.drill.classList.add("hidden");
  els.roundIntro.classList.remove("hidden");
  playEnter(els.roundIntro);
  return true;
}

// English gloss, plus a small tag while reviewing or retrying.
function setHeaderTag() {
  els.headerEnglish.textContent = round.verb.english;
  if (round.kind !== "normal") {
    const tag = document.createElement("span");
    tag.className = "round-tag";
    tag.textContent = round.kind === "retry" ? "Retry" : "Review";
    els.headerEnglish.appendChild(tag);
  }
}

function updateReviewBanner() {
  const n = Progress.reviewCount();
  const t = Progress.reviewStepCount();
  els.reviewCount.textContent = n + (n === 1 ? " verb" : " verbs") + " · " +t + (t === 1 ? " tense" : " tenses");
  els.reviewBanner.classList.toggle("hidden", n === 0 || isReview());
}

function playEnter(el) {
  el.classList.remove("enter");
  void el.offsetWidth; // restart the CSS animation
  el.classList.add("enter");
}

// The tenses to drill come from the Options popup (DrillSettings); gerund and
// participle are one chip there. Fixed when the verb's drill starts, so a change
// made mid-verb applies from the next verb.
function buildSteps() {
  const sel = DrillSettings.selected();
  const steps = sel.tenses.map((i) => ({ extra: false, i }));
  if (sel.extras) EXTRA_FORMS.forEach((_, j) => steps.push({ extra: true, i: j }));
  return steps;
}

// Step <-> name, so the review list can remember which tenses were missed.
function stepKey(step) {
  return step.extra ? EXTRA_FORMS[step.i].key : ACTIVE_TENSES[step.i];
}
function stepsFromKeys(keys) {
  const steps = [];
  keys.forEach((k) => {
    const ti = ACTIVE_TENSES.indexOf(k);
    if (ti >= 0) {
      steps.push({ extra: false, i: ti });
    } else {
      const ei = EXTRA_FORMS.findIndex((e) => e.key === k);
      if (ei >= 0) steps.push({ extra: true, i: ei });
    }
  });
  return steps;
}

function buildDots() {
  els.progressDots.innerHTML = "";
  for (let i = 0; i < round.steps.length; i++) {
    const dot = document.createElement("span");
    dot.className = "dot";
    els.progressDots.appendChild(dot);
  }
}

function updateDot(index, state) {
  const dot = els.progressDots.children[index];
  dot.classList.remove("current", "done-correct", "done-incorrect");
  dot.classList.add(state);
}

function startRound() {
  round.steps = round.kind === "review" ? stepsFromKeys(Progress.reviewSteps(round.verb.infinitive)) : [];
  if (!round.steps.length) round.steps = buildSteps();
  els.roundIntro.classList.add("hidden");
  els.drill.classList.remove("hidden");
  buildDots();
  showCurrentTense();
  playEnter(els.drill);
}

function showCurrentTense() {
  const idx = round.tenseIndex;
  const step = round.steps[idx];
  els.tenseLabel.textContent = step.extra ? EXTRA_FORMS[step.i].label : ACTIVE_TENSES[step.i];
  els.feedback.classList.add("hidden");
  els.feedback.innerHTML = "";
  els.answerInput.value = "";
  els.answerInput.removeAttribute("data-locked"); // see mobile.js: not readOnly, so the keyboard stays open
  els.answerInput.focus();
  els.checkBtn.textContent = "Check";
  updateDot(round.tenseIndex, "current");
  waitingToAdvance = false;
}

function checkAnswer(userInput, correctForm, strict) {
  const rawUser = userInput.trim().toLowerCase();
  const rawCorrect = correctForm.trim().toLowerCase();
  if (rawUser === rawCorrect) return { correct: true, accentPerfect: true };
  if (strict) return { correct: false, accentPerfect: false };
  if (foldAccents(rawUser) === foldAccents(rawCorrect)) {
    return { correct: true, accentPerfect: false };
  }
  return { correct: false, accentPerfect: false };
}

function submitAnswer() {
  const idx = round.tenseIndex;
  const step = round.steps[idx];
  const isExtra = step.extra;
  const correctForm = isExtra
    ? round.verb[EXTRA_FORMS[step.i].key]
    : round.verb.forms[ACTIVE_MOOD][ACTIVE_TENSES[step.i]][round.pronoun.key];
  const strict = els.strictAccents.checked;
  const result = checkAnswer(els.answerInput.value, correctForm, strict);

  recordResult(round.verb.infinitive, result.correct);
  Progress.record(stepKey(step), result.correct, round.verb.infinitive);
  if (!result.correct) round.missed.push(stepKey(step));
  setStreak(result.correct ? getStreak() + 1 : 0);

  els.feedback.classList.remove("hidden", "correct", "incorrect");
  if (result.correct && result.accentPerfect) {
    els.feedback.classList.add("correct");
    els.feedback.textContent = "¡Correcto!";
  } else if (result.correct) {
    els.feedback.classList.add("correct");
    els.feedback.innerHTML = `¡Correcto! <span class="correction">Watch the accent: ${correctForm}</span>`;
  } else {
    els.feedback.classList.add("incorrect");
    const hint = isExtra ? correctForm : `${round.pronoun.label} → ${correctForm}`;
    els.feedback.innerHTML = `Not quite <span class="correction">${hint}</span>`;
  }

  updateDot(idx, result.correct ? "done-correct" : "done-incorrect");
  if (result.correct) round.correctCount++;

  els.answerInput.setAttribute("data-locked", els.answerInput.value);
  const isLast = idx >= round.steps.length - 1;
  els.checkBtn.textContent = isLast ? "See results" : "Next tense →";
  waitingToAdvance = true;
}

function advance() {
  round.tenseIndex++;
  if (round.tenseIndex >= round.steps.length) {
    finishRound();
  } else {
    showCurrentTense();
  }
}

function finishRound() {
  const inf = round.verb.infinitive;
  Progress.roundDone(inf, round.missed, round.kind, round.repeatStage);
  if (round.kind === "review" && reviewPass) {
    reviewPass.done.add(inf);
    if (!round.missed.length) reviewPass.cleared++;
  }
  els.drill.classList.add("hidden");
  els.roundSummary.classList.remove("hidden");
  els.summaryTitle.textContent = "Round complete";
  let line = `${round.correctCount} / ${round.steps.length} correct for "${inf}"`;
  if (round.kind === "review") {
    line += round.missed.length ? " · stays on your review list" : " · cleared from review";
  }
  els.summaryLine.textContent = line;
  els.retryBtn.textContent = `Retry missed (${round.missed.length})`;
  els.retryBtn.classList.toggle("hidden", round.missed.length === 0);
  DrillSettings.refresh();
  playEnter(els.roundSummary);
}

// Re-drill just the tenses missed in the round that just ended, same verb and
// pronoun. It doesn't change the review list: the original round already did.
function retryMissed() {
  const steps = stepsFromKeys(round.missed);
  if (!steps.length) return;
  round = { ...round, kind: "retry", steps, tenseIndex: 0, correctCount: 0, missed: [] };
  setHeaderTag();
  els.roundSummary.classList.add("hidden");
  els.drill.classList.remove("hidden");
  buildDots();
  showCurrentTense();
  playEnter(els.drill);
}

function finishReviewPass() {
  const cleared = reviewPass ? reviewPass.cleared : 0;
  const stillOpen = reviewPass ? reviewPass.done.size - cleared : 0;
  const back = reviewPass && reviewPass.prevTier && reviewPass.prevTier !== "review" ? reviewPass.prevTier : String(DEFAULT_TIER);
  reviewPass = null;
  els.verbListSize.value = back;
  lastTier = back;
  applyTierSize();
  DrillSettings.refresh();
  els.drill.classList.add("hidden");
  els.roundIntro.classList.add("hidden");
  els.roundSummary.classList.remove("hidden");
  els.summaryTitle.textContent = "Review complete";
  els.summaryLine.textContent =
    `${cleared} cleared` + (stillOpen ? `, ${stillOpen} still to review` : "") + ".";
  els.retryBtn.classList.add("hidden");
  playEnter(els.roundSummary);
}

// The start-card banner: begin a review pass of the verbs you missed.
function startReview() {
  if (!isReview()) lastTier = els.verbListSize.value;
  els.verbListSize.value = "review";
  els.verbListSize.dispatchEvent(new Event("change", { bubbles: true }));
  if (round && round.mode === "review" && !els.roundIntro.classList.contains("hidden")) startRound();
}
els.reviewBtn.addEventListener("click", startReview);
els.retryBtn.addEventListener("click", retryMissed);

// Stats -> "Hardest verbs": practice that verb now, leaving any review pass.
function practiceVerb(inf) {
  const v = allVerbs.find((x) => x.infinitive === inf);
  if (!v) return;
  if (isReview()) {
    els.verbListSize.value = (reviewPass && reviewPass.prevTier) || lastTier;
    els.verbListSize.dispatchEvent(new Event("change", { bubbles: true }));
  }
  prepareRound(v);
  startRound();
}

els.startRoundBtn.addEventListener("click", startRound);
// "Next verb" goes straight into the next round; only the very first verb waits
// behind the "Start drilling" button.
function nextVerb() {
  if (prepareRound() === false) return;
  startRound();
}
els.nextRoundBtn.addEventListener("click", nextVerb);

// Neither button lives in a form, so Enter doesn't reach them by default.
// preventDefault() here also stops a focused button's own native Enter->click
// from firing a second time on top of this (the exact double-fire bug the
// drill screen's Enter handling had earlier).
document.addEventListener("keydown", (e) => {
  if (e.key === "Escape") {
    closeOptionsPanel();
    return;
  }
  if (e.key !== "Enter") return;
  if (els.optionsPanel.contains(e.target)) return;
  // Settings, Stats etc. are open: Enter belongs to them.
  if (document.querySelector("dialog[open]")) return;
  // A button or link reached with Tab does its own thing (e.g. "Review").
  const control = e.target.closest("button, a, select");
  if (control && control.matches(":focus-visible")) return;
  if (!els.roundIntro.classList.contains("hidden")) {
    e.preventDefault();
    startRound();
  } else if (!els.roundSummary.classList.contains("hidden")) {
    e.preventDefault();
    nextVerb();
  }
});

els.optionsToggle.addEventListener("click", (e) => {
  e.stopPropagation();
  const isOpen = !els.optionsPanel.classList.contains("hidden");
  els.optionsPanel.classList.toggle("hidden");
  els.optionsToggle.setAttribute("aria-expanded", String(!isOpen));
});

// Click-outside-to-close. Clicks on the toggle button itself are handled by
// its own listener above (with stopPropagation), so this only ever sees
// clicks that should close the panel.
document.addEventListener("click", (e) => {
  if (!els.optionsPanel.classList.contains("hidden") && !els.optionsPanel.contains(e.target)) {
    closeOptionsPanel();
  }
});

els.answerForm.addEventListener("submit", (e) => {
  e.preventDefault();
  if (waitingToAdvance) {
    advance();
  } else {
    submitAnswer();
  }
});

els.strictAccents.addEventListener("change", () => {
  safeSet(STRICT_KEY, els.strictAccents.checked ? "1" : "0");
});

els.includeVosotros.addEventListener("change", () => {
  safeSet(VOSOTROS_KEY, els.includeVosotros.checked ? "1" : "0");
  // Unchecking mid-round shouldn't leave a vosotros round active until it
  // happens to finish naturally -- reroll just the pronoun (same verb) so
  // the setting takes effect immediately. A finished round (summary showing)
  // is left alone; "Next verb" already picks fresh anyway.
  const roundInProgress = round && els.roundSummary.classList.contains("hidden");
  if (!els.includeVosotros.checked && roundInProgress && round.pronoun.key === "2p") {
    round.pronoun = pickPronoun(round.verb);
    round.tenseIndex = 0;
    round.correctCount = 0;
    els.headerPronoun.textContent = round.pronoun.label;
    if (!els.drill.classList.contains("hidden")) {
      buildDots();
      showCurrentTense();
    }
  }
});

els.langSwitch.addEventListener("change", () => {
  window.location.href = els.langSwitch.value;
});

// The verb pool changed (list size or regular/irregular choice).
function refreshPool() {
  applyTierSize();
  // Only disrupt the current round if its verb actually fell out of the new
  // (possibly smaller) pool. Expanding the pool (e.g. 20 -> 100) never
  // invalidates the current selection, so it should stay exactly as-is --
  // no reason to jump to a different verb just because more became available.
  const verbStillValid =
    round &&
    verbs.some((v) => v.infinitive === round.verb.infinitive) &&
    (round.mode === "review") === isReview();
  if (allVerbs.length && !verbStillValid) prepareRound();
}

els.verbListSize.addEventListener("change", () => {
  const v = els.verbListSize.value;
  if (v === "review") {
    // Review is a one-off pass: remember what to go back to, and don't save it as the choice.
    if (!reviewPass) reviewPass = { prevTier: lastTier, done: new Set(), cleared: 0 };
  } else {
    reviewPass = null;
    lastTier = v;
    safeSet(TIER_KEY, v);
  }
  refreshPool();
});

function initWithData(data) {
  allVerbs = data.verbs;
  els.strictAccents.checked = safeGet(STRICT_KEY) === "1";
  els.includeVosotros.checked = safeGet(VOSOTROS_KEY) === "1";
  Progress.init("conjuga");
  els.verbListSize.value = safeGet(TIER_KEY) || String(DEFAULT_TIER);
  if (els.verbListSize.value === "review" || !els.verbListSize.value) els.verbListSize.value = String(DEFAULT_TIER);
  lastTier = els.verbListSize.value;
  DrillSettings.init({
    tierSelect: els.verbListSize,
    host: document.getElementById("drillSettings"),
    tenses: ACTIVE_TENSES,
    extrasLabel: "Gerundio & participio",
    getVerbs: () => allVerbs,
    onChange: (kind) => {
      if (kind === "verbs") refreshPool();
    },
  });
  Stats.init({
    getVerbs: () => allVerbs,
    tenses: ACTIVE_TENSES.map((t) => ({ key: t, label: t })).concat(
      EXTRA_FORMS.map((e) => ({ key: e.key, label: e.label }))
    ),
    endings: [
      { label: "-ar verbs", re: /ar$/ },
      { label: "-er verbs", re: /er$/ },
      { label: "-ir verbs", re: /ir$/ },
    ],
    practice: practiceVerb,
    onReset: () => {
      if (isReview()) {
        els.verbListSize.value = (reviewPass && reviewPass.prevTier) || lastTier;
        els.verbListSize.dispatchEvent(new Event("change", { bubbles: true }));
      }
      DrillSettings.refresh();
      updateReviewBanner();
    },
  });
  applyTierSize();
  DrillSettings.refresh();
  setStreak(getStreak());
  prepareRound();
}

// The standalone build sets window.EMBEDDED_VERB_DATA before this script
// runs, so it never needs fetch (which fails outright on file:// origins).
if (window.EMBEDDED_VERB_DATA) {
  initWithData(window.EMBEDDED_VERB_DATA);
} else {
  fetch("data/verbs.json")
    .then((r) => r.json())
    .then(initWithData)
    .catch((err) => {
      showFatalError("Couldn't load verb data: " + err.message);
      console.error(err);
    });
}
