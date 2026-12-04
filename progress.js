// What the drill remembers about how you are doing, shared by all three pages.
//
//   Progress.init(prefix)        prefix is per language, e.g. "conjuga"
//   Progress.record(step, ok, verb)  one answer; step is a tense name, "gerund" or "participle"
//   Progress.roundDone(verb, missed, kind, repeatStage)
//   Progress.takeRepeat(pool, prev)  a missed verb that is due to come back, or null
//   Progress.reviewList() / reviewCount() / hasReview(verb) / reviewSteps(verb)
//
// Two separate things happen to a verb you miss:
//  1. It comes back later in the same session (in memory only): after about 4
//     other verbs, then, if you got it right, again after about 12 more. A miss
//     on the way back starts it over; after the second success it stops.
//  2. It goes on a "to review" list (saved), together with the tenses you missed.
//     A review pass drills just those tenses, once. Getting them all right
//     removes the verb; missing one keeps the verb (and what you missed) listed.
//
// Everything is kept in this browser only (localStorage), per language.
(function () {
  var key = null;
  var data = { days: {}, steps: {}, verbs: {}, review: {}, reviewed: 0 };
  var queue = []; // { verb, gap, stage }

  var GAP_FIRST = 5;  // next pick that is 5th from now = 4 other verbs between
  var GAP_SECOND = 13; // = 12 other verbs between

  function load() {
    try {
      var saved = JSON.parse(localStorage.getItem(key));
      if (saved && typeof saved === 'object') {
        data.days = saved.days || {};
        data.steps = saved.steps || {};
        data.verbs = saved.verbs || {};
        data.review = saved.review || {};
        data.reviewed = saved.reviewed || 0;
      }
    } catch (e) { /* start fresh */ }
  }
  function save() {
    try { localStorage.setItem(key, JSON.stringify(data)); } catch (e) { /* not persisted */ }
  }
  function today() {
    var d = new Date();
    var m = d.getMonth() + 1, day = d.getDate();
    return d.getFullYear() + '-' + (m < 10 ? '0' : '') + m + '-' + (day < 10 ? '0' : '') + day;
  }

  function init(prefix) {
    key = prefix + '_progress_v1';
    load();
  }

  // One answer: feeds the per-tense accuracy and the days-practiced count.
  function record(step, ok, verb) {
    var t = today();
    data.days[t] = (data.days[t] || 0) + 1;
    var s = data.steps[step] || (data.steps[step] = { c: 0, i: 0 });
    if (ok) s.c++; else s.i++;
    if (verb) {
      var v = data.verbs[verb] || (data.verbs[verb] = { c: 0, i: 0 });
      if (ok) v.c++; else v.i++;
    }
    save();
  }

  function schedule(verb, stage) {
    queue = queue.filter(function (q) { return q.verb !== verb; });
    queue.push({ verb: verb, gap: stage === 0 ? GAP_FIRST : GAP_SECOND, stage: stage });
  }

  // kind: 'normal' | 'review' | 'retry'. missed: step names missed this round.
  function roundDone(verb, missed, kind, repeatStage) {
    if (kind === 'retry') return; // the original round already put the verb on the list
    if (kind === 'review') {
      if (missed.length) {
        data.review[verb] = missed.slice();
      } else {
        delete data.review[verb];
        data.reviewed++;
      }
      save();
      return;
    }
    if (missed.length) {
      var have = data.review[verb] || [];
      missed.forEach(function (m) { if (have.indexOf(m) < 0) have.push(m); });
      data.review[verb] = have;
      save();
      schedule(verb, 0);
    } else if (repeatStage === 0) {
      schedule(verb, 1);
    } else if (repeatStage === 1) {
      queue = queue.filter(function (q) { return q.verb !== verb; });
    }
  }

  // Called once per new verb pick. `pool` is the infinitives that may be asked
  // right now (a verb outside the chosen set is held back, not forced in).
  function takeRepeat(pool, prev) {
    queue.forEach(function (q) { q.gap--; });
    for (var i = 0; i < queue.length; i++) {
      var q = queue[i];
      if (q.gap <= 0 && q.verb !== prev && pool.indexOf(q.verb) >= 0) {
        queue.splice(i, 1);
        return { verb: q.verb, stage: q.stage };
      }
    }
    return null;
  }

  function reset() {
    data = { days: {}, steps: {}, verbs: {}, review: {}, reviewed: 0 };
    queue = [];
    save();
  }

  function reviewList() { return Object.keys(data.review); }
  function reviewCount() { return Object.keys(data.review).length; }
  function reviewStepCount() {
    var n = 0;
    Object.keys(data.review).forEach(function (v) { n += data.review[v].length; });
    return n;
  }
  function hasReview(verb) { return Object.prototype.hasOwnProperty.call(data.review, verb); }
  function reviewSteps(verb) { return (data.review[verb] || []).slice(); }

  window.Progress = {
    init: init,
    reset: reset,
    record: record,
    roundDone: roundDone,
    takeRepeat: takeRepeat,
    reviewList: reviewList,
    reviewCount: reviewCount,
    reviewStepCount: reviewStepCount,
    hasReview: hasReview,
    reviewSteps: reviewSteps,
    // read-only snapshot for the stats dialog
    stats: function () { return JSON.parse(JSON.stringify(data)); }
  };
})();
