# سيرفر قعدة أونلاين

سيرفر WebSocket صغير للعبة «برّا السالفة». بلا قاعدة بيانات: كل الغرف في الرام.

## تشغيل محلي

```bash
cd server
dart pub get
dart run bin/server.dart
```

- يسمع على `127.0.0.1:8080` افتراضيًا.
- `PORT` و`HOST` من المتغيّرات: `PORT=9000 HOST=0.0.0.0 dart run bin/server.dart`.
- فحص الصحة: `GET /health`.
- تجربة كاملة (3 لاعبين): `dart run bin/smoke.dart`.

## نشر عام (Docker)

الملف `server/Dockerfile` يبني من جذر المشروع:

```bash
docker build -f server/Dockerfile -t qaada-server .
docker run -p 8080:8080 qaada-server
```

### Render (الأسهل، مجاني)

1. حطّ المشروع في GitHub.
2. Render → New → Web Service → اربط الريبو.
3. Language: Docker. Dockerfile Path: `server/Dockerfile`.
4. Health Check Path: `/health`.
5. بعد النشر، الرابط يبدا بـ`https://…onrender.com`. للتطبيق استعمل `wss://…onrender.com`.

الخطة المجانية تنعّس بعد 15 دقيقة بلا حركة، وأول طلب يفيق في دقيقة تقريبًا.
WebSocket يخدم عليها TLS من Render، فما تحتاجش شهادة.

## بناء التطبيق على السيرفر العمومي

```bash
flutter build apk --dart-define=QAADA_SERVER=wss://your-app.onrender.com
```
