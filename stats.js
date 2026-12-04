// The Stats dialog, shared by all three language pages. Read-only view of what
// progress.js has recorded (kept in this browser only).
//
//   Stats.init({ getVerbs, tenses: [{key,label}], endings: [{label,re}], practice(inf), onReset() })
//   Stats.open()
(function () {
  var cfg = null;
  var dlg = null;
  var body = null;

  function el(tag, cls, text) {
    var n = document.createElement(tag);
    if (cls) n.className = cls;
    if (text != null) n.textContent = text;
    return n;
  }
  function pct(c, i) {
    var t = c + i;
    return t ? Math.round((100 * c) / t) : null;
  }
  function plain(s) {
    return s.normalize('NFD').replace(/[̀-ͯ]/g, '');
  }
  function dayKey(d) {
    var m = d.getMonth() + 1, day = d.getDate();
    return d.getFullYear() + '-' + (m < 10 ? '0' : '') + m + '-' + (day < 10 ? '0' : '') + day;
  }
  // Days in a row you practiced, counting back from today (or from yesterday,
  // if you haven't practiced yet today).
  function dayStreak(days) {
    var d = new Date();
    if (!days[dayKey(d)]) d.setDate(d.getDate() - 1);
    var n = 0;
    while (days[dayKey(d)]) {
      n++;
      d.setDate(d.getDate() - 1);
    }
    return n;
  }

  function tile(value, label) {
    var t = el('div', 'st-tile');
    t.appendChild(el('b', null, String(value)));
    t.appendChild(el('span', null, label));
    return t;
  }
  function bar(name, c, i, extra) {
    var p = pct(c, i);
    var row = el('div', 'st-bar');
    row.appendChild(el('span', 'st-name', name));
    var track = el('span', 'st-track');
    var fill = el('span', 'st-fill' + (p == null ? '' : p < 60 ? ' low' : p < 85 ? ' mid' : ''));
    fill.style.width = (p == null ? 0 : p) + '%';
    track.appendChild(fill);
    row.appendChild(track);
    row.appendChild(el('span', 'st-val', p == null ? '–' : p + '%'));
    if (extra) row.title = extra;
    return row;
  }
  function group(title) {
    var f = el('fieldset');
    f.appendChild(el('legend', null, title));
    return f;
  }

  function render() {
    var s = window.Progress.stats();
    var verbs = cfg.getVerbs();
    body.textContent = '';

    // Totals
    var answers = 0, right = 0;
    Object.keys(s.steps).forEach(function (k) {
      answers += s.steps[k].c + s.steps[k].i;
      right += s.steps[k].c;
    });
    var seen = Object.keys(s.verbs);
    var tiles = el('div', 'st-tiles');
    tiles.appendChild(tile(Object.keys(s.days).length, 'days practiced'));
    tiles.appendChild(tile(dayStreak(s.days), 'day streak'));
    tiles.appendChild(tile(answers, 'answers'));
    tiles.appendChild(tile(answers ? pct(right, answers - right) + '%' : '–', 'correct'));
    tiles.appendChild(tile(seen.length, 'verbs seen'));
    tiles.appendChild(tile(s.reviewed, 'verbs reviewed'));
    body.appendChild(tiles);

    // Coverage: how many of each list you have practiced at least once
    var cov = group('Coverage');
    [
      ['Top 20', function (v) { return v.rank <= 20; }],
      ['Top 50', function (v) { return v.rank <= 50; }],
      ['Top 100', function (v) { return v.rank <= 100; }],
      ['Essentials', function (v) { return !!v.essential; }]
    ].forEach(function (c) {
      var list = verbs.filter(c[1]);
      var got = list.filter(function (v) { return s.verbs[v.infinitive]; }).length;
      var row = bar(c[0], got, list.length - got);
      row.lastChild.textContent = got + '/' + list.length;
      row.querySelector('.st-fill').className = 'st-fill'; // coverage is progress, not a grade
      cov.appendChild(row);
    });
    body.appendChild(cov);

    // Accuracy by tense, weakest first
    var byTense = group('Accuracy by tense');
    var tenseRows = cfg.tenses
      .map(function (t) { return { label: t.label, c: (s.steps[t.key] || {}).c || 0, i: (s.steps[t.key] || {}).i || 0 }; })
      .filter(function (t) { return t.c + t.i > 0; })
      .sort(function (a, b) { return pct(a.c, a.i) - pct(b.c, b.i); });
    if (tenseRows.length) {
      tenseRows.forEach(function (t) { byTense.appendChild(bar(t.label, t.c, t.i)); });
    } else {
      byTense.appendChild(el('p', 'muted small', 'Answer a few verbs and this fills in.'));
    }
    body.appendChild(byTense);

    // Accuracy by verb type
    var byType = group('Accuracy by verb type');
    function sum(pred) {
      var c = 0, i = 0;
      verbs.forEach(function (v) {
        var r = s.verbs[v.infinitive];
        if (r && pred(v)) { c += r.c; i += r.i; }
      });
      return { c: c, i: i };
    }
    var any = false;
    function typeRow(name, pred) {
      var t = sum(pred);
      if (t.c + t.i) any = true;
      byType.appendChild(bar(name, t.c, t.i));
    }
    typeRow('Regular', function (v) { return !v.irregular; });
    typeRow('Irregular', function (v) { return !!v.irregular; });
    byType.appendChild(el('hr', 'st-sep'));
    cfg.endings.forEach(function (e, idx) {
      typeRow(e.label, function (v) {
        var inf = plain(v.infinitive);
        for (var k = 0; k < cfg.endings.length; k++) {
          if (cfg.endings[k].re.test(inf)) return k === idx;
        }
        return false;
      });
    });
    if (!any) byType.appendChild(el('p', 'muted small', 'Answer a few verbs and this fills in.'));
    body.appendChild(byType);

    // Hardest verbs
    var hard = group('Hardest verbs');
    var rows = [];
    verbs.forEach(function (v) {
      var r = s.verbs[v.infinitive];
      if (r && r.c + r.i >= 4 && r.i > 0) rows.push({ v: v, p: pct(r.c, r.i), n: r.c + r.i });
    });
    rows.sort(function (a, b) { return a.p - b.p || b.n - a.n; });
    if (rows.length) {
      rows.slice(0, 5).forEach(function (r) {
        var b = el('button', 'st-verb');
        b.type = 'button';
        b.appendChild(el('b', null, r.v.infinitive));
        b.appendChild(el('span', 'st-en', r.v.english));
        b.appendChild(el('span', 'st-val', r.p + '%'));
        b.addEventListener('click', function () {
          dlg.close();
          cfg.practice(r.v.infinitive);
        });
        hard.appendChild(b);
      });
      hard.appendChild(el('p', 'muted small', 'Tap a verb to practice it.'));
    } else {
      hard.appendChild(el('p', 'muted small', 'Verbs you keep missing show up here, once you have answered each a few times.'));
    }
    body.appendChild(hard);

    // Reset
    var reset = el('div', 'row');
    var resetBtn = el('button', 'pill', 'Reset stats');
    resetBtn.type = 'button';
    var ask = el('span', 'muted small hidden', 'Clears your stats and review list. ');
    var yes = el('button', 'pill', 'Erase');
    yes.type = 'button';
    var no = el('button', 'pill', 'Cancel');
    no.type = 'button';
    ask.appendChild(yes);
    ask.appendChild(document.createTextNode(' '));
    ask.appendChild(no);
    resetBtn.addEventListener('click', function () {
      resetBtn.classList.add('hidden');
      ask.classList.remove('hidden');
    });
    no.addEventListener('click', function () {
      ask.classList.add('hidden');
      resetBtn.classList.remove('hidden');
    });
    yes.addEventListener('click', function () {
      window.Progress.reset();
      if (cfg.onReset) cfg.onReset();
      render();
    });
    reset.appendChild(resetBtn);
    reset.appendChild(ask);
    body.appendChild(reset);
  }

  function build() {
    dlg = el('dialog');
    dlg.id = 'statsDialog';
    dlg.setAttribute('aria-labelledby', 'statsTitle');
    var form = el('form');
    form.method = 'dialog';
    var head = el('div', 'dialog-head');
    var h = el('h2', null, 'Stats');
    h.id = 'statsTitle';
    head.appendChild(h);
    var x = el('button', 'close-x', '✕');
    x.type = 'submit';
    x.setAttribute('aria-label', 'Close stats');
    head.appendChild(x);
    form.appendChild(head);
    body = el('div', 'st-body');
    body.style.display = 'flex';
    body.style.flexDirection = 'column';
    body.style.gap = '0.75rem';
    form.appendChild(body);
    var actions = el('div', 'dialog-actions');
    var done = el('button', 'primary', 'Done');
    done.type = 'submit';
    actions.appendChild(done);
    form.appendChild(actions);
    dlg.appendChild(form);
    document.body.appendChild(dlg);
    dlg.addEventListener('click', function (e) {
      if (e.target !== dlg) return;
      var r = dlg.getBoundingClientRect();
      if (e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom) dlg.close();
    });
  }

  window.Stats = {
    init: function (config) {
      cfg = config;
      if (!dlg) build();
    },
    open: function () {
      if (!dlg) return;
      render();
      if (!dlg.open) dlg.showModal();
      dlg.scrollTop = 0;
    }
  };
})();
