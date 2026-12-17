import express from 'express';
import cors from 'cors';
import OpenAI from 'openai';
import 'dotenv/config';

const app = express();
app.use(cors());
app.use(express.json({ limit: '20kb' }));

app.get('/health', (_req, res) => {
  res.json({ ok: true, service: 'soji-ai', provider: 'openai' });
});

app.post('/chat', async (req, res) => {
  const message = String(req.body?.message ?? '').trim();
  if (!message || message.length > 4000) {
    return res.status(400).json({ error: 'پیام نامعتبر است.' });
  }

  if (!process.env.OPENAI_API_KEY) {
    return res.status(503).json({ error: 'کلید سرویس هوش مصنوعی روی سرور تنظیم نشده است.' });
  }

  try {
    const client = new OpenAI({ apiKey: process.env.OPENAI_API_KEY });
    const result = await client.responses.create({
      model: process.env.OPENAI_MODEL || 'gpt-6.2-sol',
      instructions: 'تو سوجی هستی، یک دستیار صوتی فارسی‌زبان. طبیعی، گرم، محاوره‌ای و کوتاه حرف بزن. معمولاً در ۱ تا ۳ جمله پاسخ بده تا برای خواندن با صدای بلند مناسب باشد. از ایموجی، تیتر و فهرست استفاده نکن مگر کاربر صریحاً بخواهد. اطلاعات را جعل نکن. در موضوعات حساس یا خطرناک، ایمن و مسئولانه پاسخ بده.',
      input: message,
      max_output_tokens: 220
    });

    const reply = (result.output_text || '').trim();
    res.json({ reply: reply || 'جوابی پیدا نکردم.' });
  } catch (e) {
    console.error('OpenAI request failed:', e?.message);
    res.status(502).json({ error: 'خطا در دریافت پاسخ از سرویس هوش مصنوعی.' });
  }
});

const port = Number(process.env.PORT || 3000);
app.listen(port, '0.0.0.0', () => {
  console.log('Soji API listening on', port);
});
