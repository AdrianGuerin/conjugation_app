// The ⚙ Settings dialog and the What's new sheet, shared by all three language
// pages. Same layout as the flashcard app's Settings (Repaso): a title bar with
// an ✕, boxed sections, Done at the bottom, click outside to close.
//
// What to practice this session lives in the 📖 popup instead (drillsettings.js).
(function () {
  var BACKUP_KEYS = /^(conjuga|conjugue|coniuga|verb_tier|drill_)/;
  var SKIP_KEYS = /^conjuga_tour_/; // the tutorial can be shown again if you want it

  function el(tag, cls, text) {
    var n = document.createElement(tag);
    if (cls) n.className = cls;
    if (text != null) n.textContent = text;
    return n;
  }
  function pill(text, id) {
    var b = el('button', 'pill', text);
    b.type = 'button';
    if (id) b.id = id;
    return b;
  }
  function fieldset(title) {
    var f = el('fieldset');
    f.appendChild(el('legend', null, title));
    return f;
  }
  function closeOnOutside(dlg) {
    dlg.addEventListener('click', function (e) {
      if (e.target !== dlg) return;
      var r = dlg.getBoundingClientRect();
      if (e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom) dlg.close();
    });
  }

  // A bottom sheet of headed bullet lists: What's new, and Data & credits.
  // groups: [{ heading, items: [html] }]; the html is our own text (whatsnew.js, credits.js).
  function buildSheet(id, title, groups) {
    var dlg = el('dialog', 'sheet');
    dlg.id = id;
    dlg.setAttribute('aria-labelledby', id + 'Title');
    var form = el('form');
    form.method = 'dialog';
    var grab = el('div', 'grab');
    grab.setAttribute('aria-hidden', 'true');
    form.appendChild(grab);
    var h = el('h2', null, title);
    h.id = id + 'Title';
    form.appendChild(h);
    var list = el('div', 'news');
    groups.forEach(function (g) {
      list.appendChild(el('h3', null, g.heading));
      var ul = el('ul');
      g.items.forEach(function (t) {
        var li = el('li');
        li.innerHTML = t;
        ul.appendChild(li);
      });
      list.appendChild(ul);
    });
    form.appendChild(list);
    var ok = el('button', 'primary', 'Got it');
    ok.type = 'submit';
    form.appendChild(ok);
    dlg.appendChild(form);
    document.body.appendChild(dlg);
    closeOnOutside(dlg);
    return dlg;
  }

  function buildNews() {
    var news = window.WHATS_NEW || { entries: [] };
    return buildSheet('newsDialog', "What's new", news.entries.map(function (e) {
      return { heading: e.date, items: e.items };
    }));
  }

  function buildCredits() {
    var credits = window.CREDITS || { sections: [] };
    return buildSheet('creditsDialog', 'Data & credits', credits.sections.map(function (s) {
      return { heading: s.title, items: s.items };
    }));
  }

  function backup() {
    var out = {};
    try {
      for (var i = 0; i < localStorage.length; i++) {
        var k = localStorage.key(i);
        if (BACKUP_KEYS.test(k) && !SKIP_KEYS.test(k)) out[k] = localStorage.getItem(k);
      }
    } catch (e) { /* nothing to save */ }
    var blob = new Blob([JSON.stringify({ app: 'conjuga-family', saved: new Date().toISOString(), data: out }, null, 2)], {
      type: 'application/json'
    });
    var a = document.createElement('a');
    a.href = URL.createObjectURL(blob);
    a.download = 'conjuga-backup-' + new Date().toISOString().slice(0, 10) + '.json';
    document.body.appendChild(a);
    a.click();
    a.remove();
    setTimeout(function () { URL.revokeObjectURL(a.href); }, 1000);
  }

  function restore(file, status) {
    var fr = new FileReader();
    fr.onload = function () {
      try {
        var parsed = JSON.parse(fr.result);
        if (!parsed || parsed.app !== 'conjuga-family' || typeof parsed.data !== 'object') throw new Error('not a backup');
        var n = 0;
        Object.keys(parsed.data).forEach(function (k) {
          if (BACKUP_KEYS.test(k) && !SKIP_KEYS.test(k) && typeof parsed.data[k] === 'string') {
            localStorage.setItem(k, parsed.data[k]);
            n++;
          }
        });
        status.textContent = 'Restored. Reloading…';
        setTimeout(function () { location.reload(); }, 600);
      } catch (e) {
        status.textContent = "That file isn't a backup from this app.";
      }
    };
    fr.readAsText(file);
  }

  function build(cfg) {
    var dlg = el('dialog');
    dlg.id = 'settingsDialog';
    dlg.setAttribute('aria-labelledby', 'settingsTitle');
    var form = el('form');
    form.method = 'dialog';

    var head = el('div', 'dialog-head');
    var h = el('h2', null, 'Settings');
    h.id = 'settingsTitle';
    head.appendChild(h);
    var x = el('button', 'close-x', '✕');
    x.type = 'submit';
    x.setAttribute('aria-label', 'Close settings');
    head.appendChild(x);
    form.appendChild(head);

    // Progress
    var prog = fieldset('Progress');
    var statsRow = el('div', 'row');
    var statsBtn = pill('📊 Stats');
    statsBtn.addEventListener('click', function () {
      dlg.close();
      window.Stats.open();
    });
    statsRow.appendChild(statsBtn);
    prog.appendChild(statsRow);
    form.appendChild(prog);

    // Appearance
    var look = fieldset('Appearance');
    var radios = [];
    [['system', 'Match device'], ['light', 'Light'], ['dark', 'Dark']].forEach(function (o) {
      var lab = el('label', 'check');
      var r = document.createElement('input');
      r.type = 'radio';
      r.name = 'theme';
      r.value = o[0];
      r.addEventListener('change', function () {
        if (r.checked) window.ConjugaTheme.set(o[0]);
      });
      radios.push(r);
      lab.appendChild(r);
      lab.appendChild(document.createTextNode(' ' + o[1]));
      look.appendChild(lab);
    });
    form.appendChild(look);

    // Your data
    var data = fieldset('Your data');
    data.appendChild(
      el('p', 'muted small', 'Your progress and choices live in this browser only. Save a backup file to move them to another device or browser.')
    );
    var drow = el('div', 'row');
    var dl = pill('Download backup');
    dl.addEventListener('click', backup);
    var rl = el('label', 'pill file-pill', 'Restore from file ');
    var file = document.createElement('input');
    file.type = 'file';
    file.accept = '.json,application/json';
    file.hidden = true;
    rl.appendChild(file);
    drow.appendChild(dl);
    drow.appendChild(rl);
    data.appendChild(drow);
    var status = el('p', 'muted small');
    data.appendChild(status);
    file.addEventListener('change', function () {
      if (file.files[0]) restore(file.files[0], status);
      file.value = '';
    });
    form.appendChild(data);

    // Support
    var sup = fieldset('Support ' + cfg.appName);
    sup.appendChild(
      el('p', 'muted small', cfg.appName + ' is free. If it helps you practice, you can leave a tip of any amount. Payment is handled by Stripe.')
    );
    var srow = el('div', 'row');
    var coffee = el('a', 'pill', '☕ Buy me a coffee');
    coffee.href = cfg.coffeeUrl;
    coffee.target = '_blank';
    coffee.rel = 'noopener';
    srow.appendChild(coffee);
    sup.appendChild(srow);
    form.appendChild(sup);

    // About
    var help = fieldset('About ' + cfg.appName);
    var hrow = el('div', 'row');
    var tour = pill('Show tutorial');
    tour.addEventListener('click', function () {
      dlg.close();
      if (window.startTour) window.startTour();
    });
    var news = pill("What's new");
    var creditsBtn = pill('Data & credits');
    // Install as an app (install.js): only shown when this browser can install it.
    var installBtn = pill('📲 Install app');
    installBtn.addEventListener('click', function () {
      if (!window.Install) return;
      window.Install.seen('conjuga_install_tip_v1');
      dlg.close();
      window.Install.prompt();
    });
    function showInstall() {
      installBtn.hidden = !(window.Install && window.Install.available());
    }
    showInstall();
    if (window.Install) window.Install.onChange(showInstall);
    hrow.appendChild(installBtn);
    hrow.appendChild(tour);
    hrow.appendChild(news);
    hrow.appendChild(creditsBtn);
    help.appendChild(hrow);
    help.appendChild(el('p', 'muted small', 'Version ' + ((window.WHATS_NEW || {}).version || '1')));
    form.appendChild(help);

    var actions = el('div', 'dialog-actions');
    var done = el('button', 'primary', 'Done');
    done.type = 'submit';
    actions.appendChild(done);
    form.appendChild(actions);
    dlg.appendChild(form);
    document.body.appendChild(dlg);
    closeOnOutside(dlg);

    var newsDlg = buildNews();
    news.addEventListener('click', function () {
      dlg.close();
      newsDlg.showModal();
    });

    var creditsDlg = buildCredits();
    creditsBtn.addEventListener('click', function () {
      dlg.close();
      creditsDlg.showModal();
    });

    return {
      open: function () {
        var cur = window.ConjugaTheme.get();
        radios.forEach(function (r) { r.checked = r.value === cur; });
        status.textContent = '';
        dlg.showModal();
      },
      openCredits: function () {
        creditsDlg.showModal();
      }
    };
  }

  // cfg: { appName, coffeeUrl }
  window.Settings = {
    init: function (cfg) {
      var ui = build(cfg);
      var btn = document.getElementById('settingsBtn');
      if (btn) btn.addEventListener('click', ui.open);
      // The footer's "Data & credits" link opens the same sheet.
      var link = document.getElementById('creditsLink');
      if (link) link.addEventListener('click', function (e) {
        e.preventDefault();
        ui.openCredits();
      });
    }
  };

  function auto() {
    var coffee = document.getElementById('coffeeBtn');
    var title = document.querySelector('.topbar h1');
    window.Settings.init({
      appName: title ? title.textContent : 'This app',
      coffeeUrl: coffee ? coffee.href : '#'
    });
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', auto);
  else auto();
})();
