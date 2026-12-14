# سيرفر قعدة أونلاين

سيرفر WebSocket صغير للعبة «شكون ما يعرفش؟». بلا قاعدة بيانات: كل الغرف في الرام،
والمنطق الكل في `packages/qaada_core` (`room_engine.dart`) — السيرفر يترجم
الرسائل برك، فأي تبديل في القواعد يلزم يعاود النشر باش يوصل للاعبين.

## تشغيل وتجربة محليًا

```bash
cd server
dart pub get
dart run bin/server.dart
```

- يسمع على `127.0.0.1:8080` افتراضيًا.
- `PORT` و`HOST` من المتغيّرات: `PORT=9000 HOST=0.0.0.0 dart run bin/server.dart`.
- فحص الصحة: `GET /health` يرجّع `ok` و`version` (نسخة البروتوكول) وعدد الغرف واللاعبين.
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
# اختبارات المخزن: من داخل server/ شغّل `dart test`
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

نسخة البروتوكول في `/health`: **2** = غرف وتصويت أساسي، **3** = زاد
`voteTiming` و`guess` (الفرصة الأخيرة). كان `/health` يرجّع نسخة أقدم من
اللي في الكود، معناها النشر الجديد ما وصلش.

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
   `"version":3` (ولا النسخة اللي في `protocolVersion` في
   `server/bin/server.dart`). الخطة المجانية تنعّس بعد ~15 دقيقة بلا
   حركة، وأول طلب ينجّم ياخذ دقيقة تقريبًا باش يفيق.
5. جرّب البروتوكول الكل على المنشور:
   `cd server && dart run bin/smoke.dart wss://qaada-online.onrender.com`
   — لازم يخلّص بـ`PASS`.

ملاحظات:

- الغرف في الرام: أي نشر جديد يسكّر الغرف المفتوحة، فانشر وقت ما فماش لعب.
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
