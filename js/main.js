// 방문 통계 (site-stats)
(function () {
  try {
    var s = document.createElement('script');
    s.async = true;
    s.src = 'https://site-stats.verdi54321.workers.dev/v.js';
    document.head.appendChild(s);
  } catch (e) {}
})();

// 헤더: 스크롤 시 배경색
const header = document.getElementById('header');
const onScroll = () => header.classList.toggle('is-scrolled', window.scrollY > 40);
window.addEventListener('scroll', onScroll, { passive: true });
onScroll();

// 모바일 메뉴
const menuBtn = document.getElementById('menuBtn');
const nav = document.getElementById('nav');
menuBtn.addEventListener('click', () => {
  const open = nav.classList.toggle('is-open');
  menuBtn.classList.toggle('is-open', open);
  menuBtn.setAttribute('aria-label', open ? '메뉴 닫기' : '메뉴 열기');
});
nav.querySelectorAll('a').forEach(a => a.addEventListener('click', () => {
  nav.classList.remove('is-open');
  menuBtn.classList.remove('is-open');
}));

// 시공사례 필터
const filterBtns = document.querySelectorAll('.filter__btn');
const works = document.querySelectorAll('.work');
filterBtns.forEach(btn => btn.addEventListener('click', () => {
  filterBtns.forEach(b => b.classList.remove('is-active'));
  btn.classList.add('is-active');
  const f = btn.dataset.filter;
  works.forEach(w => w.classList.toggle('is-hidden', f !== 'all' && w.dataset.cat !== f));
}));

// 스크롤 등장 애니메이션
const revealTargets = document.querySelectorAll('.section__head, .service, .why__item, .process__step, .work, .faq__item, .contact');
revealTargets.forEach(el => el.classList.add('reveal'));
if ('IntersectionObserver' in window) {
  const io = new IntersectionObserver(entries => {
    entries.forEach(e => { if (e.isIntersecting) { e.target.classList.add('is-visible'); io.unobserve(e.target); } });
  }, { threshold: 0.12 });
  revealTargets.forEach(el => io.observe(el));
} else {
  revealTargets.forEach(el => el.classList.add('is-visible'));
}

// 숫자 카운트 애니메이션 (data-count 값까지 증가)
document.querySelectorAll('[data-count]').forEach(el => {
  const target = parseInt(el.dataset.count, 10) || 0;
  if (!target) return;
  let cur = 0;
  const step = Math.max(1, Math.ceil(target / 60));
  const timer = setInterval(() => {
    cur = Math.min(target, cur + step);
    el.textContent = cur.toLocaleString();
    if (cur >= target) clearInterval(timer);
  }, 25);
});

document.getElementById('year').textContent = new Date().getFullYear();
