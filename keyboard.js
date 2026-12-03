// Mobile on-screen keyboard handling, shared by all three language pages.
//
// When the keyboard opens, phone browsers scroll the page to keep the focused
// input visible, which pushed the verb/pronoun header off the top of the
// screen. We detect the keyboard (the visual viewport suddenly gets much
// shorter than the tallest height we've seen) and set a `kb-open` class on
// <html>; style.css uses it to hide the top bar and footer on small screens so
// the whole drill fits above the keyboard and the browser has nothing to scroll.
(function () {
  var vv = window.visualViewport;
  if (!vv) return;

  var baseHeight = vv.height;
  var baseWidth = vv.width;
  var open = false;

  function update() {
    // Rotation / window resize: forget the old baseline.
    if (Math.abs(vv.width - baseWidth) > 1) {
      baseWidth = vv.width;
      baseHeight = vv.height;
    }
    baseHeight = Math.max(baseHeight, vv.height);

    var nowOpen = baseHeight - vv.height > 150;
    if (nowOpen === open) return;
    open = nowOpen;
    document.documentElement.classList.toggle('kb-open', open);
    // Once compacted the content fits in the visible strip. Scroll back to the
    // top so the header isn't left pushed off-screen, but keep the Check
    // button reachable if the strip is still too short.
    requestAnimationFrame(function () {
      if (!open) return;
      window.scrollTo(0, 0);
      var btn = document.getElementById('checkBtn');
      if (btn) {
        var bottom = btn.getBoundingClientRect().bottom;
        // 56px spare covers Android suggestion/autofill strips that some
        // keyboards draw above the keys without shrinking the viewport.
        var limit = vv.height - 56;
        if (bottom > limit) window.scrollBy(0, bottom - limit);
      }
    });
  }

  vv.addEventListener('resize', update);
})();
