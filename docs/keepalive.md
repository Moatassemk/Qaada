# إبقاء Render صاحي 24/7

Render Free ينعّس بعد 15 دقيقة بلا حركة، وأول اتصال من بعده ياخذ ~دقيقة.
الحل: ضربة على `/health` كل 10 دقايق.

> **تعديل 2026-12-16:** الحل الأساسي ولّى **Upstash QStash Schedule**
> (EU Region، خطة Free: 1000 رسالة/يوم): `POST https://qaada-online.onrender.com/health`
> كل 10 دقايق 24/7 (`*/10 * * * *`). بلا حصة GitHub Actions.
> الـworkflow متاع GitHub ولّى **يدوي برك** (`workflow_dispatch`) باش ما
> يحرقش دقايق الخطة المجانية (2000 دقيقة/شهر).
> الإدارة: [console.upstash.com/qstash](https://console.upstash.com/qstash) →
> EU Region → **Schedules**.

ملاحظة: الإبقاء يمنع النعاس برك، ما يمنعش restart/deploy. غرف «ذيب في
الحومة» وغرف «شكون ما يعرفش؟» الكل تتحفظ في Upstash Redis كل 5 ثواني
وترجع بعد الإقلاع — كان متغيّرات `QAADA_STATE_URL`/`QAADA_STATE_TOKEN`
محطوطة في Render. كان `/health` يقول `storage:file`، الحفظ على قرص
مؤقّت ويضيع مع النشر (شوف `docs/server_hardening.md`).

## مراقبة كل ساعة

`.github/workflows/health-check.yml` يفحص `https://qaada-online.onrender.com/health`
كل ساعة (والـschedule ينجّم يتشغّل يدوي من Actions). يفشل الـjob — وGitHub
يبعت إيميل — كان:

- `/health` ما جاوبش بعد 3 محاولات،
- `storageDegraded` ولّى `true` (Upstash طايح)،
- `memoryMb` فوق 450 (السيرفر على Render Free عندو 512MB).

`memoryMb` في `/health` هو ذاكرة العملية (`ProcessInfo.currentRss`).

## الخيار A — cron-job.org (بلا حصة، يُنصح به)

1. اعمل حساب مجاني في [cron-job.org](https://cron-job.org/en/signup/).
2. **Create cronjob** وحطّ:
   - Title: `Qaada render keepalive`
   - URL: `https://qaada-online.onrender.com/health`
   - Schedule: **Every 10 minutes**
   - Request method: `GET`
   - Timeout: `60` ثانية (أول ضربة بعد النعاس تنجّم تبطى)
   - Notifications: فعّل الإيميل كان فشلت الضربة
3. Save، ومن بعد **Test run**. لازم يرجع `200` وفيه
   `{"ok":true,"version":7,...,"storage":"upstash"}`.
4. خلّي الحالة **Enabled**.

كان حبيت، خلّي الأكشن متاع GitHub كخطة ثانية (ما يضرّش).

## الخيار B — المستودع عام + GitHub 24/7

GitHub Actions بلا حدود على المستودعات العامة.

1. GitHub → المستودع → **Settings** → **General** → أسفل الصفحة
   **Danger Zone** → **Change repository visibility** → **Public**.
   - تحذير: الكود والتاريخ واللقطات يولو مكشوفين. ما فماش secrets
     في المستودع (المفاتيح الكل في Render/env)، أما راجع قبل.
2. بدّل السطر في `.github/workflows/render-keepalive.yml`:
   ```yaml
   - cron: '*/10 14-23 * * *'
   ```
   ولّى:
   ```yaml
   - cron: '*/10 * * * *'
   ```
3. Push. GitHub يبدا الجدول الجديد من أول دورة.

## الخيار C — Google Apps Script (بلا حساب جديد)

كان عندك Gmail:

1. افتح [script.google.com](https://script.google.com/) → **New project**.
2. الصق:
   ```js
   function pingQaada() {
     const res = UrlFetchApp.fetch(
       'https://qaada-online.onrender.com/health',
       { muteHttpExceptions: true },
     );
     console.log(res.getResponseCode(), res.getContentText());
   }
   ```
3. **Triggers** (ساعة اليسار) → **Add Trigger**:
   - Function: `pingQaada`
   - Event source: **Time-driven**
   - Type: **Minutes timer** → **Every 10 minutes**
4. Save. الحصة المجانية 90 دقيقة تنفيذ/يوم، والضربة تاخذ ثواني.

## كيفاش تتأكّد

```bash
curl -s https://qaada-online.onrender.com/health
# {"ok":true,"version":7,"features":[...],"storage":"upstash",...}
```

وفي Render → الخدمة → **Logs**: لازم تشوف طلبات `GET /health`
كل 10 دقايق بلا انقطاع.
