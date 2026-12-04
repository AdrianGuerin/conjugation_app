// First-run tutorial for the Conjuga / Conjugue / Coniuga drill pages.
// The engine is tour.js; this file only supplies the steps (wording adapts to
// the page's language and to phone vs desktop) and wires up the triggers.
(function () {
  var KEY = 'conjuga_tour_v1'; // shared by all three language pages

  function isPhone() {
    return window.matchMedia('(max-width: 600px)').matches;
  }
  // First element from the list that is actually on screen.
  function firstVisible(selectors) {
    return function () {
      for (var i = 0; i < selectors.length; i++) {
        var el = document.querySelector(selectors[i]);
        if (el && el.getBoundingClientRect().width > 0) return el;
      }
      return null;
    };
  }

  function buildSteps() {
    var appName = (document.querySelector('.topbar h1') || {}).textContent || 'the drill';
    var hasVosotros = !!document.getElementById('includeVosotros');

    var optionBits = [
      'choose your verbs (Top 20, 50, 100 or the Essentials list, and all, regular only or irregular only)',
      'pick which tenses to practice'
    ];
    if (hasVosotros) optionBits.push('include or skip vosotros');
    optionBits.push('require exact accents');
    var optionsText = 'Here you can ' + optionBits.join(', ') + '.';

    return [
      {
        title: 'Welcome to ' + appName + '!',
        text:
          'Practice verb conjugations until they stick. You get a verb and a pronoun, ' +
          'then type its form in each tense. This quick tour shows you around.'
      },
      {
        target: '.session-header',
        title: 'Your verb and pronoun',
        text:
          'This is what you are conjugating, with the English meaning underneath. ' +
          'You will do every tense for this one verb and pronoun.'
      },
      {
        target: '.card-wrap',
        title: 'The drill card',
        text:
          'Press Start drilling. Each tense shows up in turn: type the conjugation and press ' +
          'Enter (or Check), then Enter again for the next tense. The dots under the box show ' +
          'how you are doing, green for right and red for wrong. The gerund and past participle ' +
          'come last. Missing accents are accepted unless Strict accents is on.'
      },
      {
        target: firstVisible(['.lang-menu', '#langSwitch']),
        title: isPhone() ? 'Language' : 'Language and verb list',
        text: isPhone()
          ? 'Switch between Spanish, French and Italian here.'
          : 'Switch language here. Point at a language to also pick how many of the most ' +
            'common verbs to practice: top 20, 50, 100 or the Essentials list.'
      },
      {
        target: '#optionsToggle',
        title: 'What to practice',
        text: optionsText
      },
      {
        target: '#streak',
        title: 'Your streak',
        text: 'How many answers in a row you have got right.'
      },
      {
        target: '#themeBtn',
        title: 'Light or dark',
        text: 'Switch between light and dark mode. It follows your device until you change it.'
      },
      {
        target: '#coffeeBtn',
        title: 'Enjoying it?',
        text: 'If this is useful to you, you can buy me a coffee. Totally optional!'
      },
      {
        target: '#settingsBtn',
        title: 'Settings',
        text: 'Your stats (days practiced, accuracy, hardest verbs), light or dark, a backup file, what is new, and this tutorial again.'
      },
      {
        title: "You're all set",
        text: 'Press Start drilling to begin. You can replay this tour any time from Settings.'
      }
    ];
  }

  function ready(fn) {
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', fn);
    else fn();
  }

  // Settings -> Help -> Show tutorial.
  window.startTour = function () {
    Tour.start(buildSteps());
  };

  ready(function () {
    // First visit: show it once the page has settled.
    Tour.autoStart(KEY, buildSteps(), 800);
  });
})();
