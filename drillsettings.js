// Drill settings shared by all three language pages: which verbs to practice
// (Top 20/50/100 or Essentials, and all / regular only / irregular only) and
// which tenses to include. It builds the "Verbs" and "Tenses" sections of the
// Options popup and answers two questions for the app code:
//
//   DrillSettings.filter(allVerbs)  -> the verbs that match the current choices
//   DrillSettings.selected()        -> { tenses: [indexes], extras: boolean }
//
// The original <select id="verbListSize"> stays in the page (hidden) as the
// source of truth for the verb set, because the app code and the language menu
// both read and change it; the chips here just mirror it and set it.
// All choices are shared across the language pages (the tenses line up:
// present, past, imperfect, future, conditional), kept in localStorage.
(function () {
  var MODE_KEY = 'drill_verbtype_v1';
  var TENSES_KEY = 'drill_tenses_v1';

  var MODES = [
    { value: 'all', label: 'All' },
    { value: 'regular', label: 'Regular' },
    { value: 'irregular', label: 'Irregular' }
  ];

  function get(key) {
    try { return localStorage.getItem(key); } catch (e) { return null; }
  }
  function set(key, value) {
    try { localStorage.setItem(key, value); } catch (e) { /* choices just won't persist */ }
  }
  function el(tag, cls, text) {
    var n = document.createElement(tag);
    if (cls) n.className = cls;
    if (text != null) n.textContent = text;
    return n;
  }

  var cfg = null;
  var tierSel = null;
  var mode = 'all';
  var tenseOn = []; // one boolean per drilled tense
  var extrasOn = true; // gerund + participle
  var tierChips = [];
  var modeBtns = [];
  var tenseChips = [];
  var extrasChip = null;
  var countEl = null;
  var reviewChip = null;
  var reviewBadge = null;
  var allVerbs = [];

  function tierMatches(verb) {
    var v = tierSel.value;
    if (v === 'essentials') return !!verb.essential;
    if (v === 'review') return window.Progress.hasReview(verb.infinitive);
    return verb.rank <= (parseInt(v, 10) || 50);
  }

  function filter(verbs) {
    var base = verbs.filter(tierMatches);
    var out = base;
    if (mode === 'regular') out = base.filter(function (v) { return !v.irregular; });
    else if (mode === 'irregular') out = base.filter(function (v) { return !!v.irregular; });
    return out.length ? out : base; // never leave the drill with nothing to ask
  }

  function selected() {
    var t = [];
    tenseOn.forEach(function (on, i) { if (on) t.push(i); });
    return { tenses: t, extras: extrasOn };
  }

  function stepCount() {
    return selected().tenses.length + (extrasOn ? 1 : 0);
  }

  function loadTenses(n) {
    tenseOn = [];
    for (var i = 0; i < n; i++) tenseOn.push(true);
    extrasOn = true;
    try {
      var saved = JSON.parse(get(TENSES_KEY));
      if (saved && Array.isArray(saved.t)) {
        tenseOn = tenseOn.map(function (_, i) { return saved.t.indexOf(i) >= 0; });
        extrasOn = !!saved.x;
      }
    } catch (e) { /* keep defaults */ }
    if (!stepCount()) { tenseOn[0] = true; }
  }

  function saveTenses() {
    var t = [];
    tenseOn.forEach(function (on, i) { if (on) t.push(i); });
    set(TENSES_KEY, JSON.stringify({ t: t, x: extrasOn ? 1 : 0 }));
  }

  // Reflect the current state in the controls (in place: the Options popup
  // closes when a click lands on something that is no longer in the page).
  function sync() {
    tierChips.forEach(function (c) {
      var on = c.dataset.value === tierSel.value;
      c.classList.toggle('on', on);
      c.setAttribute('aria-checked', on ? 'true' : 'false');
    });
    modeBtns.forEach(function (b) {
      var on = b.dataset.value === mode;
      b.classList.toggle('on', on);
      b.setAttribute('aria-checked', on ? 'true' : 'false');
    });
    tenseChips.forEach(function (c, i) {
      c.classList.toggle('on', tenseOn[i]);
      c.setAttribute('aria-pressed', tenseOn[i] ? 'true' : 'false');
    });
    extrasChip.classList.toggle('on', extrasOn);
    extrasChip.setAttribute('aria-pressed', extrasOn ? 'true' : 'false');
    if (reviewChip) {
      var rc = window.Progress.reviewCount();
      reviewBadge.textContent = String(window.Progress.reviewStepCount());
      reviewChip.classList.toggle('empty', rc === 0);
      reviewChip.title = rc ? 'Drill what you missed, once: ' + rc + (rc === 1 ? ' verb' : ' verbs') : 'Nothing to review yet';
    }
    var n = filter(allVerbs).length;
    countEl.textContent = n + (n === 1 ? ' verb' : ' verbs');
  }

  function tierLabel(value) {
    if (value === 'review') return 'Review';
    return /^\d+$/.test(value) ? 'Top ' + value : 'Essentials';
  }

  function build(host) {
    var verbsLabel = el('div', 'ds-label');
    verbsLabel.appendChild(el('span', null, 'Verbs'));
    countEl = el('span', 'ds-count');
    verbsLabel.appendChild(countEl);
    host.appendChild(verbsLabel);

    var chips = el('div', 'ds-chips');
    chips.setAttribute('role', 'radiogroup');
    chips.setAttribute('aria-label', 'Verb list');
    Array.prototype.forEach.call(tierSel.options, function (o) {
      var b = el('button', 'ds-chip', tierLabel(o.value));
      b.type = 'button';
      b.setAttribute('role', 'radio');
      b.dataset.value = o.value;
      if (o.value === 'review') {
        reviewBadge = el('span', 'ds-badge', '0');
        b.appendChild(reviewBadge);
        reviewChip = b;
      }
      b.addEventListener('click', function () {
        if (tierSel.value === o.value) return;
        if (o.value === 'review' && !window.Progress.reviewCount()) return; // nothing to review
        tierSel.value = o.value;
        tierSel.dispatchEvent(new Event('change', { bubbles: true }));
      });
      chips.appendChild(b);
      tierChips.push(b);
    });
    host.appendChild(chips);

    var seg = el('div', 'ds-seg');
    seg.setAttribute('role', 'radiogroup');
    seg.setAttribute('aria-label', 'Regular or irregular verbs');
    MODES.forEach(function (m) {
      var b = el('button', 'ds-seg-btn', m.label);
      b.type = 'button';
      b.setAttribute('role', 'radio');
      b.dataset.value = m.value;
      b.addEventListener('click', function () {
        if (mode === m.value) return;
        mode = m.value;
        set(MODE_KEY, mode);
        sync();
        cfg.onChange('verbs');
      });
      seg.appendChild(b);
      modeBtns.push(b);
    });
    host.appendChild(seg);

    host.appendChild(el('div', 'ds-label', 'Tenses'));
    var tchips = el('div', 'ds-chips');
    function toggleChip(chip, isOn, flip) {
      chip.addEventListener('click', function () {
        // Keep at least one thing to practice.
        if (isOn() && stepCount() === 1) return;
        flip();
        saveTenses();
        sync();
        cfg.onChange('tenses');
      });
    }
    cfg.tenses.forEach(function (label, i) {
      var b = el('button', 'ds-chip', label);
      b.type = 'button';
      toggleChip(b, function () { return tenseOn[i]; }, function () { tenseOn[i] = !tenseOn[i]; });
      tchips.appendChild(b);
      tenseChips.push(b);
    });
    extrasChip = el('button', 'ds-chip', cfg.extrasLabel);
    extrasChip.type = 'button';
    toggleChip(extrasChip, function () { return extrasOn; }, function () { extrasOn = !extrasOn; });
    tchips.appendChild(extrasChip);
    host.appendChild(tchips);
  }

  // cfg: { tierSelect, host, tenses: [labels], extrasLabel, getVerbs(), onChange(kind) }
  // kind is 'verbs' (the verb pool changed) or 'tenses' (applies to the next verb).
  function init(config) {
    cfg = config;
    tierSel = cfg.tierSelect;
    allVerbs = cfg.getVerbs();
    var m = get(MODE_KEY);
    mode = m === 'regular' || m === 'irregular' ? m : 'all';
    loadTenses(cfg.tenses.length);
    build(cfg.host);
    tierSel.addEventListener('change', sync);
    sync();
  }

  // Call when the verb data or the stored verb-list choice changed outside the controls.
  function refresh() {
    allVerbs = cfg.getVerbs();
    sync();
  }

  window.DrillSettings = { init: init, refresh: refresh, filter: filter, selected: selected };
})();
