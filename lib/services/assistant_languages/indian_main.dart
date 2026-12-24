/// English, Gujarati and Hindi. See [AssistantLanguage] for the format.
const indianMain = [
  r'''
code: en
name: English
askHealth: How safe is my vault?
askWeak: Show weak passwords
askReused: Show reused passwords
askExpiring: What is expiring soon?
askBackup: Is my backup up to date?
askStrong: How do I make a strong password?
askPrivacy: Does my data stay private?
askFind: Find {name}
found: Here is {name}. Tap the eye to show a hidden value.
foundMany: Matching records: {n}.
foundTop: Matching records: {n}. Here are the closest {k}. Type more of the name to narrow it down.
notFound: I could not find a record named "{name}". Check the spelling, or type part of the name you saved it under.
findHelp: Type the name of a record, for example "Gmail" or "SBI", and I will find it.
help: I can find a record by name, add a new one and check how safe your vault is. Type a name, or something like "Add Netflix, username asha".
count: Records: {n}. Saved passwords: {p}.
strong: Use at least 14 characters, mix letters, numbers and symbols, and use a different password for every account. Avoid names, birthdays and phone numbers. The generator makes one for you.
privacy: I work without internet. I read your records on this phone to answer you, and CodeLock does not save or send your questions or my answers. This chat is cleared when you close it. Backups leave the phone only when you start one.
forgot: CodeLock cannot recover a forgotten passcode, so keep it somewhere safe. If you still know the current one, you can change it in Settings.
lock: In Settings you can change your passcode, turn on fingerprint or face unlock, block screenshots and choose how quickly the app locks.
score: Your security score is {n} out of 100.
noPasswords: There are no saved passwords to check yet.
issues: Weak passwords: {w}. Reused passwords: {d}.
allGood: Your saved passwords are strong and all different.
nothingToDo: Nothing needs your attention.
toImprove: To improve it:
turnOnBiometrics: Turn on fingerprint or face unlock
turnOnScreenSecurity: Turn on Screen Security
replacePasswords: Replace weak and reused passwords
makeBackup: Make a new backup
noWeak: Good news: none of your saved passwords are weak.
noReused: Good news: every saved password is different.
weak: These passwords are easy to guess. Open one and change it, first on the website and then here.
reused: These records share a password. If one leaks, the others are at risk too. Give each one its own password.
noExpiring: Nothing with an expiry date needs attention in the next {n} days.
attention: These need attention:
noBackup: You have not made a backup yet. If this phone is lost, your records are lost with it.
oldBackup: Days since your last backup: {n}. Make a new one so recent changes are included.
freshBackup: Yes, your backup is up to date. Days since the last one: {n}.
noTwoFactor: You have no 2FA codes saved. Add a "2FA Secret" field to a record and its code will appear in CodeLock.
twoFactor: These records have a 2FA code. Open one to see it.
canAdd: I can add this to {type}.
newType: {type} is a new type. "{button}" adds it, and it stays even if you cancel.
chooseType: Choose the type of record.
filled: Filled in: {fields}.
unclearSecret: I could not tell where the password or code starts or ends, so I left it empty. Type it yourself.
nameWarning: A word in the name looks like a password. The name is not encrypted, so take that word out if it is one.
noField: The password or code does not fit a field of this type, so I left it out.
checkFirst: Nothing is saved until you check it and tap Save.
checkAndSave: Check and save
chooseTheType: Choose the type
chooseAnother: Choose another type
add: Add {name}
saved: Saved in your vault.
cleared: Not saved. CodeLock locked, so this was cleared.
openBackup: Open Backup & Data
openGenerator: Open password generator
openSettings: Open Settings
closest: Closest match: {name}.
words.filler: the,my,is,are,do,does,have,what,which,where,how,please,show,find,give,tell,open,need,want,all,any,with,for,your,you,can,i,a,an,to,of,in,on,it,up,date,me,was,when,who,am,be,if,not,this,that,did,could,would,has,get,see,about,record,records,account,vault,stay,soon,work,works,without
words.add: add,save
words.user: username
words.password: password,passwords
words.pin: pin
words.forgot: forgot,forget,forgotten,recover
words.reused: reused,reuse,reusing,duplicate,duplicates,same,repeated,repeat
words.weak: weak,weakest,bad
words.expiring: expire,expires,expired,expiring,expiry,renew,renewal,due
words.backup: backup,backups,back,restore,drive,export
words.strong: strong,stronger,tip,tips,better,improve,create,make,generate,generator,random,new,suggest
words.privacy: private,privacy,offline,internet,online,server,upload,leak,trust,data,share,policy
words.health: secure,security,safe,safety,score,health,audit,check,hack,hacked,risk,secutiy,securty
words.count: many,count,total
words.lock: lock,autolock,fingerprint,face,biometric,screenshot,screenshots,passcode
words.hello: hi,hello,hey,help,thanks
setAsk: I can change this. Nothing changes until you tap the button.
setSame: It is already set like this.
setUnclear: I could not tell what to change, so nothing was changed.
needPasscode: This makes the app less protected, so your passcode is needed.
setDone: Done.
undo: Undo
undone: Changed back.
undoLost: It was changed again later, so I left it as it is.
change: Change
on: On
off: Off
ownScreen: You do this yourself on its own screen. I only open it.
openScreen: Open {screen}
editAsk: I can change {name}.
editWhich: Which record do you want to change? Tap it.
editOpen: I could not tell the new value. The form opens with the saved values.
noDelete: Nothing was deleted. I delete one record at a time, when you type its full name.
delAsk: Delete {name}? The whole record goes, with its photos. You can undo this only until you close this chat.
delWhich: Which record do you want to delete? Tap it. Nothing is deleted yet.
delDone: {name} is deleted.
delButton: Delete record
canChange: I can also change a record or a setting, such as the theme. I always ask first.
xTheme: Choose light or dark colors for the app.
xColor: Choose the color of buttons and icons.
xText: Makes the text in the app smaller or bigger.
xScreen: Blocks screenshots and hides the app in the list of recent apps.
xLock: Locks the app when it is not touched for the chosen time. It always locks when you leave the app.
xClip: Clears a copied value from the clipboard after the chosen time.
xFinger: Opens the vault with your fingerprint or face instead of the passcode.
xAutofill: Fills your saved logins in other apps and websites.
words.edit: change,edit,update,replace,modify
words.delete: delete,remove,erase
words.turnOn: on,enable,activate,allow
words.turnOff: off,disable,deactivate,block
words.bigger: bigger,larger,large,big,increase
words.smaller: smaller,small,decrease,reduce
words.dark: dark mode,dark theme,dark,night mode
words.light: light mode,light theme,light,day mode
words.theme: theme,appearance
words.color: color,colour,accent color,accent colour,accent
words.textSize: text size,font size,text,font,letters
words.screenshot: screenshot,screenshots
words.autoLock: auto lock,autolock,auto-lock,lock timer,lock time,lock after,lock interval
words.clipboard: clipboard
words.finger: fingerprint,fingerprint unlock,face unlock,biometric,biometric unlock,biometrics
words.passcode: passcode,master password,app pin
words.language: language
words.autofill: autofill,auto fill
words.negation: not,no,never,don't,dont,doesn't,without,isn't,stop,cancel
words.seconds: seconds,second,sec,secs,s
words.also: make,set,switch,turn,clear,put,mode,setting,settings,use,change,it,app,after,size,mode,them,now
''',
  r'''
code: gu
name: ગુજરાતી
askHealth: મારી તિજોરી કેટલી સુરક્ષિત છે?
askWeak: નબળા પાસવર્ડ બતાવો
askReused: એકસરખા પાસવર્ડ બતાવો
askExpiring: શું જલદી એક્સપાયર થાય છે?
askBackup: મારું બેકઅપ તાજું છે?
askStrong: મજબૂત પાસવર્ડ કેવી રીતે બનાવું?
askPrivacy: મારો ડેટા ખાનગી રહે છે?
askFind: {name} શોધો
found: આ રહ્યું {name}. છુપાયેલી વિગત જોવા આંખ પર ટેપ કરો.
foundMany: મળેલા રેકોર્ડ: {n}.
foundTop: મળેલા રેકોર્ડ: {n}. સૌથી નજીકના {k} અહીં છે. નામ વધુ લખશો તો ચોક્કસ મળશે.
notFound: "{name}" નામનો રેકોર્ડ મળ્યો નથી. જોડણી તપાસો અથવા નામનો થોડો ભાગ લખો.
findHelp: રેકોર્ડનું નામ લખો, જેમ કે "Gmail" અથવા "SBI", હું શોધી આપીશ.
help: હું નામથી રેકોર્ડ શોધી શકું, નવો રેકોર્ડ ઉમેરી શકું અને તમારી તિજોરી કેટલી સુરક્ષિત છે તે તપાસી શકું. નામ લખો, અથવા "Netflix ઉમેરો, યુઝરનેમ asha" જેવું લખો.
count: રેકોર્ડ: {n}. સાચવેલા પાસવર્ડ: {p}.
strong: ઓછામાં ઓછા 14 અક્ષર રાખો, તેમાં અક્ષર, આંકડા અને ચિહ્ન ભેગાં કરો, અને દરેક ખાતા માટે અલગ પાસવર્ડ રાખો. નામ, જન્મતારીખ કે ફોન નંબર ન વાપરો. જનરેટર તમારા માટે પાસવર્ડ બનાવી આપશે.
privacy: હું ઇન્ટરનેટ વગર કામ કરું છું. જવાબ આપવા તમારા રેકોર્ડ આ ફોનમાં જ વાંચું છું. CodeLock તમારા સવાલ કે મારા જવાબ સાચવતું કે મોકલતું નથી. આ ચેટ બંધ કરો ત્યારે ભૂંસાઈ જાય છે. તમે બેકઅપ લો ત્યારે જ તે ફોનની બહાર જાય છે.
forgot: ભૂલાયેલો પાસકોડ CodeLock પાછો મેળવી શકતું નથી, તેથી તેને સલામત જગ્યાએ રાખો. હાલનો પાસકોડ યાદ હોય તો તેને સેટિંગ્સમાં બદલી શકો છો.
lock: સેટિંગ્સમાં તમે પાસકોડ બદલી શકો, ફિંગરપ્રિન્ટ કે ફેસ અનલોક ચાલુ કરી શકો, સ્ક્રીનશોટ રોકી શકો અને એપ કેટલી જલદી લોક થાય તે પસંદ કરી શકો.
score: તમારો સુરક્ષા સ્કોર 100 માંથી {n} છે.
noPasswords: તપાસવા માટે હજી કોઈ પાસવર્ડ સાચવેલો નથી.
issues: નબળા પાસવર્ડ: {w}. એકસરખા પાસવર્ડ: {d}.
allGood: તમારા સાચવેલા પાસવર્ડ મજબૂત અને બધા અલગ છે.
nothingToDo: હમણાં કંઈ કરવાની જરૂર નથી.
toImprove: સુધારવા માટે:
turnOnBiometrics: ફિંગરપ્રિન્ટ કે ફેસ અનલોક ચાલુ કરો
turnOnScreenSecurity: Screen Security ચાલુ કરો
replacePasswords: નબળા અને એકસરખા પાસવર્ડ બદલો
makeBackup: નવું બેકઅપ લો
noWeak: સારા સમાચાર: તમારો કોઈ પાસવર્ડ નબળો નથી.
noReused: સારા સમાચાર: તમારા બધા પાસવર્ડ અલગ છે.
weak: આ પાસવર્ડ સહેલાઈથી ધારી શકાય તેવા છે. એક ખોલો અને બદલો, પહેલાં વેબસાઇટ પર અને પછી અહીં.
reused: આ રેકોર્ડમાં એક જ પાસવર્ડ છે. એક લીક થાય તો બીજા પણ જોખમમાં આવે. દરેકને અલગ પાસવર્ડ આપો.
noExpiring: આવતા {n} દિવસમાં કંઈ એક્સપાયર થતું નથી.
attention: આના પર ધ્યાન આપો:
noBackup: તમે હજી બેકઅપ લીધું નથી. આ ફોન ખોવાઈ જાય તો તમારા રેકોર્ડ પણ જતા રહેશે.
oldBackup: છેલ્લા બેકઅપને {n} દિવસ થયા. નવું બેકઅપ લો, જેથી તાજા ફેરફાર પણ આવી જાય.
freshBackup: હા, તમારું બેકઅપ તાજું છે. છેલ્લા બેકઅપને થયેલા દિવસ: {n}.
noTwoFactor: તમે કોઈ 2FA કોડ સાચવ્યો નથી. રેકોર્ડમાં "2FA Secret" ફીલ્ડ ઉમેરો, પછી તેનો કોડ CodeLock માં દેખાશે.
twoFactor: આ રેકોર્ડમાં 2FA કોડ છે. જોવા માટે એક ખોલો.
canAdd: હું આને {type} માં ઉમેરી શકું છું.
newType: {type} નવો પ્રકાર છે. "{button}" દબાવવાથી તે ઉમેરાશે અને તમે રદ કરો તો પણ રહેશે.
chooseType: રેકોર્ડનો પ્રકાર પસંદ કરો.
filled: ભરેલું: {fields}.
unclearSecret: પાસવર્ડ કે કોડ ક્યાંથી શરૂ કે પૂરો થાય છે તે સમજાયું નહીં, તેથી ખાલી રાખ્યો છે. તે જાતે લખો.
nameWarning: નામનો એક શબ્દ પાસવર્ડ જેવો લાગે છે. નામ એન્ક્રિપ્ટ થતું નથી, તેથી તે પાસવર્ડ હોય તો કાઢી નાખો.
noField: આ પ્રકારમાં પાસવર્ડ કે કોડ માટે જગ્યા નથી, તેથી તે મૂક્યો નથી.
checkFirst: તમે તપાસીને Save દબાવો ત્યાં સુધી કંઈ સચવાતું નથી.
checkAndSave: તપાસો અને સાચવો
chooseTheType: પ્રકાર પસંદ કરો
chooseAnother: બીજો પ્રકાર પસંદ કરો
add: {name} ઉમેરો
saved: તમારી તિજોરીમાં સચવાઈ ગયું.
cleared: સચવાયું નથી. CodeLock લોક થયું, તેથી આ ભૂંસી નાખ્યું.
openBackup: બેકઅપ ખોલો
openGenerator: પાસવર્ડ જનરેટર ખોલો
openSettings: સેટિંગ્સ ખોલો
closest: સૌથી નજીકનું નામ: {name}.
words.filler: મારો,મારા,મારી,મારું,મને,મારે,નો,ની,નું,ના,ને,માં,થી,માટે,છે,શું,કયો,કયા,કઈ,કયું,ક્યાં,ક્યારે,કેમ,કેવી,રીતે,બતાવો,બતાવ,આપો,આપ,શોધો,શોધી,શોધ,જોઈએ,જોઈ,જોવો,જોવું,ખોલો,કહો,અને,આ,તે,પણ,બધા,બધી,હું,કોઈ,કંઈ,વિગત,રેકોર્ડ,ખાતું,લોગિન,થાય,કરો,કરું,કરવું,જલદી,કે,નહીં,નહિ,ગયો,ગયા,ગઈ,ગઇ,કોડ
words.add: ઉમેરો,ઉમેર,ઉમેરવું છે,ઉમેરવો છે,ઉમેરી દો,એડ કરો,સેવ કરો,સાચવો,સાચવી લો
words.user: યુઝરનેમ,યુઝર નેમ,યુઝર,યુઝર આઈડી,વપરાશકર્તા નામ,ઇમેઇલ,ઈમેલ,ઇમેલ
words.password: પાસવર્ડ,પાસવર્ડ્સ,ગુપ્ત શબ્દ
words.pin: પિન,પીન,એમપિન
words.forgot: ભૂલી,ભૂલ*,ભુલાઈ,યાદ નથી
words.reused: એકસરખા,સરખા,સરખો,સમાન,રિપીટ,ફરીથી
words.weak: નબળા,નબળો,નબળું,કમજોર,ખરાબ
words.expiring: એક્સપાયર,એક્સપાયરી,સમાપ્ત,પૂરું,પૂરી,પૂરો,રિન્યુ,મુદત,છેલ્લી તારીખ
words.backup: બેકઅપ,રિસ્ટોર,ડ્રાઇવ
words.strong: મજબૂત,બનાવું,બનાવો,બનાવવો,સારો,નવો,જનરેટ,જનરેટર
words.privacy: ખાનગી,ડેટા,ઇન્ટરનેટ,ઓફલાઇન,ઓનલાઇન,સર્વર,લીક,ભરોસો,વિશ્વાસ,પ્રાઇવસી
words.health: સુરક્ષા,સુરક્ષિત,સલામત,સલામતી,સિક્યોરિટી,સેફ,સ્કોર,હેક,જોખમ,તપાસો
words.count: કેટલા,કેટલી,કેટલાં,કુલ
words.lock: લોક,ફિંગરપ્રિન્ટ,ફેસ,સ્ક્રીનશોટ,પાસકોડ,લૉક
words.hello: નમસ્તે,હેલો,હાય,મદદ,કેમ છો,આભાર
setAsk: હું આ બદલી શકું છું. તમે બટન દબાવો ત્યાં સુધી કંઈ બદલાશે નહીં.
setSame: આ પહેલેથી જ આવું સેટ છે.
setUnclear: શું બદલવું છે તે સમજાયું નહીં, તેથી કંઈ બદલ્યું નથી.
needPasscode: આનાથી એપની સુરક્ષા ઓછી થાય છે, તેથી તમારો પાસકોડ જોઈશે.
setDone: થઈ ગયું.
undo: પાછું કરો
undone: પહેલાં જેવું કરી દીધું.
undoLost: પછી તેમાં ફરી ફેરફાર થયો છે, તેથી મેં તેને જેમ છે તેમ રાખ્યું છે.
change: બદલો
on: ચાલુ
off: બંધ
ownScreen: આ તમારે પોતે તેની સ્ક્રીન પર કરવાનું છે. હું ફક્ત તે ખોલી આપું છું.
openScreen: {screen} ખોલો
editAsk: હું {name} બદલી શકું છું.
editWhich: કયો રેકોર્ડ બદલવો છે? તેના પર ટેપ કરો.
editOpen: નવી વિગત સમજાઈ નહીં. ફોર્મ સાચવેલી વિગતો સાથે ખુલશે.
noDelete: કંઈ ડિલીટ થયું નથી. પૂરું નામ લખો તો હું એક વારમાં એક રેકોર્ડ ડિલીટ કરું છું.
delAsk: {name} ડિલીટ કરવું છે? આખો રેકોર્ડ ફોટા સાથે જશે. આ ચેટ બંધ કરો ત્યાં સુધી જ તે પાછું લાવી શકાશે.
delWhich: કયો રેકોર્ડ ડિલીટ કરવો છે? તેના પર ટૅપ કરો. હજી કંઈ ડિલીટ થયું નથી.
delDone: {name} ડિલીટ થયું.
delButton: રેકોર્ડ ડિલીટ કરો
canChange: હું રેકોર્ડ અથવા થીમ જેવું સેટિંગ પણ બદલી શકું છું. દરેક વખતે પહેલાં પૂછું છું.
xTheme: એપ માટે લાઇટ કે ડાર્ક રંગ પસંદ કરો.
xColor: બટન અને આઇકનનો રંગ પસંદ કરો.
xText: એપનું લખાણ નાનું કે મોટું કરે છે.
xScreen: સ્ક્રીનશોટ રોકે છે અને તાજેતરની એપની યાદીમાં એપ છુપાવે છે.
xLock: પસંદ કરેલા સમય સુધી એપને અડો નહીં તો તે લોક થાય છે. એપ છોડો ત્યારે તે હંમેશાં લોક થાય છે.
xClip: કૉપિ કરેલી વિગત પસંદ કરેલા સમય પછી ક્લિપબોર્ડમાંથી ભૂંસે છે.
xFinger: પાસકોડને બદલે ફિંગરપ્રિન્ટ કે ચહેરાથી તિજોરી ખોલે છે.
xAutofill: બીજી એપ અને વેબસાઇટમાં તમારા સાચવેલા લોગિન ભરી આપે છે.
words.edit: બદલો,બદલવો,બદલવી,બદલવું,બદલી,બદલ,ફેરફાર,સુધારો,અપડેટ
words.delete: ડિલીટ,ડીલીટ,કાઢી નાખો,ભૂંસો,ભૂંસી નાખો
words.turnOn: ચાલુ,ઓન
words.turnOff: બંધ,ઓફ
words.bigger: મોટા,મોટું,મોટો,મોટી,વધારો
words.smaller: નાના,નાનું,નાનો,નાની,ઘટાડો
words.dark: ડાર્ક મોડ,ડાર્ક થીમ,ડાર્ક,નાઇટ મોડ
words.light: લાઇટ મોડ,લાઇટ થીમ,લાઇટ,લાઈટ મોડ,લાઈટ
words.theme: થીમ
words.color: રંગ,કલર
words.textSize: અક્ષર,લખાણ,ફોન્ટ,અક્ષરનું કદ
words.screenshot: સ્ક્રીનશોટ,સ્ક્રીનશૉટ
words.autoLock: ઓટો લોક,ઓટોલોક,ઑટો લૉક,લોક ટાઇમ,લોક ટાઇમર
words.clipboard: ક્લિપબોર્ડ
words.finger: ફિંગરપ્રિન્ટ,ફિંગર પ્રિન્ટ,ફેસ અનલોક,બાયોમેટ્રિક
words.passcode: પાસકોડ
words.language: ભાષા
words.autofill: ઓટોફિલ,ઓટો ફિલ
words.negation: નહીં,નહિ,ન,ના,નથી,મત,રહેવા
words.seconds: સેકન્ડ,સેકંડ
words.also: કરો,કરી,દો,આપો,કર,કરવું,કરવો,કરવી,સેટ,મોડ,સેટિંગ,એપ,એપનું,એપની,પછી,રાખો,ને
''',
  r'''
code: gu-Latn
name: Gujarati (Latin)
askHealth: Mari tijori ketli surakshit chhe?
askWeak: Nabla password batavo
askReused: Sarkha password batavo
askExpiring: Shu jaldi expire thay chhe?
askBackup: Maru backup taju chhe?
askStrong: Majbut password kevi rite banavu?
askPrivacy: Maro data khangi rahe chhe?
askFind: {name} shodho
found: Aa rahyu {name}. Chhupayeli vigat jova aankh par tap karo.
foundMany: Malela record: {n}.
foundTop: Malela record: {n}. Sauthi najik na {k} ahi chhe. Naam vadhu lakhsho to chokkas malshe.
notFound: "{name}" naam no record malyo nathi. Spelling tapaso athva naam no thodo bhag lakho.
findHelp: Record nu naam lakho, jem ke "Gmail" athva "SBI", hu shodhi aapish.
help: Hu naam thi record shodhi shaku, navo record umeri shaku ane tamari tijori ketli surakshit chhe te tapasi shaku. Naam lakho, athva "Netflix umero, username asha" jevu lakho.
count: Record: {n}. Sachvela password: {p}.
strong: Ochha ma ochha 14 akshar rakho, tema akshar, aankda ane chihn bhega karo, ane darek khata mate alag password rakho. Naam, janmatarikh ke phone number na vapro. Generator tamara mate password banavi aapshe.
privacy: Hu internet vagar kaam karu chhu. Jawab aapva tamara record aa phone ma j vanchu chhu. CodeLock tamara sawal ke mara jawab sachavtu ke mokaltu nathi. Aa chat bandh karo tyare bhusai jay chhe. Tame backup lo tyare j te phone ni bahar jay chhe.
forgot: Bhulayelo passcode CodeLock pachho melvi shaktu nathi, tethi tene salamat jagyae rakho. Halno passcode yaad hoy to tene Settings ma badli shako chho.
lock: Settings ma tame passcode badli shako, fingerprint ke face unlock chalu kari shako, screenshot roki shako ane app ketli jaldi lock thay te pasand kari shako.
score: Tamaro suraksha score 100 mathi {n} chhe.
noPasswords: Tapasva mate haji koi password sachvelo nathi.
issues: Nabla password: {w}. Sarkha password: {d}.
allGood: Tamara sachvela password majbut ane badha alag chhe.
nothingToDo: Hamna kai karvani jarur nathi.
toImprove: Sudharva mate:
turnOnBiometrics: Fingerprint ke face unlock chalu karo
turnOnScreenSecurity: Screen Security chalu karo
replacePasswords: Nabla ane sarkha password badlo
makeBackup: Navu backup lo
noWeak: Sara samachar: tamaro koi password nablo nathi.
noReused: Sara samachar: tamara badha password alag chhe.
weak: Aa password sahelai thi dhari shakay teva chhe. Ek kholo ane badlo, pahela website par ane pachhi ahi.
reused: Aa record ma ek j password chhe. Ek leak thay to bija pan jokham ma aave. Darek ne alag password aapo.
noExpiring: Aavta {n} divas ma kai expire thatu nathi.
attention: Aana par dhyan aapo:
noBackup: Tame haji backup lidhu nathi. Aa phone khovai jay to tamara record pan jata raheshe.
oldBackup: Chhella backup ne {n} divas thaya. Navu backup lo, jethi taja ferfar pan aavi jay.
freshBackup: Ha, tamaru backup taju chhe. Chhella backup ne thayela divas: {n}.
noTwoFactor: Tame koi 2FA code sachvyo nathi. Record ma "2FA Secret" field umero, pachhi teno code CodeLock ma dekhashe.
twoFactor: Aa record ma 2FA code chhe. Jova mate ek kholo.
canAdd: Hu aane {type} ma umeri shaku chhu.
newType: {type} navo prakar chhe. "{button}" dabavva thi te umerashe ane tame cancel karo to pan raheshe.
chooseType: Record no prakar pasand karo.
filled: Bharelu: {fields}.
unclearSecret: Password ke code kyathi sharu ke puro thay chhe te samjayu nahi, tethi khali rakhyo chhe. Te jate lakho.
nameWarning: Naam no ek shabd password jevo lage chhe. Naam encrypt thatu nathi, tethi te password hoy to kadhi nakho.
noField: Aa prakar ma password ke code mate jagya nathi, tethi te mukyo nathi.
checkFirst: Tame tapasi ne Save dabavo tya sudhi kai sachvatu nathi.
checkAndSave: Tapaso ane sachvo
chooseTheType: Prakar pasand karo
chooseAnother: Bijo prakar pasand karo
add: {name} umero
saved: Tamari tijori ma sachvai gayu.
cleared: Sachvayu nathi. CodeLock lock thayu, tethi aa bhusi nakhyu.
openBackup: Backup kholo
openGenerator: Password generator kholo
openSettings: Settings kholo
closest: Sauthi najik nu naam: {name}.
words.filler: maro,mara,mari,maru,mane,mare,nu,ni,chhe,che,chhu,shu,su,kayo,kaya,kai,kayu,kya,kyare,kem,kevi,rite,batavo,batav,batavi,aapo,aap,apo,shodho,shodhi,shodh,joiye,joie,joye,joiae,jovo,jovu,kholo,kaho,kadho,ane,athva,badha,badhi,koi,vigat,khatu,thay,karvu,karu,jaldi,mate,hoy,nathi,tamaro,tamaru,ke,nahi,nai,gayo,gai,gaya,code
words.add: umero,umeri,umeri do,umeri aapo,umervu chhe,add karo,add kari do,add kari aapo,add karvu chhe,save karo,sachvo,jodo
words.user: username,user name,user id
words.password: password,passwords
words.pin: pin,mpin
words.forgot: bhuli,bhulai,bhul,yaad nathi
words.reused: sarkha,sarkho,saman,ek j
words.weak: nabla,nablo,kamjor,kharab
words.expiring: expire,expiry,puru,samapt,renew,mudat
words.backup: backup,restore,drive
words.strong: majbut,majboot,banavu,banavo,banavvo,saro,navo,generate,generator
words.privacy: khangi,private,data,internet,offline,online,leak,bharoso,vishwas,vagar
words.health: surakshit,suraksha,salamat,safe,secure,security,score,hack,jokham,tapaso
words.count: ketla,ketli,kul
words.lock: lock,fingerprint,face,screenshot,passcode
words.hello: kem chho,namaste,madad,aabhar
setAsk: Hu aa badli shaku chhu. Tame button dabavo tya sudhi kai badlashe nahi.
setSame: Aa pahelethi j aavu set chhe.
setUnclear: Shu badalvu chhe te samjayu nahi, tethi kai badlyu nathi.
needPasscode: Aanathi app ni suraksha ochhi thay chhe, tethi tamaro passcode joishe.
setDone: Thai gayu.
undo: Pachhu karo
undone: Pahela jevu kari didhu.
undoLost: Pachhi tema fari ferfar thayo chhe, tethi me tene jem chhe tem rakhyu chhe.
change: Badlo
on: Chalu
off: Bandh
ownScreen: Aa tamare pote teni screen par karvanu chhe. Hu fakt te kholi aapu chhu.
openScreen: {screen} kholo
editAsk: Hu {name} badli shaku chhu.
editWhich: Kayo record badalvo chhe? Tena par tap karo.
editOpen: Navi vigat samjai nahi. Form sachveli vigato sathe khulshe.
noDelete: Kai delete thayu nathi. Puru naam lakho to hu ek var ma ek record delete karu chhu.
delAsk: {name} delete karvu chhe? Aakho record photo sathe jashe. Aa chat bandh karo tya sudhi j te pachhu lavi shakashe.
delWhich: Kayo record delete karvo chhe? Tena par tap karo. Haji kai delete thayu nathi.
delDone: {name} delete thayu.
delButton: Record delete karo
canChange: Hu record athva theme jevu setting pan badli shaku chhu. Darek vakhte pahela puchhu chhu.
xTheme: App mate light ke dark rang pasand karo.
xColor: Button ane icon no rang pasand karo.
xText: App nu lakhan nanu ke motu kare chhe.
xScreen: Screenshot roke chhe ane tajetar ni app ni yadi ma app chhupave chhe.
xLock: Pasand karela samay sudhi app ne ado nahi to te lock thay chhe. App chhodo tyare te hammesha lock thay chhe.
xClip: Copy kareli vigat pasand karela samay pachhi clipboard mathi bhuse chhe.
xFinger: Passcode ne badle fingerprint ke chahera thi tijori khole chhe.
xAutofill: Biji app ane website ma tamara sachvela login bhari aape chhe.
words.edit: badlo,badalvo,badalvi,badalvu,badli,badal,badlavo,change,chagne,edit,update,ferfar,sudharo
words.delete: delete,kadhi nakho,bhuso
words.turnOn: chalu,on,start
words.turnOff: bandh,off
words.bigger: mota,motu,moto,moti,vadharo
words.smaller: nana,nanu,nano,nani,ghatado
words.dark: dark mode,dark theme,dark,night mode
words.light: light mode,light theme,light
words.theme: theme,theam,thim
words.color: rang,color,colour
words.textSize: akshar,lakhan,font,text,font size,text size
words.screenshot: screenshot,screenshots
words.autoLock: auto lock,autolock,lock time,lock timer
words.clipboard: clipboard
words.finger: fingerprint,finger print,finger,face unlock,biometric
words.passcode: passcode
words.language: bhasha,language
words.autofill: autofill,auto fill
words.negation: nahi,nahin,nai,nhi,na,nathi,mat,raheva,not,dont,don't,no nahi
words.seconds: second,seconds,sec
words.also: karo,kari,kar,karvu,karvo,karvi,do,de,aapo,aap,set,mode,setting,app,pachhi,rakho,ne,nu,no,ni
''',
  r'''
code: hi
name: हिन्दी
askHealth: मेरी तिजोरी कितनी सुरक्षित है?
askWeak: कमज़ोर पासवर्ड दिखाओ
askReused: एक जैसे पासवर्ड दिखाओ
askExpiring: जल्द क्या एक्सपायर होगा?
askBackup: क्या मेरा बैकअप ताज़ा है?
askStrong: मज़बूत पासवर्ड कैसे बनाऊँ?
askPrivacy: क्या मेरा डेटा निजी रहता है?
askFind: {name} ढूँढो
found: यह रहा {name}. छिपी जानकारी देखने के लिए आँख पर टैप करें.
foundMany: मिले हुए रिकॉर्ड: {n}.
foundTop: मिले हुए रिकॉर्ड: {n}. सबसे करीब के {k} यहाँ हैं. सही रिकॉर्ड पाने के लिए नाम और लिखें.
notFound: "{name}" नाम का रिकॉर्ड नहीं मिला. वर्तनी जाँचें या नाम का कुछ हिस्सा लिखें.
findHelp: रिकॉर्ड का नाम लिखें, जैसे "Gmail" या "SBI", मैं ढूँढ दूँगा.
help: मैं नाम से रिकॉर्ड ढूँढ सकता हूँ, नया रिकॉर्ड जोड़ सकता हूँ और जाँच सकता हूँ कि आपकी तिजोरी कितनी सुरक्षित है. नाम लिखें, या "Netflix जोड़ो, यूज़रनेम asha" जैसा कुछ लिखें.
count: रिकॉर्ड: {n}. सहेजे गए पासवर्ड: {p}.
strong: कम से कम 14 अक्षर रखें, उनमें अक्षर, अंक और चिह्न मिलाएँ, और हर खाते के लिए अलग पासवर्ड रखें. नाम, जन्मतिथि या फ़ोन नंबर न रखें. जनरेटर आपके लिए पासवर्ड बना देगा.
privacy: मैं इंटरनेट के बिना काम करता हूँ. जवाब देने के लिए आपके रिकॉर्ड इसी फ़ोन में पढ़ता हूँ. CodeLock आपके सवाल या मेरे जवाब न सहेजता है, न भेजता है. यह चैट बंद करने पर मिट जाती है. बैकअप तभी फ़ोन से बाहर जाता है जब आप उसे शुरू करें.
forgot: भूला हुआ पासकोड CodeLock वापस नहीं ला सकता, इसलिए उसे सुरक्षित जगह रखें. मौजूदा पासकोड याद हो तो उसे सेटिंग्स में बदल सकते हैं.
lock: सेटिंग्स में आप पासकोड बदल सकते हैं, फ़िंगरप्रिंट या फ़ेस अनलॉक चालू कर सकते हैं, स्क्रीनशॉट रोक सकते हैं और चुन सकते हैं कि ऐप कितनी जल्दी लॉक हो.
score: आपका सुरक्षा स्कोर 100 में से {n} है.
noPasswords: जाँचने के लिए अभी कोई पासवर्ड सहेजा नहीं गया है.
issues: कमज़ोर पासवर्ड: {w}. एक जैसे पासवर्ड: {d}.
allGood: आपके सहेजे गए पासवर्ड मज़बूत और सब अलग हैं.
nothingToDo: अभी कुछ करने की ज़रूरत नहीं है.
toImprove: इसे सुधारने के लिए:
turnOnBiometrics: फ़िंगरप्रिंट या फ़ेस अनलॉक चालू करें
turnOnScreenSecurity: Screen Security चालू करें
replacePasswords: कमज़ोर और एक जैसे पासवर्ड बदलें
makeBackup: नया बैकअप लें
noWeak: अच्छी खबर: आपका कोई पासवर्ड कमज़ोर नहीं है.
noReused: अच्छी खबर: आपके सभी पासवर्ड अलग हैं.
weak: इन पासवर्ड का अंदाज़ा लगाना आसान है. एक खोलें और बदलें, पहले वेबसाइट पर और फिर यहाँ.
reused: इन रिकॉर्ड में एक ही पासवर्ड है. एक लीक हुआ तो बाकी भी खतरे में होंगे. हर एक को अलग पासवर्ड दें.
noExpiring: अगले {n} दिनों में कुछ एक्सपायर नहीं हो रहा है.
attention: इन पर ध्यान दें:
noBackup: आपने अभी तक बैकअप नहीं लिया है. यह फ़ोन खो गया तो आपके रिकॉर्ड भी चले जाएँगे.
oldBackup: पिछले बैकअप को {n} दिन हो गए. नया बैकअप लें, ताकि नए बदलाव भी आ जाएँ.
freshBackup: हाँ, आपका बैकअप ताज़ा है. पिछले बैकअप को बीते दिन: {n}.
noTwoFactor: आपने कोई 2FA कोड नहीं सहेजा है. किसी रिकॉर्ड में "2FA Secret" फ़ील्ड जोड़ें, फिर उसका कोड CodeLock में दिखेगा.
twoFactor: इन रिकॉर्ड में 2FA कोड है. देखने के लिए एक खोलें.
canAdd: मैं इसे {type} में जोड़ सकता हूँ.
newType: {type} नया प्रकार है. "{button}" दबाने से यह जुड़ेगा और रद्द करने पर भी बना रहेगा.
chooseType: रिकॉर्ड का प्रकार चुनें.
filled: भरा गया: {fields}.
unclearSecret: पासवर्ड या कोड कहाँ शुरू या खत्म होता है, यह समझ नहीं आया, इसलिए खाली छोड़ा है. उसे खुद लिखें.
nameWarning: नाम का एक शब्द पासवर्ड जैसा लगता है. नाम एन्क्रिप्ट नहीं होता, इसलिए अगर वह पासवर्ड है तो हटा दें.
noField: इस प्रकार में पासवर्ड या कोड के लिए जगह नहीं है, इसलिए उसे छोड़ दिया है.
checkFirst: जब तक आप जाँचकर Save नहीं दबाते, कुछ भी सहेजा नहीं जाता.
checkAndSave: जाँचें और सहेजें
chooseTheType: प्रकार चुनें
chooseAnother: दूसरा प्रकार चुनें
add: {name} जोड़ें
saved: आपकी तिजोरी में सहेजा गया.
cleared: सहेजा नहीं गया. CodeLock लॉक हुआ, इसलिए यह मिटा दिया गया.
openBackup: बैकअप खोलें
openGenerator: पासवर्ड जनरेटर खोलें
openSettings: सेटिंग्स खोलें
closest: सबसे मिलता-जुलता नाम: {name}.
words.filler: मेरा,मेरे,मेरी,मुझे,का,के,की,को,में,से,है,हैं,क्या,कौन,कौनसा,कहाँ,कब,कैसे,दिखाओ,दिखाइए,दिखाएं,दिखा,दो,बताओ,बताइए,बताएं,ढूँढो,ढूंढो,खोजो,खोलो,चाहिए,और,या,यह,वह,सभी,सब,मैं,कोई,कुछ,जानकारी,रिकॉर्ड,खाता,लॉगिन,होगा,होता,रहा,करो,करें,करना,जल्द,जल्दी,लिए,नहीं,नही,गया,गई,कोड
words.add: जोड़ो,जोड़ें,जोड़ दो,जोड़,जोड़ना है,ऐड करो,एड करो,सेव करो,सेव करें,सहेजो,सहेजें
words.user: यूज़रनेम,यूजर नेम,यूज़र,यूजर आईडी,उपयोगकर्ता नाम,ईमेल
words.password: पासवर्ड,पासवर्ड्स,कूटशब्द
words.pin: पिन,एमपिन
words.forgot: भूल*,याद नहीं
words.reused: एक जैसे,समान,दोहराए,रिपीट,दोबारा
words.weak: कमज़ोर,खराब
words.expiring: एक्सपायर,एक्सपायरी,समाप्त,खत्म,रिन्यू,अवधि,आखिरी तारीख
words.backup: बैकअप,रिस्टोर,ड्राइव
words.strong: मज़बूत,बनाऊँ,बनाओ,बनाना,बनाएं,अच्छा,नया,जनरेट,जनरेटर
words.privacy: निजी,डेटा,इंटरनेट,ऑफलाइन,ऑनलाइन,सर्वर,लीक,भरोसा,विश्वास,प्राइवेसी
words.health: सुरक्षा,सुरक्षित,सिक्योरिटी,सेफ,स्कोर,हैक,खतरा,जाँचो,जांचो
words.count: कितने,कितनी,कुल
words.lock: लॉक,फिंगरप्रिंट,फेस,स्क्रीनशॉट,पासकोड
words.hello: नमस्ते,हेलो,हाय,मदद,धन्यवाद,शुक्रिया
setAsk: मैं इसे बदल सकता हूँ। जब तक आप बटन नहीं दबाते, कुछ नहीं बदलेगा।
setSame: यह पहले से ही ऐसे सेट है।
setUnclear: क्या बदलना है यह समझ नहीं आया, इसलिए कुछ नहीं बदला।
needPasscode: इससे ऐप की सुरक्षा कम होती है, इसलिए आपका पासकोड चाहिए।
setDone: हो गया।
undo: वापस करें
undone: पहले जैसा कर दिया।
undoLost: बाद में इसे फिर बदला गया, इसलिए मैंने इसे वैसा ही रहने दिया।
change: बदलें
on: चालू
off: बंद
ownScreen: यह आपको उसकी स्क्रीन पर खुद करना है। मैं केवल उसे खोलता हूँ।
openScreen: {screen} खोलें
editAsk: मैं {name} बदल सकता हूँ।
editWhich: कौन सा रिकॉर्ड बदलना है? उस पर टैप करें।
editOpen: नई जानकारी समझ नहीं आई। फ़ॉर्म सहेजी हुई जानकारी के साथ खुलेगा।
noDelete: कुछ डिलीट नहीं हुआ। पूरा नाम लिखें तो मैं एक बार में एक रिकॉर्ड डिलीट करता हूँ।
delAsk: {name} डिलीट करना है? पूरा रिकॉर्ड फ़ोटो के साथ जाएगा। इसे सिर्फ़ यह चैट बंद करने तक वापस ला सकते हैं।
delWhich: कौन सा रिकॉर्ड डिलीट करना है? उस पर टैप करें। अभी कुछ डिलीट नहीं हुआ।
delDone: {name} डिलीट हो गया।
delButton: रिकॉर्ड डिलीट करें
canChange: मैं कोई रिकॉर्ड या थीम जैसी सेटिंग भी बदल सकता हूँ। हर बार पहले पूछता हूँ।
xTheme: ऐप के लिए लाइट या डार्क रंग चुनें।
xColor: बटन और आइकन का रंग चुनें।
xText: ऐप के अक्षर छोटे या बड़े करता है।
xScreen: स्क्रीनशॉट रोकता है और हाल के ऐप की सूची में ऐप को छिपाता है।
xLock: चुने हुए समय तक ऐप को न छूने पर उसे लॉक करता है। ऐप छोड़ने पर वह हमेशा लॉक होता है।
xClip: कॉपी की गई जानकारी को चुने हुए समय के बाद क्लिपबोर्ड से मिटाता है।
xFinger: पासकोड की जगह फिंगरप्रिंट या चेहरे से तिजोरी खोलता है।
xAutofill: दूसरे ऐप और वेबसाइट में आपके सहेजे हुए लॉगिन भरता है।
words.edit: बदलो,बदलें,बदलना,बदल,बदलिए,अपडेट,सुधारो
words.delete: डिलीट,हटाओ,हटाएं,मिटाओ,मिटाएं
words.turnOn: चालू,ऑन,शुरू
words.turnOff: बंद,ऑफ,बन्द
words.bigger: बड़ा,बड़े,बड़ी,बढ़ाओ,बढ़ाएं
words.smaller: छोटा,छोटे,छोटी,घटाओ,घटाएं
words.dark: डार्क मोड,डार्क थीम,डार्क,नाइट मोड
words.light: लाइट मोड,लाइट थीम,लाइट
words.theme: थीम
words.color: रंग,कलर
words.textSize: अक्षर,फॉन्ट,फ़ॉन्ट,टेक्स्ट
words.screenshot: स्क्रीनशॉट,स्क्रीनशाट
words.autoLock: ऑटो लॉक,ऑटोलॉक,लॉक टाइम,लॉक टाइमर
words.clipboard: क्लिपबोर्ड
words.finger: फिंगरप्रिंट,फ़िंगरप्रिंट,फेस अनलॉक,बायोमेट्रिक
words.passcode: पासकोड
words.language: भाषा
words.autofill: ऑटोफिल,ऑटो फिल
words.negation: नहीं,न,ना,मत,नही
words.seconds: सेकंड,सेकेंड
words.also: करो,करें,कर,दो,दें,कीजिए,करना,सेट,मोड,सेटिंग,ऐप,एप,बाद,रखो,को,का,की,के
''',
  r'''
code: hi-Latn
name: Hindi (Latin)
askHealth: Meri tijori kitni surakshit hai?
askWeak: Kamzor password dikhao
askReused: Ek jaise password dikhao
askExpiring: Jald kya expire hoga?
askBackup: Kya mera backup taza hai?
askStrong: Mazboot password kaise banau?
askPrivacy: Kya mera data private rehta hai?
askFind: {name} dhundo
found: Yeh raha {name}. Chhupi jaankari dekhne ke liye aankh par tap karein.
foundMany: Mile hue record: {n}.
foundTop: Mile hue record: {n}. Sabse kareeb ke {k} yahan hain. Sahi record paane ke liye naam aur likhein.
notFound: "{name}" naam ka record nahi mila. Spelling jaanchein ya naam ka kuch hissa likhein.
findHelp: Record ka naam likhein, jaise "Gmail" ya "SBI", main dhundh dunga.
help: Main naam se record dhundh sakta hoon, naya record jod sakta hoon aur jaanch sakta hoon ki aapki tijori kitni surakshit hai. Naam likhein, ya "Netflix jodo, username asha" jaisa kuch likhein.
count: Record: {n}. Save kiye gaye password: {p}.
strong: Kam se kam 14 akshar rakhein, unme akshar, ank aur chinh milayein, aur har khate ke liye alag password rakhein. Naam, janmatithi ya phone number na rakhein. Generator aapke liye password bana dega.
privacy: Main internet ke bina kaam karta hoon. Jawab dene ke liye aapke record isi phone mein padhta hoon. CodeLock aapke sawal ya mere jawab na save karta hai, na bhejta hai. Yeh chat band karne par mit jaati hai. Backup tabhi phone se bahar jaata hai jab aap use shuru karein.
forgot: Bhoola hua passcode CodeLock wapas nahi la sakta, isliye use surakshit jagah rakhein. Abhi ka passcode yaad ho to use Settings mein badal sakte hain.
lock: Settings mein aap passcode badal sakte hain, fingerprint ya face unlock chalu kar sakte hain, screenshot rok sakte hain aur chun sakte hain ki app kitni jaldi lock ho.
score: Aapka suraksha score 100 mein se {n} hai.
noPasswords: Jaanchne ke liye abhi koi password save nahi hai.
issues: Kamzor password: {w}. Ek jaise password: {d}.
allGood: Aapke save kiye gaye password mazboot aur sab alag hain.
nothingToDo: Abhi kuch karne ki zaroorat nahi hai.
toImprove: Ise sudharne ke liye:
turnOnBiometrics: Fingerprint ya face unlock chalu karein
turnOnScreenSecurity: Screen Security chalu karein
replacePasswords: Kamzor aur ek jaise password badlein
makeBackup: Naya backup lein
noWeak: Achhi khabar: aapka koi password kamzor nahi hai.
noReused: Achhi khabar: aapke sabhi password alag hain.
weak: In password ka andaza lagana aasan hai. Ek kholein aur badlein, pehle website par aur phir yahan.
reused: In record mein ek hi password hai. Ek leak hua to baaki bhi khatre mein honge. Har ek ko alag password dein.
noExpiring: Agle {n} dinon mein kuch expire nahi ho raha hai.
attention: In par dhyan dein:
noBackup: Aapne abhi tak backup nahi liya hai. Yeh phone kho gaya to aapke record bhi chale jayenge.
oldBackup: Pichhle backup ko {n} din ho gaye. Naya backup lein, taaki naye badlav bhi aa jayein.
freshBackup: Haan, aapka backup taza hai. Pichhle backup ko beete din: {n}.
noTwoFactor: Aapne koi 2FA code save nahi kiya hai. Kisi record mein "2FA Secret" field jodein, phir uska code CodeLock mein dikhega.
twoFactor: In record mein 2FA code hai. Dekhne ke liye ek kholein.
canAdd: Main ise {type} mein jod sakta hoon.
newType: {type} naya prakar hai. "{button}" dabane se yeh judega aur cancel karne par bhi rahega.
chooseType: Record ka prakar chunein.
filled: Bhara gaya: {fields}.
unclearSecret: Password ya code kahan shuru ya khatam hota hai, yeh samajh nahi aaya, isliye khali chhoda hai. Use khud likhein.
nameWarning: Naam ka ek shabd password jaisa lagta hai. Naam encrypt nahi hota, isliye agar woh password hai to hata dein.
noField: Is prakar mein password ya code ke liye jagah nahi hai, isliye use chhod diya hai.
checkFirst: Jab tak aap jaanchkar Save nahi dabate, kuch bhi save nahi hota.
checkAndSave: Jaanchein aur save karein
chooseTheType: Prakar chunein
chooseAnother: Doosra prakar chunein
add: {name} jodein
saved: Aapki tijori mein save ho gaya.
cleared: Save nahi hua. CodeLock lock hua, isliye yeh mita diya gaya.
openBackup: Backup kholein
openGenerator: Password generator kholein
openSettings: Settings kholein
closest: Sabse milta-julta naam: {name}.
words.filler: mera,mere,meri,mujhe,mujhko,ka,ki,ke,ko,mein,hai,hain,kya,kaun,kaunsa,kahan,kab,kaise,dikhao,dikhaye,dikha,batao,bataye,bataiye,dhundo,dhoondo,khojo,kholo,chahiye,aur,yeh,woh,sabhi,sab,main,koi,kuch,hoga,hota,raha,karo,karna,kare,liye,nahi,ya,nahin,gaya,gayi,code
words.add: jodo,jod do,jodna hai,add karo,add kar do,add karna hai,save karo,save kar do,save kare
words.user: username,user name,user id
words.password: password,passwords
words.pin: pin,mpin
words.forgot: bhool,bhul,bhoola,bhula,yaad nahi
words.reused: ek jaise,samaan,dohraye,repeat,dobara
words.weak: kamzor,kamjor,kharab
words.expiring: expire,expiry,samapt,khatam,renew,avadhi
words.backup: backup,restore,drive
words.strong: mazboot,majboot,mazbut,banau,banao,banana,banaye,achha,naya,generate,generator
words.privacy: private,data,internet,offline,online,leak,bharosa,vishwas,bina
words.health: surakshit,suraksha,safe,secure,security,score,hack,khatra,jaancho
words.count: kitne,kitni,kul
words.lock: lock,fingerprint,face,screenshot,passcode
words.hello: namaste,madad,dhanyavad,shukriya
setAsk: Main ise badal sakta hoon. Jab tak aap button nahi dabate, kuch nahi badlega.
setSame: Yeh pehle se hi aise set hai.
setUnclear: Kya badalna hai yeh samajh nahi aaya, isliye kuch nahi badla.
needPasscode: Isse app ki suraksha kam hoti hai, isliye aapka passcode chahiye.
setDone: Ho gaya.
undo: Wapas karo
undone: Pehle jaisa kar diya.
undoLost: Baad mein ise phir badla gaya, isliye maine ise waisa hi rehne diya.
change: Badlo
on: Chalu
off: Band
ownScreen: Yeh aapko uski screen par khud karna hai. Main sirf use kholta hoon.
openScreen: {screen} kholo
editAsk: Main {name} badal sakta hoon.
editWhich: Kaunsa record badalna hai? Us par tap karo.
editOpen: Nayi jaankari samajh nahi aayi. Form saved jaankari ke saath khulega.
noDelete: Kuch delete nahi hua. Pura naam likho to main ek baar mein ek record delete karta hoon.
delAsk: {name} delete karna hai? Pura record photo ke saath jayega. Ise sirf yeh chat band karne tak wapas la sakte ho.
delWhich: Kaun sa record delete karna hai? Us par tap karo. Abhi kuch delete nahi hua.
delDone: {name} delete ho gaya.
delButton: Record delete karo
canChange: Main koi record ya theme jaisi setting bhi badal sakta hoon. Har baar pehle poochta hoon.
xTheme: App ke liye light ya dark rang chuno.
xColor: Button aur icon ka rang chuno.
xText: App ke akshar chhote ya bade karta hai.
xScreen: Screenshot rokta hai aur haal ke apps ki list mein app ko chhupata hai.
xLock: Chune hue samay tak app ko na chhoone par use lock karta hai. App chhodne par woh hamesha lock hota hai.
xClip: Copy ki gayi jaankari ko chune hue samay ke baad clipboard se mitata hai.
xFinger: Passcode ki jagah fingerprint ya chehre se tijori kholta hai.
xAutofill: Doosre app aur website mein aapke saved login bharta hai.
words.edit: badlo,badle,badalna,badal,badliye,change,edit,update,sudharo
words.delete: delete,hatao,mitao
words.turnOn: chalu,on,shuru
words.turnOff: band,off,bandh
words.bigger: bada,bade,badi,badhao
words.smaller: chhota,chhote,chhoti,chota,chote,ghatao
words.dark: dark mode,dark theme,dark,night mode
words.light: light mode,light theme,light
words.theme: theme,thim
words.color: rang,color,colour
words.textSize: akshar,font,text,font size,text size
words.screenshot: screenshot,screenshots
words.autoLock: auto lock,autolock,lock time,lock timer
words.clipboard: clipboard
words.finger: fingerprint,finger print,face unlock,biometric
words.passcode: passcode
words.language: bhasha,language
words.autofill: autofill,auto fill
words.negation: nahi,nahin,nai,nhi,na,mat,not,dont,don't
words.seconds: second,seconds,sec
words.also: karo,karen,kare,kar,do,de,kijiye,karna,set,mode,setting,app,baad,rakho,ko,ka,ki,ke
''',
];
