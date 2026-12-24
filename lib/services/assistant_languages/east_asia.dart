/// Chinese, Japanese, Korean and Thai. See [AssistantLanguage] for the format.
const eastAsia = [
  r'''
code: zh
name: 简体中文
askHealth: 我的保险库有多安全？
askWeak: 显示弱密码
askReused: 显示重复使用的密码
askExpiring: 什么快到期了？
askBackup: 我的备份是最新的吗？
askStrong: 怎样设置强密码？
askPrivacy: 我的数据保密吗？
askFind: 查找 {name}
found: 这是 {name}。点一下眼睛可以查看隐藏的内容。
foundMany: 找到的记录：{n}。
foundTop: 找到的记录：{n}。这里是最接近的 {k} 条。请输入更完整的名称。
notFound: 没有找到名为“{name}”的记录。请检查拼写，或输入名称的一部分。
findHelp: 输入记录的名称，例如“Gmail”，我来帮你找。
help: 我可以按名称查找记录、添加新记录，并检查保险库是否安全。请输入名称，或者像“添加 Netflix，用户名 asha”这样输入。
count: 记录：{n}。已保存的密码：{p}。
strong: 请使用至少 14 个字符，混合字母、数字和符号，每个账号使用不同的密码。不要用姓名、生日或电话号码。密码生成器可以帮你生成一个。
privacy: 我不需要联网。我只在这部手机上读取你的记录来回答，CodeLock 不会保存或发送你的问题和我的回答。关闭后，这段对话会被清除。只有你自己开始备份时，备份才会离开手机。
forgot: CodeLock 无法找回忘记的密码锁，请把它保存在安全的地方。如果还记得当前的密码锁，可以在设置中更改。
lock: 在设置中，你可以更改密码锁、开启指纹或面部解锁、阻止截屏，并选择应用多快锁定。
score: 你的安全评分是 {n} 分（满分 100）。
noPasswords: 还没有可以检查的密码。
issues: 弱密码：{w}。重复的密码：{d}。
allGood: 你保存的密码都很强，而且各不相同。
nothingToDo: 目前不需要做什么。
toImprove: 改进方法：
turnOnBiometrics: 开启指纹或面部解锁
turnOnScreenSecurity: 开启 Screen Security
replacePasswords: 更换弱密码和重复的密码
makeBackup: 做一次新的备份
noWeak: 好消息：你没有弱密码。
noReused: 好消息：你的密码各不相同。
weak: 这些密码很容易被猜到。请打开一条并更改，先在网站上改，再在这里改。
reused: 这些记录使用同一个密码。一个泄露，其他的也有风险。请为每条记录设置不同的密码。
noExpiring: 未来 {n} 天内没有到期的内容。
attention: 这些需要注意：
noBackup: 你还没有做过备份。如果手机丢失，记录也会丢失。
oldBackup: 距上次备份的天数：{n}。请重新备份，把最近的更改也包含进去。
freshBackup: 是的，你的备份是最新的。距上次备份的天数：{n}。
noTwoFactor: 你没有保存 2FA 验证码。在记录中添加“2FA Secret”字段后，验证码会显示在 CodeLock 中。
twoFactor: 这些记录有 2FA 验证码。打开一条即可查看。
canAdd: 我可以把它添加到 {type}。
newType: {type} 是新类型。点“{button}”会添加这个类型，即使取消，它也会保留。
chooseType: 请选择记录的类型。
filled: 已填写：{fields}。
unclearSecret: 我无法判断密码或代码从哪里开始、到哪里结束，所以留空了。请自己输入。
nameWarning: 名称中有一个词看起来像密码。名称不会加密，如果它是密码，请删掉。
noField: 这个类型没有密码或代码的字段，所以我没有填。
checkFirst: 在你检查并点 Save 之前，不会保存任何内容。
checkAndSave: 检查并保存
chooseTheType: 选择类型
chooseAnother: 选择其他类型
add: 添加 {name}
saved: 已保存到你的保险库。
cleared: 没有保存。CodeLock 已锁定，所以内容被清除了。
openBackup: 打开备份
openGenerator: 打开密码生成器
openSettings: 打开设置
closest: 最接近的结果：{name}。
words.filler: 我的,我,的,是,有,什么,哪些,哪个,哪里,怎么,怎样,如何,显示,查看,看,查找,查,找,给我,告诉,打开,想,要,需要,请,吗,呢,了,和,所有,全部,记录,账号,帐号,账户,快,把,在,给,帮
words.add: 添加,新增,加上,保存,存一下
words.user: 用户名,邮箱,用户
words.password: 密码,口令
words.pin: 个人识别码,pin码,pin碼
words.forgot: 忘记,忘了,找回
words.reused: 重复,相同,一样
words.weak: 弱,不安全的密码
words.expiring: 到期,过期,续期
words.backup: 备份,恢复
words.strong: 强密码,生成,设置,创建,建议
words.privacy: 隐私,保密,数据,联网,网络,服务器,泄露,离线
words.health: 安全,评分,分数,风险,黑客,检查,保险库
words.count: 多少,几个,几条,总共
words.lock: 锁定,指纹,面部,截屏,截图,密码锁
words.hello: 你好,您好,帮助,谢谢
setAsk: 我可以更改这一项。您点按按钮之前，不会有任何改变。
setSame: 已经是这样设置的了。
setUnclear: 我没看懂要更改什么，所以什么都没有改。
needPasscode: 这会降低应用的保护程度，因此需要您的密码。
setDone: 完成。
undo: 撤销
undone: 已改回原样。
undoLost: 之后又被更改过，所以我保持现状。
change: 更改
on: 开
off: 关
ownScreen: 这需要您在对应的页面上自己操作。我只负责打开它。
openScreen: 打开{screen}
editAsk: 我可以更改“{name}”。
editWhich: 您想更改哪条记录？请点按它。
editOpen: 我没看懂新的内容。表单会显示已保存的内容。
noDelete: 没有删除任何内容。输入完整名称后，我每次删除一条记录。
delAsk: 要删除“{name}”吗？整条记录连同照片都会删除。只有在关闭此聊天之前可以撤销。
delWhich: 您要删除哪条记录？请点按它。目前还没有删除任何内容。
delDone: “{name}”已删除。
delButton: 删除记录
canChange: 我还可以更改记录或设置，例如主题。每次都会先询问您。
xTheme: 为应用选择浅色或深色。
xColor: 选择按钮和图标的颜色。
xText: 让应用中的文字变小或变大。
xScreen: 阻止截屏，并在最近使用的应用列表中隐藏本应用。
xLock: 在所选时间内没有触摸时锁定应用。离开应用时总会锁定。
xClip: 在所选时间后从剪贴板清除已复制的内容。
xFinger: 用指纹或面部代替密码打开保险库。
xAutofill: 在其他应用和网站中填写您保存的登录信息。
words.edit: 更改,修改,改成,改为,改,换成,换,编辑,更新
words.delete: 删除,删掉,移除
words.turnOn: 打开,开启,启用
words.turnOff: 关闭,关掉,停用
words.bigger: 变大,放大,大一点,调大,更大
words.smaller: 变小,缩小,小一点,调小,更小
words.dark: 深色模式,暗色模式,深色主题,夜间模式,深色,暗色,黑暗模式
words.light: 浅色模式,亮色模式,浅色主题,浅色,亮色
words.theme: 主题,外观
words.color: 颜色
words.textSize: 字体大小,文字大小,字体,文字,字号
words.screenshot: 截屏,截图
words.autoLock: 自动锁定,锁定时间,自动上锁
words.clipboard: 剪贴板
words.finger: 指纹,面部解锁,人脸解锁,生物识别
words.passcode: 应用密码,主密码
words.language: 语言
words.autofill: 自动填充,自动填写
words.negation: 不要,不,别,没,无需
words.seconds: 秒
words.also: 把,请,设为,设置为,设置,设成,切换到,切换,应用,后,到,成,一下,调,模式,的
''',
  r'''
code: zh-Hant
name: 繁體中文
askHealth: 我的保險庫有多安全？
askWeak: 顯示弱密碼
askReused: 顯示重複使用的密碼
askExpiring: 什麼快到期了？
askBackup: 我的備份是最新的嗎？
askStrong: 怎樣設定強密碼？
askPrivacy: 我的資料保密嗎？
askFind: 尋找 {name}
found: 這是 {name}。點一下眼睛可以查看隱藏的內容。
foundMany: 找到的記錄：{n}。
foundTop: 找到的記錄：{n}。這裡是最接近的 {k} 筆。請輸入更完整的名稱。
notFound: 找不到名為「{name}」的記錄。請檢查拼字，或輸入名稱的一部分。
findHelp: 輸入記錄的名稱，例如「Gmail」，我來幫你找。
help: 我可以依名稱尋找記錄、新增記錄，並檢查保險庫是否安全。請輸入名稱，或像「新增 Netflix，使用者名稱 asha」這樣輸入。
count: 記錄：{n}。已儲存的密碼：{p}。
strong: 請使用至少 14 個字元，混合字母、數字和符號，每個帳號使用不同的密碼。不要用姓名、生日或電話號碼。密碼產生器可以幫你產生一個。
privacy: 我不需要網路。我只在這支手機上讀取你的記錄來回答，CodeLock 不會儲存或傳送你的問題和我的回答。關閉後，這段對話會清除。只有你自己開始備份時，備份才會離開手機。
forgot: CodeLock 無法找回忘記的密碼鎖，請把它放在安全的地方。如果還記得目前的密碼鎖，可以在設定中變更。
lock: 在設定中，你可以變更密碼鎖、開啟指紋或臉部解鎖、阻止螢幕截圖，並選擇應用程式多快鎖定。
score: 你的安全評分是 {n} 分（滿分 100）。
noPasswords: 還沒有可以檢查的密碼。
issues: 弱密碼：{w}。重複的密碼：{d}。
allGood: 你儲存的密碼都很強，而且各不相同。
nothingToDo: 目前不需要做什麼。
toImprove: 改善方法：
turnOnBiometrics: 開啟指紋或臉部解鎖
turnOnScreenSecurity: 開啟 Screen Security
replacePasswords: 更換弱密碼和重複的密碼
makeBackup: 做一次新的備份
noWeak: 好消息：你沒有弱密碼。
noReused: 好消息：你的密碼各不相同。
weak: 這些密碼很容易被猜到。請打開一筆並變更，先在網站上改，再在這裡改。
reused: 這些記錄使用同一個密碼。一個外洩，其他的也有風險。請為每筆記錄設定不同的密碼。
noExpiring: 未來 {n} 天內沒有到期的內容。
attention: 這些需要注意：
noBackup: 你還沒有做過備份。如果手機遺失，記錄也會遺失。
oldBackup: 距上次備份的天數：{n}。請重新備份，把最近的變更也包含進去。
freshBackup: 是的，你的備份是最新的。距上次備份的天數：{n}。
noTwoFactor: 你沒有儲存 2FA 驗證碼。在記錄中新增「2FA Secret」欄位後，驗證碼會顯示在 CodeLock 中。
twoFactor: 這些記錄有 2FA 驗證碼。打開一筆即可查看。
canAdd: 我可以把它加到 {type}。
newType: {type} 是新類型。點「{button}」會新增這個類型，即使取消，它也會保留。
chooseType: 請選擇記錄的類型。
filled: 已填寫：{fields}。
unclearSecret: 我無法判斷密碼或代碼從哪裡開始、到哪裡結束，所以留空了。請自己輸入。
nameWarning: 名稱中有一個詞看起來像密碼。名稱不會加密，如果它是密碼，請刪掉。
noField: 這個類型沒有密碼或代碼的欄位，所以我沒有填。
checkFirst: 在你檢查並點 Save 之前，不會儲存任何內容。
checkAndSave: 檢查並儲存
chooseTheType: 選擇類型
chooseAnother: 選擇其他類型
add: 新增 {name}
saved: 已儲存到你的保險庫。
cleared: 沒有儲存。CodeLock 已鎖定，所以內容被清除了。
openBackup: 打開備份
openGenerator: 打開密碼產生器
openSettings: 打開設定
closest: 最接近的結果：{name}。
words.filler: 我的,我,的,是,有,什麼,哪些,哪個,哪裡,怎麼,怎樣,如何,顯示,查看,看,尋找,查,找,給我,告訴,打開,想,要,需要,請,嗎,呢,了,和,所有,全部,記錄,帳號,帳戶,快,把,在,給,幫
words.add: 新增,加入,儲存,添加
words.user: 使用者名稱,電子郵件,信箱,使用者
words.password: 密碼,口令
words.pin: 個人識別碼,pin碼,pin码
words.forgot: 忘記,忘了,找回
words.reused: 重複,相同,一樣
words.weak: 弱
words.expiring: 到期,過期,續期
words.backup: 備份,還原
words.strong: 強密碼,產生,設定,建立,建議
words.privacy: 隱私,保密,資料,網路,伺服器,外洩,離線
words.health: 安全,評分,分數,風險,駭客,檢查,保險庫
words.count: 多少,幾個,幾筆,總共
words.lock: 鎖定,指紋,臉部,截圖,密碼鎖
words.hello: 你好,您好,幫助,謝謝
setAsk: 我可以變更這一項。您點按按鈕之前，不會有任何改變。
setSame: 已經是這樣設定的了。
setUnclear: 我沒看懂要變更什麼，所以什麼都沒有改。
needPasscode: 這會降低應用程式的保護程度，因此需要您的密碼。
setDone: 完成。
undo: 復原
undone: 已改回原樣。
undoLost: 之後又被變更過，所以我保持現狀。
change: 變更
on: 開
off: 關
ownScreen: 這需要您在對應的畫面上自己操作。我只負責開啟它。
openScreen: 開啟{screen}
editAsk: 我可以變更「{name}」。
editWhich: 您想變更哪筆記錄？請點按它。
editOpen: 我沒看懂新的內容。表單會顯示已儲存的內容。
noDelete: 沒有刪除任何內容。輸入完整名稱後，我每次刪除一筆記錄。
delAsk: 要刪除「{name}」嗎？整筆記錄連同照片都會刪除。只有在關閉此聊天之前可以復原。
delWhich: 您要刪除哪筆記錄？請點按它。目前還沒有刪除任何內容。
delDone: 「{name}」已刪除。
delButton: 刪除記錄
canChange: 我還可以變更記錄或設定，例如主題。每次都會先詢問您。
xTheme: 為應用程式選擇淺色或深色。
xColor: 選擇按鈕和圖示的顏色。
xText: 讓應用程式中的文字變小或變大。
xScreen: 阻止螢幕截圖，並在最近使用的應用程式清單中隱藏本應用程式。
xLock: 在所選時間內沒有觸碰時鎖定應用程式。離開應用程式時一定會鎖定。
xClip: 在所選時間後從剪貼簿清除已複製的內容。
xFinger: 用指紋或臉部代替密碼開啟保險庫。
xAutofill: 在其他應用程式和網站中填入您儲存的登入資訊。
words.edit: 變更,修改,改成,改為,改,換成,換,編輯,更新
words.delete: 刪除,刪掉,移除
words.turnOn: 打開,開啟,啟用
words.turnOff: 關閉,關掉,停用
words.bigger: 變大,放大,大一點,調大,更大
words.smaller: 變小,縮小,小一點,調小,更小
words.dark: 深色模式,暗色模式,深色主題,夜間模式,深色,暗色
words.light: 淺色模式,亮色模式,淺色主題,淺色,亮色
words.theme: 主題,外觀
words.color: 顏色
words.textSize: 字體大小,文字大小,字體,文字,字型
words.screenshot: 螢幕截圖,截圖
words.autoLock: 自動鎖定,鎖定時間,自動上鎖
words.clipboard: 剪貼簿
words.finger: 指紋,臉部解鎖,生物辨識
words.passcode: 應用程式密碼,主密碼
words.language: 語言
words.autofill: 自動填入,自動填寫
words.negation: 不要,不,別,沒,無需
words.seconds: 秒
words.also: 把,請,設為,設定為,設定,設成,切換到,切換,應用程式,後,到,成,一下,調,模式,的
''',
  r'''
code: ja
name: 日本語
askHealth: 私の保管庫はどのくらい安全？
askWeak: 弱いパスワードを表示
askReused: 使い回しのパスワードを表示
askExpiring: もうすぐ期限が切れるものは？
askBackup: バックアップは最新？
askStrong: 強いパスワードの作り方は？
askPrivacy: データは他人に見られない？
askFind: {name} を探す
found: {name} はこちらです。隠れた値を見るには目のマークをタップしてください。
foundMany: 見つかった記録：{n}件。
foundTop: 見つかった記録：{n}件。近いものを{k}件表示します。名前をもう少し入力してください。
notFound: 「{name}」という記録は見つかりませんでした。つづりを確認するか、名前の一部を入力してください。
findHelp: 「Gmail」のように記録の名前を入力すると、探します。
help: 名前で記録を探したり、新しい記録を追加したり、保管庫の安全性を確認したりできます。名前か、「Netflixを追加、ユーザー名 asha」のように入力してください。
count: 記録：{n}件。保存したパスワード：{p}件。
strong: 文字、数字、記号を混ぜて14文字以上にし、アカウントごとに違うパスワードを使ってください。名前、誕生日、電話番号は避けましょう。生成ツールが作ってくれます。
privacy: インターネットなしで動きます。答えるためにこのスマホの中だけで記録を読みます。CodeLockは質問も回答も保存や送信をしません。このチャットは閉じると消えます。バックアップがスマホの外に出るのは、あなたが始めたときだけです。
forgot: 忘れたパスコードをCodeLockで取り戻すことはできません。安全な場所に控えてください。今のパスコードがわかれば、設定で変更できます。
lock: 設定では、パスコードの変更、指紋や顔でのロック解除、スクリーンショットの禁止、ロックまでの時間の選択ができます。
score: セキュリティスコアは100点中{n}点です。
noPasswords: 確認できるパスワードはまだありません。
issues: 弱いパスワード：{w}件。使い回し：{d}件。
allGood: 保存したパスワードはどれも強く、すべて違います。
nothingToDo: 今は何もする必要はありません。
toImprove: 改善するには：
turnOnBiometrics: 指紋や顔でのロック解除をオンにする
turnOnScreenSecurity: Screen Securityをオンにする
replacePasswords: 弱いパスワードと使い回しを変更する
makeBackup: 新しいバックアップを作る
noWeak: 弱いパスワードはありません。
noReused: パスワードはすべて違います。
weak: これらのパスワードは推測されやすいものです。1件開いて、先にサイトで、次にここで変更してください。
reused: これらの記録は同じパスワードを使っています。1つ漏れるとほかも危険です。それぞれ別のパスワードにしてください。
noExpiring: 今後{n}日以内に期限が切れるものはありません。
attention: 確認が必要なもの：
noBackup: まだバックアップがありません。このスマホをなくすと記録も失われます。
oldBackup: 前回のバックアップからの日数：{n}。最近の変更も含めるため、新しく作ってください。
freshBackup: はい、バックアップは最新です。前回からの日数：{n}。
noTwoFactor: 保存した2FAコードはありません。記録に「2FA Secret」欄を追加すると、CodeLockにコードが表示されます。
twoFactor: これらの記録には2FAコードがあります。開くと表示されます。
canAdd: {type} に追加できます。
newType: {type} は新しい種類です。「{button}」で追加され、キャンセルしても残ります。
chooseType: 記録の種類を選んでください。
filled: 入力済み：{fields}。
unclearSecret: パスワードやコードの始まりと終わりがわからなかったので、空欄にしました。自分で入力してください。
nameWarning: 名前の中にパスワードのような言葉があります。名前は暗号化されないので、パスワードなら消してください。
noField: この種類にはパスワードやコードの欄がないため、入れていません。
checkFirst: 確認してSaveをタップするまで、何も保存されません。
checkAndSave: 確認して保存
chooseTheType: 種類を選ぶ
chooseAnother: 別の種類を選ぶ
add: {name} を追加
saved: 保管庫に保存しました。
cleared: 保存していません。CodeLockがロックされたため、消去しました。
openBackup: バックアップを開く
openGenerator: パスワード生成を開く
openSettings: 設定を開く
closest: 最も近い名前：{name}。
words.filler: 私の,私,僕,の,は,が,を,に,で,と,も,ある,です,ます,何,なに,どれ,どこ,いつ,どう,どのくらい,表示,見せて,見たい,探して,探す,教えて,開いて,ください,欲しい,全部,すべて,もうすぐ,記録,アカウント,して,か,みせて
words.add: 追加して,追加,登録して,登録,保存して,保存
words.user: ユーザー名,ユーザーネーム,メールアドレス,メール
words.password: パスワード,暗証,パスコード
words.pin: 暗証番号,ピン,pinコード
words.forgot: 忘れた,忘れ,思い出せ
words.reused: 使い回し,同じ,重複
words.weak: 弱い,危ない
words.expiring: 期限,切れる,更新
words.backup: バックアップ,復元
words.strong: 強い,作り方,作る,作って,生成,新しい,コツ
words.privacy: プライバシー,データ,個人情報,インターネット,ネット,オフライン,サーバー,漏れ
words.health: 安全,セキュリティ,スコア,点数,危険,ハッキング,確認
words.count: いくつ,何件,合計
words.lock: ロック,指紋,顔,スクリーンショット,パスコード
words.hello: こんにちは,ヘルプ,助けて,ありがとう
setAsk: これを変更できます。ボタンをタップするまで何も変わりません。
setSame: すでにそのように設定されています。
setUnclear: 何を変更するのか分からなかったため、何も変更していません。
needPasscode: アプリの保護が弱くなるため、パスコードが必要です。
setDone: 完了しました。
undo: 元に戻す
undone: 元に戻しました。
undoLost: その後また変更されたため、そのままにしました。
change: 変更
on: オン
off: オフ
ownScreen: これは専用の画面でご自身で行ってください。私はその画面を開くだけです。
openScreen: {screen}を開く
editAsk: 「{name}」を変更できます。
editWhich: どの記録を変更しますか？タップしてください。
editOpen: 新しい内容が分かりませんでした。保存済みの内容でフォームが開きます。
noDelete: 何も削除していません。正式な名前を入力すると、記録を1件ずつ削除します。
delAsk: 「{name}」を削除しますか？記録全体が写真ごと削除されます。元に戻せるのは、このチャットを閉じるまでです。
delWhich: どの記録を削除しますか？タップしてください。まだ何も削除していません。
delDone: 「{name}」を削除しました。
delButton: 記録を削除
canChange: 記録やテーマなどの設定も変更できます。必ず先に確認します。
xTheme: アプリの明るい色か暗い色を選びます。
xColor: ボタンとアイコンの色を選びます。
xText: アプリの文字を小さく、または大きくします。
xScreen: スクリーンショットを防ぎ、最近使ったアプリの一覧でアプリを隠します。
xLock: 選んだ時間アプリに触れないとロックします。アプリを離れると必ずロックします。
xClip: コピーした値を、選んだ時間の後にクリップボードから消します。
xFinger: パスコードの代わりに指紋や顔で保管庫を開きます。
xAutofill: ほかのアプリやウェブサイトで、保存したログイン情報を入力します。
words.edit: 変更,編集,変えて,変える,更新
words.delete: 削除,消して,消去
words.turnOn: オン,有効
words.turnOff: オフ,無効
words.bigger: 大きく,拡大
words.smaller: 小さく,縮小
words.dark: ダークモード,ダークテーマ,ダーク,夜間モード,暗く
words.light: ライトモード,ライトテーマ,ライト,明るく
words.theme: テーマ,外観
words.color: 色,カラー
words.textSize: 文字サイズ,文字の大きさ,文字,フォント
words.screenshot: スクリーンショット,スクショ
words.autoLock: 自動ロック,オートロック,ロック時間
words.clipboard: クリップボード
words.finger: 指紋,指紋認証,顔認証,生体認証
words.passcode: パスコード
words.language: 言語
words.autofill: 自動入力
words.negation: ない,しない,ないで,しないで,なし,ません,やめて
words.seconds: 秒
words.also: にして,にする,してください,ください,して,する,に,を,の,は,モード,設定,アプリ,後,で
''',
  r'''
code: ko
name: 한국어
askHealth: 내 보관함은 얼마나 안전해?
askWeak: 약한 비밀번호 보여줘
askReused: 중복된 비밀번호 보여줘
askExpiring: 곧 만료되는 게 뭐야?
askBackup: 내 백업은 최신이야?
askStrong: 강한 비밀번호는 어떻게 만들어?
askPrivacy: 내 데이터는 비공개야?
askFind: {name} 찾기
found: {name}입니다. 숨겨진 값을 보려면 눈 아이콘을 누르세요.
foundMany: 찾은 기록: {n}개.
foundTop: 찾은 기록: {n}개. 가장 가까운 {k}개입니다. 이름을 더 입력해 주세요.
notFound: "{name}"라는 기록을 찾지 못했습니다. 철자를 확인하거나 이름의 일부를 입력해 주세요.
findHelp: "Gmail"처럼 기록 이름을 입력하면 찾아 드립니다.
help: 이름으로 기록을 찾고, 새 기록을 추가하고, 보관함이 얼마나 안전한지 확인할 수 있습니다. 이름을 입력하거나 "Netflix 추가, 사용자 이름 asha"처럼 입력해 보세요.
count: 기록: {n}개. 저장된 비밀번호: {p}개.
strong: 문자, 숫자, 기호를 섞어 14자 이상으로 하고 계정마다 다른 비밀번호를 쓰세요. 이름, 생일, 전화번호는 피하세요. 생성기가 만들어 드립니다.
privacy: 저는 인터넷 없이 작동합니다. 답하기 위해 이 휴대폰에서만 기록을 읽으며, CodeLock은 질문이나 답변을 저장하거나 보내지 않습니다. 이 대화는 닫으면 지워집니다. 백업은 직접 시작할 때만 휴대폰 밖으로 나갑니다.
forgot: CodeLock은 잊어버린 암호를 복구할 수 없으니 안전한 곳에 보관하세요. 현재 암호를 알고 있다면 설정에서 바꿀 수 있습니다.
lock: 설정에서 암호를 바꾸고, 지문이나 얼굴 잠금 해제를 켜고, 스크린샷을 막고, 앱이 얼마나 빨리 잠길지 고를 수 있습니다.
score: 보안 점수는 100점 중 {n}점입니다.
noPasswords: 아직 확인할 비밀번호가 없습니다.
issues: 약한 비밀번호: {w}개. 중복된 비밀번호: {d}개.
allGood: 저장된 비밀번호가 모두 강하고 서로 다릅니다.
nothingToDo: 지금은 할 일이 없습니다.
toImprove: 개선하려면:
turnOnBiometrics: 지문이나 얼굴 잠금 해제 켜기
turnOnScreenSecurity: Screen Security 켜기
replacePasswords: 약하거나 중복된 비밀번호 바꾸기
makeBackup: 새 백업 만들기
noWeak: 약한 비밀번호가 없습니다.
noReused: 모든 비밀번호가 서로 다릅니다.
weak: 추측하기 쉬운 비밀번호입니다. 하나를 열어 먼저 웹사이트에서, 그다음 여기에서 바꾸세요.
reused: 이 기록들은 같은 비밀번호를 씁니다. 하나가 유출되면 나머지도 위험합니다. 각각 다른 비밀번호로 바꾸세요.
noExpiring: 앞으로 {n}일 안에 만료되는 것이 없습니다.
attention: 확인이 필요합니다:
noBackup: 아직 백업이 없습니다. 이 휴대폰을 잃어버리면 기록도 사라집니다.
oldBackup: 마지막 백업 후 지난 일수: {n}. 최근 변경도 포함되도록 새로 만드세요.
freshBackup: 네, 백업이 최신입니다. 마지막 백업 후 지난 일수: {n}.
noTwoFactor: 저장된 2FA 코드가 없습니다. 기록에 "2FA Secret" 항목을 추가하면 CodeLock에 코드가 표시됩니다.
twoFactor: 이 기록에는 2FA 코드가 있습니다. 하나를 열어 확인하세요.
canAdd: {type}에 추가할 수 있습니다.
newType: {type}은(는) 새 유형입니다. "{button}"을 누르면 추가되고, 취소해도 남습니다.
chooseType: 기록 유형을 고르세요.
filled: 입력됨: {fields}.
unclearSecret: 비밀번호나 코드가 어디서 시작하고 끝나는지 알 수 없어 비워 두었습니다. 직접 입력해 주세요.
nameWarning: 이름에 비밀번호처럼 보이는 단어가 있습니다. 이름은 암호화되지 않으니 비밀번호라면 지우세요.
noField: 이 유형에는 비밀번호나 코드 항목이 없어 넣지 않았습니다.
checkFirst: 확인하고 Save를 누르기 전에는 아무것도 저장되지 않습니다.
checkAndSave: 확인하고 저장
chooseTheType: 유형 선택
chooseAnother: 다른 유형 선택
add: {name} 추가
saved: 보관함에 저장했습니다.
cleared: 저장하지 않았습니다. CodeLock이 잠겨 내용을 지웠습니다.
openBackup: 백업 열기
openGenerator: 비밀번호 생성기 열기
openSettings: 설정 열기
closest: 가장 비슷한 이름: {name}.
words.filler: 내,나의,제,나,저,은,는,이,가,을,를,의,에,뭐,뭐야,무엇,어떤,어디,언제,어떻게,얼마나,보여줘,보여,보기,찾아줘,찾아,찾기,알려줘,열어줘,열기,원해,필요해,모든,전부,있어,기록,계정,곧,좀,주세요
words.add: 추가해줘,추가해,추가,저장해줘,저장해,저장
words.user: 사용자 이름,사용자명,아이디,이메일
words.password: 비밀번호,비번,패스워드,암호
words.pin: 핀,핀번호
words.forgot: 잊어*,잊었*,까먹*,복구
words.reused: 중복*,같은,재사용*
words.weak: 약한,취약*
words.expiring: 만료*,갱신
words.backup: 백업*,복원
words.strong: 강한,강력한,만들*,새,생성*,추천,팁
words.privacy: 비공개*,개인정보,데이터*,인터넷,서버,유출,오프라인
words.health: 안전*,보안*,점수,위험*,해킹*,확인
words.count: 몇,몇개,총
words.lock: 잠금,지문,얼굴,스크린샷,암호
words.hello: 안녕,안녕하세요,도움말,도와줘,고마워
setAsk: 이것을 변경할 수 있습니다. 버튼을 누르기 전에는 아무것도 바뀌지 않습니다.
setSame: 이미 그렇게 설정되어 있습니다.
setUnclear: 무엇을 바꿀지 이해하지 못해서 아무것도 바꾸지 않았습니다.
needPasscode: 앱의 보호가 약해지므로 암호 코드가 필요합니다.
setDone: 완료했습니다.
undo: 실행 취소
undone: 이전 상태로 되돌렸습니다.
undoLost: 나중에 다시 변경되어서 그대로 두었습니다.
change: 변경
on: 켜짐
off: 꺼짐
ownScreen: 이것은 해당 화면에서 직접 하셔야 합니다. 저는 화면만 열어 드립니다.
openScreen: {screen} 열기
editAsk: "{name}" 항목을 변경할 수 있습니다.
editWhich: 어떤 기록을 변경할까요? 눌러 주세요.
editOpen: 새 값을 이해하지 못했습니다. 저장된 값으로 양식이 열립니다.
noDelete: 아무것도 삭제하지 않았습니다. 전체 이름을 입력하면 한 번에 기록 하나를 삭제합니다.
delAsk: {name} 기록을 삭제할까요? 기록 전체가 사진과 함께 삭제됩니다. 이 채팅을 닫기 전까지만 되돌릴 수 있습니다.
delWhich: 어떤 기록을 삭제할까요? 눌러서 선택하세요. 아직 아무것도 삭제하지 않았습니다.
delDone: {name} 기록을 삭제했습니다.
delButton: 기록 삭제
canChange: 기록이나 테마 같은 설정도 변경할 수 있습니다. 항상 먼저 물어봅니다.
xTheme: 앱의 밝은 색이나 어두운 색을 고릅니다.
xColor: 버튼과 아이콘의 색을 고릅니다.
xText: 앱의 글자를 작게 또는 크게 합니다.
xScreen: 스크린샷을 막고 최근 앱 목록에서 앱을 숨깁니다.
xLock: 선택한 시간 동안 건드리지 않으면 앱을 잠급니다. 앱을 나가면 항상 잠깁니다.
xClip: 복사한 값을 선택한 시간 후에 클립보드에서 지웁니다.
xFinger: 암호 코드 대신 지문이나 얼굴로 보관함을 엽니다.
xAutofill: 다른 앱과 웹사이트에 저장된 로그인을 채웁니다.
words.edit: 변경,변경해,바꿔,바꿔줘,바꾸기,수정,수정해
words.delete: 삭제,삭제해,지워,지워줘
words.turnOn: 켜,켜줘,켜기,켜세요
words.turnOff: 꺼,꺼줘,끄기,끄세요
words.bigger: 크게,확대
words.smaller: 작게,축소
words.dark: 다크 모드,다크모드,어두운 테마,다크,어둡게,야간 모드
words.light: 라이트 모드,라이트모드,밝은 테마,라이트,밝게
words.theme: 테마
words.color: 색상,색깔,색
words.textSize: 글자 크기,글씨 크기,글자,글씨,글꼴
words.screenshot: 스크린샷,화면 캡처
words.autoLock: 자동 잠금,자동잠금,잠금 시간
words.clipboard: 클립보드
words.finger: 지문,얼굴 인식,생체 인증
words.passcode: 암호 코드
words.language: 언어
words.autofill: 자동 완성,자동완성,자동 입력
words.negation: 안,말고,마,마세요,말아,말아줘,않게,못
words.seconds: 초
words.also: 해,해줘,하기,으로,로,모드,설정,앱,후,후에,을,를
''',
  r'''
code: th
name: ไทย
askHealth: ห้องนิรภัยของฉันปลอดภัยแค่ไหน
askWeak: แสดงรหัสผ่านที่อ่อนแอ
askReused: แสดงรหัสผ่านที่ใช้ซ้ำ
askExpiring: อะไรกำลังจะหมดอายุ
askBackup: ข้อมูลสำรองของฉันเป็นปัจจุบันไหม
askStrong: สร้างรหัสผ่านที่แข็งแรงอย่างไร
askPrivacy: ข้อมูลของฉันเป็นส่วนตัวไหม
askFind: ค้นหา {name}
found: นี่คือ {name} แตะรูปตาเพื่อดูค่าที่ซ่อนอยู่
foundMany: รายการที่พบ: {n}
foundTop: รายการที่พบ: {n} นี่คือ {k} รายการที่ใกล้เคียงที่สุด พิมพ์ชื่อเพิ่มอีก
notFound: ไม่พบรายการชื่อ "{name}" ตรวจตัวสะกดหรือพิมพ์บางส่วนของชื่อ
findHelp: พิมพ์ชื่อรายการ เช่น "Gmail" แล้วฉันจะค้นหาให้
help: ฉันค้นหารายการตามชื่อ เพิ่มรายการใหม่ และตรวจความปลอดภัยของห้องนิรภัยได้ พิมพ์ชื่อ หรือพิมพ์แบบ "เพิ่ม Netflix ชื่อผู้ใช้ asha"
count: รายการ: {n} รหัสผ่านที่บันทึกไว้: {p}
strong: ใช้อย่างน้อย 14 ตัว ผสมตัวอักษร ตัวเลข และสัญลักษณ์ และใช้รหัสผ่านต่างกันในแต่ละบัญชี เลี่ยงชื่อ วันเกิด และเบอร์โทร ตัวสร้างรหัสผ่านทำให้คุณได้
privacy: ฉันทำงานโดยไม่ใช้อินเทอร์เน็ต ฉันอ่านรายการของคุณในโทรศัพท์นี้เพื่อตอบ และ CodeLock ไม่บันทึกหรือส่งคำถามของคุณหรือคำตอบของฉัน แชตนี้จะถูกล้างเมื่อปิด ข้อมูลสำรองออกจากโทรศัพท์เมื่อคุณเริ่มสำรองเองเท่านั้น
forgot: CodeLock กู้รหัสล็อกที่ลืมไม่ได้ จึงควรเก็บไว้ในที่ปลอดภัย หากยังรู้รหัสปัจจุบัน คุณเปลี่ยนได้ในการตั้งค่า
lock: ในการตั้งค่า คุณเปลี่ยนรหัสล็อก เปิดการปลดล็อกด้วยลายนิ้วมือหรือใบหน้า บล็อกการจับภาพหน้าจอ และเลือกว่าแอปจะล็อกเร็วแค่ไหน
score: คะแนนความปลอดภัยของคุณคือ {n} จาก 100
noPasswords: ยังไม่มีรหัสผ่านให้ตรวจ
issues: รหัสผ่านอ่อนแอ: {w} ใช้ซ้ำ: {d}
allGood: รหัสผ่านของคุณแข็งแรงและไม่ซ้ำกันเลย
nothingToDo: ตอนนี้ไม่ต้องทำอะไร
toImprove: วิธีทำให้ดีขึ้น:
turnOnBiometrics: เปิดการปลดล็อกด้วยลายนิ้วมือหรือใบหน้า
turnOnScreenSecurity: เปิด Screen Security
replacePasswords: เปลี่ยนรหัสผ่านที่อ่อนแอและใช้ซ้ำ
makeBackup: สร้างข้อมูลสำรองใหม่
noWeak: ข่าวดี: ไม่มีรหัสผ่านใดอ่อนแอ
noReused: ข่าวดี: รหัสผ่านทุกตัวไม่ซ้ำกัน
weak: รหัสผ่านเหล่านี้เดาง่าย เปิดรายการหนึ่งแล้วเปลี่ยน เริ่มที่เว็บไซต์ก่อน แล้วค่อยเปลี่ยนที่นี่
reused: รายการเหล่านี้ใช้รหัสผ่านเดียวกัน ถ้าตัวหนึ่งรั่ว ตัวอื่นก็เสี่ยงด้วย ตั้งรหัสผ่านแยกให้แต่ละรายการ
noExpiring: ไม่มีอะไรหมดอายุใน {n} วันข้างหน้า
attention: รายการเหล่านี้ต้องดูแล:
noBackup: คุณยังไม่ได้สำรองข้อมูล ถ้าโทรศัพท์นี้หาย รายการของคุณก็หายด้วย
oldBackup: จำนวนวันตั้งแต่สำรองครั้งล่าสุด: {n} สำรองใหม่เพื่อให้มีการเปลี่ยนแปลงล่าสุด
freshBackup: ใช่ ข้อมูลสำรองของคุณเป็นปัจจุบัน จำนวนวันตั้งแต่ครั้งล่าสุด: {n}
noTwoFactor: คุณไม่มีรหัส 2FA ที่บันทึกไว้ เพิ่มช่อง "2FA Secret" ในรายการ แล้วรหัสจะแสดงใน CodeLock
twoFactor: รายการเหล่านี้มีรหัส 2FA เปิดรายการเพื่อดู
canAdd: ฉันเพิ่มรายการนี้ใน {type} ได้
newType: {type} เป็นประเภทใหม่ "{button}" จะเพิ่มประเภทนี้ และจะยังอยู่แม้คุณยกเลิก
chooseType: เลือกประเภทของรายการ
filled: กรอกแล้ว: {fields}
unclearSecret: ฉันบอกไม่ได้ว่ารหัสผ่านหรือรหัสเริ่มหรือจบตรงไหน จึงเว้นว่างไว้ โปรดพิมพ์เอง
nameWarning: คำหนึ่งในชื่อดูเหมือนรหัสผ่าน ชื่อไม่ได้เข้ารหัส ถ้าเป็นรหัสผ่านให้ลบออก
noField: ประเภทนี้ไม่มีช่องสำหรับรหัสผ่านหรือรหัส ฉันจึงไม่ได้ใส่
checkFirst: จะยังไม่บันทึกจนกว่าคุณจะตรวจและแตะ Save
checkAndSave: ตรวจและบันทึก
chooseTheType: เลือกประเภท
chooseAnother: เลือกประเภทอื่น
add: เพิ่ม {name}
saved: บันทึกในห้องนิรภัยของคุณแล้ว
cleared: ไม่ได้บันทึก CodeLock ล็อกแล้ว จึงล้างข้อมูลนี้
openBackup: เปิดการสำรองข้อมูล
openGenerator: เปิดตัวสร้างรหัสผ่าน
openSettings: เปิดการตั้งค่า
closest: ชื่อที่ใกล้เคียงที่สุด: {name}
words.filler: ของฉัน,ของผม,ฉัน,ผม,ของ,คือ,เป็น,มี,อะไร,ไหน,ที่ไหน,เมื่อไหร่,อย่างไร,ยังไง,แค่ไหน,แสดง,ดู,ค้นหา,หา,ขอ,ให้,บอก,เปิด,อยาก,ต้องการ,ทั้งหมด,ที่,กำลังจะ,รายการ,บัญชี,หน่อย,ครับ,ค่ะ,ไหม,ที่ใช้,ใช้
words.add: เพิ่ม,บันทึก
words.user: ชื่อผู้ใช้,ผู้ใช้,อีเมล
words.password: รหัสผ่าน,พาสเวิร์ด,รหัส
words.pin: พิน,รหัสพิน,รหัส pin
words.forgot: ลืม,กู้รหัส
words.reused: ซ้ำ,เหมือนกัน
words.weak: อ่อนแอ,อ่อน,ไม่ดี
words.expiring: หมดอายุ,ต่ออายุ
words.backup: สำรอง,กู้คืน
words.strong: แข็งแรง,สร้าง,ใหม่,แนะนำ
words.privacy: ส่วนตัว,ข้อมูล,อินเทอร์เน็ต,เน็ต,เซิร์ฟเวอร์,เชื่อใจ,ออฟไลน์
words.health: ปลอดภัย,คะแนน,เสี่ยง,แฮก,ตรวจ
words.count: กี่,เท่าไหร่,จำนวน
words.lock: ล็อก,ลายนิ้วมือ,ใบหน้า,จับภาพ
words.hello: สวัสดี,ช่วยเหลือ,ช่วยด้วย,ขอบคุณ
setAsk: ฉันเปลี่ยนสิ่งนี้ได้ จะไม่มีอะไรเปลี่ยนจนกว่าคุณจะแตะปุ่ม
setSame: ตั้งค่าไว้แบบนี้อยู่แล้ว
setUnclear: ฉันไม่เข้าใจว่าต้องเปลี่ยนอะไร จึงไม่ได้เปลี่ยนอะไรเลย
needPasscode: การทำแบบนี้ทำให้แอปปลอดภัยน้อยลง จึงต้องใช้รหัสผ่านเข้าแอปของคุณ
setDone: เรียบร้อย
undo: เลิกทำ
undone: เปลี่ยนกลับแล้ว
undoLost: มีการเปลี่ยนอีกครั้งหลังจากนั้น ฉันจึงปล่อยไว้ตามเดิม
change: เปลี่ยน
on: เปิด
off: ปิด
ownScreen: สิ่งนี้คุณต้องทำเองในหน้าจอของมัน ฉันแค่เปิดให้
openScreen: เปิด {screen}
editAsk: ฉันเปลี่ยน {name} ได้
editWhich: คุณต้องการเปลี่ยนรายการไหน แตะที่รายการนั้น
editOpen: ฉันไม่เข้าใจค่าใหม่ แบบฟอร์มจะเปิดพร้อมค่าที่บันทึกไว้
noDelete: ยังไม่มีอะไรถูกลบ ฉันลบได้ครั้งละหนึ่งรายการ เมื่อคุณพิมพ์ชื่อเต็มของรายการนั้น
delAsk: ลบ {name} ไหม รายการทั้งหมดจะถูกลบพร้อมรูปภาพ คุณเลิกทำได้จนกว่าจะปิดแชทนี้เท่านั้น
delWhich: ต้องการลบรายการใด แตะที่รายการนั้น ยังไม่มีอะไรถูกลบ
delDone: ลบ {name} แล้ว
delButton: ลบรายการ
canChange: ฉันเปลี่ยนรายการหรือการตั้งค่า เช่น ธีม ได้ด้วย ฉันจะถามก่อนเสมอ
xTheme: เลือกสีสว่างหรือสีเข้มสำหรับแอป
xColor: เลือกสีของปุ่มและไอคอน
xText: ทำให้ตัวอักษรในแอปเล็กลงหรือใหญ่ขึ้น
xScreen: บล็อกการจับภาพหน้าจอและซ่อนแอปในรายการแอปล่าสุด
xLock: ล็อกแอปเมื่อไม่มีการแตะตามเวลาที่เลือก แอปจะล็อกเสมอเมื่อคุณออกจากแอป
xClip: ลบค่าที่คัดลอกออกจากคลิปบอร์ดหลังเวลาที่เลือก
xFinger: เปิดตู้นิรภัยด้วยลายนิ้วมือหรือใบหน้าแทนรหัสผ่านเข้าแอป
xAutofill: กรอกข้อมูลเข้าสู่ระบบที่บันทึกไว้ในแอปและเว็บไซต์อื่น
words.edit: เปลี่ยน,แก้ไข,แก้,อัปเดต
words.delete: ลบ
words.turnOn: เปิด,เปิดใช้
words.turnOff: ปิด,ปิดใช้
words.bigger: ใหญ่ขึ้น,ใหญ่,เพิ่ม
words.smaller: เล็กลง,เล็ก,ลด
words.dark: โหมดมืด,ธีมมืด,โหมดกลางคืน,มืด
words.light: โหมดสว่าง,ธีมสว่าง,สว่าง
words.theme: ธีม
words.color: สี
words.textSize: ขนาดตัวอักษร,ขนาดข้อความ,ตัวอักษร,ตัวหนังสือ,ฟอนต์
words.screenshot: ภาพหน้าจอ,แคปหน้าจอ,จับภาพหน้าจอ
words.autoLock: ล็อกอัตโนมัติ,เวลาล็อก
words.clipboard: คลิปบอร์ด
words.finger: ลายนิ้วมือ,สแกนนิ้ว,สแกนใบหน้า
words.passcode: รหัสเข้าแอป
words.language: ภาษา
words.autofill: กรอกอัตโนมัติ,ป้อนอัตโนมัติ
words.negation: ไม่,อย่า,ห้าม
words.seconds: วินาที
words.also: ให้,เป็น,ทำ,ตั้งค่า,ตั้ง,โหมด,แอป,หลัง,ที,หน่อย
''',
];
