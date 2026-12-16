# سيرفر قعدة أونلاين

سيرفر WebSocket للعبتين «شكون ما يعرفش؟» و«ذيب في الحومة». الغرف في الرام
مع snapshot كل 5 ثواني (Upstash ولا ملف)، والمنطق الكل في
`packages/qaada_core` — السيرفر هو الحكم: يثبّت كل رسالة (حجم/نوع/حدود/
معدّل) قبل المحرّكات، والأسرار تتبعث لكل لاعب على قدّو. أي تبديل في
القواعد يلزم يعاود النشر باش يوصل للاعبين. تفاصيل التصليب والحدود في
`docs/server_hardening.md`.

## تشغيل وتجربة محليًا

```bash
cd server
dart pub get
dart run bin/server.dart
```

- يسمع على `127.0.0.1:8080` افتراضيًا.
- `PORT` و`HOST` من المتغيّرات: `PORT=9000 HOST=0.0.0.0 dart run bin/server.dart`.
- فحص الصحة: `GET /health` يرجّع `ok` و`version` (نسخة البروتوكول) وعدد الغرف واللاعبين.
- وراء بروكسي موثوق (Render): `QAADA_TRUST_PROXY=1` باش يقرا الـIP من
  آخر عنصر في `X-Forwarded-For` (حدود المعدّل).
- واجهة ويب؟ `QAADA_ALLOWED_ORIGINS=https://domain.tn` (قائمة بفاصلة،
  `*` للكل). التطبيق الأصلي ما يبعثش Origin، فأي متصفّح آخر يترفض 403.
- تجربة كاملة بعملاء محاكاة (إنشاء/انضمام، توقيتات التصويت الثلاثة، تعادل،
  إقصاء، فرصة أخيرة بتخمين صحيح وغالط، رجوع بالتوكن وبالاسم):

```bash
dart run bin/smoke.dart                      # سيرفر محلي مؤقّت
dart run bin/smoke.dart wss://qaada-online.onrender.com   # السيرفر المنشور
dart run bin/smoke_loup.dart ws://127.0.0.1:8080    # ذيب أونلاين: 6 بوتات
# حفظ غرف الذيب (5 ثواني) واسترجاعها عند الإقلاع.
# الأفضل: Upstash Redis (مجاني، يبقى بعد deploy):
QAADA_STATE_URL=https://xxx.upstash.io \
QAADA_STATE_TOKEN=*** dart run bin/server.dart
# ولا ملف محلّي (يضيع على Render Free):
QAADA_STATE_FILE=data/loup_rooms.json dart run bin/server.dart
# تجربة Upstash محليًا بلا حساب: شغّل bin/fake_upstash.dart فوق 8093.
# تجربة الحفظ: شغّل السيرفر، خُذ الحالة، عاود شغّلو، وتحقّق:
dart run bin/smoke_snapshot.dart save   ws://127.0.0.1:8080 ../build/handoff.json
dart run bin/smoke_snapshot.dart verify ws://127.0.0.1:8080 ../build/handoff.json
# نفس التجربة لغرف «شكون ما يعرفش؟» (وسط التصويت):
dart run bin/smoke_snapshot_rooms.dart save   ws://127.0.0.1:8080 ../build/rooms.json
dart run bin/smoke_snapshot_rooms.dart verify ws://127.0.0.1:8080 ../build/rooms.json
# اللعبتين الكل في نفس الـsnapshot (version 2: rooms + loupRooms).
# اختبارات المخزن والتصليب (عملاء محاكاة): من داخل server/ شغّل `dart test`
# تجربة ضغط: غرف برشا + رجوع جماعي + فيضان خبيث مع قياسات:
dart run bin/stress.dart 50 25
```

## البروتوكول (JSON على WebSocket)

من العميل (`packages/qaada_core/lib/room_client.dart`):

| الرسالة | المعنى |
| --- | --- |
| `{"t":"create","name":…}` | إنشاء غرفة |
| `{"t":"join","code":…,"name":…}` | انضمام بكود |
| `{"t":"rejoin","code":…,"name":…,"token":…}` | رجوع لنفس البلاصة |
| `{"t":"voteTiming","timing":"afterEachRound"\|"manual"\|"none"}` | توقيت التصويت (صاحب الغرفة، قبل البداية) |
| `{"t":"start"}` / `{"t":"ready"}` / `{"t":"skip"}` | بداية / جاهز / كمّل النقاش |
| `{"t":"vote","target":…}` | صوت |
| `{"t":"guess","value":…}` | الفرصة الأخيرة: تخمين اللي ما يعرفش |
| `{"t":"ping"}` | نبض كل 25 ثانية |

