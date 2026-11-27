(function () {
  var toggle = document.querySelector('.menu-toggle');
  var nav = document.querySelector('.nav');
  if (toggle && nav) {
    toggle.addEventListener('click', function () {
      nav.classList.toggle('open');
      toggle.setAttribute('aria-expanded', nav.classList.contains('open') ? 'true' : 'false');
    });
  }

  var list = document.getElementById('medicine-list');
  if (list) {
    var items = Array.prototype.slice.call(list.querySelectorAll('.med-item'));
    var chips = Array.prototype.slice.call(document.querySelectorAll('.chip[data-category]'));
    var input = document.getElementById('medicine-search');
    var count = document.getElementById('result-count');
    var current = 'All';
    if (input) {
      var q0 = new URLSearchParams(window.location.search).get('q');
      if (q0) input.value = q0;
    }

    function render() {
      var q = input ? input.value.trim().toLowerCase() : '';
      var shown = 0;
      items.forEach(function (item) {
        var cat = item.getAttribute('data-category');
        var text = item.textContent.toLowerCase();
        var ok = (current === 'All' || cat === current) && (!q || text.indexOf(q) !== -1);
        item.hidden = !ok;
        if (ok) shown++;
      });
      if (count) count.textContent = shown + ' medicine' + (shown === 1 ? '' : 's') + ' shown';
    }

    chips.forEach(function (chip) {
      chip.addEventListener('click', function () {
        chips.forEach(function (c) { c.classList.remove('active'); });
        chip.classList.add('active');
        current = chip.getAttribute('data-category');
        render();
      });
    });
    if (input) input.addEventListener('input', render);
    render();
  }

  var heroForm = document.getElementById('hero-search-form');
  if (heroForm) {
    heroForm.addEventListener('submit', function (e) {
      e.preventDefault();
      var q = document.getElementById('hero-search').value.trim();
      window.location.href = '/drugs/?q=' + encodeURIComponent(q);
    });
  }

  var year = document.getElementById('year');
  if (year) year.textContent = new Date().getFullYear();
})();
