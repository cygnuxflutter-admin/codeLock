/// Languages of eastern and southern Europe. See [AssistantLanguage] for the format.
const easternEurope = [
  r'''
code: ru
name: Русский
askHealth: Насколько защищено моё хранилище?
askWeak: Показать слабые пароли
askReused: Показать повторяющиеся пароли
askExpiring: Что скоро истекает?
askBackup: Моя резервная копия свежая?
askStrong: Как придумать надёжный пароль?
askPrivacy: Мои данные остаются в тайне?
askFind: Найти {name}
found: Вот {name}. Нажмите на глаз, чтобы увидеть скрытое значение.
foundMany: Найдено записей: {n}.
foundTop: Найдено записей: {n}. Самые похожие: {k}. Введите название точнее.
notFound: Запись «{name}» не найдена. Проверьте написание или введите часть названия.
findHelp: Введите название записи, например «Gmail», и я её найду.
help: Я могу найти запись по названию, добавить новую и проверить защиту хранилища. Введите название или, например, «Добавь Netflix, логин asha».
count: Записи: {n}. Сохранённые пароли: {p}.
strong: Используйте не меньше 14 символов с буквами, цифрами и знаками и разные пароли для каждого аккаунта. Не берите имена, дни рождения и номера телефонов. Генератор создаст пароль за вас.
privacy: Я работаю без интернета. Чтобы ответить, я читаю ваши записи на этом телефоне, а CodeLock не сохраняет и не отправляет ваши вопросы и мои ответы. Чат стирается, когда вы его закрываете. Резервные копии покидают телефон, только когда вы сами их создаёте.
forgot: CodeLock не может восстановить забытый код, поэтому храните его в надёжном месте. Если вы помните текущий код, его можно сменить в настройках.
lock: В настройках можно сменить код, включить разблокировку по отпечатку или лицу, запретить снимки экрана и выбрать, как быстро блокируется приложение.
score: Ваша оценка безопасности: {n} из 100.
noPasswords: Пока нет сохранённых паролей для проверки.
issues: Слабые пароли: {w}. Повторяющиеся пароли: {d}.
allGood: Ваши пароли надёжные и все разные.
nothingToDo: Сейчас ничего делать не нужно.
toImprove: Как улучшить:
turnOnBiometrics: Включите разблокировку по отпечатку или лицу
turnOnScreenSecurity: Включите Screen Security
replacePasswords: Замените слабые и повторяющиеся пароли
makeBackup: Сделайте новую резервную копию
noWeak: Хорошая новость: слабых паролей нет.
noReused: Хорошая новость: все пароли разные.
weak: Эти пароли легко угадать. Откройте запись и смените пароль сначала на сайте, потом здесь.
reused: У этих записей одинаковый пароль. Если один утечёт, остальные тоже под угрозой. Задайте каждой свой.
noExpiring: В ближайшие дни ({n}) ничего не истекает.
attention: Обратите внимание:
noBackup: Вы ещё не делали резервную копию. Если телефон потеряется, записи пропадут вместе с ним.
oldBackup: Дней с последней резервной копии: {n}. Сделайте новую, чтобы сохранить последние изменения.
freshBackup: Да, резервная копия свежая. Дней с последней: {n}.
noTwoFactor: У вас нет сохранённых кодов 2FA. Добавьте в запись поле «2FA Secret», и код появится в CodeLock.
twoFactor: В этих записях есть код 2FA. Откройте запись, чтобы его увидеть.
canAdd: Я могу добавить это в {type}.
newType: {type} — новый тип. Кнопка «{button}» добавит его, и он останется, даже если вы отмените.
chooseType: Выберите тип записи.
filled: Заполнено: {fields}.
unclearSecret: Непонятно, где начинается или заканчивается пароль или код, поэтому поле пустое. Введите его сами.
nameWarning: Слово в названии похоже на пароль. Название не шифруется, поэтому уберите это слово, если это пароль.
noField: В этом типе нет поля для пароля или кода, поэтому я его пропустил.
checkFirst: Ничего не сохранится, пока вы не проверите и не нажмёте Save.
checkAndSave: Проверить и сохранить
chooseTheType: Выбрать тип
chooseAnother: Выбрать другой тип
add: Добавить {name}
saved: Сохранено в вашем хранилище.
cleared: Не сохранено. CodeLock заблокировался, поэтому данные стёрты.
openBackup: Открыть резервное копирование
openGenerator: Открыть генератор паролей
openSettings: Открыть настройки
closest: Самое похожее: {name}.
words.filler: мой,моя,моё,мои,мне,меня,я,от,для,в,на,с,из,и,или,что,какой,какие,где,когда,как,покажи,показать,найди,найти,дай,скажи,открой,хочу,нужен,нужно,пожалуйста,все,всё,это,есть,ли,запись,записи,аккаунт,аккаунта,скоро,насколько,остаются
words.add: добавь,добавить,добавьте,сохрани,сохранить
words.user: логин,имя пользователя,пользователь,почта
words.password: пароль,пароли,пароля,паролей,парол*,пасс
words.pin: пин,пинкод,пин-код,пином,пина,пину,пинкод*
words.forgot: забыл,забыла,забыли,восстановить
words.reused: повторя*,одинаков*,дубли*
words.weak: слабые,слабый,слабых,плохие
words.expiring: истека*,истёк,заканчивается,срок,продлить
words.backup: резервн*,копия,копию,бэкап
words.strong: надёжный,надежный,сильный,придумать,создать,генератор,новый,совет,советы
words.privacy: данные,приватность,конфиденциальность,тайне,интернет,интернета,сервер,доверять,офлайн
words.health: безопасн*,защищен*,защищён*,оценка,риск,взлом*,проверь,проверить
words.count: сколько,количество,всего
words.lock: блокировка,блокировку,отпечаток,отпечатку,лицо,лицу,скриншот,код
words.hello: привет,здравствуйте,помощь,помоги,спасибо
setAsk: Я могу это изменить. Ничего не изменится, пока вы не нажмёте кнопку.
setSame: Уже так и настроено.
setUnclear: Я не понял, что нужно изменить, поэтому ничего не изменено.
needPasscode: Приложение станет менее защищённым, поэтому нужен ваш код доступа.
setDone: Готово.
undo: Отменить
undone: Возвращено как было.
undoLost: Позже это снова изменили, поэтому я оставил всё как есть.
change: Изменить
on: Вкл.
off: Выкл.
ownScreen: Это вы делаете сами на отдельном экране. Я только открываю его.
openScreen: Открыть: {screen}
editAsk: Я могу изменить «{name}».
editWhich: Какую запись вы хотите изменить? Нажмите на неё.
editOpen: Я не понял новое значение. Форма откроется с сохранёнными данными.
noDelete: Ничего не удалено. Я удаляю по одной записи, когда вы вводите её полное название.
delAsk: Удалить «{name}»? Запись удалится целиком, вместе с фото. Отменить можно только до закрытия этого чата.
delWhich: Какую запись удалить? Нажмите на неё. Пока ничего не удалено.
delDone: Запись «{name}» удалена.
delButton: Удалить запись
canChange: Я также могу изменить запись или настройку, например тему. Я всегда сначала спрашиваю.
xTheme: Выберите светлые или тёмные цвета приложения.
xColor: Выберите цвет кнопок и значков.
xText: Делает текст в приложении меньше или больше.
xScreen: Запрещает снимки экрана и скрывает приложение в списке недавних.
xLock: Блокирует приложение, если его не касаться выбранное время. При выходе оно блокируется всегда.
xClip: Удаляет скопированное значение из буфера обмена через выбранное время.
xFinger: Открывает хранилище по отпечатку пальца или лицу вместо кода доступа.
xAutofill: Подставляет сохранённые логины в других приложениях и на сайтах.
words.edit: измени,изменить,измените,поменяй,поменять,смени,сменить,обнови,обновить,редактировать
words.delete: удали,удалить,удалите,сотри
words.turnOn: включи,включить,включите
words.turnOff: выключи,выключить,выключите,отключи,отключить,отключите
words.bigger: крупнее,больше,увеличь,увеличить,увеличьте
words.smaller: мельче,меньше,уменьши,уменьшить,уменьшите
words.dark: тёмная тема,темная тема,тёмную тему,темную тему,тёмный режим,темный режим,ночной режим
words.light: светлая тема,светлую тему,светлый режим
words.theme: тема,тему,оформление
words.color: цвет
words.textSize: размер текста,размер шрифта,шрифт,текст
words.screenshot: снимки экрана,скриншоты,скриншот
words.autoLock: автоблокировка,автоблокировку,время блокировки
words.clipboard: буфер обмена
words.finger: отпечаток,отпечаток пальца,вход по отпечатку,распознавание лица
words.passcode: код доступа
words.language: язык
words.autofill: автозаполнение
words.negation: не,нет,без,никогда
words.seconds: секунд,секунды,секунду,сек
words.also: сделай,сделать,сделайте,поставь,установи,режим,настройки,настройка,приложение,через,на,в
''',
  r'''
code: uk
name: Українська
askHealth: Наскільки захищене моє сховище?
askWeak: Показати слабкі паролі
askReused: Показати однакові паролі
askExpiring: Що скоро закінчується?
askBackup: Моя резервна копія свіжа?
askStrong: Як створити надійний пароль?
askPrivacy: Мої дані залишаються приватними?
askFind: Знайти {name}
found: Ось {name}. Торкніться ока, щоб побачити приховане значення.
foundMany: Знайдено записів: {n}.
foundTop: Знайдено записів: {n}. Найближчі: {k}. Введіть назву точніше.
notFound: Запис «{name}» не знайдено. Перевірте написання або введіть частину назви.
findHelp: Введіть назву запису, наприклад «Gmail», і я його знайду.
help: Я можу знайти запис за назвою, додати новий і перевірити захист сховища. Введіть назву або, наприклад, «Додай Netflix, логін asha».
count: Записи: {n}. Збережені паролі: {p}.
strong: Використовуйте щонайменше 14 символів з літерами, цифрами та знаками й різні паролі для кожного акаунта. Уникайте імен, днів народження та номерів телефону. Генератор створить пароль за вас.
privacy: Я працюю без інтернету. Щоб відповісти, я читаю ваші записи на цьому телефоні, а CodeLock не зберігає й не надсилає ваші запитання та мої відповіді. Чат стирається, коли ви його закриваєте. Резервні копії залишають телефон, лише коли ви самі їх створюєте.
forgot: CodeLock не може відновити забутий код, тому зберігайте його в надійному місці. Якщо ви знаєте поточний код, його можна змінити в налаштуваннях.
lock: У налаштуваннях можна змінити код, увімкнути розблокування відбитком або обличчям, заборонити знімки екрана й вибрати, як швидко блокується застосунок.
score: Ваша оцінка безпеки: {n} зі 100.
noPasswords: Поки немає збережених паролів для перевірки.
issues: Слабкі паролі: {w}. Однакові паролі: {d}.
allGood: Ваші паролі надійні й усі різні.
nothingToDo: Зараз нічого робити не потрібно.
toImprove: Як покращити:
turnOnBiometrics: Увімкніть розблокування відбитком або обличчям
turnOnScreenSecurity: Увімкніть Screen Security
replacePasswords: Замініть слабкі та однакові паролі
makeBackup: Зробіть нову резервну копію
noWeak: Гарна новина: слабких паролів немає.
noReused: Гарна новина: усі паролі різні.
weak: Ці паролі легко вгадати. Відкрийте запис і змініть пароль спершу на сайті, потім тут.
reused: Ці записи мають однаковий пароль. Якщо один витече, інші теж під загрозою. Дайте кожному свій.
noExpiring: Найближчими днями ({n}) нічого не закінчується.
attention: Зверніть увагу:
noBackup: Ви ще не робили резервної копії. Якщо телефон загубиться, записи зникнуть разом із ним.
oldBackup: Днів від останньої резервної копії: {n}. Зробіть нову, щоб зберегти останні зміни.
freshBackup: Так, резервна копія свіжа. Днів від останньої: {n}.
noTwoFactor: У вас немає збережених кодів 2FA. Додайте до запису поле «2FA Secret», і код з'явиться в CodeLock.
twoFactor: Ці записи мають код 2FA. Відкрийте запис, щоб його побачити.
canAdd: Я можу додати це до {type}.
newType: {type} — новий тип. Кнопка «{button}» додасть його, і він залишиться, навіть якщо ви скасуєте.
chooseType: Виберіть тип запису.
filled: Заповнено: {fields}.
unclearSecret: Незрозуміло, де починається або закінчується пароль чи код, тому поле порожнє. Введіть його самі.
nameWarning: Слово в назві схоже на пароль. Назва не шифрується, тому приберіть це слово, якщо це пароль.
noField: У цьому типі немає поля для пароля чи коду, тому я його пропустив.
checkFirst: Нічого не збережеться, доки ви не перевірите й не натиснете Save.
checkAndSave: Перевірити й зберегти
chooseTheType: Вибрати тип
chooseAnother: Вибрати інший тип
add: Додати {name}
saved: Збережено у вашому сховищі.
cleared: Не збережено. CodeLock заблокувався, тому дані стерто.
openBackup: Відкрити резервне копіювання
openGenerator: Відкрити генератор паролів
openSettings: Відкрити налаштування
closest: Найбільш схоже: {name}.
words.filler: мій,моя,моє,мої,мені,я,від,для,в,у,на,з,і,й,та,або,що,який,які,де,коли,як,покажи,показати,знайди,знайти,дай,скажи,відкрий,хочу,потрібен,потрібно,будь,ласка,всі,усі,це,є,чи,запис,записи,акаунт,скоро,наскільки,залишаються
words.add: додай,додати,додайте,збережи,зберегти
words.user: логін,ім'я користувача,користувач,пошта
words.password: пароль,паролі,пароля,паролів,парол*
words.pin: пін,пін-код,піном,піна
words.forgot: забув,забула,відновити
words.reused: однаков*,повтор*,дубл*
words.weak: слабкі,слабкий,слабких,погані
words.expiring: закінчу*,термін,спливає,продовжити
words.backup: резервн*,копія,копію,бекап
words.strong: надійний,сильний,створити,генератор,новий,порада,поради
words.privacy: дані,приватн*,конфіденційність,інтернет,інтернету,сервер,довіряти,офлайн
words.health: безпе*,захищен*,оцінка,ризик,злам*,перевір,перевірити
words.count: скільки,кількість,всього
words.lock: блокування,відбиток,відбитком,обличчя,скриншот,код
words.hello: привіт,вітаю,допомога,допоможи,дякую
setAsk: Я можу це змінити. Нічого не зміниться, доки ви не натиснете кнопку.
setSame: Уже так і налаштовано.
setUnclear: Я не зрозумів, що змінити, тому нічого не змінено.
needPasscode: Застосунок стане менш захищеним, тому потрібен ваш код доступу.
setDone: Готово.
undo: Скасувати
undone: Повернуто як було.
undoLost: Пізніше це знову змінили, тому я залишив усе як є.
change: Змінити
on: Увімк.
off: Вимк.
ownScreen: Це ви робите самі на окремому екрані. Я лише відкриваю його.
openScreen: Відкрити: {screen}
editAsk: Я можу змінити «{name}».
editWhich: Який запис ви хочете змінити? Натисніть на нього.
editOpen: Я не зрозумів нове значення. Форма відкриється зі збереженими даними.
noDelete: Нічого не видалено. Я видаляю по одному запису, коли ви вводите його повну назву.
delAsk: Видалити «{name}»? Запис видалиться повністю, разом із фото. Скасувати можна лише до закриття цього чату.
delWhich: Який запис видалити? Торкніться його. Поки нічого не видалено.
delDone: Запис «{name}» видалено.
delButton: Видалити запис
canChange: Я також можу змінити запис або налаштування, наприклад тему. Я завжди спершу питаю.
xTheme: Виберіть світлі або темні кольори застосунку.
xColor: Виберіть колір кнопок і значків.
xText: Робить текст у застосунку меншим або більшим.
xScreen: Забороняє знімки екрана й приховує застосунок у списку нещодавніх.
xLock: Блокує застосунок, якщо його не торкатися вибраний час. Під час виходу він блокується завжди.
xClip: Видаляє скопійоване значення з буфера обміну через вибраний час.
xFinger: Відкриває сховище за відбитком пальця або обличчям замість коду доступу.
xAutofill: Підставляє збережені логіни в інших застосунках і на сайтах.
words.edit: зміни,змінити,змініть,поміняй,поміняти,онови,оновити,редагувати
words.delete: видали,видалити,видаліть,зітри
words.turnOn: увімкни,увімкнути,увімкніть,ввімкни
words.turnOff: вимкни,вимкнути,вимкніть
words.bigger: більший,більше,збільш,збільшити,збільште
words.smaller: менший,менше,зменш,зменшити,зменште
words.dark: темна тема,темну тему,темний режим,нічний режим
words.light: світла тема,світлу тему,світлий режим
words.theme: тема,тему,оформлення
words.color: колір
words.textSize: розмір тексту,розмір шрифту,шрифт,текст
words.screenshot: знімки екрана,скріншоти,скріншот
words.autoLock: автоблокування,час блокування
words.clipboard: буфер обміну
words.finger: відбиток,відбиток пальця,розпізнавання обличчя
words.passcode: код доступу
words.language: мова,мову
words.autofill: автозаповнення
words.negation: не,ні,без,ніколи
words.seconds: секунд,секунди,секунду,сек
words.also: зроби,зробити,зробіть,постав,встанови,режим,налаштування,застосунок,через,на,в,у
''',
  r'''
code: bg
name: Български
askHealth: Колко сигурен е моят трезор?
askWeak: Покажи слабите пароли
askReused: Покажи повтарящите се пароли
askExpiring: Какво изтича скоро?
askBackup: Актуално ли е моето резервно копие?
askStrong: Как да направя силна парола?
askPrivacy: Остават ли данните ми лични?
askFind: Намери {name}
found: Ето {name}. Докоснете окото, за да видите скрита стойност.
foundMany: Намерени записи: {n}.
foundTop: Намерени записи: {n}. Ето най-близките {k}. Въведете повече от името.
notFound: Не намерих запис с име „{name}“. Проверете правописа или въведете част от името.
findHelp: Въведете името на запис, например „Gmail“, и ще го намеря.
help: Мога да намеря запис по име, да добавя нов и да проверя колко сигурен е трезорът. Въведете име или например „Добави Netflix, потребителско име asha“.
count: Записи: {n}. Запазени пароли: {p}.
strong: Използвайте поне 14 знака с букви, цифри и символи и различна парола за всеки акаунт. Избягвайте имена, рождени дни и телефонни номера. Генераторът ще създаде парола вместо вас.
privacy: Работя без интернет. Чета записите ви на този телефон, за да отговоря, а CodeLock не запазва и не изпраща въпросите ви или моите отговори. Чатът се изтрива, когато го затворите. Резервните копия напускат телефона само когато вие ги стартирате.
forgot: CodeLock не може да възстанови забравен код, затова го пазете на сигурно място. Ако знаете текущия, можете да го смените в Настройки.
lock: В Настройки можете да смените кода, да включите отключване с пръстов отпечатък или лице, да забраните екранни снимки и да изберете колко бързо се заключва приложението.
score: Оценката ви за сигурност е {n} от 100.
noPasswords: Още няма запазени пароли за проверка.
issues: Слаби пароли: {w}. Повтарящи се пароли: {d}.
allGood: Паролите ви са силни и всички са различни.
nothingToDo: Няма нужда да правите нищо.
toImprove: За да я подобрите:
turnOnBiometrics: Включете отключване с пръстов отпечатък или лице
turnOnScreenSecurity: Включете Screen Security
replacePasswords: Сменете слабите и повтарящите се пароли
makeBackup: Направете ново резервно копие
noWeak: Добра новина: нямате слаби пароли.
noReused: Добра новина: всичките ви пароли са различни.
weak: Тези пароли се отгатват лесно. Отворете една и я сменете, първо в сайта, после тук.
reused: Тези записи имат една и съща парола. Ако една изтече, и другите са в риск. Дайте на всеки своя.
noExpiring: Нищо не изтича през следващите {n} дни.
attention: Тези изискват внимание:
noBackup: Още не сте направили резервно копие. Ако телефонът се изгуби, губите и записите.
oldBackup: Дни от последното резервно копие: {n}. Направете ново, за да включите последните промени.
freshBackup: Да, резервното ви копие е актуално. Дни от последното: {n}.
noTwoFactor: Нямате запазени 2FA кодове. Добавете поле „2FA Secret“ към запис и кодът ще се появи в CodeLock.
twoFactor: Тези записи имат 2FA код. Отворете един, за да го видите.
canAdd: Мога да добавя това към {type}.
newType: {type} е нов тип. „{button}“ го добавя и той остава дори ако откажете.
chooseType: Изберете типа на записа.
filled: Попълнено: {fields}.
unclearSecret: Не разбрах къде започва или свършва паролата или кодът, затова оставих полето празно. Въведете го сами.
nameWarning: Дума в името прилича на парола. Името не се шифрова, затова махнете думата, ако е парола.
noField: Този тип няма поле за паролата или кода, затова го пропуснах.
checkFirst: Нищо не се запазва, докато не проверите и не докоснете Save.
checkAndSave: Провери и запази
chooseTheType: Избери тип
chooseAnother: Избери друг тип
add: Добави {name}
saved: Запазено в трезора ви.
cleared: Не е запазено. CodeLock се заключи, затова това беше изчистено.
openBackup: Отвори резервното копие
openGenerator: Отвори генератора на пароли
openSettings: Отвори Настройки
closest: Най-близко съвпадение: {name}.
words.filler: моят,моя,моята,моето,моите,ми,мен,аз,от,за,в,във,на,с,и,или,е,са,какво,кой,коя,кои,къде,кога,как,да,покажи,намери,търси,дай,кажи,отвори,искам,трябва,моля,всички,това,ли,запис,записи,акаунт,скоро,остават
words.add: добави,добавете,запази,запиши
words.user: потребителско име,потребител,имейл
words.password: парола,пароли,паролата,паролите,парол*
words.pin: пин,пина,пинът
words.forgot: забравих,забравен,забравена,възстанови
words.reused: повтарящите,повтарящи,еднакви,еднаква
words.weak: слаби,слабите,слаба,лоши
words.expiring: изтича,изтичат,срок,поднови
words.backup: резервно,копие
words.strong: силна,сигурна,направя,създай,създам,генератор,нова,съвет,съвети
words.privacy: лични,поверителност,данни,данните,интернет,сървър,доверя,офлайн
words.health: сигурен,сигурно,сигурност,защитен,оценка,риск,хакнат,провери
words.count: колко са,брой,общо
words.lock: заключване,отпечатък,лице,снимка,код
words.hello: здравей,здравейте,помощ,благодаря
setAsk: Мога да променя това. Нищо не се променя, докато не докоснете бутона.
setSame: Вече е настроено така.
setUnclear: Не разбрах какво да променя, затова нищо не е променено.
needPasscode: Това прави приложението по-малко защитено, затова е нужен вашият код за достъп.
setDone: Готово.
undo: Отмяна
undone: Върнато както беше.
undoLost: По-късно е променено отново, затова го оставих както е.
change: Промяна
on: Вкл.
off: Изкл.
ownScreen: Това правите сами на отделния екран. Аз само го отварям.
openScreen: Отваряне на {screen}
editAsk: Мога да променя „{name}“.
editWhich: Кой запис искате да промените? Докоснете го.
editOpen: Не разбрах новата стойност. Формулярът се отваря със запазените стойности.
noDelete: Нищо не е изтрито. Изтривам по един запис, когато напишете пълното му име.
delAsk: Да се изтрие ли „{name}“? Целият запис ще се изтрие заедно със снимките. Можете да отмените само докато не затворите този чат.
delWhich: Кой запис искате да изтриете? Докоснете го. Още нищо не е изтрито.
delDone: Записът „{name}“ е изтрит.
delButton: Изтриване на записа
canChange: Мога също да променя запис или настройка, например темата. Винаги първо питам.
xTheme: Изберете светли или тъмни цветове за приложението.
xColor: Изберете цвета на бутоните и иконите.
xText: Прави текста в приложението по-малък или по-голям.
xScreen: Блокира екранните снимки и скрива приложението в списъка със скорошни приложения.
xLock: Заключва приложението, ако не го докосвате за избраното време. Винаги се заключва при излизане.
xClip: Изчиства копирана стойност от клипборда след избраното време.
xFinger: Отваря трезора с пръстов отпечатък или лице вместо с кода за достъп.
xAutofill: Попълва запазените ви данни за вход в други приложения и сайтове.
words.edit: промени,променете,смени,сменете,редактирай,обнови
words.delete: изтрий,изтрийте,премахни
words.turnOn: включи,включете
words.turnOff: изключи,изключете
words.bigger: по-голям,по голям,увеличи,увеличете
words.smaller: по-малък,по малък,намали,намалете
words.dark: тъмна тема,тъмен режим,тъмната тема,нощен режим
words.light: светла тема,светъл режим,светлата тема
words.theme: тема,темата,облик
words.color: цвят,цвета
words.textSize: размер на текста,размер на шрифта,текст,текста,шрифт
words.screenshot: екранни снимки,екранна снимка,скрийншот
words.autoLock: автоматично заключване,време за заключване
words.clipboard: клипборд
words.finger: пръстов отпечатък,отпечатък,разпознаване на лице
words.passcode: код за достъп
words.language: език,езика
words.autofill: автоматично попълване
words.negation: не,без,никога,недей
words.seconds: секунди,секунда,сек
words.also: направи,направете,сложи,режим,настройка,настройки,приложение,приложението,след,на
''',
  r'''
code: sr
name: Српски
askHealth: Колико је мој сеф безбедан?
askWeak: Прикажи слабе лозинке
askReused: Прикажи поновљене лозинке
askExpiring: Шта ускоро истиче?
askBackup: Да ли је моја резервна копија ажурна?
askStrong: Како да направим јаку лозинку?
askPrivacy: Да ли моји подаци остају приватни?
askFind: Пронађи {name}
found: Ево {name}. Додирните око да видите скривену вредност.
foundMany: Пронађени записи: {n}.
foundTop: Пронађени записи: {n}. Ово је {k} најближих. Унесите више од назива.
notFound: Нисам нашао запис „{name}“. Проверите правопис или унесите део назива.
findHelp: Унесите назив записа, на пример „Gmail“, и пронаћи ћу га.
help: Могу да пронађем запис по називу, додам нови и проверим колико је сеф безбедан. Унесите назив или нешто као „Додај Netflix, корисничко име asha“.
count: Записи: {n}. Сачуване лозинке: {p}.
strong: Користите најмање 14 знакова са словима, бројевима и симболима и другу лозинку за сваки налог. Избегавајте имена, рођендане и бројеве телефона. Генератор ће направити једну за вас.
privacy: Радим без интернета. Читам ваше записе на овом телефону да бих одговорио, а CodeLock не чува и не шаље ваша питања ни моје одговоре. Ово ћаскање се брише кад га затворите. Резервне копије напуштају телефон само кад их ви покренете.
forgot: CodeLock не може да врати заборављену шифру, зато је чувајте на сигурном. Ако знате тренутну, можете је променити у Подешавањима.
lock: У Подешавањима можете променити шифру, укључити откључавање отиском или лицем, забранити снимке екрана и изабрати колико се брзо апликација закључава.
score: Ваша оцена безбедности је {n} од 100.
noPasswords: Још нема сачуваних лозинки за проверу.
issues: Слабе лозинке: {w}. Поновљене лозинке: {d}.
allGood: Ваше лозинке су јаке и све различите.
nothingToDo: Не морате ништа да радите.
toImprove: Да је поправите:
turnOnBiometrics: Укључите откључавање отиском или лицем
turnOnScreenSecurity: Укључите Screen Security
replacePasswords: Замените слабе и поновљене лозинке
makeBackup: Направите нову резервну копију
noWeak: Добра вест: ниједна лозинка није слаба.
noReused: Добра вест: све лозинке су различите.
weak: Ове лозинке је лако погодити. Отворите једну и промените је, прво на сајту, па овде.
reused: Ови записи имају исту лозинку. Ако једна процури, и остале су у опасности. Дајте сваком своју.
noExpiring: Ништа не истиче у наредних {n} дана.
attention: Ово тражи пажњу:
noBackup: Још нисте направили резервну копију. Ако изгубите телефон, губите и записе.
oldBackup: Дана од последње резервне копије: {n}. Направите нову да обухвати последње измене.
freshBackup: Да, резервна копија је ажурна. Дана од последње: {n}.
noTwoFactor: Немате сачуване 2FA кодове. Додајте поље „2FA Secret“ у запис и код ће се појавити у CodeLock-у.
twoFactor: Ови записи имају 2FA код. Отворите један да га видите.
canAdd: Могу ово да додам у {type}.
newType: {type} је нова врста. „{button}“ је додаје, и остаје чак и ако откажете.
chooseType: Изаберите врсту записа.
filled: Попуњено: {fields}.
unclearSecret: Нисам могао да утврдим где лозинка или код почиње или се завршава, па сам оставио празно. Унесите сами.
nameWarning: Реч у називу личи на лозинку. Назив није шифрован, па је уклоните ако јесте лозинка.
noField: Ова врста нема поље за лозинку или код, па сам то изоставио.
checkFirst: Ништа се не чува док не проверите и додирнете Save.
checkAndSave: Провери и сачувај
chooseTheType: Изабери врсту
chooseAnother: Изабери другу врсту
add: Додај {name}
saved: Сачувано у вашем сефу.
cleared: Није сачувано. CodeLock се закључао, па је ово обрисано.
openBackup: Отвори резервну копију
openGenerator: Отвори генератор лозинки
openSettings: Отвори Подешавања
closest: Најближе поклапање: {name}.
words.filler: мој,моја,моје,моји,ми,ја,од,за,у,на,са,и,или,је,су,шта,који,која,где,када,како,да,ли,прикажи,покажи,пронађи,нађи,дај,реци,отвори,желим,треба,молим,све,ово,запис,записи,налог,ускоро,остају
words.add: додај,сачувај
words.user: корисничко име,корисник,имејл
words.password: лозинка,лозинке,лозинку,лозинки,шифра,шифре,шифру,лозинк*,шифр*
words.pin: пин,пином
words.forgot: заборавио,заборавила,заборављена
words.reused: поновљене,исте,иста,исту
words.weak: слабе,слаба,лоше
words.expiring: истиче,истичу,рок,обнови
words.backup: резервна,резервну,копија,копију
words.strong: јаку,јака,направим,направи,генератор,нова,савет,савети
words.privacy: приватни,приватност,подаци,податке,интернет,сервер,веровати
words.health: безбедан,безбедно,безбедност,сигуран,оцена,ризик,хакован,провери
words.count: колико имам,број,укупно
words.lock: закључавање,отисак,лице,снимак,код
words.hello: здраво,помоћ,хвала
setAsk: Могу ово да променим. Ништа се не мења док не додирнете дугме.
setSame: Већ је тако подешено.
setUnclear: Нисам разумео шта треба променити, па ништа није промењено.
needPasscode: Апликација тиме постаје мање заштићена, па је потребан ваш приступни код.
setDone: Готово.
undo: Опозови
undone: Враћено како је било.
undoLost: Касније је поново промењено, па сам оставио како јесте.
change: Промени
on: Укључено
off: Искључено
ownScreen: Ово радите сами на посебном екрану. Ја га само отварам.
openScreen: Отвори {screen}
editAsk: Могу да променим „{name}“.
editWhich: Који запис желите да промените? Додирните га.
editOpen: Нисам разумео нову вредност. Образац се отвара са сачуваним вредностима.
noDelete: Ништа није обрисано. Бришем један по један запис, када упишете његово пуно име.
delAsk: Обрисати „{name}“? Цео запис се брише заједно са сликама. Можете да опозовете само док не затворите ово ћаскање.
delWhich: Који запис желите да обришете? Додирните га. Још ништа није обрисано.
delDone: Запис „{name}“ је обрисан.
delButton: Обриши запис
canChange: Могу и да променим запис или подешавање, на пример тему. Увек прво питам.
xTheme: Изаберите светле или тамне боје апликације.
xColor: Изаберите боју дугмади и икона.
xText: Смањује или повећава текст у апликацији.
xScreen: Спречава снимке екрана и скрива апликацију на списку недавних.
xLock: Закључава апликацију ако је не додирујете изабрано време. Увек се закључава кад изађете.
xClip: Брише копирану вредност из привремене меморије после изабраног времена.
xFinger: Отвара сеф отиском прста или лицем уместо приступног кода.
xAutofill: Попуњава сачуване пријаве у другим апликацијама и на сајтовима.
words.edit: промени,измени,уреди,ажурирај
words.delete: обриши,избриши,уклони
words.turnOn: укључи,упали
words.turnOff: искључи,угаси
words.bigger: већи,веће,повећај
words.smaller: мањи,мање,смањи
words.dark: тамна тема,тамну тему,тамни режим,ноћни режим
words.light: светла тема,светлу тему,светли режим
words.theme: тема,тему,изглед
words.color: боја,боју
words.textSize: величина текста,величину текста,величина слова,текст,слова,фонт
words.screenshot: снимак екрана,снимци екрана,снимке екрана
words.autoLock: аутоматско закључавање,време закључавања
words.clipboard: привремена меморија,клипборд
words.finger: отисак прста,отисак,препознавање лица
words.passcode: приступни код
words.language: језик
words.autofill: аутоматско попуњавање
words.negation: не,немој,без,никад
words.seconds: секунди,секунде,секунда,сек
words.also: стави,постави,учини,режим,подешавање,подешавања,апликација,апликацију,после,на
''',
  r'''
code: pl
name: Polski
askHealth: Jak bezpieczny jest mój sejf?
askWeak: Pokaż słabe hasła
askReused: Pokaż powtórzone hasła
askExpiring: Co wkrótce wygasa?
askBackup: Czy moja kopia zapasowa jest aktualna?
askStrong: Jak utworzyć silne hasło?
askPrivacy: Czy moje dane są prywatne?
askFind: Znajdź {name}
found: Oto {name}. Dotknij oka, aby zobaczyć ukrytą wartość.
foundMany: Znalezione wpisy: {n}.
foundTop: Znalezione wpisy: {n}. Oto {k} najbliższych. Wpisz więcej z nazwy.
notFound: Nie znalazłem wpisu o nazwie „{name}”. Sprawdź pisownię lub wpisz część nazwy.
findHelp: Wpisz nazwę wpisu, na przykład „Gmail”, a go znajdę.
help: Mogę znaleźć wpis po nazwie, dodać nowy i sprawdzić, jak bezpieczny jest twój sejf. Wpisz nazwę albo na przykład „Dodaj Netflix, nazwa użytkownika asha”.
count: Wpisy: {n}. Zapisane hasła: {p}.
strong: Użyj co najmniej 14 znaków z literami, cyframi i symbolami oraz innego hasła do każdego konta. Unikaj imion, urodzin i numerów telefonu. Generator utworzy hasło za ciebie.
privacy: Działam bez internetu. Aby odpowiedzieć, czytam twoje wpisy na tym telefonie, a CodeLock nie zapisuje ani nie wysyła twoich pytań i moich odpowiedzi. Ten czat znika po zamknięciu. Kopie zapasowe opuszczają telefon tylko wtedy, gdy sam je uruchomisz.
forgot: CodeLock nie może odzyskać zapomnianego kodu, więc trzymaj go w bezpiecznym miejscu. Jeśli znasz obecny, możesz go zmienić w Ustawieniach.
lock: W Ustawieniach możesz zmienić kod, włączyć odblokowanie odciskiem palca lub twarzą, zablokować zrzuty ekranu i wybrać, jak szybko aplikacja się blokuje.
score: Twój wynik bezpieczeństwa to {n} na 100.
noPasswords: Nie ma jeszcze zapisanych haseł do sprawdzenia.
issues: Słabe hasła: {w}. Powtórzone hasła: {d}.
allGood: Twoje hasła są silne i wszystkie różne.
nothingToDo: Nic nie musisz robić.
toImprove: Aby go poprawić:
turnOnBiometrics: Włącz odblokowanie odciskiem palca lub twarzą
turnOnScreenSecurity: Włącz Screen Security
replacePasswords: Zmień słabe i powtórzone hasła
makeBackup: Zrób nową kopię zapasową
noWeak: Dobra wiadomość: żadne z twoich haseł nie jest słabe.
noReused: Dobra wiadomość: wszystkie hasła są różne.
weak: Te hasła łatwo odgadnąć. Otwórz jedno i zmień je, najpierw na stronie, potem tutaj.
reused: Te wpisy mają to samo hasło. Jeśli jedno wycieknie, reszta też jest zagrożona. Nadaj każdemu własne.
noExpiring: Nic nie wygasa w ciągu najbliższych {n} dni.
attention: To wymaga uwagi:
noBackup: Nie masz jeszcze kopii zapasowej. Jeśli zgubisz telefon, stracisz też wpisy.
oldBackup: Dni od ostatniej kopii zapasowej: {n}. Zrób nową, aby objęła ostatnie zmiany.
freshBackup: Tak, kopia zapasowa jest aktualna. Dni od ostatniej: {n}.
noTwoFactor: Nie masz zapisanych kodów 2FA. Dodaj do wpisu pole „2FA Secret”, a kod pojawi się w CodeLock.
twoFactor: Te wpisy mają kod 2FA. Otwórz jeden, aby go zobaczyć.
canAdd: Mogę dodać to do: {type}.
newType: {type} to nowy typ. „{button}” go doda i zostanie on, nawet jeśli anulujesz.
chooseType: Wybierz typ wpisu.
filled: Wypełniono: {fields}.
unclearSecret: Nie wiem, gdzie zaczyna się lub kończy hasło albo kod, więc pole jest puste. Wpisz je samodzielnie.
nameWarning: Słowo w nazwie wygląda jak hasło. Nazwa nie jest szyfrowana, więc usuń to słowo, jeśli nim jest.
noField: Ten typ nie ma pola na hasło ani kod, więc je pominąłem.
checkFirst: Nic się nie zapisze, dopóki nie sprawdzisz i nie dotkniesz Save.
checkAndSave: Sprawdź i zapisz
chooseTheType: Wybierz typ
chooseAnother: Wybierz inny typ
add: Dodaj {name}
saved: Zapisano w twoim sejfie.
cleared: Nie zapisano. CodeLock się zablokował, więc to usunięto.
openBackup: Otwórz kopię zapasową
openGenerator: Otwórz generator haseł
openSettings: Otwórz Ustawienia
closest: Najbliższe dopasowanie: {name}.
words.filler: mój,moja,moje,mi,mnie,ja,od,do,dla,w,z,na,i,lub,jest,są,co,jaki,jakie,który,które,gdzie,kiedy,jak,czy,pokaż,znajdź,szukaj,daj,powiedz,otwórz,chcę,potrzebuję,proszę,wszystkie,to,mam,wpis,wpisy,konto,konta,wkrótce,sejf
words.add: dodaj,zapisz
words.user: nazwa użytkownika,użytkownik,login,adres e-mail
words.password: hasło,hasła,haseł,haslo,hasla,hasłem,hasłu,haśle,hasłami,hasłach,hasłom,hasłowi
words.pin: pin,pinem,pinu
words.forgot: zapomniałem,zapomniałam,zapomniane,odzyskać
words.reused: powtórzone,powtarzające,takie same,duplikaty
words.weak: słabe,słabych,słabe,złe,slabe
words.expiring: wygasa,wygasają,termin,ważność,odnowić
words.backup: kopia,kopię,kopii,zapasowa,zapasową,backup
words.strong: silne,mocne,utworzyć,utwórz,stworzyć,generator,nowe,porada,porady
words.privacy: prywatne,prywatność,dane,internet,internetu,serwer,zaufać,offline
words.health: bezpieczny,bezpieczne,bezpieczeństwo,wynik,ryzyko,zhakowane,sprawdź
words.count: ile,liczba,razem
words.lock: blokada,blokadę,odcisk,twarz,zrzut,kod
words.hello: cześć,hej,witaj,pomoc,pomóż,dziękuję
setAsk: Mogę to zmienić. Nic się nie zmieni, dopóki nie dotkniesz przycisku.
setSame: Już tak jest ustawione.
setUnclear: Nie wiem, co zmienić, więc nic nie zostało zmienione.
needPasscode: Aplikacja będzie słabiej chroniona, dlatego potrzebny jest Twój kod dostępu.
setDone: Gotowe.
undo: Cofnij
undone: Przywrócono poprzedni stan.
undoLost: Później znów to zmieniono, więc zostawiam tak, jak jest.
change: Zmień
on: Wł.
off: Wył.
ownScreen: To robisz samodzielnie na osobnym ekranie. Ja go tylko otwieram.
openScreen: Otwórz {screen}
editAsk: Mogę zmienić „{name}”.
editWhich: Który wpis chcesz zmienić? Dotknij go.
editOpen: Nie rozumiem nowej wartości. Formularz otworzy się z zapisanymi wartościami.
noDelete: Nic nie zostało usunięte. Usuwam po jednym wpisie, gdy wpiszesz jego pełną nazwę.
delAsk: Usunąć {name}? Zniknie cały wpis razem ze zdjęciami. Możesz to cofnąć tylko do zamknięcia tego czatu.
delWhich: Który wpis chcesz usunąć? Dotknij go. Nic jeszcze nie zostało usunięte.
delDone: Usunięto: {name}.
delButton: Usuń wpis
canChange: Mogę też zmienić wpis lub ustawienie, na przykład motyw. Zawsze najpierw pytam.
xTheme: Wybierz jasne lub ciemne kolory aplikacji.
xColor: Wybierz kolor przycisków i ikon.
xText: Zmniejsza lub powiększa tekst w aplikacji.
xScreen: Blokuje zrzuty ekranu i ukrywa aplikację na liście ostatnich aplikacji.
xLock: Blokuje aplikację, gdy nie jest dotykana przez wybrany czas. Zawsze blokuje się po wyjściu.
xClip: Usuwa skopiowaną wartość ze schowka po wybranym czasie.
xFinger: Otwiera sejf odciskiem palca lub twarzą zamiast kodu dostępu.
xAutofill: Wypełnia zapisane loginy w innych aplikacjach i na stronach.
words.edit: zmień,zmienić,edytuj,edytować,zaktualizuj
words.delete: usuń,usunąć,skasuj
words.turnOn: włącz,włączyć
words.turnOff: wyłącz,wyłączyć
words.bigger: większy,większe,powiększ,zwiększ
words.smaller: mniejszy,mniejsze,zmniejsz,pomniejsz
words.dark: tryb ciemny,ciemny motyw,ciemny tryb,ciemny,tryb nocny
words.light: tryb jasny,jasny motyw,jasny tryb,jasny
words.theme: motyw,wygląd
words.color: kolor
words.textSize: rozmiar tekstu,wielkość tekstu,rozmiar czcionki,tekst,czcionka,czcionkę,litery
words.screenshot: zrzut ekranu,zrzuty ekranu,screenshot
words.autoLock: automatyczna blokada,automatyczną blokadę,autoblokada,czas blokady
words.clipboard: schowek
words.finger: odcisk palca,rozpoznawanie twarzy,biometria
words.passcode: kod dostępu
words.language: język
words.autofill: autouzupełnianie
words.negation: nie,bez,nigdy
words.seconds: sekund,sekundy,sekunda,sek
words.also: zrób,ustaw,na,tryb,ustawienie,ustawienia,aplikacja,aplikację,po
''',
  r'''
code: cs
name: Čeština
askHealth: Jak bezpečný je můj trezor?
askWeak: Ukázat slabá hesla
askReused: Ukázat opakovaná hesla
askExpiring: Čemu brzy končí platnost?
askBackup: Je moje záloha aktuální?
askStrong: Jak vytvořit silné heslo?
askPrivacy: Zůstávají moje data soukromá?
askFind: Najít {name}
found: Tady je {name}. Klepnutím na oko zobrazíte skrytou hodnotu.
foundMany: Nalezené záznamy: {n}.
foundTop: Nalezené záznamy: {n}. Tady je {k} nejbližších. Napište z názvu víc.
notFound: Záznam „{name}“ jsem nenašel. Zkontrolujte pravopis nebo napište část názvu.
findHelp: Napište název záznamu, například „Gmail“, a já ho najdu.
help: Umím najít záznam podle názvu, přidat nový a zkontrolovat, jak bezpečný je váš trezor. Napište název nebo třeba „Přidej Netflix, uživatelské jméno asha“.
count: Záznamy: {n}. Uložená hesla: {p}.
strong: Použijte aspoň 14 znaků s písmeny, číslicemi a symboly a jiné heslo pro každý účet. Vyhněte se jménům, narozeninám a telefonním číslům. Generátor heslo vytvoří za vás.
privacy: Funguji bez internetu. Abych odpověděl, čtu vaše záznamy v tomto telefonu a CodeLock neukládá ani neposílá vaše dotazy ani mé odpovědi. Chat se po zavření smaže. Zálohy opouštějí telefon, jen když je sami spustíte.
forgot: CodeLock neumí obnovit zapomenutý kód, proto ho mějte na bezpečném místě. Pokud znáte současný, můžete ho změnit v Nastavení.
lock: V Nastavení můžete změnit kód, zapnout odemykání otiskem prstu nebo obličejem, zakázat snímky obrazovky a zvolit, jak rychle se aplikace zamkne.
score: Vaše skóre zabezpečení je {n} ze 100.
noPasswords: Zatím nejsou uložená žádná hesla ke kontrole.
issues: Slabá hesla: {w}. Opakovaná hesla: {d}.
allGood: Vaše hesla jsou silná a každé je jiné.
nothingToDo: Nemusíte nic dělat.
toImprove: Jak ho zlepšit:
turnOnBiometrics: Zapněte odemykání otiskem prstu nebo obličejem
turnOnScreenSecurity: Zapněte Screen Security
replacePasswords: Vyměňte slabá a opakovaná hesla
makeBackup: Udělejte novou zálohu
noWeak: Dobrá zpráva: žádné heslo není slabé.
noReused: Dobrá zpráva: každé heslo je jiné.
weak: Tato hesla se dají snadno uhodnout. Otevřete jedno a změňte ho, nejdřív na webu a pak tady.
reused: Tyto záznamy mají stejné heslo. Když jedno unikne, ohrožená jsou i ostatní. Dejte každému vlastní.
noExpiring: V příštích {n} dnech ničemu nekončí platnost.
attention: Tady je potřeba něco udělat:
noBackup: Zatím nemáte zálohu. Když telefon ztratíte, přijdete i o záznamy.
oldBackup: Dní od poslední zálohy: {n}. Udělejte novou, aby obsahovala poslední změny.
freshBackup: Ano, záloha je aktuální. Dní od poslední: {n}.
noTwoFactor: Nemáte uložené žádné kódy 2FA. Přidejte do záznamu pole „2FA Secret“ a kód se objeví v CodeLocku.
twoFactor: Tyto záznamy mají kód 2FA. Otevřete jeden a uvidíte ho.
canAdd: Můžu to přidat do {type}.
newType: {type} je nový typ. „{button}“ ho přidá a zůstane, i když akci zrušíte.
chooseType: Vyberte typ záznamu.
filled: Vyplněno: {fields}.
unclearSecret: Nepoznal jsem, kde heslo nebo kód začíná či končí, proto je pole prázdné. Napište ho sami.
nameWarning: Slovo v názvu vypadá jako heslo. Název není šifrovaný, takže slovo odstraňte, pokud to heslo je.
noField: Tento typ nemá pole pro heslo nebo kód, proto jsem ho vynechal.
checkFirst: Nic se neuloží, dokud to nezkontrolujete a neklepnete na Save.
checkAndSave: Zkontrolovat a uložit
chooseTheType: Vybrat typ
chooseAnother: Vybrat jiný typ
add: Přidat {name}
saved: Uloženo do vašeho trezoru.
cleared: Neuloženo. CodeLock se zamkl, proto se to smazalo.
openBackup: Otevřít zálohu
openGenerator: Otevřít generátor hesel
openSettings: Otevřít Nastavení
closest: Nejbližší shoda: {name}.
words.filler: můj,moje,moji,mi,mně,já,od,do,pro,v,z,na,a,nebo,je,jsou,co,jaký,jaké,který,které,kde,kdy,jak,ukaž,ukázat,zobraz,najdi,najít,hledej,dej,řekni,otevři,chci,potřebuji,prosím,všechna,všechny,to,mám,záznam,záznamy,účet,účtu,brzy,zůstávají,čemu,trezor
words.add: přidej,přidat,ulož,uložit
words.user: uživatelské jméno,uživatel,přihlašovací jméno
words.password: heslo,hesla,hesel,heslem,heslu,hesle,heslům,hesly,heslech
words.pin: pin,pinem,pinu
words.forgot: zapomněl,zapomněla,zapomenutý,obnovit
words.reused: opakovaná,stejná,stejné,duplicitní
words.weak: slabá,slabé,špatná
words.expiring: končí,vyprší,platnost,platnosti,obnova
words.backup: záloha,zálohu,zálohy,zálohovat
words.strong: silné,vytvořit,vytvoř,generátor,nové,tip,tipy
words.privacy: soukromá,soukromí,data,internet,internetu,server,důvěřovat,offline
words.health: bezpečný,bezpečné,bezpečnost,zabezpečení,skóre,riziko,hacknuté,zkontroluj
words.count: kolik,počet,celkem
words.lock: zámek,zamknout,otisk,obličej,snímek,kód
words.hello: ahoj,pomoc,děkuji,díky
setAsk: Mohu to změnit. Nic se nezmění, dokud neklepnete na tlačítko.
setSame: Už je to tak nastavené.
setUnclear: Nerozuměl jsem, co změnit, takže se nic nezměnilo.
needPasscode: Aplikace tím bude méně chráněná, proto je potřeba váš přístupový kód.
setDone: Hotovo.
undo: Zpět
undone: Vráceno do původního stavu.
undoLost: Později se to znovu změnilo, takže jsem to nechal tak, jak to je.
change: Změnit
on: Zapnuto
off: Vypnuto
ownScreen: To uděláte sami na příslušné obrazovce. Já ji jen otevřu.
openScreen: Otevřít {screen}
editAsk: Mohu změnit záznam {name}.
editWhich: Který záznam chcete změnit? Klepněte na něj.
editOpen: Nerozuměl jsem nové hodnotě. Formulář se otevře s uloženými hodnotami.
noDelete: Nic nebylo smazáno. Mažu vždy jen jeden záznam, když napíšete jeho celý název.
delAsk: Smazat {name}? Smaže se celý záznam i s fotkami. Vrátit to lze jen do zavření tohoto chatu.
delWhich: Který záznam chcete smazat? Klepněte na něj. Zatím nebylo nic smazáno.
delDone: Smazáno: {name}.
delButton: Smazat záznam
canChange: Mohu také změnit záznam nebo nastavení, třeba motiv. Vždy se nejdřív zeptám.
xTheme: Vyberte světlé nebo tmavé barvy aplikace.
xColor: Vyberte barvu tlačítek a ikon.
xText: Zmenší nebo zvětší text v aplikaci.
xScreen: Blokuje snímky obrazovky a skrývá aplikaci v seznamu posledních aplikací.
xLock: Zamkne aplikaci, když se jí po zvolenou dobu nedotknete. Při odchodu se zamkne vždy.
xClip: Po zvolené době smaže zkopírovanou hodnotu ze schránky.
xFinger: Otevře trezor otiskem prstu nebo obličejem místo přístupového kódu.
xAutofill: Vyplní vaše uložené přihlašovací údaje v jiných aplikacích a na webech.
words.edit: změň,změnit,změňte,uprav,upravit,aktualizuj
words.delete: smaž,smazat,odstraň,odstranit
words.turnOn: zapni,zapnout,zapněte
words.turnOff: vypni,vypnout,vypněte
words.bigger: větší,zvětši,zvětšit
words.smaller: menší,zmenši,zmenšit
words.dark: tmavý režim,tmavý motiv,tmavý,noční režim
words.light: světlý režim,světlý motiv,světlý
words.theme: motiv,vzhled
words.color: barva,barvu
words.textSize: velikost textu,velikost písma,text,písmo
words.screenshot: snímek obrazovky,snímky obrazovky,screenshot
words.autoLock: automatické zamykání,automatický zámek,doba zamčení
words.clipboard: schránka
words.finger: otisk prstu,rozpoznání obličeje,biometrie
words.passcode: přístupový kód
words.language: jazyk
words.autofill: automatické vyplňování
words.negation: ne,není,bez,nikdy
words.seconds: sekund,sekundy,sekunda,sek
words.also: udělej,nastav,nastavit,na,režim,nastavení,aplikace,aplikaci,po
''',
  r'''
code: sk
name: Slovenčina
askHealth: Ako bezpečný je môj trezor?
askWeak: Ukázať slabé heslá
askReused: Ukázať opakované heslá
askExpiring: Čomu čoskoro končí platnosť?
askBackup: Je moja záloha aktuálna?
askStrong: Ako vytvoriť silné heslo?
askPrivacy: Ostávajú moje údaje súkromné?
askFind: Nájsť {name}
found: Tu je {name}. Ťuknutím na oko zobrazíte skrytú hodnotu.
foundMany: Nájdené záznamy: {n}.
foundTop: Nájdené záznamy: {n}. Tu je {k} najbližších. Napíšte z názvu viac.
notFound: Záznam „{name}“ som nenašiel. Skontrolujte pravopis alebo napíšte časť názvu.
findHelp: Napíšte názov záznamu, napríklad „Gmail“, a ja ho nájdem.
help: Viem nájsť záznam podľa názvu, pridať nový a skontrolovať, ako bezpečný je váš trezor. Napíšte názov alebo napríklad „Pridaj Netflix, používateľské meno asha“.
count: Záznamy: {n}. Uložené heslá: {p}.
strong: Použite aspoň 14 znakov s písmenami, číslicami a symbolmi a iné heslo pre každý účet. Vyhnite sa menám, narodeninám a telefónnym číslam. Generátor heslo vytvorí za vás.
privacy: Fungujem bez internetu. Aby som odpovedal, čítam vaše záznamy v tomto telefóne a CodeLock neukladá ani neposiela vaše otázky ani moje odpovede. Chat sa po zatvorení vymaže. Zálohy opúšťajú telefón, len keď ich sami spustíte.
forgot: CodeLock nevie obnoviť zabudnutý kód, preto ho majte na bezpečnom mieste. Ak poznáte súčasný, môžete ho zmeniť v Nastaveniach.
lock: V Nastaveniach môžete zmeniť kód, zapnúť odomykanie odtlačkom prsta alebo tvárou, zakázať snímky obrazovky a vybrať, ako rýchlo sa aplikácia zamkne.
score: Vaše skóre zabezpečenia je {n} zo 100.
noPasswords: Zatiaľ nie sú uložené žiadne heslá na kontrolu.
issues: Slabé heslá: {w}. Opakované heslá: {d}.
allGood: Vaše heslá sú silné a každé je iné.
nothingToDo: Nemusíte nič robiť.
toImprove: Ako ho zlepšiť:
turnOnBiometrics: Zapnite odomykanie odtlačkom prsta alebo tvárou
turnOnScreenSecurity: Zapnite Screen Security
replacePasswords: Vymeňte slabé a opakované heslá
makeBackup: Urobte novú zálohu
noWeak: Dobrá správa: žiadne heslo nie je slabé.
noReused: Dobrá správa: každé heslo je iné.
weak: Tieto heslá sa dajú ľahko uhádnuť. Otvorte jedno a zmeňte ho, najprv na webe a potom tu.
reused: Tieto záznamy majú rovnaké heslo. Ak jedno unikne, ohrozené sú aj ostatné. Dajte každému vlastné.
noExpiring: V najbližších {n} dňoch ničomu nekončí platnosť.
attention: Tu treba niečo urobiť:
noBackup: Zatiaľ nemáte zálohu. Ak telefón stratíte, prídete aj o záznamy.
oldBackup: Dní od poslednej zálohy: {n}. Urobte novú, aby obsahovala posledné zmeny.
freshBackup: Áno, záloha je aktuálna. Dní od poslednej: {n}.
noTwoFactor: Nemáte uložené žiadne kódy 2FA. Pridajte do záznamu pole „2FA Secret“ a kód sa zobrazí v CodeLocku.
twoFactor: Tieto záznamy majú kód 2FA. Otvorte jeden a uvidíte ho.
canAdd: Môžem to pridať do {type}.
newType: {type} je nový typ. „{button}“ ho pridá a zostane, aj keď akciu zrušíte.
chooseType: Vyberte typ záznamu.
filled: Vyplnené: {fields}.
unclearSecret: Nezistil som, kde sa heslo alebo kód začína či končí, preto je pole prázdne. Napíšte ho sami.
nameWarning: Slovo v názve vyzerá ako heslo. Názov nie je šifrovaný, preto slovo odstráňte, ak to heslo je.
noField: Tento typ nemá pole pre heslo alebo kód, preto som ho vynechal.
checkFirst: Nič sa neuloží, kým to neskontrolujete a neťuknete na Save.
checkAndSave: Skontrolovať a uložiť
chooseTheType: Vybrať typ
chooseAnother: Vybrať iný typ
add: Pridať {name}
saved: Uložené do vášho trezoru.
cleared: Neuložené. CodeLock sa zamkol, preto sa to vymazalo.
openBackup: Otvoriť zálohu
openGenerator: Otvoriť generátor hesiel
openSettings: Otvoriť Nastavenia
closest: Najbližšia zhoda: {name}.
words.filler: môj,moja,moje,mi,mne,ja,od,do,pre,v,z,na,a,alebo,je,sú,čo,aký,aké,ktorý,ktoré,kde,kedy,ako,ukáž,ukázať,zobraz,nájdi,nájsť,hľadaj,daj,povedz,otvor,chcem,potrebujem,prosím,všetky,to,mám,záznam,záznamy,účet,účtu,čoskoro,ostávajú,čomu,trezor
words.add: pridaj,pridať,ulož,uložiť
words.user: používateľské meno,používateľ,prihlasovacie meno
words.password: heslo,heslá,hesiel,heslom,heslu,hesle,heslám,heslami,heslách
words.pin: pin,pinom,pinu
words.forgot: zabudol,zabudla,zabudnutý,obnoviť
words.reused: opakované,rovnaké,duplicitné
words.weak: slabé,slabá,zlé
words.expiring: končí,vyprší,platnosť,obnova
words.backup: záloha,zálohu,zálohy,zálohovať
words.strong: silné,vytvoriť,vytvor,generátor,nové,tip,tipy
words.privacy: súkromné,súkromie,údaje,dáta,internet,internetu,server,dôverovať,offline
words.health: bezpečný,bezpečné,bezpečnosť,zabezpečenie,skóre,riziko,hacknuté,skontroluj
words.count: koľko,počet,spolu
words.lock: zámok,zamknúť,odtlačok,tvár,snímka,kód
words.hello: ahoj,pomoc,ďakujem,vďaka
setAsk: Môžem to zmeniť. Nič sa nezmení, kým neťuknete na tlačidlo.
setSame: Už je to tak nastavené.
setUnclear: Nerozumel som, čo zmeniť, takže sa nič nezmenilo.
needPasscode: Aplikácia tým bude menej chránená, preto je potrebný váš prístupový kód.
setDone: Hotovo.
undo: Späť
undone: Vrátené do pôvodného stavu.
undoLost: Neskôr sa to znova zmenilo, takže som to nechal tak, ako to je.
change: Zmeniť
on: Zapnuté
off: Vypnuté
ownScreen: Toto urobíte sami na príslušnej obrazovke. Ja ju len otvorím.
openScreen: Otvoriť {screen}
editAsk: Môžem zmeniť záznam {name}.
editWhich: Ktorý záznam chcete zmeniť? Ťuknite naň.
editOpen: Nerozumel som novej hodnote. Formulár sa otvorí s uloženými hodnotami.
noDelete: Nič nebolo vymazané. Mažem vždy len jeden záznam, keď napíšete jeho celý názov.
delAsk: Vymazať {name}? Vymaže sa celý záznam aj s fotkami. Vrátiť to možno len do zatvorenia tohto chatu.
delWhich: Ktorý záznam chcete vymazať? Ťuknite naň. Zatiaľ nebolo nič vymazané.
delDone: Vymazané: {name}.
delButton: Vymazať záznam
canChange: Môžem tiež zmeniť záznam alebo nastavenie, napríklad motív. Vždy sa najprv opýtam.
xTheme: Vyberte svetlé alebo tmavé farby aplikácie.
xColor: Vyberte farbu tlačidiel a ikon.
xText: Zmenší alebo zväčší text v aplikácii.
xScreen: Blokuje snímky obrazovky a skrýva aplikáciu v zozname posledných aplikácií.
xLock: Zamkne aplikáciu, keď sa jej počas zvoleného času nedotknete. Pri odchode sa zamkne vždy.
xClip: Po zvolenom čase vymaže skopírovanú hodnotu zo schránky.
xFinger: Otvorí trezor odtlačkom prsta alebo tvárou namiesto prístupového kódu.
xAutofill: Vyplní vaše uložené prihlasovacie údaje v iných aplikáciách a na weboch.
words.edit: zmeň,zmeniť,zmeňte,uprav,upraviť,aktualizuj
words.delete: vymaž,vymazať,odstráň,odstrániť,zmaž
words.turnOn: zapni,zapnúť,zapnite
words.turnOff: vypni,vypnúť,vypnite
words.bigger: väčší,väčšie,zväčši,zväčšiť
words.smaller: menší,menšie,zmenši,zmenšiť
words.dark: tmavý režim,tmavý motív,tmavý,nočný režim
words.light: svetlý režim,svetlý motív,svetlý
words.theme: motív,vzhľad
words.color: farba,farbu
words.textSize: veľkosť textu,veľkosť písma,text,písmo
words.screenshot: snímka obrazovky,snímky obrazovky,screenshot
words.autoLock: automatické zamykanie,automatický zámok,čas zamknutia
words.clipboard: schránka
words.finger: odtlačok prsta,rozpoznanie tváre,biometria
words.passcode: prístupový kód
words.language: jazyk
words.autofill: automatické vypĺňanie
words.negation: nie,ne,bez,nikdy
words.seconds: sekúnd,sekundy,sekunda,sek
words.also: urob,nastav,nastaviť,na,režim,nastavenie,nastavenia,aplikácia,aplikáciu,po
''',
  r'''
code: hr
name: Hrvatski
askHealth: Koliko je moj sef siguran?
askWeak: Prikaži slabe lozinke
askReused: Prikaži ponovljene lozinke
askExpiring: Što uskoro istječe?
askBackup: Je li moja sigurnosna kopija ažurna?
askStrong: Kako napraviti jaku lozinku?
askPrivacy: Ostaju li moji podaci privatni?
askFind: Pronađi {name}
found: Evo {name}. Dodirnite oko da vidite skrivenu vrijednost.
foundMany: Pronađeni zapisi: {n}.
foundTop: Pronađeni zapisi: {n}. Evo {k} najbližih. Upišite više od naziva.
notFound: Nisam našao zapis „{name}”. Provjerite pravopis ili upišite dio naziva.
findHelp: Upišite naziv zapisa, na primjer „Gmail”, i pronaći ću ga.
help: Mogu pronaći zapis po nazivu, dodati novi i provjeriti koliko je sef siguran. Upišite naziv ili nešto poput „Dodaj Netflix, korisničko ime asha”.
count: Zapisi: {n}. Spremljene lozinke: {p}.
strong: Koristite najmanje 14 znakova sa slovima, brojevima i simbolima i drugu lozinku za svaki račun. Izbjegavajte imena, rođendane i brojeve telefona. Generator će napraviti jednu za vas.
privacy: Radim bez interneta. Čitam vaše zapise na ovom telefonu da bih odgovorio, a CodeLock ne sprema i ne šalje vaša pitanja ni moje odgovore. Ovaj razgovor briše se kad ga zatvorite. Sigurnosne kopije napuštaju telefon samo kad ih vi pokrenete.
forgot: CodeLock ne može vratiti zaboravljenu šifru, zato je čuvajte na sigurnom. Ako znate trenutačnu, možete je promijeniti u Postavkama.
lock: U Postavkama možete promijeniti šifru, uključiti otključavanje otiskom ili licem, zabraniti snimke zaslona i odabrati koliko se brzo aplikacija zaključava.
score: Vaša ocjena sigurnosti je {n} od 100.
noPasswords: Još nema spremljenih lozinki za provjeru.
issues: Slabe lozinke: {w}. Ponovljene lozinke: {d}.
allGood: Vaše su lozinke jake i sve različite.
nothingToDo: Ne morate ništa učiniti.
toImprove: Da je poboljšate:
turnOnBiometrics: Uključite otključavanje otiskom ili licem
turnOnScreenSecurity: Uključite Screen Security
replacePasswords: Zamijenite slabe i ponovljene lozinke
makeBackup: Napravite novu sigurnosnu kopiju
noWeak: Dobra vijest: nijedna lozinka nije slaba.
noReused: Dobra vijest: sve su lozinke različite.
weak: Ove je lozinke lako pogoditi. Otvorite jednu i promijenite je, prvo na stranici, a zatim ovdje.
reused: Ovi zapisi imaju istu lozinku. Ako jedna procuri, i ostale su u opasnosti. Dajte svakom svoju.
noExpiring: Ništa ne istječe u sljedećih {n} dana.
attention: Ovo traži pažnju:
noBackup: Još nemate sigurnosnu kopiju. Ako izgubite telefon, gubite i zapise.
oldBackup: Dana od posljednje sigurnosne kopije: {n}. Napravite novu da obuhvati zadnje izmjene.
freshBackup: Da, sigurnosna kopija je ažurna. Dana od posljednje: {n}.
noTwoFactor: Nemate spremljene 2FA kodove. Dodajte polje „2FA Secret” u zapis i kod će se pojaviti u CodeLocku.
twoFactor: Ovi zapisi imaju 2FA kod. Otvorite jedan da ga vidite.
canAdd: Mogu ovo dodati u {type}.
newType: {type} je nova vrsta. „{button}” je dodaje, i ostaje čak i ako odustanete.
chooseType: Odaberite vrstu zapisa.
filled: Popunjeno: {fields}.
unclearSecret: Nisam mogao utvrditi gdje lozinka ili kod počinje ili završava, pa sam ostavio prazno. Upišite sami.
nameWarning: Riječ u nazivu izgleda kao lozinka. Naziv nije šifriran, pa je uklonite ako jest lozinka.
noField: Ova vrsta nema polje za lozinku ili kod, pa sam to izostavio.
checkFirst: Ništa se ne sprema dok ne provjerite i dodirnete Save.
checkAndSave: Provjeri i spremi
chooseTheType: Odaberi vrstu
chooseAnother: Odaberi drugu vrstu
add: Dodaj {name}
saved: Spremljeno u vaš sef.
cleared: Nije spremljeno. CodeLock se zaključao, pa je ovo obrisano.
openBackup: Otvori sigurnosnu kopiju
openGenerator: Otvori generator lozinki
openSettings: Otvori Postavke
closest: Najbliže podudaranje: {name}.
words.filler: moj,moja,moje,moji,mi,ja,od,za,u,na,sa,i,ili,je,su,što,šta,koji,koja,gdje,gde,kada,kako,da,li,prikaži,pokaži,pronađi,nađi,daj,reci,otvori,želim,treba,molim,sve,ovo,imam,zapis,zapisi,račun,uskoro,ostaju
words.add: dodaj,spremi,sačuvaj
words.user: korisničko ime,korisnik,mejl
words.password: lozinka,lozinke,lozinku,lozinki,šifra,šifre,šifru,lozink*,šifr*,zaporka,zaporke,zaporku,zaporkom
words.pin: pin,pinom
words.forgot: zaboravio,zaboravila,zaboravljena
words.reused: ponovljene,iste,ista,istu
words.weak: slabe,slaba,loše
words.expiring: istječe,ističe,istječu,rok,obnovi
words.backup: sigurnosna,kopija,kopiju
words.strong: jaku,jaka,napraviti,napravi,generator,nova,savjet,savjeti
words.privacy: privatni,privatnost,podaci,podatke,internet,interneta,poslužitelj,vjerovati
words.health: siguran,sigurno,sigurnost,bezbedan,ocjena,rizik,hakiran,provjeri
words.count: broj,ukupno,koliko imam
words.lock: zaključavanje,otisak,lice,snimka,kod
words.hello: bok,zdravo,pomoć,hvala
setAsk: Mogu ovo promijeniti. Ništa se ne mijenja dok ne dodirnete gumb.
setSame: Već je tako postavljeno.
setUnclear: Nisam razumio što promijeniti, pa ništa nije promijenjeno.
needPasscode: Aplikacija time postaje manje zaštićena, pa je potreban vaš pristupni kod.
setDone: Gotovo.
undo: Poništi
undone: Vraćeno kako je bilo.
undoLost: Kasnije je ponovno promijenjeno, pa sam ostavio kako jest.
change: Promijeni
on: Uključeno
off: Isključeno
ownScreen: Ovo radite sami na zasebnom zaslonu. Ja ga samo otvaram.
openScreen: Otvori {screen}
editAsk: Mogu promijeniti „{name}”.
editWhich: Koji zapis želite promijeniti? Dodirnite ga.
editOpen: Nisam razumio novu vrijednost. Obrazac se otvara sa spremljenim vrijednostima.
noDelete: Ništa nije izbrisano. Brišem jedan po jedan zapis kada upišete njegovo puno ime.
delAsk: Izbrisati {name}? Briše se cijeli zapis zajedno sa slikama. Možete poništiti samo dok ne zatvorite ovaj chat.
delWhich: Koji zapis želite izbrisati? Dodirnite ga. Još ništa nije izbrisano.
delDone: Izbrisano: {name}.
delButton: Izbriši zapis
canChange: Mogu i promijeniti zapis ili postavku, na primjer temu. Uvijek prvo pitam.
xTheme: Odaberite svijetle ili tamne boje aplikacije.
xColor: Odaberite boju gumba i ikona.
xText: Smanjuje ili povećava tekst u aplikaciji.
xScreen: Sprječava snimke zaslona i skriva aplikaciju na popisu nedavnih.
xLock: Zaključava aplikaciju ako je ne dodirujete odabrano vrijeme. Uvijek se zaključava kad izađete.
xClip: Briše kopiranu vrijednost iz međuspremnika nakon odabranog vremena.
xFinger: Otvara trezor otiskom prsta ili licem umjesto pristupnog koda.
xAutofill: Ispunjava spremljene prijave u drugim aplikacijama i na web-stranicama.
words.edit: promijeni,promijenite,izmijeni,uredi,ažuriraj
words.delete: izbriši,obriši,ukloni
words.turnOn: uključi,uključite,upali
words.turnOff: isključi,isključite,ugasi
words.bigger: veći,veće,povećaj
words.smaller: manji,manje,smanji
words.dark: tamna tema,tamnu temu,tamni način,noćni način
words.light: svijetla tema,svijetlu temu,svijetli način
words.theme: tema,temu,izgled
words.color: boja,boju
words.textSize: veličina teksta,veličinu teksta,veličina slova,tekst,slova,font
words.screenshot: snimka zaslona,snimke zaslona,screenshot
words.autoLock: automatsko zaključavanje,vrijeme zaključavanja
words.clipboard: međuspremnik
words.finger: otisak prsta,prepoznavanje lica,biometrija
words.passcode: pristupni kod
words.language: jezik
words.autofill: automatsko ispunjavanje
words.negation: ne,nemoj,bez,nikad
words.seconds: sekundi,sekunde,sekunda,sek
words.also: postavi,stavi,učini,na,način,postavka,postavke,aplikacija,aplikaciju,nakon
''',
  r'''
code: ro
name: Română
askHealth: Cât de sigur este seiful meu?
askWeak: Arată parolele slabe
askReused: Arată parolele repetate
askExpiring: Ce expiră în curând?
askBackup: Copia mea de rezervă este la zi?
askStrong: Cum fac o parolă puternică?
askPrivacy: Datele mele rămân private?
askFind: Găsește {name}
found: Iată {name}. Atinge ochiul pentru a vedea o valoare ascunsă.
foundMany: Înregistrări găsite: {n}.
foundTop: Înregistrări găsite: {n}. Iată cele mai apropiate {k}. Scrie mai mult din nume.
notFound: Nu am găsit nicio înregistrare numită „{name}”. Verifică ortografia sau scrie o parte din nume.
findHelp: Scrie numele unei înregistrări, de exemplu „Gmail”, și o voi găsi.
help: Pot găsi o înregistrare după nume, pot adăuga una nouă și pot verifica siguranța seifului. Scrie un nume sau ceva de genul „Adaugă Netflix, utilizator asha”.
count: Înregistrări: {n}. Parole salvate: {p}.
strong: Folosește cel puțin 14 caractere cu litere, cifre și simboluri și o parolă diferită pentru fiecare cont. Evită numele, zilele de naștere și numerele de telefon. Generatorul creează una pentru tine.
privacy: Funcționez fără internet. Îți citesc înregistrările pe acest telefon ca să răspund, iar CodeLock nu salvează și nu trimite întrebările tale sau răspunsurile mele. Conversația se șterge când o închizi. Copiile de rezervă părăsesc telefonul doar când pornești tu una.
forgot: CodeLock nu poate recupera un cod uitat, așa că păstrează-l într-un loc sigur. Dacă îl știi pe cel actual, îl poți schimba în Setări.
lock: În Setări poți schimba codul, poți activa deblocarea cu amprenta sau fața, poți bloca capturile de ecran și poți alege cât de repede se blochează aplicația.
score: Scorul tău de securitate este {n} din 100.
noPasswords: Nu există încă parole salvate de verificat.
issues: Parole slabe: {w}. Parole repetate: {d}.
allGood: Parolele tale sunt puternice și toate diferite.
nothingToDo: Nu trebuie să faci nimic.
toImprove: Pentru a-l îmbunătăți:
turnOnBiometrics: Activează deblocarea cu amprenta sau fața
turnOnScreenSecurity: Activează Screen Security
replacePasswords: Înlocuiește parolele slabe și repetate
makeBackup: Fă o nouă copie de rezervă
noWeak: Veste bună: nicio parolă nu este slabă.
noReused: Veste bună: toate parolele sunt diferite.
weak: Aceste parole sunt ușor de ghicit. Deschide una și schimb-o, întâi pe site și apoi aici.
reused: Aceste înregistrări au aceeași parolă. Dacă una se scurge, și celelalte sunt în pericol. Dă-i fiecăreia una proprie.
noExpiring: Nimic nu expiră în următoarele {n} zile.
attention: Acestea au nevoie de atenție:
noBackup: Nu ai făcut încă o copie de rezervă. Dacă pierzi telefonul, pierzi și înregistrările.
oldBackup: Zile de la ultima copie de rezervă: {n}. Fă una nouă ca să includă ultimele modificări.
freshBackup: Da, copia ta de rezervă este la zi. Zile de la ultima: {n}.
noTwoFactor: Nu ai coduri 2FA salvate. Adaugă un câmp „2FA Secret” la o înregistrare și codul va apărea în CodeLock.
twoFactor: Aceste înregistrări au un cod 2FA. Deschide una ca să-l vezi.
canAdd: Pot adăuga asta la {type}.
newType: {type} este un tip nou. „{button}” îl adaugă și rămâne chiar dacă anulezi.
chooseType: Alege tipul înregistrării.
filled: Completat: {fields}.
unclearSecret: Nu am putut stabili unde începe sau se termină parola ori codul, așa că am lăsat gol. Scrie-l tu.
nameWarning: Un cuvânt din nume pare o parolă. Numele nu este criptat, așa că elimină cuvântul dacă este o parolă.
noField: Acest tip nu are câmp pentru parolă sau cod, așa că l-am omis.
checkFirst: Nimic nu se salvează până nu verifici și atingi Save.
checkAndSave: Verifică și salvează
chooseTheType: Alege tipul
chooseAnother: Alege alt tip
add: Adaugă {name}
saved: Salvat în seiful tău.
cleared: Nesalvat. CodeLock s-a blocat, așa că acest text a fost șters.
openBackup: Deschide copia de rezervă
openGenerator: Deschide generatorul de parole
openSettings: Deschide Setări
closest: Cea mai apropiată potrivire: {name}.
words.filler: meu,mea,mei,mele,îmi,mi,eu,de,la,pentru,în,și,sau,este,sunt,ce,care,unde,când,cum,cât,arată,găsește,caută,dă,spune,deschide,vreau,nevoie,te,rog,toate,cu,am,asta,o,un,înregistrare,înregistrări,cont,contul,curând,rămân
words.add: adaugă,adauga,salvează
words.user: utilizator,nume de utilizator
words.password: parolă,parola,parole,parolele,parolei,parol*
words.pin: pin
words.forgot: uitat,recuperez,recupera
words.reused: repetate,aceeași,identice,duplicate
words.weak: slabe,slabă,proaste
words.expiring: expiră,expirare,expirat,reînnoi
words.backup: copie,copia,rezervă,backup
words.strong: puternică,puternice,fac,crea,creez,generator,nouă,sfat,sfaturi
words.privacy: private,confidențialitate,datele,date,internet,server,încredere,offline
words.health: sigur,sigură,siguranță,securitate,scor,risc,spart,verifică
words.count: câte,câți,total
words.lock: blocare,amprentă,față,captură,cod
words.hello: salut,bună,ajutor,mulțumesc
setAsk: Pot schimba asta. Nimic nu se schimbă până nu atingeți butonul.
setSame: Este deja setat așa.
setUnclear: Nu am înțeles ce să schimb, așa că nu s-a schimbat nimic.
needPasscode: Aplicația va fi mai puțin protejată, de aceea este nevoie de codul dvs. de acces.
setDone: Gata.
undo: Anulează
undone: A revenit la cum era.
undoLost: A fost schimbat din nou mai târziu, așa că l-am lăsat așa cum este.
change: Schimbă
on: Pornit
off: Oprit
ownScreen: Asta faceți dvs. pe ecranul respectiv. Eu doar îl deschid.
openScreen: Deschide {screen}
editAsk: Pot schimba {name}.
editWhich: Ce înregistrare doriți să schimbați? Atingeți-o.
editOpen: Nu am înțeles noua valoare. Formularul se deschide cu valorile salvate.
noDelete: Nu s-a șters nimic. Șterg câte o înregistrare, când scrieți numele ei complet.
delAsk: Ștergeți {name}? Se șterge toată înregistrarea, cu tot cu fotografii. Puteți anula doar până închideți acest chat.
delWhich: Ce înregistrare doriți să ștergeți? Atingeți-o. Încă nu s-a șters nimic.
delDone: {name}: înregistrarea a fost ștearsă.
delButton: Șterge înregistrarea
canChange: Pot schimba și o înregistrare sau o setare, cum ar fi tema. Întreb întotdeauna mai întâi.
xTheme: Alegeți culori deschise sau închise pentru aplicație.
xColor: Alegeți culoarea butoanelor și a pictogramelor.
xText: Face textul din aplicație mai mic sau mai mare.
xScreen: Blochează capturile de ecran și ascunde aplicația în lista celor recente.
xLock: Blochează aplicația când nu este atinsă pe durata aleasă. Se blochează întotdeauna când ieșiți.
xClip: Șterge o valoare copiată din clipboard după timpul ales.
xFinger: Deschide seiful cu amprenta sau fața în locul codului de acces.
xAutofill: Completează datele de conectare salvate în alte aplicații și site-uri.
words.edit: schimbă,schimba,modifică,modifica,editează,actualizează
words.delete: șterge,elimină
words.turnOn: pornește,activează,activeaza
words.turnOff: oprește,dezactivează,dezactiveaza
words.bigger: mai mare,mărește,mare
words.smaller: mai mic,micșorează,mic
words.dark: mod întunecat,modul întunecat,temă întunecată,tema întunecată,întunecat,mod noapte
words.light: mod luminos,modul luminos,temă luminoasă,tema luminoasă,luminos
words.theme: tema,temă,aspect
words.color: culoare,culoarea
words.textSize: mărimea textului,dimensiunea textului,text,textul,font,litere
words.screenshot: captură de ecran,capturi de ecran,capturile de ecran,screenshot
words.autoLock: blocare automată,blocarea automată,timp de blocare
words.clipboard: clipboard
words.finger: amprentă,amprenta,deblocare facială,biometrie
words.passcode: cod de acces,codul de acces
words.language: limba,limbă
words.autofill: completare automată,completarea automată
words.negation: nu,fără,niciodată
words.seconds: secunde,secundă,sec
words.also: pune,fă,setează,setare,setări,aplicația,aplicație,mod,modul,după,la,pe,mai
''',
  r'''
code: hu
name: Magyar
askHealth: Mennyire biztonságos a széfem?
askWeak: Mutasd a gyenge jelszavakat
askReused: Mutasd az ismétlődő jelszavakat
askExpiring: Mi jár le hamarosan?
askBackup: Friss a biztonsági mentésem?
askStrong: Hogyan készítsek erős jelszót?
askPrivacy: Az adataim titkosak maradnak?
askFind: Keresés: {name}
found: Itt van: {name}. Koppints a szemre a rejtett érték megjelenítéséhez.
foundMany: Talált bejegyzések: {n}.
foundTop: Talált bejegyzések: {n}. Itt a {k} legközelebbi. Írj többet a névből.
notFound: Nem találtam „{name}” nevű bejegyzést. Ellenőrizd a helyesírást, vagy írd be a név egy részét.
findHelp: Írd be egy bejegyzés nevét, például „Gmail”, és megkeresem.
help: Név alapján megkeresek egy bejegyzést, újat adok hozzá, és ellenőrzöm, mennyire biztonságos a széfed. Írj be egy nevet, vagy például: „Netflix hozzáadása, felhasználónév asha”.
count: Bejegyzések: {n}. Mentett jelszavak: {p}.
strong: Használj legalább 14 karaktert betűkkel, számokkal és jelekkel, és minden fiókhoz más jelszót. Kerüld a neveket, születésnapokat és telefonszámokat. A generátor készít egyet neked.
privacy: Internet nélkül működöm. A válaszhoz ezen a telefonon olvasom a bejegyzéseidet, és a CodeLock nem menti és nem küldi el a kérdéseidet vagy a válaszaimat. A csevegés bezáráskor törlődik. Biztonsági mentés csak akkor hagyja el a telefont, ha te indítod el.
forgot: A CodeLock nem tudja visszaállítani az elfelejtett kódot, ezért tartsd biztos helyen. Ha tudod a jelenlegit, a Beállításokban megváltoztathatod.
lock: A Beállításokban megváltoztathatod a kódot, bekapcsolhatod az ujjlenyomatos vagy arcos feloldást, letilthatod a képernyőképeket, és megadhatod, milyen gyorsan zároljon az alkalmazás.
score: A biztonsági pontszámod {n} a 100-ból.
noPasswords: Még nincs ellenőrizhető mentett jelszó.
issues: Gyenge jelszavak: {w}. Ismétlődő jelszavak: {d}.
allGood: A jelszavaid erősek és mind különbözők.
nothingToDo: Most nincs teendőd.
toImprove: Így javíthatod:
turnOnBiometrics: Kapcsold be az ujjlenyomatos vagy arcos feloldást
turnOnScreenSecurity: Kapcsold be a Screen Security funkciót
replacePasswords: Cseréld le a gyenge és ismétlődő jelszavakat
makeBackup: Készíts új biztonsági mentést
noWeak: Jó hír: egyik jelszavad sem gyenge.
noReused: Jó hír: minden jelszavad különböző.
weak: Ezeket a jelszavakat könnyű kitalálni. Nyiss meg egyet és változtasd meg, először a webhelyen, aztán itt.
reused: Ezeknek a bejegyzéseknek ugyanaz a jelszavuk. Ha egy kiszivárog, a többi is veszélyben van. Adj mindegyiknek sajátot.
noExpiring: A következő {n} napban semmi sem jár le.
attention: Ezekkel foglalkozni kell:
noBackup: Még nem készítettél biztonsági mentést. Ha elvész a telefon, a bejegyzéseid is elvesznek.
oldBackup: Az utolsó mentés óta eltelt napok: {n}. Készíts újat, hogy a friss változások is benne legyenek.
freshBackup: Igen, a mentésed friss. Az utolsó óta eltelt napok: {n}.
noTwoFactor: Nincs mentett 2FA-kódod. Adj egy „2FA Secret” mezőt egy bejegyzéshez, és a kód megjelenik a CodeLockban.
twoFactor: Ezekhez a bejegyzésekhez tartozik 2FA-kód. Nyiss meg egyet a megtekintéshez.
canAdd: Ide tudom felvenni: {type}.
newType: {type}: új típus. A „{button}” gomb felveszi, és akkor is megmarad, ha megszakítod.
chooseType: Válaszd ki a bejegyzés típusát.
filled: Kitöltve: {fields}.
unclearSecret: Nem tudtam megállapítani, hol kezdődik vagy végződik a jelszó vagy a kód, ezért üresen hagytam. Írd be te.
nameWarning: A név egyik szava jelszónak tűnik. A név nincs titkosítva, ezért vedd ki a szót, ha tényleg az.
noField: Ennek a típusnak nincs mezője a jelszóhoz vagy a kódhoz, ezért kihagytam.
checkFirst: Semmi sem mentődik, amíg nem ellenőrzöd és nem koppintasz a Save gombra.
checkAndSave: Ellenőrzés és mentés
chooseTheType: Típus kiválasztása
chooseAnother: Másik típus kiválasztása
add: {name} hozzáadása
saved: Mentve a széfedbe.
cleared: Nincs mentve. A CodeLock zárolódott, ezért ez törlődött.
openBackup: Biztonsági mentés megnyitása
openGenerator: Jelszógenerátor megnyitása
openSettings: Beállítások megnyitása
closest: Legközelebbi találat: {name}.
words.filler: az,és,vagy,egy,mi,mit,melyik,hol,mikor,hogyan,hogy,mennyire,mutasd,mutass,keresd,keress,add,mondd,nyisd,szeretnék,kell,kérem,kérlek,összes,minden,van,az én,nekem,bejegyzés,bejegyzések,fiók,fiókom,hamarosan,maradnak
words.add: add hozzá,adj hozzá,hozzáadása,hozzá,mentsd,mentsd el
words.user: felhasználónév,felhasználó
words.password: jelszó,jelszava,jelszavak,jelszavakat,jelszavam,jelszavát,jelszót,jelsz*
words.pin: pin,pinkód*
words.forgot: elfelejt*,visszaállít*
words.reused: ismétlődő,ugyanaz,azonos
words.weak: gyenge,rossz
words.expiring: lejár,jár le,lejárat,megújít*
words.backup: mentés*,mentésem,biztonsági mentés
words.strong: erős,készítsek,létrehoz*,generátor,új,tipp,tippek
words.privacy: titkos*,adatvédelem,adataim,adat,internet,szerver,offline
words.health: biztonság*,biztonságos,pontszám,kockázat,feltört*,ellenőrizd
words.count: hány,összesen
words.lock: zár,zárolás,ujjlenyomat,arc,képernyőkép,kód
words.hello: szia,helló,segítség,köszönöm
setAsk: Ezt meg tudom változtatni. Semmi sem változik, amíg meg nem érinted a gombot.
setSame: Már így van beállítva.
setUnclear: Nem értettem, mit kell megváltoztatni, ezért semmi sem változott.
needPasscode: Így az alkalmazás kevésbé lesz védett, ezért szükség van a belépőkódodra.
setDone: Kész.
undo: Visszavonás
undone: Visszaállítva az előző állapotra.
undoLost: Később újra megváltozott, ezért úgy hagytam, ahogy van.
change: Módosítás
on: Be
off: Ki
ownScreen: Ezt te végzed el a saját képernyőjén. Én csak megnyitom.
openScreen: {screen} megnyitása
editAsk: Meg tudom változtatni ezt: {name}.
editWhich: Melyik bejegyzést szeretnéd megváltoztatni? Koppints rá.
editOpen: Nem értettem az új értéket. Az űrlap a mentett értékekkel nyílik meg.
noDelete: Semmi sem lett törölve. Egyszerre egy bejegyzést törlök, ha beírod a teljes nevét.
delAsk: Törlöd ezt: {name}? A teljes bejegyzés törlődik a fotóival együtt. Csak addig vonhatod vissza, amíg be nem zárod ezt a csevegést.
delWhich: Melyik bejegyzést szeretnéd törölni? Koppints rá. Még semmi sincs törölve.
delDone: Törölve: {name}.
delButton: Bejegyzés törlése
canChange: Bejegyzést vagy beállítást is meg tudok változtatni, például a témát. Mindig előbb kérdezek.
xTheme: Válassz világos vagy sötét színeket az alkalmazáshoz.
xColor: Válaszd ki a gombok és ikonok színét.
xText: Kisebbre vagy nagyobbra állítja az alkalmazás szövegét.
xScreen: Letiltja a képernyőképeket, és elrejti az alkalmazást a legutóbbiak listájában.
xLock: Zárolja az alkalmazást, ha a választott ideig nem érintik meg. Kilépéskor mindig zárolódik.
xClip: A választott idő után törli a másolt értéket a vágólapról.
xFinger: A belépőkód helyett ujjlenyomattal vagy arccal nyitja meg a széfet.
xAutofill: Kitölti a mentett belépési adataidat más alkalmazásokban és webhelyeken.
words.edit: változtasd meg,módosítsd,módosítás,cseréld,szerkeszd,frissítsd
words.delete: töröld,törlés,távolítsd el
words.turnOn: kapcsold be,bekapcsolás,be
words.turnOff: kapcsold ki,kikapcsolás,ki
words.bigger: nagyobb,nagyobbra,növeld
words.smaller: kisebb,kisebbre,csökkentsd
words.dark: sötét mód,sötét téma,sötét módot,sötét témát,sötét,éjszakai mód
words.light: világos mód,világos téma,világos módot,világos témát,világos
words.theme: téma,témát,megjelenés
words.color: szín,színt
words.textSize: szövegméret,betűméret,szöveg,szöveget,betű,betűk
words.screenshot: képernyőkép,képernyőképek,képernyőképeket
words.autoLock: automatikus zárolás,automatikus zárolást,zárolási idő
words.clipboard: vágólap
words.finger: ujjlenyomat,ujjlenyomatot,arcfelismerés
words.passcode: belépőkód
words.language: nyelv,nyelvet
words.autofill: automatikus kitöltés
words.negation: ne,nem,nincs,nélkül,soha
words.seconds: másodperc,mp
words.also: legyen,állítsd,tedd,a,az,mód,beállítás,beállítások,alkalmazás,után,kapcsold
''',
  r'''
code: el
name: Ελληνικά
askHealth: Πόσο ασφαλές είναι το θησαυροφυλάκιό μου;
askWeak: Δείξε αδύναμους κωδικούς
askReused: Δείξε επαναλαμβανόμενους κωδικούς
askExpiring: Τι λήγει σύντομα;
askBackup: Είναι ενημερωμένο το αντίγραφο ασφαλείας μου;
askStrong: Πώς φτιάχνω ισχυρό κωδικό;
askPrivacy: Μένουν ιδιωτικά τα δεδομένα μου;
askFind: Βρες {name}
found: Ορίστε: {name}. Πάτησε το μάτι για να δεις μια κρυφή τιμή.
foundMany: Εγγραφές που βρέθηκαν: {n}.
foundTop: Εγγραφές που βρέθηκαν: {n}. Εδώ είναι οι {k} πιο κοντινές. Γράψε περισσότερο από το όνομα.
notFound: Δεν βρήκα εγγραφή με όνομα «{name}». Έλεγξε την ορθογραφία ή γράψε ένα μέρος του ονόματος.
findHelp: Γράψε το όνομα μιας εγγραφής, για παράδειγμα «Gmail», και θα τη βρω.
help: Μπορώ να βρω μια εγγραφή με το όνομα, να προσθέσω νέα και να ελέγξω πόσο ασφαλές είναι το θησαυροφυλάκιο. Γράψε ένα όνομα ή κάτι σαν «Πρόσθεσε Netflix, όνομα χρήστη asha».
count: Εγγραφές: {n}. Αποθηκευμένοι κωδικοί: {p}.
strong: Χρησιμοποίησε τουλάχιστον 14 χαρακτήρες με γράμματα, αριθμούς και σύμβολα και διαφορετικό κωδικό για κάθε λογαριασμό. Απόφυγε ονόματα, γενέθλια και τηλέφωνα. Η γεννήτρια φτιάχνει έναν για σένα.
privacy: Λειτουργώ χωρίς ίντερνετ. Διαβάζω τις εγγραφές σου σε αυτό το τηλέφωνο για να απαντήσω, και το CodeLock δεν αποθηκεύει ούτε στέλνει τις ερωτήσεις σου ή τις απαντήσεις μου. Η συνομιλία σβήνεται όταν την κλείσεις. Τα αντίγραφα φεύγουν από το τηλέφωνο μόνο όταν ξεκινήσεις ένα.
forgot: Το CodeLock δεν μπορεί να ανακτήσει έναν ξεχασμένο κωδικό κλειδώματος, γι' αυτό φύλαξέ τον σε ασφαλές μέρος. Αν ξέρεις τον τωρινό, μπορείς να τον αλλάξεις στις Ρυθμίσεις.
lock: Στις Ρυθμίσεις μπορείς να αλλάξεις τον κωδικό κλειδώματος, να ενεργοποιήσεις ξεκλείδωμα με δακτυλικό αποτύπωμα ή πρόσωπο, να μπλοκάρεις τα στιγμιότυπα οθόνης και να επιλέξεις πόσο γρήγορα κλειδώνει η εφαρμογή.
score: Η βαθμολογία ασφάλειάς σου είναι {n} στα 100.
noPasswords: Δεν υπάρχουν ακόμη κωδικοί για έλεγχο.
issues: Αδύναμοι κωδικοί: {w}. Επαναλαμβανόμενοι: {d}.
allGood: Οι κωδικοί σου είναι ισχυροί και όλοι διαφορετικοί.
nothingToDo: Δεν χρειάζεται να κάνεις κάτι.
toImprove: Για να τη βελτιώσεις:
turnOnBiometrics: Ενεργοποίησε ξεκλείδωμα με δακτυλικό αποτύπωμα ή πρόσωπο
turnOnScreenSecurity: Ενεργοποίησε το Screen Security
replacePasswords: Άλλαξε τους αδύναμους και επαναλαμβανόμενους κωδικούς
makeBackup: Φτιάξε νέο αντίγραφο ασφαλείας
noWeak: Καλά νέα: κανένας κωδικός σου δεν είναι αδύναμος.
noReused: Καλά νέα: όλοι οι κωδικοί σου είναι διαφορετικοί.
weak: Αυτοί οι κωδικοί μαντεύονται εύκολα. Άνοιξε έναν και άλλαξέ τον, πρώτα στον ιστότοπο και μετά εδώ.
reused: Αυτές οι εγγραφές έχουν τον ίδιο κωδικό. Αν διαρρεύσει ένας, κινδυνεύουν και οι άλλες. Δώσε στην καθεμία δικό της.
noExpiring: Τίποτα δεν λήγει τις επόμενες {n} ημέρες.
attention: Αυτά χρειάζονται προσοχή:
noBackup: Δεν έχεις φτιάξει ακόμη αντίγραφο ασφαλείας. Αν χαθεί το τηλέφωνο, χάνονται και οι εγγραφές.
oldBackup: Ημέρες από το τελευταίο αντίγραφο: {n}. Φτιάξε νέο για να περιλαμβάνει τις πρόσφατες αλλαγές.
freshBackup: Ναι, το αντίγραφό σου είναι ενημερωμένο. Ημέρες από το τελευταίο: {n}.
noTwoFactor: Δεν έχεις αποθηκευμένους κωδικούς 2FA. Πρόσθεσε ένα πεδίο «2FA Secret» σε μια εγγραφή και ο κωδικός θα φανεί στο CodeLock.
twoFactor: Αυτές οι εγγραφές έχουν κωδικό 2FA. Άνοιξε μία για να τον δεις.
canAdd: Μπορώ να το προσθέσω εδώ: {type}.
newType: {type}: νέος τύπος. Το «{button}» τον προσθέτει και μένει ακόμη κι αν ακυρώσεις.
chooseType: Διάλεξε τον τύπο της εγγραφής.
filled: Συμπληρώθηκε: {fields}.
unclearSecret: Δεν κατάλαβα πού αρχίζει ή τελειώνει ο κωδικός, γι' αυτό τον άφησα κενό. Γράψε τον εσύ.
nameWarning: Μια λέξη στο όνομα μοιάζει με κωδικό. Το όνομα δεν κρυπτογραφείται, γι' αυτό βγάλε τη λέξη αν είναι κωδικός.
noField: Αυτός ο τύπος δεν έχει πεδίο για τον κωδικό, γι' αυτό τον παρέλειψα.
checkFirst: Τίποτα δεν αποθηκεύεται μέχρι να το ελέγξεις και να πατήσεις Save.
checkAndSave: Έλεγχος και αποθήκευση
chooseTheType: Διάλεξε τύπο
chooseAnother: Διάλεξε άλλον τύπο
add: Προσθήκη {name}
saved: Αποθηκεύτηκε στο θησαυροφυλάκιό σου.
cleared: Δεν αποθηκεύτηκε. Το CodeLock κλείδωσε, οπότε αυτό σβήστηκε.
openBackup: Άνοιγμα αντιγράφων ασφαλείας
openGenerator: Άνοιγμα γεννήτριας κωδικών
openSettings: Άνοιγμα Ρυθμίσεων
closest: Πιο κοντινό: {name}.
words.filler: μου,εγώ,ο,η,το,οι,τα,του,της,των,τον,την,για,σε,στο,στη,από,με,και,ή,είναι,τι,ποιος,ποια,ποιο,που,πού,πότε,πώς,πως,δείξε,βρες,ψάξε,δώσε,πες,άνοιξε,θέλω,χρειάζομαι,παρακαλώ,όλα,όλους,αυτό,έχω,εγγραφή,εγγραφές,λογαριασμός,λογαριασμό,σύντομα,πόσο,μένουν
words.add: πρόσθεσε,προσθήκη,αποθήκευσε
words.user: όνομα χρήστη,χρήστης
words.password: κωδικός,κωδικό,κωδικοί,κωδικούς,κωδικού,κωδικών,συνθηματικό,κωδικ*
words.pin: πιν
words.forgot: ξέχασα,ξεχασμένο,ανάκτηση
words.reused: επαναλαμβανόμεν*,ίδιους,ίδιοι,ίδιο,διπλούς
words.weak: αδύναμους,αδύναμοι,αδύναμο,κακούς
words.expiring: λήγει,λήγουν,λήξη,ανανέωση
words.backup: αντίγραφο,αντίγραφα
words.strong: ισχυρό,φτιάχνω,φτιάξε,δημιουργία,γεννήτρια,νέο,συμβουλή,συμβουλές
words.privacy: ιδιωτικά,απόρρητο,δεδομένα,ίντερνετ,διακομιστής,εμπιστευτώ
words.health: ασφαλές,ασφαλής,ασφάλεια,βαθμολογία,κίνδυνος,χακαρ*,έλεγξε
words.count: πόσοι,πόσους,πόσες,πόσα,σύνολο
words.lock: κλείδωμα,αποτύπωμα,πρόσωπο,στιγμιότυπο
words.hello: γεια,καλημέρα,βοήθεια,ευχαριστώ
setAsk: Μπορώ να το αλλάξω. Τίποτα δεν αλλάζει μέχρι να πατήσετε το κουμπί.
setSame: Είναι ήδη ρυθμισμένο έτσι.
setUnclear: Δεν κατάλαβα τι να αλλάξω, οπότε δεν άλλαξε τίποτα.
needPasscode: Η εφαρμογή θα προστατεύεται λιγότερο, γι' αυτό χρειάζεται ο κωδικός πρόσβασής σας.
setDone: Έγινε.
undo: Αναίρεση
undone: Επανήλθε όπως ήταν.
undoLost: Άλλαξε ξανά αργότερα, οπότε το άφησα όπως είναι.
change: Αλλαγή
on: Ενεργό
off: Ανενεργό
ownScreen: Αυτό το κάνετε εσείς στη δική του οθόνη. Εγώ απλώς την ανοίγω.
openScreen: Άνοιγμα: {screen}
editAsk: Μπορώ να αλλάξω το «{name}».
editWhich: Ποια εγγραφή θέλετε να αλλάξετε; Πατήστε την.
editOpen: Δεν κατάλαβα τη νέα τιμή. Η φόρμα ανοίγει με τις αποθηκευμένες τιμές.
noDelete: Δεν διαγράφηκε τίποτα. Διαγράφω μία εγγραφή κάθε φορά, όταν γράφετε το πλήρες όνομά της.
delAsk: Διαγραφή: {name}; Θα διαγραφεί όλη η εγγραφή μαζί με τις φωτογραφίες της. Μπορείτε να το αναιρέσετε μόνο μέχρι να κλείσετε αυτή τη συνομιλία.
delWhich: Ποια εγγραφή θέλετε να διαγράψετε; Πατήστε την. Δεν έχει διαγραφεί τίποτα ακόμη.
delDone: Διαγράφηκε: {name}.
delButton: Διαγραφή εγγραφής
canChange: Μπορώ επίσης να αλλάξω μια εγγραφή ή μια ρύθμιση, όπως το θέμα. Πάντα ρωτώ πρώτα.
xTheme: Επιλέξτε ανοιχτά ή σκούρα χρώματα για την εφαρμογή.
xColor: Επιλέξτε το χρώμα των κουμπιών και των εικονιδίων.
xText: Κάνει το κείμενο της εφαρμογής μικρότερο ή μεγαλύτερο.
xScreen: Αποκλείει τα στιγμιότυπα οθόνης και κρύβει την εφαρμογή στη λίστα πρόσφατων.
xLock: Κλειδώνει την εφαρμογή όταν δεν την αγγίζετε για τον επιλεγμένο χρόνο. Κλειδώνει πάντα όταν βγαίνετε.
xClip: Σβήνει μια αντιγραμμένη τιμή από το πρόχειρο μετά τον επιλεγμένο χρόνο.
xFinger: Ανοίγει το θησαυροφυλάκιο με το δακτυλικό αποτύπωμα ή το πρόσωπο αντί για τον κωδικό πρόσβασης.
xAutofill: Συμπληρώνει τα αποθηκευμένα στοιχεία σύνδεσης σε άλλες εφαρμογές και ιστοτόπους.
words.edit: άλλαξε,αλλαγή,αλλάξτε,επεξεργασία,ενημέρωσε
words.delete: διάγραψε,διαγραφή,σβήσε
words.turnOn: ενεργοποίησε,ενεργοποίηση,άνοιξε,άναψε
words.turnOff: απενεργοποίησε,απενεργοποίηση,κλείσε,σβήστο
words.bigger: μεγαλύτερο,μεγαλύτερα,μεγάλωσε,αύξησε
words.smaller: μικρότερο,μικρότερα,μίκρυνε,μείωσε
words.dark: σκούρο θέμα,σκοτεινό θέμα,σκούρα λειτουργία,σκοτεινή λειτουργία,νυχτερινή λειτουργία
words.light: ανοιχτό θέμα,φωτεινό θέμα,φωτεινή λειτουργία
words.theme: θέμα,εμφάνιση
words.color: χρώμα
words.textSize: μέγεθος κειμένου,μέγεθος γραμμάτων,κείμενο,γράμματα
words.screenshot: στιγμιότυπο οθόνης,στιγμιότυπα οθόνης,screenshot
words.autoLock: αυτόματο κλείδωμα,χρόνος κλειδώματος
words.clipboard: πρόχειρο
words.finger: δακτυλικό αποτύπωμα,αποτύπωμα,αναγνώριση προσώπου
words.passcode: κωδικός πρόσβασης,κωδικό πρόσβασης
words.language: γλώσσα
words.autofill: αυτόματη συμπλήρωση
words.negation: μην,μη,δεν,όχι,χωρίς,ποτέ
words.seconds: δευτερόλεπτα,δευτερόλεπτο,δευτ
words.also: κάνε,βάλε,ρύθμισε,ρύθμιση,ρυθμίσεις,εφαρμογή,λειτουργία,μετά,το,τη,την,τα,σε,πιο
''',
  r'''
code: ca
name: Català
askHealth: Com de segura és la meva caixa forta?
askWeak: Mostra les contrasenyes febles
askReused: Mostra les contrasenyes repetides
askExpiring: Què caduca aviat?
askBackup: La meva còpia de seguretat està al dia?
askStrong: Com faig una contrasenya forta?
askPrivacy: Les meves dades són privades?
askFind: Troba {name}
found: Aquí tens {name}. Toca l'ull per veure un valor ocult.
foundMany: Registres trobats: {n}.
foundTop: Registres trobats: {n}. Aquí hi ha els {k} més semblants. Escriu més del nom.
notFound: No he trobat cap registre anomenat "{name}". Revisa l'ortografia o escriu una part del nom.
findHelp: Escriu el nom d'un registre, per exemple "Gmail", i el buscaré.
help: Puc trobar un registre pel nom, afegir-ne un de nou i comprovar com de segura és la teva caixa forta. Escriu un nom, o per exemple "Afegeix Netflix, usuari asha".
count: Registres: {n}. Contrasenyes desades: {p}.
strong: Fes servir almenys 14 caràcters amb lletres, números i símbols, i una contrasenya diferent per a cada compte. Evita noms, aniversaris i telèfons. El generador te'n fa una.
privacy: Funciono sense internet. Llegeixo els teus registres en aquest telèfon per respondre't, i CodeLock no desa ni envia les teves preguntes ni les meves respostes. Aquest xat s'esborra quan el tanques. Les còpies només surten del telèfon quan tu en comences una.
forgot: CodeLock no pot recuperar un codi oblidat, així que guarda'l en un lloc segur. Si encara saps l'actual, el pots canviar a Configuració.
lock: A Configuració pots canviar el codi, activar el desbloqueig amb empremta o cara, bloquejar les captures de pantalla i triar com de ràpid es bloqueja l'app.
score: La teva puntuació de seguretat és {n} de 100.
noPasswords: Encara no hi ha contrasenyes desades per revisar.
issues: Contrasenyes febles: {w}. Contrasenyes repetides: {d}.
allGood: Les teves contrasenyes són fortes i totes diferents.
nothingToDo: No cal que facis res.
toImprove: Per millorar-la:
turnOnBiometrics: Activa el desbloqueig amb empremta o cara
turnOnScreenSecurity: Activa Screen Security
replacePasswords: Canvia les contrasenyes febles i repetides
makeBackup: Fes una còpia de seguretat nova
noWeak: Bones notícies: cap contrasenya teva és feble.
noReused: Bones notícies: totes les teves contrasenyes són diferents.
weak: Aquestes contrasenyes són fàcils d'endevinar. Obre'n una i canvia-la, primer al web i després aquí.
reused: Aquests registres comparteixen contrasenya. Si se'n filtra una, les altres també corren risc. Posa'n una de pròpia a cadascun.
noExpiring: Res no caduca en els pròxims {n} dies.
attention: Això necessita la teva atenció:
noBackup: Encara no has fet cap còpia de seguretat. Si perds aquest telèfon, perds els registres.
oldBackup: Dies des de l'última còpia de seguretat: {n}. Fes-ne una de nova per incloure els canvis recents.
freshBackup: Sí, la teva còpia està al dia. Dies des de l'última: {n}.
noTwoFactor: No tens codis 2FA desats. Afegeix un camp "2FA Secret" a un registre i el codi apareixerà a CodeLock.
twoFactor: Aquests registres tenen un codi 2FA. Obre'n un per veure'l.
canAdd: Puc afegir això a {type}.
newType: {type} és un tipus nou. "{button}" l'afegeix, i es queda encara que cancel·lis.
chooseType: Tria el tipus de registre.
filled: Omplert: {fields}.
unclearSecret: No he pogut saber on comença o acaba la contrasenya o el codi, així que ho he deixat buit. Escriu-ho tu.
nameWarning: Una paraula del nom sembla una contrasenya. El nom no està xifrat, així que treu-la si ho és.
noField: Aquest tipus no té cap camp per a la contrasenya o el codi, així que ho he omès.
checkFirst: No es desa res fins que ho revisis i toquis Save.
checkAndSave: Revisa i desa
chooseTheType: Tria el tipus
chooseAnother: Tria un altre tipus
add: Afegeix {name}
saved: Desat a la teva caixa forta.
cleared: No desat. CodeLock s'ha bloquejat, així que s'ha esborrat.
openBackup: Obre la còpia de seguretat
openGenerator: Obre el generador de contrasenyes
openSettings: Obre Configuració
closest: El més semblant: {name}.
words.filler: meu,meva,meus,meves,el,la,els,les,un,una,de,del,en,i,o,és,són,què,quin,quina,quins,quines,on,quan,com,mostra,troba,cerca,busca,dona,digues,obre,vull,necessito,sisplau,per,amb,tinc,registre,registres,compte,aviat,tots,totes,està,caixa forta
words.add: afegeix,afegir,desa,desar
words.user: usuari,nom d'usuari,correu
words.password: contrasenya,contrasenyes,contrasenya*
words.pin: pin
words.forgot: oblidat,oblidada,recuperar
words.reused: repetides,repetida,iguals,mateixa,duplicades
words.weak: feble,febles,dolentes
words.expiring: caduca,caduquen,caducitat,venç,renovar
words.backup: còpia,còpies,restaurar
words.strong: forta,fortes,faig,crear,crea,generador,nova,consell,consells
words.privacy: privat,privades,privacitat,dades,internet,servidor,confiar
words.health: segur,segura,seguretat,puntuació,risc,hackejar,comprova
words.count: quants,quantes,total
words.lock: bloqueig,empremta,cara,captura,codi
words.hello: hola,ajuda,gràcies
setAsk: Puc canviar això. No canvia res fins que toquis el botó.
setSame: Ja està configurat així.
setUnclear: No he entès què cal canviar, així que no s'ha canviat res.
needPasscode: Això fa que l'aplicació estigui menys protegida, per això cal el teu codi d'accés.
setDone: Fet.
undo: Desfés
undone: S'ha tornat a deixar com estava.
undoLost: Després s'ha tornat a canviar, així que ho he deixat com està.
change: Canvia
on: Activat
off: Desactivat
ownScreen: Això ho fas tu a la seva pantalla. Jo només l'obro.
openScreen: Obre {screen}
editAsk: Puc canviar {name}.
editWhich: Quin registre vols canviar? Toca'l.
editOpen: No he entès el valor nou. El formulari s'obre amb els valors desats.
noDelete: No s'ha esborrat res. Esborro un registre cada vegada, quan n'escrius el nom complet.
delAsk: Vols esborrar {name}? S'esborra tot el registre, amb les fotos. Només ho pots desfer fins que tanquis aquest xat.
delWhich: Quin registre vols esborrar? Toca'l. Encara no s'ha esborrat res.
delDone: {name} s'ha esborrat.
delButton: Esborra el registre
canChange: També puc canviar un registre o un ajust, com ara el tema. Sempre pregunto abans.
xTheme: Tria colors clars o foscos per a l'aplicació.
xColor: Tria el color dels botons i les icones.
xText: Fa el text de l'aplicació més petit o més gran.
xScreen: Bloqueja les captures de pantalla i amaga l'aplicació a la llista de recents.
xLock: Bloqueja l'aplicació quan no es toca durant el temps triat. Sempre es bloqueja quan en surts.
xClip: Esborra del porta-retalls un valor copiat després del temps triat.
xFinger: Obre la caixa forta amb l'empremta o la cara en lloc del codi d'accés.
xAutofill: Omple els teus inicis de sessió desats en altres aplicacions i webs.
words.edit: canvia,canviar,edita,editar,actualitza,modifica,modificar
words.delete: esborra,esborrar,elimina,eliminar
words.turnOn: activa,activar,encén,encendre
words.turnOff: desactiva,desactivar,apaga,apagar
words.bigger: més gran,gran,augmenta,engrandeix
words.smaller: més petit,petit,redueix
words.dark: mode fosc,tema fosc,fosc,mode nocturn
words.light: mode clar,tema clar,clar
words.theme: tema,aparença
words.color: color
words.textSize: mida del text,mida de la lletra,text,lletra,lletres
words.screenshot: captura de pantalla,captures de pantalla
words.autoLock: bloqueig automàtic,temps de bloqueig
words.clipboard: porta-retalls,porta retalls
words.finger: empremta,empremta digital,desbloqueig facial,biometria
words.passcode: codi d'accés
words.language: idioma,llengua
words.autofill: emplenament automàtic
words.negation: no,mai,sense
words.seconds: segons,segon,seg
words.also: posa,posar,fes,fer,ajust,ajustos,aplicació,app,mode,després,més,el,la,els,les,l,a,al,en,de,del
''',
];
