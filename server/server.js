import express from 'express';
import cors from 'cors';
import 'dotenv/config';

const app = express();
app.use(cors());
app.use(express.json({ limit: '20kb' }));

app.get('/health', (_req, res) => {
  res.json({ ok: true, service: 'soji-ai', provider: 'gemini' });
});

app.post('/chat', async (req, res) => {
  const message = String(req.body?.message ?? '').trim();
  if (!message || message.length > 4000) {
    return res.status(400).json({ error: 'پیام نامعتبر است.' });
  }

  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) {
    return res.status(503).json({ error: 'کلید Gemini هنوز روی سرور تنظیم نشده است.' });
  }

  try {
    const model = process.env.GEMINI_MODEL || 'gemini-3.8-flash';
    const response = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': apiKey
        },
        body: JSON.stringify({
          system_instruction: {
            parts: [{
              text: 'تو سوجی هستی، یک دستیار صوتی فارسی‌زبان. طبیعی، گرم، محاوره‌ای و کوتاه حرف بزن. معمولاً در ۱ تا ۳ جمله پاسخ بده تا برای خواندن با صدای بلند مناسب باشد. از ایموجی، تیتر و فهرست استفاده نکن مگر کاربر صریحاً بخواهد. اطلاعات را جعل نکن. در موضوعات حساس یا خطرناک، ایمن و مسئولانه پاسخ بده.'
            }]
          },
          contents: [{
            role: 'user',
            parts: [{ text: message }]
          }],
          generationConfig: {
            maxOutputTokens: 220,
            temperature: 0.8
          }
        })
      }
    );

    const data = await response.json();
    if (!response.ok) {
      console.error('Gemini API error:', response.status, data?.error?.message || 'Unknown error');
      return res.status(response.status === 429 ? 429 : 502).json({
        error: response.status === 429
          ? 'سهمیه رایگان فعلاً تمام شده است. کمی بعد دوباره امتحان کن.'
          : 'خطا در دریافت پاسخ از سرویس هوش مصنوعی.'
      });
    }

    const reply = (data.candidates?.[0]?.content?.parts || [])
      .map(part => part.text || '')
      .join('\n')
      .trim();

    res.json({ reply: reply || 'جوابی پیدا نکردم.' });
  } catch (e) {
    console.error('Gemini request failed:', e?.message);
    res.status(502).json({ error: 'ارتباط با سرویس هوش مصنوعی برقرار نشد.' });
  }
});

const port = Number(process.env.PORT || 3000);
app.listen(port, '0.0.0.0', () => {
  console.log('Soji API listening on', port);
});
