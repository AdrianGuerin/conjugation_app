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

  // --- Keep the keyboard up from one tense to the next. ---
  // While the answer is being shown, the input is locked (data-locked holds
  // the answer, set by the drill) rather than readOnly: a read-only field
  // makes Android close the keyboard, and reopening it on the next tense is
  // when the installed app flashed a white band. And tapping Check / Next
  // tense doesn't take the focus off the input (which would close it too).
  function keepKeyboard() {
    var input = document.getElementById('answerInput');
    var btn = document.getElementById('checkBtn');
    if (!input) return;
    input.addEventListener('beforeinput', function (e) {
      if (input.hasAttribute('data-locked') && e.cancelable) e.preventDefault();
    });
    input.addEventListener('input', function () {
      // Some keyboards type through beforeinput (composition): put it back.
      if (input.hasAttribute('data-locked')) input.value = input.getAttribute('data-locked');
    });
    if (btn) btn.addEventListener('pointerdown', function (e) {
      if (document.activeElement === input) e.preventDefault();
    });
  }
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', keepKeyboard);
  } else {
    keepKeyboard();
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