من السيرفر: `welcome` (فيه التوكن)، `state` (صورة الغرفة من زاوية كل لاعب —
الكلمة ما تتبعثش للي ما يعرفش)، `error`، `pong`.

نسخة البروتوكول في `/health`: **7** توّا (2 أساسي، 3 تصويت/فرصة أخيرة،
4 ذيب، 5 حفظ الغرفتين، 6 تصليب: حدود، رجوع بالتوكن برك، أسرار محمية،
7 أكواد الغرف 6 أرقام مع قبول 4 أرقام للغرف القديمة).
العميل يعلن `v` في الإنشاء/الانضمام/الرجوع؛ نسخة خارج المجال المدعوم
(6–7) تاخذ خطأ `versionMismatch` واضح. كان `/health` يرجّع نسخة أقدم من
اللي في الكود، معناها النشر الجديد ما وصلش.

أكواد الغرف: 6 أرقام (900 ألف احتمال) — الانضمام والرجوع يقبلو زادة 4
أرقام القديمة اللي في snapshots.

`/health` يعلن حالة الحفظ بالحق: `storage` (المستعمل توّا)،
`storageConfigured`، `storageDegraded`، `storageWarning` كان الإعداد ناقص،
و`lastSaveAt`/`lastSaveErrorAt`. كان `storage:file` على Render، معناها
متغيّرات Upstash موش محطوطة والحفظ يضيع مع كل نشر.

## النشر على Render (الخدمة الموجودة: qaada-online)

الإعداد في `render.yaml` في جذر المشروع (Docker، `server/Dockerfile`،
فرع `main`، فحص صحة `/health`، نشر تلقائي). بعد ما يتدمج أي تبديل في
`server/` ولا `packages/qaada_core/` في `main`:

1. افتح [Render Dashboard](https://dashboard.render.com) واختار خدمة
   **qaada-online**.
2. كان النشر التلقائي مفعّل (Settings → Build & Deploy → Auto-Deploy:
   **On Commit**، والفرع `main`)، النشر يبدا وحدو بعد الدمج. كان ما بداش:
   **Manual Deploy → Deploy latest commit**.
3. تسنّى حتى يولي النشر **Live** في تبويب Events/Logs.
4. تحقّق: افتح `https://qaada-online.onrender.com/health` — لازم يرجّع
   `"version":7` (ولا النسخة اللي في `protocolVersion` في
   `server/bin/server.dart`) و`"storage":"upstash"` بلا
   `storageWarning`. كان `storage:file`: حطّ `QAADA_STATE_URL` و
   `QAADA_STATE_TOKEN` في Environment متاع الخدمة وعاود النشر.
   الخطة المجانية تنعّس بعد ~15 دقيقة بلا حركة، وأول طلب ينجّم ياخذ
   دقيقة تقريبًا باش يفيق (شوف `docs/keepalive.md`).
5. جرّب البروتوكول الكل على المنشور:
   `cd server && dart run bin/smoke.dart wss://qaada-online.onrender.com`
   — لازم يخلّص بـ`PASS`.

ملاحظات:

- الغرف تتحفظ في snapshot كل 5 ثواني وعند الإغلاق النظيف (SIGTERM):
  النشر يرجّع الغرف المفتوحة كان الحفظ على Upstash. على الملف المحلّي
  في Render Free القرص مؤقّت، فالحفظ ما يبقاش بعد النشر.
- التراجع (rollback): من Render → Events اختار النشر السابق واعمل
  Rollback، ولا ارجع بالكوميت في `main`. Snapshot version 2 متوافق
  للوراء مع نسخ البروتوكول 5.
- Render يعطي `PORT` وحدو ويعمل TLS، فالتطبيق يستعمل
  `wss://qaada-online.onrender.com` بلا شهادة من عندنا.
- كان تعمل خدمة جديدة من الصفر: New → Web Service → اربط الريبو →
  Language: Docker → Dockerfile Path: `server/Dockerfile` →
  Health Check Path: `/health` → متغيّر `HOST=0.0.0.0`.

## Docker محليًا

من جذر المشروع:

```bash
docker build -f server/Dockerfile -t qaada-server .
docker run -p 8080:8080 qaada-server
```

## بناء التطبيق على السيرفر العمومي

```bash
flutter build apk --dart-define=QAADA_SERVER=wss://qaada-online.onrender.com
```
