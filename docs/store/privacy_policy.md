# سياسة الخصوصية — قعدة

**آخر تحديث:** 2026-12-16
**المطوّر:** ElkouzPROD · **التطبيق:** قعدة (tn.qaada.qaada)

هذا الملف هو النصّ المنشور في صفحة ويب عامة (GitHub Pages) ويتحطّ
رابطها في Google Play Console (Data safety) وApp Store Connect
(App Privacy). المتاجر ترفض التطبيق بلا سياسة خصوصية كان يجمع أي بيانات.

- **الرابط المنشور:** <https://moatassemk.github.io/Qaada/privacy.html>
  (النسخة HTML في `docs/store/privacy.html`، والـPages مصدرها فرع
  `gh-pages`).

---

## بالدارجة — الخلاصة في 6 سطور

- قعدة ما تطلبش حساب، ما تطلبش إيميل، وما تجمعش بيانات شخصية.
- الألعاب المحلية (14 لعبة من 16) تخدم **بلا إنترنت**، والكل يبقى في تليفونك.
- الألعاب الأونلاين برك («شكون ما يعرفش؟» و«ذيب في الحومة») تبعث **الاسم
  اللي تكتبو بيدك** وكود الغرفة للسيرفر باش اللاعبين يتلاقاو.
- ما فماش إعلانات، ما فماش تتبّع، ما فماش بيع بيانات، ما فماش مشتريات.
- آخر 10 أخطاء تتسجّل في تليفونك برك (ما تتبعثش وحدها)، وتنجّم
  تشاركهم من الإعدادات كان طلبت مساعدة.
- الاسم يتحذف وحدو كي تسكّر الغرفة (ساعة ولا ساعتين بلا حركة).
- تحب تمسح كل شي؟ امحي التطبيق — البيانات الكل في تليفونك، والسيرفر
  ينسى الغرف لوحدو.

---

## English — what we collect

### Data we do NOT collect

- No accounts, no email, no phone number, no contact list.
- No advertising SDKs, no analytics SDKs, no crash reporting SDKs.
- No location, no camera, no microphone, no photos.
- No tracking across apps or websites.
- Errors (message + stack trace, never sent automatically) are kept in a
  local ring buffer of the last 10 entries on the device, so you can choose
  to share them from Settings when asking for help. They stay on-device
  until you clear them or uninstall.

### Data stored on your device

| Data | Why | Where |
| --- | --- | --- |
| Sound / haptics / onboarding flags | remember your settings | `SharedPreferences` |
| Seen cards (`seen_cards_v1`) | don't repeat the same card in the next game | `SharedPreferences` |
| Last online nickname, room code, seat token, server address | rejoin the room you were in after a crash or a network drop | `SharedPreferences` |
| Card reports you write | let you export them yourself later | `SharedPreferences` |
| Last 10 error logs (message + stack) | let you share them if you ask for help | `SharedPreferences` |

Everything above stays on the device. Uninstalling the app deletes it.

### Data sent to our server (online games only)

Online modes — **شكون ما يعرفش؟** (Who doesn't know?) and **ذيب في الحومة**
(Werewolf) — require a server. When you join or create a room we send:

| Data | Why | Retention |
| --- | --- | --- |
| The nickname you typed | so the other players see it | deleted with the room |
| A random 20-character seat token | proves the seat is yours on rejoin; prevents impersonation | deleted with the room |
| Room code (6 digits) | joins you to the right room | reused after the room closes |
| Game state (votes, roles, timing) | drives the shared game | deleted with the room |
| Your IP address | rate limiting / abuse protection only; never stored with the game state | in memory, minutes |

A room is deleted when every player leaves (after ~1 hour) or when it stays
idle for 2 hours. A mid-game seat is kept for 10 minutes so a dropped player
can come back. Room snapshots are stored in Upstash Redis (EU region of the
project's choice) and on the hosting provider (Render).

### Who can see it

Only the other players in the same room, and nobody else. We do not sell,
share or publish it. There are no third-party processors besides the hosting
(Render) and the key-value store (Upstash).

### Children

The app has no age gate and collects nothing personal. It is suitable for
family use. A nickname is free text — please don't put a real name in it.

### Your rights

Because the server holds no account, there is nothing to export or erase on
request: the data disappears with the room. To wipe everything on your
device, uninstall the app (or clear storage in Android settings).

### Contact

Open an issue at <https://github.com/Moatassemk/Qaada/issues> — that is the
official contact channel for privacy questions.

---

## ما لازم يتعمل في المتاجر (checklist)

- [x] انشر هذا الملف في صفحة عامة: <https://moatassemk.github.io/Qaada/privacy.html>
- [ ] حطّ الرابط في Play Console (وApp Store Connect).
- [ ] Play Console → **Data safety**: «No data collected» غير صحيح —
      اختار: *App activity → Other user-generated content* (الاسم المستعار)،
      *App info and performance* = لا، *Location* = لا، والغرض
      «App functionality»، والتشفير «in transit = yes» (wss://)،
      والحذف «users can request deletion» = نعم عبر مغادرة الغرفة.
- [ ] App Store Connect → **App Privacy**: نفس الجواب —
      `User ID` (nickname) → *App Functionality* → غير مرتبط بالهوية.
- [x] `ios/Runner/PrivacyInfo.xcprivacy` موجود (بلا تتبّع، بلا جمع بيانات،
      UserDefaults بسبب `shared_preferences`). كان زدت SDK يجمّع بيانات،
      راجعو.
- [x] في التطبيق: الإعدادات → حول التطبيق → «سياسة الخصوصية» تعرض
      الخلاصة بلا إنترنت.
- [ ] كان تزيد SDK يجمّع بيانات (Crashlytics/Sentry…)، حدّث هالسياسة
      وData Safety وApp Privacy. حالياً سجل الأخطاء محلّي برك.
