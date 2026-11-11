// 방문 알림을 텔레그램으로 보내는 Netlify 함수
// 봇 토큰과 채팅 ID는 코드에 넣지 않고 Netlify 환경 변수에 저장합니다.
//   TELEGRAM_BOT_TOKEN : BotFather 에게 받은 토큰
//   TELEGRAM_CHAT_ID   : 알림 받을 채팅 ID

const ALLOWED_HOSTS = ['demolish.co.kr', 'www.demolish.co.kr', 'remarkable-croissant-51c020.netlify.app'];
const BOT_UA = /bot|crawl|spider|slurp|yeti|daum|facebookexternalhit|kakaotalk-scrap|preview/i;

const EVENTS = {
  visit: { icon: '👀', label: '방문' },
  engaged: { icon: '🔥', label: '관심 높음' },
  call: { icon: '📞', label: '전화 버튼 누름' },
  sms: { icon: '💬', label: '문자 버튼 누름' },
};

const clip = (v, n = 200) => String(v ?? '').replace(/[<>&]/g, '').slice(0, n);

function kstNow() {
  const p = new Intl.DateTimeFormat('ko-KR', {
    timeZone: 'Asia/Seoul', month: '2-digit', day: '2-digit',
    hour: '2-digit', minute: '2-digit', hour12: false,
  }).formatToParts(new Date());
  const g = (t) => p.find((x) => x.type === t)?.value ?? '';
  return `${g('month')}.${g('day')} ${g('hour')}:${g('minute')}`;
}

function formatDuration(sec) {
  const s = Math.max(0, Math.round(Number(sec) || 0));
  const m = Math.floor(s / 60);
  return m ? `${m}분 ${s % 60}초` : `${s}초`;
}

export default async (req, context) => {
  if (req.method !== 'POST') return new Response(null, { status: 405 });

  const origin = req.headers.get('origin') || req.headers.get('referer') || '';
  let host = '';
  try { host = new URL(origin).hostname; } catch {}
  if (!ALLOWED_HOSTS.includes(host)) return new Response(null, { status: 403 });

  const ua = req.headers.get('user-agent') || '';
  if (BOT_UA.test(ua)) return new Response(null, { status: 204 });

  const token = process.env.TELEGRAM_BOT_TOKEN;
  const chatId = process.env.TELEGRAM_CHAT_ID;
  if (!token || !chatId) return new Response(null, { status: 204 });

  let d = {};
  try { d = JSON.parse(await req.text()); } catch { return new Response(null, { status: 400 }); }

  const ev = EVENTS[d.event];
  if (!ev) return new Response(null, { status: 400 });

  const geo = context.geo || {};
  const place = [geo.subdivision?.name, geo.city].filter(Boolean).join(' ') || geo.country?.name || '위치 모름';

  const lines = [
    `${ev.icon} <b>${ev.label}</b> — 바른철거`,
    `🕒 ${kstNow()}`,
    `📄 ${clip(d.title, 80)}`,
    `🔗 ${clip(d.path, 120)}`,
    `🔍 유입: ${clip(d.source, 60)} · ${clip(d.device, 30)} · ${clip(place, 40)}`,
  ];
  if (d.event !== 'visit') lines.push(`👣 이번 방문: ${formatDuration(d.duration)}`);

  await fetch(`https://api.telegram.org/bot${token}/sendMessage`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ chat_id: chatId, text: lines.join('\n'), parse_mode: 'HTML', disable_web_page_preview: true }),
  }).catch(() => {});

  return new Response(null, { status: 204 });
};

export const config = { path: '/api/notify' };
