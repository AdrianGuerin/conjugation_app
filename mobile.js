// Compact mobile layout, shared by all three language pages.
//
// Phone browsers scroll the page to keep a focused input visible above the
// on-screen keyboard, which used to push the verb/pronoun header off the top.
// So while a drill is in progress we set a `compact` class on <html>;
// style.css uses it (on small screens only) to hide the footer and
// tighten the spacing, so everything fits above the keyboard. The class stays
// on for the whole drill -- not just while the keyboard is up -- so the layout
// doesn't flip back and forth when the keyboard closes after "Check".
(function () {
  var root = document.documentElement;
  var vv = window.visualViewport;

  var drilling = false;
  var keyboardOpen = false;

  function render() {
    root.classList.toggle('compact', drilling || keyboardOpen);
  }

  // --- Drill in progress: the #drill card is visible. ---
  function watchDrill() {
    var drill = document.getElementById('drill');
    if (!drill) return;
    function sync() {
      drilling = !drill.classList.contains('hidden');
      render();
    }
    new MutationObserver(sync).observe(drill, { attributes: true, attributeFilter: ['class'] });
    sync();
  }
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', watchDrill);
  } else {
    watchDrill();
  }

  // Once compacted the content fits in the visible strip. Scroll back to the
  // top so the header isn't left pushed off-screen, but keep the Check
  // button reachable if the strip is still too short.
  function keyboardChanged(nowOpen, visibleHeight) {
    if (nowOpen === keyboardOpen) return;
    keyboardOpen = nowOpen;
    render();
    requestAnimationFrame(function () {
      if (!keyboardOpen) return;
      window.scrollTo(0, 0);
      var btn = document.getElementById('checkBtn');
      if (btn) {
        var bottom = btn.getBoundingClientRect().bottom;
        // 56px spare covers Android suggestion/autofill strips that some
        // keyboards draw above the keys without shrinking the viewport.
        var limit = visibleHeight() - 56;
        if (bottom > limit) window.scrollBy(0, bottom - limit);
      }
    });
  }

  // --- Installed app (Android): the keyboard slides over the page. ---
  // Normally Android shrinks the app's window as the keyboard opens, and for a
  // moment the strip it gives up shows the window's own background (the
  // manifest's light background_color), a white band in dark mode. Asking for
  // the keyboard to overlay the page instead means nothing is resized; the
  // VirtualKeyboard API tells us where it is, and style.css pads the page by
  // env(keyboard-inset-height) so everything can still scroll above it.
  var vk = navigator.virtualKeyboard;
  var standalone = window.matchMedia && window.matchMedia('(display-mode: standalone)').matches;
  if (vk && standalone && 'overlaysContent' in vk) {
    vk.overlaysContent = true;
    root.classList.add('kb-overlay');
    vk.addEventListener('geometrychange', function () {
      var h = vk.boundingRect.height;
      keyboardChanged(h > 150, function () { return window.innerHeight - h; });
    });
    return;
  }

  // --- Keyboard open: the visual viewport gets much shorter. ---
  if (!vv) return;
  var baseHeight = vv.height;
  var baseWidth = vv.width;

  vv.addEventListener('resize', function () {
    // Rotation / window resize: forget the old baseline.
    if (Math.abs(vv.width - baseWidth) > 1) {
      baseWidth = vv.width;
      baseHeight = vv.height;
    }
    baseHeight = Math.max(baseHeight, vv.height);
    keyboardChanged(baseHeight - vv.height > 150, function () { return vv.height; });
  });
})();
