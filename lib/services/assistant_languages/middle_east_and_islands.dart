/// Languages from the Middle East, Turkey, Africa and south-east Asia. See [AssistantLanguage] for the format.
const middleEastAndIslands = [
  r'''
code: ar
name: العربية
askHealth: ما مدى أمان خزنتي؟
askWeak: اعرض كلمات المرور الضعيفة
askReused: اعرض كلمات المرور المكررة
askExpiring: ما الذي سينتهي قريبًا؟
askBackup: هل نسختي الاحتياطية حديثة؟
askStrong: كيف أنشئ كلمة مرور قوية؟
askPrivacy: هل تبقى بياناتي خاصة؟
askFind: ابحث عن {name}
found: إليك {name}. اضغط على العين لإظهار قيمة مخفية.
foundMany: السجلات المطابقة: {n}.
foundTop: السجلات المطابقة: {n}. هذه أقرب {k}. اكتب المزيد من الاسم.
notFound: لم أجد سجلًا باسم "{name}". تحقق من الإملاء أو اكتب جزءًا من الاسم.
findHelp: اكتب اسم سجل، مثل "Gmail"، وسأجده.
help: يمكنني البحث عن سجل بالاسم وإضافة سجل جديد وفحص أمان خزنتك. اكتب اسمًا، أو شيئًا مثل "أضف Netflix، اسم المستخدم asha".
count: السجلات: {n}. كلمات المرور المحفوظة: {p}.
strong: استخدم 14 حرفًا على الأقل مع حروف وأرقام ورموز، وكلمة مرور مختلفة لكل حساب. تجنب الأسماء وأعياد الميلاد وأرقام الهاتف. المولّد ينشئ واحدة لك.
privacy: أعمل بدون إنترنت. أقرأ سجلاتك على هذا الهاتف لأجيبك، ولا يحفظ CodeLock أسئلتك أو إجاباتي ولا يرسلها. تُمسح هذه المحادثة عند إغلاقها. لا تغادر النسخ الاحتياطية الهاتف إلا عندما تبدأ أنت واحدة.
forgot: لا يستطيع CodeLock استعادة رمز منسي، لذا احفظه في مكان آمن. إذا كنت تعرف الرمز الحالي، يمكنك تغييره في الإعدادات.
lock: في الإعدادات يمكنك تغيير الرمز وتشغيل الفتح ببصمة الإصبع أو الوجه ومنع لقطات الشاشة واختيار سرعة قفل التطبيق.
score: درجة أمانك {n} من 100.
noPasswords: لا توجد كلمات مرور محفوظة لفحصها بعد.
issues: كلمات المرور الضعيفة: {w}. المكررة: {d}.
allGood: كلمات مرورك قوية وكلها مختلفة.
nothingToDo: لا شيء يحتاج إلى انتباهك.
toImprove: لتحسينها:
turnOnBiometrics: شغّل الفتح ببصمة الإصبع أو الوجه
turnOnScreenSecurity: شغّل Screen Security
replacePasswords: استبدل كلمات المرور الضعيفة والمكررة
makeBackup: أنشئ نسخة احتياطية جديدة
noWeak: خبر جيد: لا توجد لديك كلمة مرور ضعيفة.
noReused: خبر جيد: كل كلمات مرورك مختلفة.
weak: من السهل تخمين كلمات المرور هذه. افتح واحدة وغيّرها، أولًا على الموقع ثم هنا.
reused: هذه السجلات لها كلمة مرور واحدة. إذا تسربت إحداها أصبحت الأخرى في خطر. اجعل لكل سجل كلمة خاصة به.
noExpiring: لا شيء ينتهي خلال {n} يومًا القادمة.
attention: هذه تحتاج إلى انتباهك:
noBackup: لم تنشئ نسخة احتياطية بعد. إذا ضاع هذا الهاتف ضاعت سجلاتك معه.
oldBackup: الأيام منذ آخر نسخة احتياطية: {n}. أنشئ نسخة جديدة لتشمل التغييرات الأخيرة.
freshBackup: نعم، نسختك الاحتياطية حديثة. الأيام منذ آخر نسخة: {n}.
noTwoFactor: ليس لديك رموز 2FA محفوظة. أضف حقل "2FA Secret" إلى سجل وسيظهر رمزه في CodeLock.
twoFactor: هذه السجلات لها رمز 2FA. افتح واحدًا لتراه.
canAdd: يمكنني إضافة هذا إلى {type}.
newType: {type} نوع جديد. زر "{button}" يضيفه، ويبقى حتى لو ألغيت.
chooseType: اختر نوع السجل.
filled: تم ملء: {fields}.
unclearSecret: لم أعرف أين تبدأ كلمة المرور أو الرمز أو أين تنتهي، فتركتها فارغة. اكتبها بنفسك.
nameWarning: كلمة في الاسم تشبه كلمة مرور. الاسم غير مشفر، فاحذفها إن كانت كذلك.
noField: هذا النوع ليس فيه حقل لكلمة المرور أو الرمز، لذا تركته.
checkFirst: لا يُحفظ شيء حتى تراجعه وتضغط Save.
checkAndSave: راجع واحفظ
chooseTheType: اختر النوع
chooseAnother: اختر نوعًا آخر
add: أضف {name}
saved: تم الحفظ في خزنتك.
cleared: لم يُحفظ. قُفل CodeLock، لذا مُسح هذا.
openBackup: افتح النسخ الاحتياطي
openGenerator: افتح مولّد كلمات المرور
openSettings: افتح الإعدادات
closest: أقرب نتيجة: {name}.
words.filler: ما,ماذا,هل,أين,متى,كيف,من,في,على,عن,إلى,لي,أنا,هو,هي,هذا,هذه,اعرض,أظهر,ابحث,جد,أعطني,افتح,أريد,أحتاج,كل,جميع,قريبا,قريبًا,مع,و,سجل,سجلات,سجلاتي,حساب,حسابي,فضلك,مدى,الذي
words.add: أضف,اضف,إضافة,احفظ,حفظ
words.user: اسم المستخدم,المستخدم,البريد,البريد الإلكتروني
words.password: كلمة المرور,كلمات المرور,كلمة مرور,كلمة السر,كلمات السر,كلمة سر,باسورد
words.pin: الرقم السري,رقم سري
words.forgot: نسيت,نسيان,استعادة,منسي
words.reused: المكررة,مكررة,متشابهة,نفس,متكررة
words.weak: الضعيفة,ضعيفة,ضعيف,سيئة
words.expiring: ينتهي,تنتهي,سينتهي,انتهاء,منتهية,تجديد
words.backup: نسخة احتياطية,نسختي,النسخ الاحتياطي,احتياطية,الاحتياطية,باك اب
words.strong: قوية,قوي,أنشئ,إنشاء,جديدة,توليد,مولد,نصيحة,نصائح
words.privacy: خاصة,خصوصية,الخصوصية,بياناتي,بيانات,إنترنت,الإنترنت,خادم,ثقة
words.health: آمن,آمنة,أمان,الأمان,درجة,خطر,اختراق,افحص,فحص
words.count: كم,عدد,مجموع
words.lock: قفل,بصمة,البصمة,الوجه,لقطة,رمز
words.hello: مرحبا,أهلا,مساعدة,ساعدني,شكرا,السلام
''',
  r'''
code: fa
name: فارسی
askHealth: گاوصندوق من چقدر امن است؟
askWeak: رمزهای ضعیف را نشان بده
askReused: رمزهای تکراری را نشان بده
askExpiring: چه چیزی به‌زودی منقضی می‌شود؟
askBackup: پشتیبان من به‌روز است؟
askStrong: چطور رمز قوی بسازم؟
askPrivacy: اطلاعات من خصوصی می‌ماند؟
askFind: پیدا کردن {name}
found: این هم {name}. برای دیدن مقدار پنهان روی چشم بزنید.
foundMany: موارد پیدا شده: {n}.
foundTop: موارد پیدا شده: {n}. {k} مورد نزدیک‌تر اینجاست. بخش بیشتری از نام را بنویسید.
notFound: موردی با نام "{name}" پیدا نکردم. املا را بررسی کنید یا بخشی از نام را بنویسید.
findHelp: نام یک مورد را بنویسید، مثلاً "Gmail"، تا پیدایش کنم.
help: می‌توانم یک مورد را با نام پیدا کنم، مورد تازه اضافه کنم و امنیت گاوصندوق شما را بررسی کنم. یک نام بنویسید، یا چیزی مثل "Netflix را اضافه کن، نام کاربری asha".
count: موارد: {n}. رمزهای ذخیره‌شده: {p}.
strong: دست‌کم 14 نویسه با حرف، عدد و نماد به کار ببرید و برای هر حساب رمز جداگانه بگذارید. از نام، تاریخ تولد و شماره تلفن پرهیز کنید. رمزساز یکی برایتان می‌سازد.
privacy: من بدون اینترنت کار می‌کنم. برای پاسخ، موارد شما را روی همین گوشی می‌خوانم و CodeLock پرسش‌های شما یا پاسخ‌های من را ذخیره یا ارسال نمی‌کند. این گفتگو با بستن پاک می‌شود. پشتیبان فقط وقتی از گوشی خارج می‌شود که خودتان آن را شروع کنید.
forgot: CodeLock نمی‌تواند رمز ورود فراموش‌شده را بازیابی کند، پس آن را جای امنی نگه دارید. اگر رمز فعلی را می‌دانید، می‌توانید در تنظیمات تغییرش دهید.
lock: در تنظیمات می‌توانید رمز ورود را تغییر دهید، باز کردن با اثر انگشت یا چهره را روشن کنید، جلوی عکس از صفحه را بگیرید و سرعت قفل شدن برنامه را انتخاب کنید.
score: امتیاز امنیت شما {n} از 100 است.
noPasswords: هنوز رمز ذخیره‌شده‌ای برای بررسی نیست.
issues: رمزهای ضعیف: {w}. رمزهای تکراری: {d}.
allGood: رمزهای شما قوی و همه متفاوت هستند.
nothingToDo: الان لازم نیست کاری بکنید.
toImprove: برای بهتر شدن:
turnOnBiometrics: باز کردن با اثر انگشت یا چهره را روشن کنید
turnOnScreenSecurity: Screen Security را روشن کنید
replacePasswords: رمزهای ضعیف و تکراری را عوض کنید
makeBackup: یک پشتیبان تازه بگیرید
noWeak: خبر خوب: هیچ‌کدام از رمزهای شما ضعیف نیست.
noReused: خبر خوب: همه رمزهای شما متفاوت هستند.
weak: حدس زدن این رمزها آسان است. یکی را باز کنید و عوضش کنید، اول در وب‌سایت و بعد اینجا.
reused: این موارد رمز یکسان دارند. اگر یکی لو برود، بقیه هم در خطرند. برای هر کدام رمز جدا بگذارید.
noExpiring: در {n} روز آینده چیزی منقضی نمی‌شود.
attention: این‌ها به توجه نیاز دارند:
noBackup: هنوز پشتیبان نگرفته‌اید. اگر این گوشی گم شود، موارد شما هم از دست می‌رود.
oldBackup: روزهای گذشته از آخرین پشتیبان: {n}. یک پشتیبان تازه بگیرید تا تغییرات اخیر هم باشد.
freshBackup: بله، پشتیبان شما به‌روز است. روزهای گذشته از آخرین پشتیبان: {n}.
noTwoFactor: کد 2FA ذخیره‌شده‌ای ندارید. فیلد "2FA Secret" را به یک مورد اضافه کنید تا کدش در CodeLock دیده شود.
twoFactor: این موارد کد 2FA دارند. برای دیدن، یکی را باز کنید.
canAdd: می‌توانم این را به {type} اضافه کنم.
newType: {type} نوع تازه‌ای است. "{button}" آن را اضافه می‌کند و حتی اگر لغو کنید می‌ماند.
chooseType: نوع مورد را انتخاب کنید.
filled: پر شد: {fields}.
unclearSecret: نفهمیدم رمز یا کد از کجا شروع یا کجا تمام می‌شود، پس خالی گذاشتم. خودتان بنویسید.
nameWarning: یک کلمه در نام شبیه رمز است. نام رمزگذاری نمی‌شود، پس اگر رمز است حذفش کنید.
noField: این نوع فیلدی برای رمز یا کد ندارد، پس کنارش گذاشتم.
checkFirst: تا بررسی نکنید و Save را نزنید چیزی ذخیره نمی‌شود.
checkAndSave: بررسی و ذخیره
chooseTheType: انتخاب نوع
chooseAnother: انتخاب نوع دیگر
add: افزودن {name}
saved: در گاوصندوق شما ذخیره شد.
cleared: ذخیره نشد. CodeLock قفل شد، پس این پاک شد.
openBackup: باز کردن پشتیبان‌گیری
openGenerator: باز کردن رمزساز
openSettings: باز کردن تنظیمات
closest: نزدیک‌ترین نتیجه: {name}.
words.filler: من,مرا,را,از,به,در,که,چه,چی,کدام,کجا,کی,چطور,چگونه,چقدر,است,هست,هستند,نشان,بده,پیدا,کن,بگو,باز,می‌خواهم,میخوام,لازم,همه,این,آن,و,یا,مورد,موارد,حساب,به‌زودی,بزودی,برای,لطفا
words.add: اضافه کن,اضافه,ذخیره کن,بیفزا
words.user: نام کاربری,کاربر,ایمیل
words.password: رمز,رمزها,رمزهای,رمز عبور,گذرواژه,پسورد
words.pin: پین
words.forgot: فراموش*,بازیابی
words.reused: تکراری,یکسان,مشابه
words.weak: ضعیف,بد
words.expiring: منقضی,انقضا,تمدید
words.backup: پشتیبان,پشتیبان‌گیری,بکاپ
words.strong: قوی,بسازم,بساز,ساختن,تازه,جدید,رمزساز
words.privacy: خصوصی,اطلاعات,حریم,اینترنت,سرور,اعتماد,آفلاین
words.health: امن,امنیت,امتیاز,خطر,هک,بررسی
words.count: چند,تعداد,مجموع
words.lock: قفل,اثر انگشت,انگشت,چهره,اسکرین‌شات
words.hello: سلام,درود,کمک,راهنما,ممنون,مرسی
''',
  r'''
code: he
name: עברית
askHealth: כמה הכספת שלי בטוחה?
askWeak: הצג סיסמאות חלשות
askReused: הצג סיסמאות חוזרות
askExpiring: מה פג תוקף בקרוב?
askBackup: האם הגיבוי שלי מעודכן?
askStrong: איך יוצרים סיסמה חזקה?
askPrivacy: האם הנתונים שלי פרטיים?
askFind: מצא את {name}
found: הנה {name}. הקש על העין כדי להציג ערך מוסתר.
foundMany: רשומות שנמצאו: {n}.
foundTop: רשומות שנמצאו: {n}. הנה {k} הקרובות ביותר. הקלד עוד מהשם.
notFound: לא מצאתי רשומה בשם "{name}". בדוק את האיות או הקלד חלק מהשם.
findHelp: הקלד שם של רשומה, למשל "Gmail", ואמצא אותה.
help: אני יכול למצוא רשומה לפי שם, להוסיף חדשה ולבדוק כמה הכספת שלך בטוחה. הקלד שם, או משהו כמו "הוסף Netflix, שם משתמש asha".
count: רשומות: {n}. סיסמאות שמורות: {p}.
strong: השתמש ב-14 תווים לפחות עם אותיות, מספרים וסמלים, ובסיסמה שונה לכל חשבון. הימנע משמות, ימי הולדת ומספרי טלפון. המחולל ייצור לך אחת.
privacy: אני עובד ללא אינטרנט. אני קורא את הרשומות שלך בטלפון הזה כדי לענות, ו-CodeLock לא שומר ולא שולח את השאלות שלך או את התשובות שלי. הצ'אט נמחק כשסוגרים אותו. גיבויים יוצאים מהטלפון רק כשאתה מתחיל גיבוי.
forgot: CodeLock לא יכול לשחזר קוד שנשכח, לכן שמור אותו במקום בטוח. אם אתה יודע את הקוד הנוכחי, אפשר לשנות אותו בהגדרות.
lock: בהגדרות אפשר לשנות את הקוד, להפעיל פתיחה בטביעת אצבע או בזיהוי פנים, לחסום צילומי מסך ולבחור כמה מהר האפליקציה ננעלת.
score: ציון האבטחה שלך הוא {n} מתוך 100.
noPasswords: אין עדיין סיסמאות שמורות לבדיקה.
issues: סיסמאות חלשות: {w}. סיסמאות חוזרות: {d}.
allGood: הסיסמאות שלך חזקות וכולן שונות.
nothingToDo: אין צורך לעשות דבר.
toImprove: כדי לשפר:
turnOnBiometrics: הפעל פתיחה בטביעת אצבע או בזיהוי פנים
turnOnScreenSecurity: הפעל Screen Security
replacePasswords: החלף סיסמאות חלשות וחוזרות
makeBackup: צור גיבוי חדש
noWeak: חדשות טובות: אף סיסמה שלך אינה חלשה.
noReused: חדשות טובות: כל הסיסמאות שלך שונות.
weak: קל לנחש את הסיסמאות האלה. פתח אחת ושנה אותה, קודם באתר ואחר כך כאן.
reused: לרשומות האלה אותה סיסמה. אם אחת תדלוף, גם האחרות בסכנה. תן לכל אחת סיסמה משלה.
noExpiring: שום דבר לא פג תוקף ב-{n} הימים הבאים.
attention: אלה דורשים תשומת לב:
noBackup: עדיין לא יצרת גיבוי. אם הטלפון יאבד, גם הרשומות יאבדו.
oldBackup: ימים מאז הגיבוי האחרון: {n}. צור גיבוי חדש כדי לכלול שינויים אחרונים.
freshBackup: כן, הגיבוי שלך מעודכן. ימים מאז האחרון: {n}.
noTwoFactor: אין לך קודי 2FA שמורים. הוסף שדה "2FA Secret" לרשומה והקוד יופיע ב-CodeLock.
twoFactor: לרשומות האלה יש קוד 2FA. פתח אחת כדי לראות אותו.
canAdd: אני יכול להוסיף את זה אל {type}.
newType: {type} הוא סוג חדש. "{button}" מוסיף אותו, והוא נשאר גם אם תבטל.
chooseType: בחר את סוג הרשומה.
filled: מולא: {fields}.
unclearSecret: לא הצלחתי לדעת איפה הסיסמה או הקוד מתחילים או נגמרים, לכן השארתי ריק. הקלד בעצמך.
nameWarning: מילה בשם נראית כמו סיסמה. השם אינו מוצפן, לכן הסר אותה אם היא סיסמה.
noField: לסוג הזה אין שדה לסיסמה או לקוד, לכן השמטתי אותם.
checkFirst: דבר לא נשמר עד שתבדוק ותקיש על Save.
checkAndSave: בדוק ושמור
chooseTheType: בחר סוג
chooseAnother: בחר סוג אחר
add: הוסף {name}
saved: נשמר בכספת שלך.
cleared: לא נשמר. CodeLock ננעל, לכן זה נמחק.
openBackup: פתח גיבוי
openGenerator: פתח מחולל סיסמאות
openSettings: פתח הגדרות
closest: ההתאמה הקרובה ביותר: {name}.
words.filler: שלי,אני,לי,את,של,על,עם,מה,איזה,איפה,מתי,איך,כמה,האם,הצג,תראה,הראה,מצא,חפש,תן,פתח,רוצה,צריך,כל,בקרוב,הוא,היא,זה,רשומה,רשומות,חשבון,בבקשה
words.add: הוסף,תוסיף,שמור,להוסיף
words.user: שם משתמש,משתמש,אימייל,דואר
words.password: סיסמה,סיסמא,סיסמאות,הסיסמה,הסיסמאות
words.pin: פין
words.forgot: שכחתי,שכח,לשחזר
words.reused: חוזרות,כפולות,זהות,אותה
words.weak: חלשות,חלשה,חלש,גרועות
words.expiring: פג,תוקף,חידוש
words.backup: גיבוי,הגיבוי,לגבות
words.strong: חזקה,חזק,יוצרים,ליצור,צור,חדשה,מחולל,טיפ,טיפים
words.privacy: פרטיים,פרטי,פרטיות,נתונים,הנתונים,אינטרנט,שרת,לסמוך
words.health: בטוחה,בטוח,אבטחה,ציון,סיכון,פריצה,בדוק
words.count: מספר,סהכ
words.lock: נעילה,טביעת,אצבע,פנים,צילום,קוד
words.hello: שלום,היי,עזרה,תודה
''',
  r'''
code: tr
name: Türkçe
askHealth: Kasam ne kadar güvenli?
askWeak: Zayıf şifreleri göster
askReused: Tekrarlanan şifreleri göster
askExpiring: Yakında ne bitiyor?
askBackup: Yedeğim güncel mi?
askStrong: Güçlü bir şifre nasıl oluştururum?
askPrivacy: Verilerim gizli kalıyor mu?
askFind: Bul: {name}
found: İşte {name}. Gizli değeri görmek için göze dokun.
foundMany: Bulunan kayıtlar: {n}.
foundTop: Bulunan kayıtlar: {n}. En yakın {k} kayıt burada. Adın daha fazlasını yaz.
notFound: "{name}" adında bir kayıt bulamadım. Yazımı kontrol et veya adın bir kısmını yaz.
findHelp: Bir kaydın adını yaz, örneğin "Gmail", ben bulurum.
help: Bir kaydı adıyla bulabilir, yenisini ekleyebilir ve kasanın ne kadar güvenli olduğunu kontrol edebilirim. Bir ad yaz ya da "Netflix ekle, kullanıcı adı asha" gibi bir şey yaz.
count: Kayıtlar: {n}. Kayıtlı şifreler: {p}.
strong: Harf, rakam ve simge içeren en az 14 karakter ve her hesap için farklı şifre kullan. Ad, doğum günü ve telefon numarası kullanma. Oluşturucu senin için bir tane yapar.
privacy: İnternetsiz çalışırım. Yanıtlamak için kayıtlarını bu telefonda okurum; CodeLock sorularını veya yanıtlarımı kaydetmez ve göndermez. Bu sohbet kapatınca silinir. Yedekler ancak sen başlattığında telefondan çıkar.
forgot: CodeLock unutulan bir kodu kurtaramaz, bu yüzden güvenli bir yerde sakla. Şimdiki kodu biliyorsan Ayarlar'dan değiştirebilirsin.
lock: Ayarlar'da kodunu değiştirebilir, parmak izi veya yüzle açmayı etkinleştirebilir, ekran görüntüsünü engelleyebilir ve uygulamanın ne kadar hızlı kilitleneceğini seçebilirsin.
score: Güvenlik puanın 100 üzerinden {n}.
noPasswords: Henüz kontrol edilecek kayıtlı şifre yok.
issues: Zayıf şifreler: {w}. Tekrarlanan şifreler: {d}.
allGood: Kayıtlı şifrelerin güçlü ve hepsi farklı.
nothingToDo: Yapman gereken bir şey yok.
toImprove: İyileştirmek için:
turnOnBiometrics: Parmak izi veya yüzle açmayı etkinleştir
turnOnScreenSecurity: Screen Security'yi aç
replacePasswords: Zayıf ve tekrarlanan şifreleri değiştir
makeBackup: Yeni bir yedek al
noWeak: İyi haber: hiçbir şifren zayıf değil.
noReused: İyi haber: bütün şifrelerin farklı.
weak: Bu şifreleri tahmin etmek kolay. Birini aç ve değiştir, önce web sitesinde, sonra burada.
reused: Bu kayıtlar aynı şifreyi kullanıyor. Biri sızarsa diğerleri de risk altında olur. Her birine ayrı şifre ver.
noExpiring: Önümüzdeki {n} gün içinde biten bir şey yok.
attention: Bunlarla ilgilenmelisin:
noBackup: Henüz yedek almadın. Bu telefon kaybolursa kayıtların da kaybolur.
oldBackup: Son yedeğinden beri geçen gün: {n}. Son değişiklikler de girsin diye yenisini al.
freshBackup: Evet, yedeğin güncel. Son yedekten beri geçen gün: {n}.
noTwoFactor: Kayıtlı 2FA kodun yok. Bir kayda "2FA Secret" alanı ekle, kodu CodeLock'ta görünsün.
twoFactor: Bu kayıtlarda 2FA kodu var. Görmek için birini aç.
canAdd: Bunu şuraya ekleyebilirim: {type}.
newType: {type} yeni bir tür. "{button}" onu ekler ve iptal etsen de kalır.
chooseType: Kaydın türünü seç.
filled: Doldurulan: {fields}.
unclearSecret: Şifrenin veya kodun nerede başlayıp bittiğini anlayamadım, bu yüzden boş bıraktım. Kendin yaz.
nameWarning: Addaki bir kelime şifreye benziyor. Ad şifrelenmez, bu yüzden şifreyse o kelimeyi çıkar.
noField: Bu türde şifre veya kod için alan yok, bu yüzden dışarıda bıraktım.
checkFirst: Kontrol edip Save'e dokunana kadar hiçbir şey kaydedilmez.
checkAndSave: Kontrol et ve kaydet
chooseTheType: Türü seç
chooseAnother: Başka tür seç
add: {name} ekle
saved: Kasana kaydedildi.
cleared: Kaydedilmedi. CodeLock kilitlendi, bu yüzden silindi.
openBackup: Yedeklemeyi aç
openGenerator: Şifre oluşturucuyu aç
openSettings: Ayarları aç
closest: En yakın eşleşme: {name}.
words.filler: benim,bana,ben,bir,ve,veya,ile,için,ne,hangi,nerede,nasıl,kadar,mi,mı,mu,göster,bul,ara,ver,söyle,aç,istiyorum,lazım,gerek,lütfen,bütün,tüm,bu,yakında,kayıt,kayıtlar,kayıtlarım,hesap,hesabım,hesabı,kasam,var,güncel
words.add: ekle,kaydet,ekler misin
words.user: kullanıcı adı,kullanıcı,e-posta
words.password: şifre,şifrem,şifresi,şifreler,şifreleri,şifrelerim,şifremi,parola,parolam,parolası,parolalar,parolaları,sifre,sifrem,sifresi,şifre*,parola*
words.pin: pin
words.forgot: unuttum,unutulan,unuttu,kurtar
words.reused: tekrarlanan,aynı,tekrar
words.weak: zayıf,kötü,zayif
words.expiring: bitiyor,bitecek,süresi,doluyor,dolan,yenile
words.backup: yedek,yedeğim,yedekleme,yedekle
words.strong: güçlü,oluştur*,yeni,üret,öneri,guclu
words.privacy: gizli,gizlilik,verilerim,veri,internet,sunucu,güvenebilir,çevrimdışı
words.health: güvenli,güvenlik,güvende,puan,puanım,risk,hack,kontrol
words.count: kaç,toplam,sayısı
words.lock: kilit,kilitle,parmak,yüz,ekran,kod
words.hello: merhaba,selam,yardım,teşekkürler,sağol
''',
  r'''
code: id
name: Bahasa Indonesia
askHealth: Seberapa aman brankas saya?
askWeak: Tampilkan kata sandi lemah
askReused: Tampilkan kata sandi yang sama
askExpiring: Apa yang segera kedaluwarsa?
askBackup: Apakah cadangan saya terbaru?
askStrong: Bagaimana membuat kata sandi kuat?
askPrivacy: Apakah data saya tetap pribadi?
askFind: Cari {name}
found: Ini {name}. Ketuk ikon mata untuk melihat nilai tersembunyi.
foundMany: Catatan ditemukan: {n}.
foundTop: Catatan ditemukan: {n}. Ini {k} yang paling mirip. Ketik nama lebih lengkap.
notFound: Saya tidak menemukan catatan bernama "{name}". Periksa ejaan atau ketik sebagian namanya.
findHelp: Ketik nama catatan, misalnya "Gmail", dan saya akan mencarinya.
help: Saya bisa mencari catatan menurut nama, menambah yang baru, dan memeriksa keamanan brankas Anda. Ketik nama, atau misalnya "Tambah Netflix, nama pengguna asha".
count: Catatan: {n}. Kata sandi tersimpan: {p}.
strong: Gunakan minimal 14 karakter dengan huruf, angka, dan simbol, serta kata sandi berbeda untuk setiap akun. Hindari nama, tanggal lahir, dan nomor telepon. Generator membuatkan satu untuk Anda.
privacy: Saya bekerja tanpa internet. Saya membaca catatan Anda di ponsel ini untuk menjawab, dan CodeLock tidak menyimpan atau mengirim pertanyaan Anda atau jawaban saya. Obrolan ini dihapus saat ditutup. Cadangan keluar dari ponsel hanya jika Anda memulainya.
forgot: CodeLock tidak bisa memulihkan kode yang terlupa, jadi simpan di tempat aman. Jika masih tahu kode sekarang, Anda bisa mengubahnya di Pengaturan.
lock: Di Pengaturan Anda bisa mengubah kode, menyalakan buka kunci sidik jari atau wajah, memblokir tangkapan layar, dan memilih seberapa cepat aplikasi terkunci.
score: Skor keamanan Anda {n} dari 100.
noPasswords: Belum ada kata sandi tersimpan untuk diperiksa.
issues: Kata sandi lemah: {w}. Kata sandi yang sama: {d}.
allGood: Kata sandi Anda kuat dan semuanya berbeda.
nothingToDo: Tidak ada yang perlu dilakukan.
toImprove: Untuk meningkatkannya:
turnOnBiometrics: Nyalakan buka kunci sidik jari atau wajah
turnOnScreenSecurity: Nyalakan Screen Security
replacePasswords: Ganti kata sandi yang lemah dan sama
makeBackup: Buat cadangan baru
noWeak: Kabar baik: tidak ada kata sandi Anda yang lemah.
noReused: Kabar baik: semua kata sandi Anda berbeda.
weak: Kata sandi ini mudah ditebak. Buka satu dan ganti, pertama di situs webnya lalu di sini.
reused: Catatan ini memakai kata sandi yang sama. Jika satu bocor, yang lain ikut berisiko. Beri masing-masing kata sandi sendiri.
noExpiring: Tidak ada yang kedaluwarsa dalam {n} hari ke depan.
attention: Ini perlu perhatian:
noBackup: Anda belum membuat cadangan. Jika ponsel ini hilang, catatan Anda ikut hilang.
oldBackup: Hari sejak cadangan terakhir: {n}. Buat yang baru agar perubahan terbaru ikut tersimpan.
freshBackup: Ya, cadangan Anda terbaru. Hari sejak yang terakhir: {n}.
noTwoFactor: Anda tidak punya kode 2FA tersimpan. Tambahkan kolom "2FA Secret" ke catatan dan kodenya akan muncul di CodeLock.
twoFactor: Catatan ini punya kode 2FA. Buka satu untuk melihatnya.
canAdd: Saya bisa menambahkan ini ke {type}.
newType: {type} adalah jenis baru. "{button}" menambahkannya, dan tetap ada walau Anda batal.
chooseType: Pilih jenis catatan.
filled: Terisi: {fields}.
unclearSecret: Saya tidak tahu di mana kata sandi atau kode dimulai atau berakhir, jadi saya kosongkan. Ketik sendiri.
nameWarning: Satu kata dalam nama mirip kata sandi. Nama tidak dienkripsi, jadi hapus kata itu jika memang kata sandi.
noField: Jenis ini tidak punya kolom untuk kata sandi atau kode, jadi saya tinggalkan.
checkFirst: Tidak ada yang disimpan sampai Anda memeriksa dan mengetuk Save.
checkAndSave: Periksa dan simpan
chooseTheType: Pilih jenis
chooseAnother: Pilih jenis lain
add: Tambah {name}
saved: Tersimpan di brankas Anda.
cleared: Tidak tersimpan. CodeLock terkunci, jadi ini dihapus.
openBackup: Buka cadangan
openGenerator: Buka generator kata sandi
openSettings: Buka Pengaturan
closest: Paling mirip: {name}.
words.filler: saya,aku,ku,punya,yang,di,ke,dari,dan,atau,adalah,apa,apakah,mana,dimana,kapan,bagaimana,seberapa,tampilkan,lihat,cari,carikan,beri,berikan,buka,mau,ingin,butuh,tolong,semua,untuk,dengan,ini,itu,ada,catatan,akun,segera,tetap,dong,brankas
words.add: tambah,tambahkan,simpan
words.user: nama pengguna,pengguna,surel
words.password: kata sandi,sandi,password,sandinya,katasandi
words.pin: pin
words.forgot: lupa,terlupa,pulihkan
words.reused: sama,berulang,ganda
words.weak: lemah,buruk,jelek
words.expiring: kedaluwarsa,kadaluarsa,berakhir,habis,perpanjang
words.backup: cadangan,cadangkan,backup
words.strong: kuat,membuat,buat,bikin,baru,generator,saran
words.privacy: pribadi,privasi,data,internet,server,percaya,offline
words.health: aman,keamanan,skor,risiko,diretas,periksa,cek
words.count: berapa,jumlah,total
words.lock: kunci,sidik,wajah,tangkapan,kode
words.hello: halo,hai,bantuan,bantu,terima kasih
''',
  r'''
code: ms
name: Bahasa Melayu
askHealth: Sejauh mana peti besi saya selamat?
askWeak: Tunjukkan kata laluan lemah
askReused: Tunjukkan kata laluan yang sama
askExpiring: Apa yang akan tamat tempoh?
askBackup: Adakah sandaran saya terkini?
askStrong: Macam mana nak buat kata laluan kuat?
askPrivacy: Adakah data saya kekal peribadi?
askFind: Cari {name}
found: Ini {name}. Ketik mata untuk melihat nilai tersembunyi.
foundMany: Rekod dijumpai: {n}.
foundTop: Rekod dijumpai: {n}. Ini {k} yang paling hampir. Taip nama dengan lebih lengkap.
notFound: Saya tidak jumpa rekod bernama "{name}". Semak ejaan atau taip sebahagian nama.
findHelp: Taip nama rekod, contohnya "Gmail", dan saya akan cari.
help: Saya boleh mencari rekod mengikut nama, menambah yang baharu dan menyemak keselamatan peti besi anda. Taip nama, atau contohnya "Tambah Netflix, nama pengguna asha".
count: Rekod: {n}. Kata laluan disimpan: {p}.
strong: Gunakan sekurang-kurangnya 14 aksara dengan huruf, nombor dan simbol, dan kata laluan berbeza bagi setiap akaun. Elakkan nama, hari lahir dan nombor telefon. Penjana akan membuat satu untuk anda.
privacy: Saya berfungsi tanpa internet. Saya membaca rekod anda pada telefon ini untuk menjawab, dan CodeLock tidak menyimpan atau menghantar soalan anda atau jawapan saya. Sembang ini dipadam apabila ditutup. Sandaran keluar dari telefon hanya apabila anda memulakannya.
forgot: CodeLock tidak boleh memulihkan kod yang dilupakan, jadi simpan di tempat selamat. Jika tahu kod semasa, anda boleh menukarnya dalam Tetapan.
lock: Dalam Tetapan anda boleh menukar kod, menghidupkan buka kunci cap jari atau wajah, menyekat tangkapan skrin dan memilih seberapa cepat aplikasi dikunci.
score: Skor keselamatan anda {n} daripada 100.
noPasswords: Belum ada kata laluan disimpan untuk disemak.
issues: Kata laluan lemah: {w}. Kata laluan yang sama: {d}.
allGood: Kata laluan anda kuat dan semuanya berbeza.
nothingToDo: Tiada apa yang perlu dibuat.
toImprove: Untuk memperbaikinya:
turnOnBiometrics: Hidupkan buka kunci cap jari atau wajah
turnOnScreenSecurity: Hidupkan Screen Security
replacePasswords: Tukar kata laluan yang lemah dan sama
makeBackup: Buat sandaran baharu
noWeak: Berita baik: tiada kata laluan anda yang lemah.
noReused: Berita baik: semua kata laluan anda berbeza.
weak: Kata laluan ini mudah diteka. Buka satu dan tukar, mula-mula di laman web, kemudian di sini.
reused: Rekod ini berkongsi kata laluan. Jika satu bocor, yang lain turut berisiko. Beri setiap satu kata laluan sendiri.
noExpiring: Tiada yang tamat tempoh dalam {n} hari akan datang.
attention: Ini perlukan perhatian:
noBackup: Anda belum membuat sandaran. Jika telefon ini hilang, rekod anda turut hilang.
oldBackup: Hari sejak sandaran terakhir: {n}. Buat yang baharu supaya perubahan terkini disertakan.
freshBackup: Ya, sandaran anda terkini. Hari sejak yang terakhir: {n}.
noTwoFactor: Anda tiada kod 2FA disimpan. Tambah medan "2FA Secret" pada rekod dan kodnya akan muncul dalam CodeLock.
twoFactor: Rekod ini ada kod 2FA. Buka satu untuk melihatnya.
canAdd: Saya boleh menambah ini ke {type}.
newType: {type} ialah jenis baharu. "{button}" menambahnya, dan ia kekal walaupun anda batal.
chooseType: Pilih jenis rekod.
filled: Diisi: {fields}.
unclearSecret: Saya tidak pasti di mana kata laluan atau kod bermula atau tamat, jadi saya biarkan kosong. Taip sendiri.
nameWarning: Satu perkataan dalam nama kelihatan seperti kata laluan. Nama tidak disulitkan, jadi buang perkataan itu jika benar.
noField: Jenis ini tiada medan untuk kata laluan atau kod, jadi saya tinggalkan.
checkFirst: Tiada apa disimpan sehingga anda menyemak dan mengetik Save.
checkAndSave: Semak dan simpan
chooseTheType: Pilih jenis
chooseAnother: Pilih jenis lain
add: Tambah {name}
saved: Disimpan dalam peti besi anda.
cleared: Tidak disimpan. CodeLock dikunci, jadi ini dipadam.
openBackup: Buka sandaran
openGenerator: Buka penjana kata laluan
openSettings: Buka Tetapan
closest: Paling hampir: {name}.
words.filler: saya,yang,di,ke,dari,dan,atau,ialah,apa,adakah,mana,bila,macam,bagaimana,sejauh,tunjukkan,tunjuk,cari,carikan,beri,bagi,buka,nak,mahu,perlu,tolong,semua,untuk,dengan,ini,itu,ada,rekod,akaun,akan,kekal,peti besi
words.add: tambah,tambahkan,simpan
words.user: nama pengguna,pengguna,e-mel
words.password: kata laluan,password,kata laluannya,katalaluan
words.pin: pin
words.forgot: lupa,terlupa,pulihkan
words.reused: sama,berulang
words.weak: lemah,teruk
words.expiring: tamat,tempoh,luput,perbaharui
words.backup: sandaran,sandarkan
words.strong: kuat,buat,cipta,baharu,penjana
words.privacy: peribadi,privasi,data,internet,pelayan,percaya
words.health: selamat,keselamatan,skor,risiko,godam,semak
words.count: berapa,jumlah
words.lock: kunci,cap jari,wajah,tangkapan,kod
words.hello: helo,hai,bantuan,terima kasih
''',
  r'''
code: vi
name: Tiếng Việt
askHealth: Két của tôi an toàn đến đâu?
askWeak: Hiện mật khẩu yếu
askReused: Hiện mật khẩu trùng
askExpiring: Cái gì sắp hết hạn?
askBackup: Bản sao lưu của tôi có mới không?
askStrong: Làm sao tạo mật khẩu mạnh?
askPrivacy: Dữ liệu của tôi có riêng tư không?
askFind: Tìm {name}
found: Đây là {name}. Chạm vào con mắt để xem giá trị ẩn.
foundMany: Mục tìm thấy: {n}.
foundTop: Mục tìm thấy: {n}. Đây là {k} mục gần nhất. Hãy gõ thêm tên.
notFound: Tôi không tìm thấy mục nào tên "{name}". Hãy kiểm tra chính tả hoặc gõ một phần tên.
findHelp: Gõ tên một mục, ví dụ "Gmail", tôi sẽ tìm giúp.
help: Tôi có thể tìm mục theo tên, thêm mục mới và kiểm tra độ an toàn của két. Gõ một tên, hoặc ví dụ "Thêm Netflix, tên người dùng asha".
count: Số mục: {n}. Mật khẩu đã lưu: {p}.
strong: Hãy dùng ít nhất 14 ký tự gồm chữ, số và ký hiệu, và mật khẩu khác nhau cho mỗi tài khoản. Tránh tên, ngày sinh và số điện thoại. Trình tạo sẽ làm một mật khẩu cho bạn.
privacy: Tôi hoạt động không cần internet. Tôi đọc các mục của bạn trên điện thoại này để trả lời, và CodeLock không lưu hay gửi câu hỏi của bạn hoặc câu trả lời của tôi. Cuộc trò chuyện này bị xóa khi bạn đóng. Bản sao lưu chỉ rời điện thoại khi bạn tự tạo.
forgot: CodeLock không thể khôi phục mã đã quên, vì vậy hãy giữ mã ở nơi an toàn. Nếu còn nhớ mã hiện tại, bạn có thể đổi trong Cài đặt.
lock: Trong Cài đặt bạn có thể đổi mã, bật mở khóa bằng vân tay hoặc khuôn mặt, chặn chụp màn hình và chọn ứng dụng khóa nhanh đến đâu.
score: Điểm bảo mật của bạn là {n} trên 100.
noPasswords: Chưa có mật khẩu nào để kiểm tra.
issues: Mật khẩu yếu: {w}. Mật khẩu trùng: {d}.
allGood: Mật khẩu của bạn đều mạnh và khác nhau.
nothingToDo: Bạn không cần làm gì cả.
toImprove: Để cải thiện:
turnOnBiometrics: Bật mở khóa bằng vân tay hoặc khuôn mặt
turnOnScreenSecurity: Bật Screen Security
replacePasswords: Thay mật khẩu yếu và trùng
makeBackup: Tạo bản sao lưu mới
noWeak: Tin tốt: không có mật khẩu nào của bạn yếu.
noReused: Tin tốt: mọi mật khẩu của bạn đều khác nhau.
weak: Những mật khẩu này dễ đoán. Mở một mục và đổi, trước tiên trên trang web rồi ở đây.
reused: Các mục này dùng chung mật khẩu. Nếu một cái lộ, những cái khác cũng gặp nguy. Hãy đặt mật khẩu riêng cho từng mục.
noExpiring: Không có gì hết hạn trong {n} ngày tới.
attention: Những mục này cần chú ý:
noBackup: Bạn chưa tạo bản sao lưu. Nếu mất điện thoại này, bạn mất luôn các mục.
oldBackup: Số ngày từ lần sao lưu cuối: {n}. Hãy tạo bản mới để có các thay đổi gần đây.
freshBackup: Có, bản sao lưu của bạn còn mới. Số ngày từ lần cuối: {n}.
noTwoFactor: Bạn chưa lưu mã 2FA nào. Thêm trường "2FA Secret" vào một mục và mã sẽ hiện trong CodeLock.
twoFactor: Các mục này có mã 2FA. Mở một mục để xem.
canAdd: Tôi có thể thêm mục này vào {type}.
newType: {type} là loại mới. "{button}" sẽ thêm loại này, và nó vẫn còn dù bạn hủy.
chooseType: Chọn loại mục.
filled: Đã điền: {fields}.
unclearSecret: Tôi không biết mật khẩu hoặc mã bắt đầu hay kết thúc ở đâu nên để trống. Hãy tự gõ.
nameWarning: Một từ trong tên giống mật khẩu. Tên không được mã hóa, vì vậy hãy bỏ từ đó nếu đúng là mật khẩu.
noField: Loại này không có trường cho mật khẩu hoặc mã nên tôi bỏ qua.
checkFirst: Không có gì được lưu cho đến khi bạn kiểm tra và chạm Save.
checkAndSave: Kiểm tra và lưu
chooseTheType: Chọn loại
chooseAnother: Chọn loại khác
add: Thêm {name}
saved: Đã lưu vào két của bạn.
cleared: Chưa lưu. CodeLock đã khóa nên mục này bị xóa.
openBackup: Mở sao lưu
openGenerator: Mở trình tạo mật khẩu
openSettings: Mở Cài đặt
closest: Kết quả gần nhất: {name}.
words.filler: của,tôi,mình,tui,là,có,không,và,hoặc,với,cho,gì,nào,đâu,khi,sao,thế,hiện,xem,tìm,đưa,mở,muốn,cần,giúp,các,những,tất,cả,này,sắp,mục,tài,khoản,làm,đến,ở,xin,cái,két
words.add: thêm,lưu
words.user: tên người dùng,tên đăng nhập,người dùng
words.password: mật khẩu,mat khau,mk
words.pin: pin
words.forgot: quên,khôi phục
words.reused: trùng,giống
words.weak: yếu,tệ
words.expiring: hết hạn,hạn,gia hạn
words.backup: sao lưu,bản sao
words.strong: mạnh,tạo,mới,gợi ý
words.privacy: riêng tư,riêng,dữ liệu,internet,mạng,máy chủ,tin tưởng
words.health: an toàn,bảo mật,điểm,rủi ro,hack,kiểm tra
words.count: bao nhiêu,tổng,mấy
words.lock: khóa,vân tay,khuôn mặt,chụp,mã
words.hello: xin chào,chào,trợ giúp,cảm ơn
''',
  r'''
code: fil
name: Filipino
askHealth: Gaano kaligtas ang aking vault?
askWeak: Ipakita ang mahihinang password
askReused: Ipakita ang mga inulit na password
askExpiring: Ano ang malapit nang mag-expire?
askBackup: Bago ba ang backup ko?
askStrong: Paano gumawa ng malakas na password?
askPrivacy: Pribado ba ang data ko?
askFind: Hanapin ang {name}
found: Narito ang {name}. I-tap ang mata para makita ang nakatagong halaga.
foundMany: Mga nahanap na record: {n}.
foundTop: Mga nahanap na record: {n}. Ito ang {k} pinakamalapit. Dagdagan pa ang pangalan.
notFound: Wala akong nahanap na record na "{name}". Tingnan ang baybay o i-type ang bahagi ng pangalan.
findHelp: I-type ang pangalan ng record, halimbawa "Gmail", at hahanapin ko.
help: Kaya kong hanapin ang record ayon sa pangalan, magdagdag ng bago at tingnan kung gaano kaligtas ang vault mo. Mag-type ng pangalan, o tulad ng "Idagdag Netflix, username asha".
count: Mga record: {n}. Mga naka-save na password: {p}.
strong: Gumamit ng hindi bababa sa 14 na karakter na may titik, numero at simbolo, at ibang password sa bawat account. Iwasan ang pangalan, kaarawan at numero ng telepono. Ang generator ang gagawa para sa iyo.
privacy: Gumagana ako nang walang internet. Binabasa ko ang mga record mo sa teleponong ito para sumagot, at hindi sine-save o ipinapadala ng CodeLock ang mga tanong mo o sagot ko. Nabubura ang chat na ito kapag isinara. Lumalabas lang sa telepono ang backup kapag sinimulan mo.
forgot: Hindi maibabalik ng CodeLock ang nakalimutang passcode, kaya itago ito nang ligtas. Kung alam mo pa ang kasalukuyan, mapapalitan mo ito sa Settings.
lock: Sa Settings, mapapalitan mo ang passcode, mabubuksan ang fingerprint o face unlock, mahaharang ang screenshot at mapipili kung gaano kabilis mag-lock ang app.
score: Ang security score mo ay {n} sa 100.
noPasswords: Wala pang naka-save na password na masusuri.
issues: Mahihinang password: {w}. Mga inulit na password: {d}.
allGood: Malalakas at magkakaiba ang mga password mo.
nothingToDo: Wala kang kailangang gawin.
toImprove: Para gumanda ito:
turnOnBiometrics: Buksan ang fingerprint o face unlock
turnOnScreenSecurity: Buksan ang Screen Security
replacePasswords: Palitan ang mahihina at inulit na password
makeBackup: Gumawa ng bagong backup
noWeak: Magandang balita: walang mahina sa mga password mo.
noReused: Magandang balita: magkakaiba ang lahat ng password mo.
weak: Madaling hulaan ang mga password na ito. Buksan ang isa at palitan, una sa website at saka dito.
reused: Iisa ang password ng mga record na ito. Kung may tumagas na isa, delikado rin ang iba. Bigyan ng sariling password ang bawat isa.
noExpiring: Walang mag-e-expire sa susunod na {n} araw.
attention: Kailangan ng pansin ang mga ito:
noBackup: Wala ka pang backup. Kapag nawala ang teleponong ito, mawawala rin ang mga record mo.
oldBackup: Mga araw mula sa huling backup: {n}. Gumawa ng bago para kasama ang mga huling pagbabago.
freshBackup: Oo, bago ang backup mo. Mga araw mula sa huli: {n}.
noTwoFactor: Wala kang naka-save na 2FA code. Magdagdag ng field na "2FA Secret" sa isang record at lalabas ang code sa CodeLock.
twoFactor: May 2FA code ang mga record na ito. Buksan ang isa para makita.
canAdd: Maidaragdag ko ito sa {type}.
newType: Bagong uri ang {type}. Idaragdag ito ng "{button}", at mananatili kahit magkansela ka.
chooseType: Piliin ang uri ng record.
filled: Napunan: {fields}.
unclearSecret: Hindi ko matukoy kung saan nagsisimula o nagtatapos ang password o code, kaya iniwan kong blangko. Ikaw ang mag-type.
nameWarning: Mukhang password ang isang salita sa pangalan. Hindi naka-encrypt ang pangalan, kaya alisin ang salita kung password nga ito.
noField: Walang field para sa password o code ang uring ito, kaya hindi ko isinama.
checkFirst: Walang mase-save hangga't hindi mo ito sinusuri at tina-tap ang Save.
checkAndSave: Suriin at i-save
chooseTheType: Piliin ang uri
chooseAnother: Pumili ng ibang uri
add: Idagdag ang {name}
saved: Na-save sa vault mo.
cleared: Hindi na-save. Nag-lock ang CodeLock, kaya nabura ito.
openBackup: Buksan ang backup
openGenerator: Buksan ang password generator
openSettings: Buksan ang Settings
closest: Pinakamalapit na tugma: {name}.
words.filler: ang,ng,mga,ko,akin,aking,ako,sa,na,at,ay,ba,ano,alin,saan,nasaan,kailan,paano,gaano,ipakita,hanapin,hanap,ibigay,bigay,buksan,gusto,kailangan,lahat,para,may,po,ito,record,account,malapit,nang,pakita
words.add: idagdag,magdagdag,dagdag,i-save
words.user: username,pangalan ng user
words.password: password
words.pin: pin
words.forgot: nakalimutan,nakalimutang,limot
words.reused: inulit,pareho,magkapareho,ulit
words.weak: mahina,mahihina,mahihinang
words.expiring: mag-expire,expire,expired,paso
words.backup: backup
words.strong: malakas,malalakas,gumawa,gawa,bago,generator
words.privacy: pribado,data,internet,tiwala,offline
words.health: ligtas,kaligtas,seguridad,score,delikado,suriin
words.count: ilan,ilang,kabuuan
words.lock: lock,fingerprint,mukha,screenshot,passcode
words.hello: kumusta,kamusta,tulong,salamat
''',
  r'''
code: sw
name: Kiswahili
askHealth: Kasha langu ni salama kiasi gani?
askWeak: Onyesha nywila dhaifu
askReused: Onyesha nywila zinazojirudia
askExpiring: Nini kinaisha muda karibuni?
askBackup: Je, nakala yangu ya akiba ni ya sasa?
askStrong: Ninatengenezaje nywila imara?
askPrivacy: Je, data yangu ni ya faragha?
askFind: Tafuta {name}
found: Hii hapa {name}. Gusa jicho kuona thamani iliyofichwa.
foundMany: Rekodi zilizopatikana: {n}.
foundTop: Rekodi zilizopatikana: {n}. Hizi ni {k} za karibu zaidi. Andika zaidi ya jina.
notFound: Sikupata rekodi yenye jina "{name}". Angalia tahajia au andika sehemu ya jina.
findHelp: Andika jina la rekodi, kwa mfano "Gmail", nami nitaitafuta.
help: Ninaweza kutafuta rekodi kwa jina, kuongeza mpya na kukagua usalama wa kasha lako. Andika jina, au kitu kama "Ongeza Netflix, jina la mtumiaji asha".
count: Rekodi: {n}. Nywila zilizohifadhiwa: {p}.
strong: Tumia angalau herufi 14 zenye herufi, namba na alama, na nywila tofauti kwa kila akaunti. Epuka majina, siku za kuzaliwa na namba za simu. Kitengenezaji kitakutengenezea moja.
privacy: Ninafanya kazi bila intaneti. Ninasoma rekodi zako kwenye simu hii ili kujibu, na CodeLock haihifadhi wala kutuma maswali yako au majibu yangu. Mazungumzo haya hufutwa ukiyafunga. Nakala za akiba hutoka kwenye simu pale tu unapoanzisha moja.
forgot: CodeLock haiwezi kurejesha msimbo uliosahaulika, hivyo uweke mahali salama. Kama unajua wa sasa, unaweza kuubadilisha kwenye Mipangilio.
lock: Kwenye Mipangilio unaweza kubadilisha msimbo, kuwasha kufungua kwa alama ya kidole au uso, kuzuia picha za skrini na kuchagua jinsi programu inavyojifunga haraka.
score: Alama yako ya usalama ni {n} kati ya 100.
noPasswords: Bado hakuna nywila zilizohifadhiwa za kukagua.
issues: Nywila dhaifu: {w}. Zinazojirudia: {d}.
allGood: Nywila zako ni imara na zote ni tofauti.
nothingToDo: Hakuna unachohitaji kufanya.
toImprove: Ili kuiboresha:
turnOnBiometrics: Washa kufungua kwa alama ya kidole au uso
turnOnScreenSecurity: Washa Screen Security
replacePasswords: Badilisha nywila dhaifu na zinazojirudia
makeBackup: Tengeneza nakala mpya ya akiba
noWeak: Habari njema: hakuna nywila yako iliyo dhaifu.
noReused: Habari njema: nywila zako zote ni tofauti.
weak: Nywila hizi ni rahisi kukisia. Fungua moja uibadilishe, kwanza kwenye tovuti kisha hapa.
reused: Rekodi hizi zina nywila moja. Moja ikivuja, nyingine pia zipo hatarini. Ipe kila moja nywila yake.
noExpiring: Hakuna kinachoisha muda katika siku {n} zijazo.
attention: Hizi zinahitaji uangalizi:
noBackup: Bado hujatengeneza nakala ya akiba. Simu hii ikipotea, rekodi zako pia zitapotea.
oldBackup: Siku tangu nakala ya mwisho: {n}. Tengeneza mpya ili mabadiliko ya karibuni yawemo.
freshBackup: Ndiyo, nakala yako ni ya sasa. Siku tangu ya mwisho: {n}.
noTwoFactor: Huna misimbo ya 2FA iliyohifadhiwa. Ongeza sehemu ya "2FA Secret" kwenye rekodi na msimbo wake utaonekana kwenye CodeLock.
twoFactor: Rekodi hizi zina msimbo wa 2FA. Fungua moja kuuona.
canAdd: Ninaweza kuongeza hii kwenye {type}.
newType: {type} ni aina mpya. "{button}" huiongeza, na hubaki hata ukighairi.
chooseType: Chagua aina ya rekodi.
filled: Imejazwa: {fields}.
unclearSecret: Sikuweza kujua nywila au msimbo unaanzia au kuishia wapi, hivyo nimeacha wazi. Andika mwenyewe.
nameWarning: Neno moja kwenye jina linafanana na nywila. Jina halifichwi kwa usimbaji, hivyo liondoe kama ni nywila.
noField: Aina hii haina sehemu ya nywila au msimbo, hivyo nimeiacha.
checkFirst: Hakuna kinachohifadhiwa hadi ukague na uguse Save.
checkAndSave: Kagua na uhifadhi
chooseTheType: Chagua aina
chooseAnother: Chagua aina nyingine
add: Ongeza {name}
saved: Imehifadhiwa kwenye kasha lako.
cleared: Haikuhifadhiwa. CodeLock ilijifunga, hivyo hii ilifutwa.
openBackup: Fungua nakala ya akiba
openGenerator: Fungua kitengenezaji cha nywila
openSettings: Fungua Mipangilio
closest: Jina la karibu zaidi: {name}.
words.filler: yangu,langu,zangu,wangu,mimi,ya,wa,za,la,cha,kwa,na,au,ni,je,nini,ipi,zipi,wapi,lini,vipi,jinsi,gani,onyesha,nionyeshe,tafuta,nipe,fungua,nataka,nahitaji,tafadhali,zote,yote,hii,rekodi,akaunti,karibuni,kiasi
words.add: ongeza,hifadhi
words.user: jina la mtumiaji,mtumiaji,barua pepe
words.password: nywila,nenosiri,neno la siri
words.pin: pin,namba ya siri
words.forgot: nimesahau,sahau,kurejesha
words.reused: zinazojirudia,rudia,sawa,zilezile
words.weak: dhaifu,mbaya
words.expiring: kinaisha,inaisha,muda,kuisha
words.backup: nakala,akiba
words.strong: imara,thabiti,ninatengenezaje,tengeneza,mpya,kitengenezaji
words.privacy: faragha,data,intaneti,seva,kuamini
words.health: salama,usalama,alama,hatari,kagua
words.count: ngapi,jumla
words.lock: funga,kidole,uso,skrini,msimbo
words.hello: habari,jambo,hujambo,msaada,asante
''',
];
