import express from 'express';
import cors from 'cors';
import Anthropic from '@anthropic-ai/sdk';
import 'dotenv/config';

const app = express();
app.use(cors());
app.use(express.json({limit:'20kb'}));
app.get('/health', (_req,res) => res.json({ok:true, service:'soji-ai'}));
app.post('/chat', async (req,res) => {
  const message = String(req.body?.message ?? '').trim();
  if (!message || message.length > 4000) return res.status(400).json({error:'پیام نامعتبر است.'});
  if (!process.env.ANTHROPIC_API_KEY) return res.status(503).json({error:'سرور هنوز پیکربندی نشده است.'});
  try {
    const client = new Anthropic({apiKey:process.env.ANTHROPIC_API_KEY});
    const result = await client.messages.create({
      model: process.env.ANTHROPIC_MODEL || 'claude-3-5-haiku-latest',
      max_tokens: 220,
      system: 'تو سوجی هستی، یک دستیار صوتی فارسی‌زبان، شاد، کوتاه‌گو و شوخ. طبیعی و محاوره‌ای فارسی حرف بزن. معمولاً در ۱ تا ۳ جمله پاسخ بده. از ایموجی و قالب‌بندی استفاده نکن. اگر موضوعی خطرناک یا نامناسب است، ایمن و مسئولانه پاسخ بده.',
      messages:[{role:'user',content:message}]
    });
    const reply = result.content.filter(x => x.type === 'text').map(x => x.text).join('\n').trim();
    res.json({reply:reply || 'جوابی پیدا نکردم.'});
  } catch (e) {
    console.error('Claude request failed:', e?.message);
    res.status(502).json({error:'خطا در دریافت پاسخ از سرویس هوش مصنوعی.'});
  }
});
const port = Number(process.env.PORT || 3000);
app.listen(port, '0.0.0.0', () => console.log('Soji API listening on', port));
