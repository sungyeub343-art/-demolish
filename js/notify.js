// 방문 알림 (텔레그램)
// - 방문하면 "방문" 알림
// - 30초 이상 머물거나 페이지를 60% 이상 내리면 "관심 높음" 알림 (1번만)
// - 전화/문자 버튼을 누르면 알림
// 내 방문은 알림이 안 오게 하려면, 내 폰·PC에서 한 번만 https://demolish.co.kr/?me=1 로 접속하세요.
// (다시 알림을 받으려면 https://demolish.co.kr/?me=0)
(function () {
  try {
    var q = new URLSearchParams(location.search);
    if (q.get('me') === '1') localStorage.setItem('barun_me', '1');
    if (q.get('me') === '0') localStorage.removeItem('barun_me');
    if (localStorage.getItem('barun_me') === '1') return;
  } catch (e) {}

  var start = Date.now();
  var ua = navigator.userAgent;

  function device() {
    if (/Android/i.test(ua)) return '모바일(안드로이드)';
    if (/iPhone|iPod/i.test(ua)) return '모바일(아이폰)';
    if (/iPad/i.test(ua)) return '태블릿(아이패드)';
    if (/Windows/i.test(ua)) return 'PC(윈도우)';
    if (/Macintosh/i.test(ua)) return 'PC(맥)';
    return '기타';
  }

  function source() {
    var q = new URLSearchParams(location.search);
    if (q.get('utm_source')) return q.get('utm_source');
    if (!document.referrer) return '직접 방문';
    try {
      var h = new URL(document.referrer).hostname.replace(/^www\./, '');
      if (h === location.hostname.replace(/^www\./, '')) return '사이트 내 이동';
      if (/naver/.test(h)) return '네이버 (' + h + ')';
      if (/google/.test(h)) return '구글 (' + h + ')';
      if (/daum|kakao/.test(h)) return '다음/카카오 (' + h + ')';
      return h;
    } catch (e) { return '알 수 없음'; }
  }

  function send(event) {
    var body = JSON.stringify({
      event: event,
      title: document.title,
      path: decodeURI(location.pathname + location.search),
      source: source(),
      device: device(),
      duration: (Date.now() - start) / 1000,
    });
    try {
      if (navigator.sendBeacon && navigator.sendBeacon('/api/notify', new Blob([body], { type: 'text/plain' }))) return;
    } catch (e) {}
    fetch('/api/notify', { method: 'POST', body: body, keepalive: true }).catch(function () {});
  }

  send('visit');

  var engagedSent = false;
  function engaged() {
    if (engagedSent) return;
    engagedSent = true;
    send('engaged');
  }
  setTimeout(engaged, 30000);
  window.addEventListener('scroll', function () {
    var h = document.documentElement;
    if ((h.scrollTop + innerHeight) / h.scrollHeight > 0.6 && Date.now() - start > 5000) engaged();
  }, { passive: true });

  document.addEventListener('click', function (e) {
    var a = e.target.closest && e.target.closest('a[href^="tel:"], a[href^="sms:"]');
    if (a) send(a.getAttribute('href').indexOf('tel:') === 0 ? 'call' : 'sms');
  });
})();
