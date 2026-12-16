# توقيع إطلاق Android

قبل، `android/app/build.gradle.kts` كان يوقّع نسخة الإطلاق بمفاتيح
**debug**. Google Play يرفض (ولا يعلّم) أي APK/AAB متوقّع بمفاتيح debug،
والتحديثات ما تنجّمش تتطبّق.

> **الحالة:** تولّد keystore الإطلاق محلياً في `android/qaada-release.jks`
> والـpasswords في `android/key.properties` (الزوز gitignored).
> **لازم تعمل نسخة احتياطية مشفّرة منهم** — كان ضاعو، ما تنجّمش تحدّث
> التطبيق في Play (إلا كان Play App Signing ياخذ المفتاح من أول AAB).

## 1. اعمل keystore (مرة وحدة في العمر — خلّيه في بلاصة آمنة)

```bash
cd android
keytool -genkeypair -v \
  -keystore qaada-release.jks \
  -storetype JKS \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias qaada \
  -dname "CN=ElkouzPROD, OU=Mobile, O=Elkouz, L=Tunis, S=Tunis, C=TN"
```

> ⚠️ **كان ضاع هذا الملف، ما تنجّمش تحدّث التطبيق في Play بعدها.**
> دير نسخة احتياطية مشفّرة (ولا Play App Signing يخلّي Google يحفظو).
> ما تحطّوش في الريبو أبداً — `.gitignore` يمنعو ديجا.

## 2. اكتب `android/key.properties`

```properties
storePassword=••••••
keyPassword=••••••
keyAlias=qaada
storeFile=../qaada-release.jks
```

`storeFile` مسار نسبي لـ`android/app/`. الخطوط المائلة العكسية في Windows
تتفسّخ في Gradle — استعمل `/` ولا مسار مطلق بـ`/`.

## 3. ابنِ

```bash
flutter build appbundle --release   # للنشر في Play
flutter build apk --release          # للتجريب برك
```

## شنوّة صار في الـgradle

- `key.properties` موجود ⇒ `signingConfigs.release` تتعمر منّو.
- `key.properties` ما موجودش ⇒ بناء الـrelease **يطيح برسالة واضحة**
  (`توقيع الإطلاق ناقص`) بدل ما يطلع ملف يرفضوه المتاجر بصمت.
  بناء الـdebug التطويري مازال يخدم عادي.
- `android/local.properties` و`*.jks` و`*.keystore` زادو للـ`.gitignore`.

## CI (GitHub Actions)

الـCI الحالي (`ci.yml`) يشغّل التحليل والاختبارات برك، ما يبنيش release —
صحيح، خاطر الأسرار ما لازمش تكون في أي مكان عام. كان تحبّ تبني موقّع في
CI: حطّ الـkeystore base64 في Secret وهبطو في خطوة، والـpasswords في
secrets أخرى.

## Play App Signing (مستحسن)

كان خلّيت Google يدير التوقيع: اهبط الـAAB الأول (حتى لو موقّع بمفتاحك)،
Play ياخذ المفتاح، وبعدها أي تحديث يتوقّع من عندو — وساعتها ضياع الـJKS
ما يوقفش التحديثات.
