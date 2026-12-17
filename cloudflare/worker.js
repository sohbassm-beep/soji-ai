const WINDOW_MS = 60_000;
const MAX_REQUESTS_PER_WINDOW = 8;
const recentRequests = new Map();

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type',
  'Cache-Control': 'no-store',
};

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json; charset=utf-8' },
  });
}

function isRateLimited(ip) {
  const now = Date.now();
  const entry = recentRequests.get(ip);
  if (!entry || now - entry.start >= WINDOW_MS) {
    recentRequests.set(ip, { start: now, count: 1 });
    if (recentRequests.size > 1000) recentRequests.clear();
    return false;
  }
  entry.count += 1;
  return entry.count > MAX_REQUESTS_PER_WINDOW;
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: corsHeaders });
    }

    if (request.method === 'GET' && url.pathname === '/health') {
      return json({
        ok: true,
        service: 'soji-ai',
        provider: 'gemini',
        configured: Boolean(env.GEMINI_API_KEY),
      });
    }

    if (request.method !== 'POST' || url.pathname !== '/chat') {
      return json({ error: 'مسیر درخواست پیدا نشد.' }, 404);
    }

    if (!env.GEMINI_API_KEY) {
      return json({ error: 'کلید هوش مصنوعی هنوز روی سرور تنظیم نشده است.' }, 503);
    }

    const ip = request.headers.get('CF-Connecting-IP') || 'unknown';
    if (isRateLimited(ip)) {
      return json({ error: 'درخواست‌ها خیلی سریع فرستاده شدند؛ یک دقیقه صبر کن.' }, 429);
    }

    let body;
    try {
      const raw = await request.text();
      if (raw.length > 10_000) {
        return json({ error: 'پیام بیش از حد طولانی است.' }, 413);
      }
      body = JSON.parse(raw);
    } catch {
      return json({ error: 'درخواست قابل خواندن نیست.' }, 400);
    }

    const message = String(body?.message || '').trim();
    if (!message || message.length > 4000) {
      return json({ error: 'پیام خالی یا بیش از حد طولانی است.' }, 400);
    }

    const model = env.GEMINI_MODEL || 'gemini-3.8-flash';

    try {
      const response = await fetch(
        'https://generativelanguage.googleapis.com/v1beta/interactions',
        {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': env.GEMINI_API_KEY,
          },
          body: JSON.stringify({
            model,
            input: message,
            store: false,
            system_instruction: 'تو سوجی هستی، یک دستیار صوتی فارسی‌زبان. طبیعی، گرم، محاوره‌ای و کوتاه حرف بزن. معمولاً در ۱ تا ۳ جمله پاسخ بده تا برای خواندن با صدای بلند مناسب باشد. از ایموجی، تیتر و فهرست استفاده نکن مگر کاربر صریحاً بخواهد. اطلاعات را جعل نکن. در موضوعات حساس یا خطرناک، ایمن و مسئولانه پاسخ بده.',
            generation_config: { max_output_tokens: 220, temperature: 0.8 },
          }),
        },
      );

      const data = await response.json();
      if (!response.ok) {
        console.error('Gemini error', response.status, data?.error?.message || '');
        if (response.status === 429) {
          return json({ error: 'سهمیه رایگان فعلاً تمام شده؛ بعداً دوباره امتحان کن.' }, 429);
        }
        return json({ error: 'سرویس هوش مصنوعی فعلاً پاسخ نداد.' }, 502);
      }

      const reply = typeof data.output_text === 'string'
        ? data.output_text.trim()
        : (data.steps || [])
            .filter((step) => step.type === 'model_output')
            .flatMap((step) => step.content || [])
            .map((part) => part.text || '')
            .join('\\n')
            .trim();

      return json({ reply: reply || 'جوابی پیدا نکردم.' });
    } catch (error) {
      console.error('Gemini request failed', error?.message || error);
      return json({ error: 'ارتباط با سرویس هوش مصنوعی برقرار نشد.' }, 502);
    }
  },
};
