/* ============================================================
   SEAFORT — global scripts  ·  v2
   HTML'de değişiklik gerektirmez, mevcut sınıf adlarıyla çalışır.
   ============================================================ */
(function () {
  'use strict';

  var mq = window.matchMedia('(max-width: 921px)');
  var reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  /* ---------- mobil menü ---------- */
  var burger = document.getElementById('burger');
  var nav = document.getElementById('nav');
  if (burger && nav) {
    burger.addEventListener('click', function () {
      var open = nav.classList.toggle('open');
      burger.setAttribute('aria-expanded', open);
    });
  }

  /* ---------- açılır menüler ---------- */
  var items = document.querySelectorAll('.nav__item.has-sub');

  function closeAll(except) {
    items.forEach(function (li) {
      if (li !== except) {
        li.classList.remove('is-open');
        var t = li.querySelector('.nav__link');
        if (t) t.setAttribute('aria-expanded', 'false');
      }
    });
  }

  items.forEach(function (li) {
    var trigger = li.querySelector('.nav__link');
    if (!trigger) return;

    trigger.addEventListener('click', function (e) {
      e.preventDefault();
      var open = !li.classList.contains('is-open');
      closeAll(li);
      li.classList.toggle('is-open', open);
      trigger.setAttribute('aria-expanded', open);
    });

    li.addEventListener('mouseenter', function () {
      if (!mq.matches) trigger.setAttribute('aria-expanded', 'true');
    });
    li.addEventListener('mouseleave', function () {
      if (!mq.matches) {
        trigger.setAttribute('aria-expanded', 'false');
        li.classList.remove('is-open');
      }
    });
  });

  document.addEventListener('click', function (e) {
    if (!e.target.closest('.nav__item.has-sub')) closeAll(null);
  });
  document.addEventListener('keydown', function (e) {
    if (e.key === 'Escape') {
      closeAll(null);
      if (nav && nav.classList.contains('open')) {
        nav.classList.remove('open');
        burger.setAttribute('aria-expanded', 'false');
      }
    }
  });

  /* ---------- ana sayfada yapışkan kompakt header ----------
     Hero geçildiğinde header sabitlenir. İç sayfalar zaten sticky. */
  var hdr = document.querySelector('.hdr:not(.hdr--solid)');
  var hero = document.querySelector('.hero');
  if (hdr && hero) {
    var threshold = 0;
    var measure = function () { threshold = hero.offsetHeight - 120; };
    measure();
    window.addEventListener('resize', measure);
    window.addEventListener('scroll', function () {
      hdr.classList.toggle('hdr--stuck', window.scrollY > threshold);
    }, { passive: true });
  }

  /* ---------- kaydırdıkça beliren bölümler ----------
     HTML'e sınıf eklemeye gerek yok, JS kendisi işaretliyor. */
  if ('IntersectionObserver' in window && !reduce) {
    var targets = document.querySelectorAll(
      '.sec__head, .cards > *, .split > *, .team > *, .posts > *, ' +
      '.feature, .logogrid, .form, .impact__in > *, .cta .wrap'
    );
    var rio = new IntersectionObserver(function (entries) {
      entries.forEach(function (en) {
        if (!en.isIntersecting) return;
        en.target.classList.add('in');
        rio.unobserve(en.target);
      });
    }, { threshold: 0.12, rootMargin: '0px 0px -40px 0px' });

    targets.forEach(function (el, i) {
      el.classList.add('rv');
      /* aynı satırdaki kartlar sırayla gelsin */
      var d = (i % 3) * 90;
      el.style.transitionDelay = d + 'ms';
      rio.observe(el);
    });
  }

  /* ---------- sayaçlar ---------- */
  var counters = document.querySelectorAll('.count');
  if (counters.length && 'IntersectionObserver' in window) {
    var cio = new IntersectionObserver(function (entries) {
      entries.forEach(function (en) {
        if (!en.isIntersecting) return;
        var el = en.target, to = +el.dataset.to, t0 = performance.now(), dur = 1600;
        if (reduce) { el.textContent = to; cio.unobserve(el); return; }
        (function step(t) {
          var k = Math.min((t - t0) / dur, 1);
          el.textContent = Math.round(to * (1 - Math.pow(1 - k, 3)));
          if (k < 1) requestAnimationFrame(step);
        })(t0);
        cio.unobserve(el);
      });
    }, { threshold: 0.6 });
    counters.forEach(function (el) { cio.observe(el); });
  }

  /* ---------- logo şeridi ---------- */
  var track = document.getElementById('track');
  if (track) track.innerHTML += track.innerHTML;

  /* ---------- yukarı çık ---------- */
  var topBtn = document.getElementById('top-btn');
  if (topBtn) {
    window.addEventListener('scroll', function () {
      topBtn.classList.toggle('show', window.scrollY > 600);
    }, { passive: true });
    topBtn.addEventListener('click', function () {
      window.scrollTo({ top: 0, behavior: reduce ? 'auto' : 'smooth' });
    });
  }

  /* ---------- formlar (demo) ----------
     Backend bağlanınca action="" doldurun ve data-demo özniteliğini silin. */
  document.querySelectorAll('form[data-demo]').forEach(function (f) {
    f.addEventListener('submit', function (e) {
      e.preventDefault();
      var box = f.querySelector('.form-msg');
      if (box) {
        box.textContent = 'Form arayüzü hazır. Kayıt için backend bağlanmalı (bkz. db/schema.sql).';
        box.style.color = '#0372a9';
      }
    });
  });
})();

/* ============================================================
   BLOG — kategori filtresi + arama (istemci tarafı gösterim)
   Backend bağlanınca sunucuya taşıyın: ?category=technical&q=...&page=2
   ============================================================ */
(function () {
  'use strict';
  var list = document.getElementById('post-list');
  if (!list) return;

  var chips = document.querySelectorAll('.chip');
  var search = document.getElementById('post-search');
  var empty = document.getElementById('post-empty');
  var cards = Array.prototype.slice.call(list.querySelectorAll('.post'));
  var activeCat = 'all';

  function apply() {
    var q = (search && search.value || '').trim().toLowerCase();
    var shown = 0;
    cards.forEach(function (card) {
      var okCat = activeCat === 'all' || card.dataset.cat === activeCat;
      var okTxt = !q || card.textContent.toLowerCase().indexOf(q) > -1;
      var ok = okCat && okTxt;
      card.hidden = !ok;
      if (ok) shown++;
    });
    if (empty) empty.hidden = shown > 0;
  }

  chips.forEach(function (chip) {
    chip.addEventListener('click', function () {
      chips.forEach(function (c) { c.setAttribute('aria-pressed', 'false'); });
      chip.setAttribute('aria-pressed', 'true');
      activeCat = chip.dataset.cat;
      apply();
    });
  });
  if (search) search.addEventListener('input', apply);
})();

/* ---------- okuma ilerleme çubuğu (yazı detayı) ---------- */
(function () {
  'use strict';
  var bar = document.getElementById('progress');
  var article = document.getElementById('article-body');
  if (!bar || !article) return;
  window.addEventListener('scroll', function () {
    var box = article.getBoundingClientRect();
    var total = box.height - window.innerHeight;
    var done = Math.min(Math.max(-box.top / (total > 0 ? total : 1), 0), 1);
    bar.style.width = (done * 100) + '%';
  }, { passive: true });
})();
