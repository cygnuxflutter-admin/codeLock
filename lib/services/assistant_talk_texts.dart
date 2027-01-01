/// Texts of the assistant for everyday talk, see [assistantTalkTexts].
enum TalkText {
  howToAdd,
  howToChange,
  howToDelete,
  howToBackUp,
  empty,
  perType,
  greeting,
  howAreYou,
  thanks,
  bye,
  whoAreYou,
  joke,
  fun,
  praise,
  complaint,
  okay,
  languages,
  general,
  unclear,
  whoCanSee,
  crisis,
  sad,

  /// Examples to tap.
  askCount,
  askHowToAdd,
}

/// One or more wordings of every text, by language code: English, and Gujarati
/// and Hindi in their own and in English letters.
const assistantTalkTexts = <String, Map<TalkText, List<String>>>{
  'en': {
    TalkText.whoCanSee: [
      'Your records are saved on this phone, and I am only fixed rules '
          'inside the app: nothing you type here is sent anywhere. Passwords '
          'and the other values are encrypted when you save them. The names '
          'of records are not, so do not put a password in a name.'
    ],
    TalkText.crisis: [
      'I am so sorry you are feeling this way. You do not have to carry '
          'it alone. Please talk to someone you trust right now, and if you '
          'are in danger, call your local emergency service.'
    ],
    TalkText.sad: [
      'I am sorry you are having a hard time. Talking to someone you '
          'trust can help. If it ever feels too heavy or you are in danger, '
          'please call your local emergency service.'
    ],
    TalkText.okay: [
      'Okay! What shall we do next?',
      'All right. I am here when you need me.',
    ],
    TalkText.languages: [
      'Yes! Write in your language and I answer in it. I understand 50 '
          'languages.'
    ],
    TalkText.howToAdd: [
      '1. Tap + at the bottom of Home.\n'
          '2. Choose the type of record.\n'
          '3. Fill in the form and tap Save.\n\n'
          'Or start here with the button below. You can also type it in one '
          'line, like "Add SBI, username asha".'
    ],
    TalkText.howToChange: [
      'Open the record, tap Edit, change it and tap Save. Or tell me the '
          'name, like "Change Gmail password", and I open the form for you.'
    ],
    TalkText.howToDelete: [
      'Type "Delete" and the full name of the record, like "Delete Gmail". I '
          'show it first, and nothing is deleted until you tap the button.'
    ],
    TalkText.howToBackUp: [
      'Open Backup & Data in Settings. There you can export a backup file, '
          'and restore one on a new phone.'
    ],
    TalkText.empty: [
      'Your vault is empty, so there is nothing to show yet. Shall we add the '
          'first record?'
    ],
    TalkText.perType: ['By type:'],
    TalkText.greeting: [
      'Hello! What can I do for your vault today?',
      'Hi there! Need a password, or shall I check how safe your vault is?',
      'Hey! Tell me a record name, or ask me something about the app.',
    ],
    TalkText.howAreYou: [
      'I am doing well, thank you! How can I help?',
      'All good here! What do you need from your vault?',
    ],
    TalkText.thanks: [
      'You are welcome!',
      'Happy to help. I am here when you need me.',
      'Any time!',
    ],
    TalkText.bye: [
      'Goodbye! This chat is cleared when you close it.',
      'See you soon!',
    ],
    TalkText.whoAreYou: [
      'I am the Vault Assistant of CodeLock. I am not a person: I follow fixed '
          'rules on this phone, without internet. I find, add and change your '
          'records and check how safe they are.'
    ],
    TalkText.joke: [
      'Why did the password go to the doctor? It was feeling weak.',
      'I would tell you my best password joke, but then I would have to change '
          'it.',
      '"123456" walks into a bar. Everybody already knows it.',
      'My favourite exercise? Running a security check.',
      'I told my passcode a secret. It said: "I will keep it locked."',
    ],
    TalkText.fun: [
      'I am better with passwords than with songs and stories, but I can tell '
          'you a joke. Just type "joke".',
      'That is not my strong side, but jokes are! Type "joke" to hear one.',
    ],
    TalkText.praise: [
      'Thank you! That is nice to hear.',
      'Glad you like it! What is next?',
    ],
    TalkText.complaint: [
      'Sorry, that did not help. Try it in a few short words, or tap one of '
          'these:'
    ],
    TalkText.general: [
      'I do not know that. I work without internet and only know your vault '
          'and this app. You can ask me things like:',
      'That is outside my world: I only know your records and CodeLock. But I '
          'can help with these:',
    ],
    TalkText.unclear: [
      'I did not quite understand that. I can find, count, add or change '
          'records and check how safe they are. For example:',
      'I am not sure what you mean. Try one of these, or type the name of a '
          'record:',
    ],
    TalkText.askCount: ['How many records do I have?'],
    TalkText.askHowToAdd: ['How do I add a bank account?'],
  },
  'gu-Latn': {
    TalkText.whoCanSee: [
      'Tamara record aa phone ma sachvay chhe, ane hu app ni andar na '
          'nakki niyam j chhu: ahi lakhelu kyay moklatu nathi. Password ane '
          'biji vigato save karo tyare encrypt thay chhe. Record na naam '
          'encrypt thata nathi, etle naam ma password na lakho.'
    ],
    TalkText.crisis: [
      'Tamne aavu lage chhe te jani ne mane khub dukh thayu. Tame ekla '
          'nathi. Krupa kari ne hamna j koi bharosa na vyakti sathe vaat '
          'karo, ane jokham hoy to tamara vistar ni emergency seva ne phone '
          'karo.'
    ],
    TalkText.sad: [
      'Tamaro samay kathin chhe te jani ne dukh thayu. Koi bharosa na '
          'vyakti sathe vaat karvathi madad male chhe. Bahu bhare lage ke '
          'jokham hoy to tamara vistar ni emergency seva ne phone karo.'
    ],
    TalkText.okay: [
      'Saru! Have shu karie?',
      'Barabar. Jyare joiye tyare kahejo.',
    ],
    TalkText.languages: [
      'Ha! Tamari bhasha ma lakho, hu e j bhasha ma javab aapish. Hu 50 bhasha '
          'samju chhu.'
    ],
    TalkText.howToAdd: [
      '1. Home par niche + dabavo.\n'
          '2. Record no prakar pasand karo.\n'
          '3. Form bharo ane Save dabavo.\n\n'
          'Athva niche na button thi ahi thi j sharu karo. Ek line ma pan '
          'lakhi shako, jem ke "SBI umero, username asha".'
    ],
    TalkText.howToChange: [
      'Record kholo, Edit dabavo, badlo ane Save dabavo. Athva mane naam kaho, '
          'jem ke "Gmail password badlo", to hu form kholi aapish.'
    ],
    TalkText.howToDelete: [
      '"Delete" ane record nu akhu naam lakho, jem ke "Delete Gmail". Hu '
          'pahela record batavu chhu, ane tame button dabavo pachhi j te '
          'delete thay chhe.'
    ],
    TalkText.howToBackUp: [
      'Settings ma Backup & Data kholo. Tya backup file banavi shakay ane nava '
          'phone ma restore kari shakay.'
    ],
    TalkText.empty: [
      'Tamari tijori hal khali chhe, etle batavva jevu kai nathi. Pahelo '
          'record umeriye?'
    ],
    TalkText.perType: ['Prakar pramane:'],
    TalkText.greeting: [
      'Namaste! Tamari tijori mate shu karu?',
      'Hello! Koi password joiye chhe, ke tijori ketli surakshit chhe te '
          'tapasu?',
      'Kem chho! Record nu naam lakho, athva app vishe kai puchho.',
    ],
    TalkText.howAreYou: [
      'Hu majama chhu, aabhar! Shu madad karu?',
      'Ekdam saras! Tamare tijori mathi shu joiye chhe?',
    ],
    TalkText.thanks: [
      'Tamaro pan aabhar!',
      'Madad karvi game chhe. Jyare joiye tyare puchhjo.',
      'Kai vandho nahi, game tyare puchho!',
    ],
    TalkText.bye: [
      'Aavjo! Tame band karo etle aa chat bhusai jay chhe.',
      'Fari malishu!',
    ],
    TalkText.whoAreYou: [
      'Hu CodeLock no Vault Assistant chhu. Hu manas nathi: hu internet vagar '
          'aa phone par nakki niyamo pramane kaam karu chhu. Hu tamara record '
          'shodhu, umeru, badlu ane te ketla surakshit chhe te tapasu chhu.'
    ],
    TalkText.joke: [
      'Password doctor pase kem gayo? Karan ke te weak hato!',
      'Mari pase password no ek mast joke chhe, pan kahu to pachhi password '
          'badalvo padshe.',
      '"123456" party ma aavyo. Badha tene pahela thi j olakhta hata!',
      'Me passcode ne ek vaat kahi. Te bolyo: "Chinta na karo, lock chhe."',
    ],
    TalkText.fun: [
      'Geet ane varta karta mane password vadhare fave chhe, pan joke kahi '
          'shaku. Bas "joke" lakho.',
      'E mane bahu aavadtu nathi, pan joke aavde chhe! "joke" lakho.',
    ],
    TalkText.praise: [
      'Aabhar! Sambhali ne aanand thayo.',
      'Tamne gamyu te jani ne khushi thai! Have shu karu?',
    ],
    TalkText.complaint: [
      'Maaf karjo, e javab kaam no na hato. Thoda tunka shabdo ma lakho, athva '
          'aa mathi ek dabavo:'
    ],
    TalkText.general: [
      'E mane khabar nathi. Hu internet vagar kaam karu chhu ane fakt tamari '
          'tijori ane aa app vishe janu chhu. Tame aavu puchhi shako:',
      'E mari duniya ni bahar chhe: hu fakt tamara record ane CodeLock ne janu '
          'chhu. Pan aama madad kari shaku:',
    ],
    TalkText.unclear: [
      'Mane barabar samjayu nahi. Hu record shodhi, gani, umeri ke badli shaku '
          'ane te ketla surakshit chhe te tapasi shaku. Jem ke:',
      'Tame shu kaho chho te samjayu nahi. Aa mathi ek dabavo, athva record nu '
          'naam lakho:',
    ],
    TalkText.askCount: ['Mara ketla record chhe?'],
    TalkText.askHowToAdd: ['Bank account kevi rite umeru?'],
  },
  'gu': {
    TalkText.whoCanSee: [
      'તમારા રેકોર્ડ આ ફોનમાં સચવાય છે, અને હું એપની અંદરના નક્કી નિયમો જ '
          'છું: અહીં લખેલું ક્યાંય મોકલાતું નથી. પાસવર્ડ અને બીજી વિગતો સેવ '
          'કરો ત્યારે એન્ક્રિપ્ટ થાય છે. રેકોર્ડનાં નામ એન્ક્રિપ્ટ થતાં નથી, '
          'એટલે નામમાં પાસવર્ડ ન લખો.'
    ],
    TalkText.crisis: [
      'તમને આવું લાગે છે તે જાણીને મને ખૂબ દુઃખ થયું. તમે એકલા નથી. કૃપા '
          'કરીને હમણાં જ કોઈ ભરોસાપાત્ર વ્યક્તિ સાથે વાત કરો, અને જોખમ હોય તો '
          'તમારા વિસ્તારની ઇમરજન્સી સેવાને ફોન કરો.'
    ],
    TalkText.sad: [
      'તમારો સમય કઠિન છે તે જાણીને દુઃખ થયું. કોઈ ભરોસાપાત્ર વ્યક્તિ સાથે '
          'વાત કરવાથી મદદ મળે છે. બહુ ભારે લાગે કે જોખમ હોય તો તમારા '
          'વિસ્તારની ઇમરજન્સી સેવાને ફોન કરો.'
    ],
    TalkText.okay: [
      'સારું! હવે શું કરીએ?',
      'બરાબર. જ્યારે જોઈએ ત્યારે કહેજો.',
    ],
    TalkText.languages: [
      'હા! તમારી ભાષામાં લખો, હું એ જ ભાષામાં જવાબ આપીશ. હું 50 ભાષા સમજું છું.'
    ],
    TalkText.howToAdd: [
      '1. Home પર ઉપર + દબાવો.\n'
          '2. રેકોર્ડનો પ્રકાર પસંદ કરો.\n'
          '3. ફોર્મ ભરો અને Save દબાવો.\n\n'
          'અથવા નીચેના બટનથી અહીંથી જ શરૂ કરો. એક લાઇનમાં પણ લખી શકો, જેમ કે '
          '"SBI ઉમેરો, યુઝરનેમ asha".'
    ],
    TalkText.howToChange: [
      'રેકોર્ડ ખોલો, Edit દબાવો, બદલો અને Save દબાવો. અથવા મને નામ કહો, જેમ કે '
          '"Gmail પાસવર્ડ બદલો", તો હું ફોર્મ ખોલી આપીશ.'
    ],
    TalkText.howToDelete: [
      '"ડિલીટ" અને રેકોર્ડનું આખું નામ લખો, જેમ કે "Gmail ડિલીટ કરો". હું પહેલાં '
          'રેકોર્ડ બતાવું છું, અને તમે બટન દબાવો પછી જ તે ડિલીટ થાય છે.'
    ],
    TalkText.howToBackUp: [
      'Settings માં Backup & Data ખોલો. ત્યાં બેકઅપ ફાઇલ બનાવી શકાય અને નવા '
          'ફોનમાં રિસ્ટોર કરી શકાય.'
    ],
    TalkText.empty: [
      'તમારી તિજોરી હાલ ખાલી છે, એટલે બતાવવા જેવું કંઈ નથી. પહેલો રેકોર્ડ '
          'ઉમેરીએ?'
    ],
    TalkText.perType: ['પ્રકાર પ્રમાણે:'],
    TalkText.greeting: [
      'નમસ્તે! તમારી તિજોરી માટે શું કરું?',
      'હેલો! કોઈ પાસવર્ડ જોઈએ છે, કે તિજોરી કેટલી સુરક્ષિત છે તે તપાસું?',
      'કેમ છો! રેકોર્ડનું નામ લખો, અથવા એપ વિશે કંઈ પૂછો.',
    ],
    TalkText.howAreYou: [
      'હું મજામાં છું, આભાર! શું મદદ કરું?',
      'એકદમ સરસ! તમારે તિજોરીમાંથી શું જોઈએ છે?',
    ],
    TalkText.thanks: [
      'તમારો પણ આભાર!',
      'મદદ કરવી ગમે છે. જ્યારે જોઈએ ત્યારે પૂછજો.',
      'કંઈ વાંધો નહીં, ગમે ત્યારે પૂછો!',
    ],
    TalkText.bye: [
      'આવજો! તમે બંધ કરો એટલે આ ચેટ ભૂંસાઈ જાય છે.',
      'ફરી મળીશું!',
    ],
    TalkText.whoAreYou: [
      'હું CodeLock નો Vault Assistant છું. હું માણસ નથી: હું ઇન્ટરનેટ વગર આ ફોન '
          'પર નક્કી નિયમો પ્રમાણે કામ કરું છું. હું તમારા રેકોર્ડ શોધું, ઉમેરું, '
          'બદલું અને તે કેટલા સુરક્ષિત છે તે તપાસું છું.'
    ],
    TalkText.joke: [
      'પાસવર્ડ ડૉક્ટર પાસે કેમ ગયો? કારણ કે તે કમજોર હતો!',
      'મારી પાસે પાસવર્ડનો એક મસ્ત જોક છે, પણ કહું તો પછી પાસવર્ડ બદલવો પડશે.',
      '"123456" પાર્ટીમાં આવ્યો. બધા તેને પહેલેથી જ ઓળખતા હતા!',
      'મેં પાસકોડને એક વાત કહી. તે બોલ્યો: "ચિંતા ન કરો, લોક છે."',
    ],
    TalkText.fun: [
      'ગીત અને વાર્તા કરતાં મને પાસવર્ડ વધારે ફાવે છે, પણ જોક કહી શકું. બસ '
          '"જોક" લખો.',
      'એ મને બહુ આવડતું નથી, પણ જોક આવડે છે! "જોક" લખો.',
    ],
    TalkText.praise: [
      'આભાર! સાંભળીને આનંદ થયો.',
      'તમને ગમ્યું તે જાણીને ખુશી થઈ! હવે શું કરું?',
    ],
    TalkText.complaint: [
      'માફ કરજો, એ જવાબ કામનો ન હતો. થોડા ટૂંકા શબ્દોમાં લખો, અથવા આમાંથી એક '
          'દબાવો:'
    ],
    TalkText.general: [
      'એ મને ખબર નથી. હું ઇન્ટરનેટ વગર કામ કરું છું અને ફક્ત તમારી તિજોરી અને આ '
          'એપ વિશે જાણું છું. તમે આવું પૂછી શકો:',
      'એ મારી દુનિયાની બહાર છે: હું ફક્ત તમારા રેકોર્ડ અને CodeLock ને જાણું '
          'છું. પણ આમાં મદદ કરી શકું:',
    ],
    TalkText.unclear: [
      'મને બરાબર સમજાયું નહીં. હું રેકોર્ડ શોધી, ગણી, ઉમેરી કે બદલી શકું અને તે '
          'કેટલા સુરક્ષિત છે તે તપાસી શકું. જેમ કે:',
      'તમે શું કહો છો તે સમજાયું નહીં. આમાંથી એક દબાવો, અથવા રેકોર્ડનું નામ લખો:',
    ],
    TalkText.askCount: ['મારા કેટલા રેકોર્ડ છે?'],
    TalkText.askHowToAdd: ['બેંક ખાતું કેવી રીતે ઉમેરું?'],
  },
  'hi-Latn': {
    TalkText.whoCanSee: [
      'Aapke record isi phone mein rehte hain, aur main app ke andar ke '
          'tay niyam hi hoon: yahan likha hua kahin nahi bheja jata. Password '
          'aur baaki jaankari save karte samay encrypt hoti hai. Record ke '
          'naam encrypt nahi hote, isliye naam mein password na likhein.'
    ],
    TalkText.crisis: [
      'Mujhe bahut dukh hai ki aap aisa mehsoos kar rahe hain. Aap akele '
          'nahi hain. Kripya abhi kisi bharose ke insaan se baat karein, aur '
          'khatra ho to apne ilaake ki emergency seva ko phone karein.'
    ],
    TalkText.sad: [
      'Yeh jaankar dukh hua ki aapka samay mushkil hai. Kisi bharose ke '
          'insaan se baat karne se madad milti hai. Bahut bhaari lage ya '
          'khatra ho to apne ilaake ki emergency seva ko phone karein.'
    ],
    TalkText.okay: [
      'Theek hai! Ab kya karein?',
      'Achha. Jab zaroorat ho, bataiye.',
    ],
    TalkText.languages: [
      'Haan! Apni bhasha mein likhein, main usi mein jawab dunga. Main 50 '
          'bhashayein samajhta hoon.'
    ],
    TalkText.howToAdd: [
      '1. Home par upar + dabayein.\n'
          '2. Record ka prakar chunein.\n'
          '3. Form bharein aur Save dabayein.\n\n'
          'Ya neeche ke button se yahin shuru karein. Ek line mein bhi likh '
          'sakte hain, jaise "SBI jodo, username asha".'
    ],
    TalkText.howToChange: [
      'Record kholein, Edit dabayein, badlein aur Save dabayein. Ya mujhe naam '
          'batayein, jaise "Gmail password badlo", to main form khol dunga.'
    ],
    TalkText.howToDelete: [
      '"Delete" aur record ka poora naam likhein, jaise "Delete Gmail". Main '
          'pehle record dikhata hoon, aur aapke button dabane par hi woh '
          'delete hota hai.'
    ],
    TalkText.howToBackUp: [
      'Settings mein Backup & Data kholein. Wahan backup file bana sakte hain '
          'aur naye phone mein restore kar sakte hain.'
    ],
    TalkText.empty: [
      'Aapki tijori abhi khali hai, isliye dikhane ko kuch nahi hai. Pehla '
          'record jodein?'
    ],
    TalkText.perType: ['Prakar ke hisaab se:'],
    TalkText.greeting: [
      'Namaste! Aapki tijori ke liye kya karoon?',
      'Hello! Koi password chahiye, ya jaanchoon ki tijori kitni surakshit '
          'hai?',
      'Hi! Record ka naam likhein, ya app ke baare mein kuch poochein.',
    ],
    TalkText.howAreYou: [
      'Main badhiya hoon, shukriya! Kya madad karoon?',
      'Ekdum mast! Aapko tijori se kya chahiye?',
    ],
    TalkText.thanks: [
      'Aapka bhi shukriya!',
      'Madad karke khushi hui. Jab chahein poochein.',
      'Koi baat nahi, kabhi bhi poochein!',
    ],
    TalkText.bye: [
      'Alvida! Aap band karte hain to yeh chat mit jaati hai.',
      'Phir milenge!',
    ],
    TalkText.whoAreYou: [
      'Main CodeLock ka Vault Assistant hoon. Main insaan nahi hoon: main bina '
          'internet ke isi phone par tay niyamon se kaam karta hoon. Main '
          'aapke record dhundhta, jodta, badalta hoon aur jaanchta hoon ki woh '
          'kitne surakshit hain.'
    ],
    TalkText.joke: [
      'Password doctor ke paas kyon gaya? Kyonki woh weak tha!',
      'Mere paas password ka ek mast joke hai, par suna diya to password '
          'badalna padega.',
      '"123456" party mein aaya. Sab use pehle se jaante the!',
      'Maine passcode ko ek raaz bataya. Woh bola: "Chinta mat karo, lock '
          'hai."',
    ],
    TalkText.fun: [
      'Gaane aur kahani se zyada mujhe password aate hain, par joke suna sakta '
          'hoon. Bas "joke" likhein.',
      'Woh mujhe zyada nahi aata, par joke aate hain! "joke" likhein.',
    ],
    TalkText.praise: [
      'Shukriya! Sunkar achha laga.',
      'Aapko pasand aaya, yeh jaankar khushi hui! Ab kya karoon?',
    ],
    TalkText.complaint: [
      'Maaf kijiye, woh jawab kaam ka nahi tha. Thode chhote shabdon mein '
          'likhein, ya inmein se ek dabayein:'
    ],
    TalkText.general: [
      'Yeh mujhe nahi pata. Main bina internet ke kaam karta hoon aur sirf '
          'aapki tijori aur is app ko jaanta hoon. Aap aisa pooch sakte hain:',
      'Yeh meri duniya ke bahar hai: main sirf aapke record aur CodeLock ko '
          'jaanta hoon. Par inmein madad kar sakta hoon:',
    ],
    TalkText.unclear: [
      'Mujhe theek se samajh nahi aaya. Main record dhundh, gin, jod ya badal '
          'sakta hoon aur jaanch sakta hoon ki woh kitne surakshit hain. '
          'Jaise:',
      'Aap kya kehna chahte hain, samajh nahi aaya. Inmein se ek dabayein, ya '
          'record ka naam likhein:',
    ],
    TalkText.askCount: ['Mere kitne record hain?'],
    TalkText.askHowToAdd: ['Bank account kaise jodna hai?'],
  },
  'hi': {
    TalkText.whoCanSee: [
      'आपके रिकॉर्ड इसी फ़ोन में रहते हैं, और मैं ऐप के अंदर के तय नियम '
          'ही हूँ: यहाँ लिखा हुआ कहीं नहीं भेजा जाता. पासवर्ड और बाकी जानकारी '
          'सेव करते समय एन्क्रिप्ट होती है. रिकॉर्ड के नाम एन्क्रिप्ट नहीं '
          'होते, इसलिए नाम में पासवर्ड न लिखें.'
    ],
    TalkText.crisis: [
      'मुझे बहुत दुख है कि आप ऐसा महसूस कर रहे हैं. आप अकेले नहीं हैं. '
          'कृपया अभी किसी भरोसे के इंसान से बात करें, और खतरा हो तो अपने '
          'इलाके की इमरजेंसी सेवा को फ़ोन करें.'
    ],
    TalkText.sad: [
      'यह जानकर दुख हुआ कि आपका समय मुश्किल है. किसी भरोसे के इंसान से '
          'बात करने से मदद मिलती है. बहुत भारी लगे या खतरा हो तो अपने इलाके '
          'की इमरजेंसी सेवा को फ़ोन करें.'
    ],
    TalkText.okay: [
      'ठीक है! अब क्या करें?',
      'अच्छा. जब ज़रूरत हो, बताइए.',
    ],
    TalkText.languages: [
      'हाँ! अपनी भाषा में लिखें, मैं उसी में जवाब दूँगा. मैं 50 भाषाएँ समझता हूँ.'
    ],
    TalkText.howToAdd: [
      '1. Home पर ऊपर + दबाएँ.\n'
          '2. रिकॉर्ड का प्रकार चुनें.\n'
          '3. फ़ॉर्म भरें और Save दबाएँ.\n\n'
          'या नीचे के बटन से यहीं शुरू करें. एक लाइन में भी लिख सकते हैं, जैसे '
          '"SBI जोड़ो, यूज़रनेम asha".'
    ],
    TalkText.howToChange: [
      'रिकॉर्ड खोलें, Edit दबाएँ, बदलें और Save दबाएँ. या मुझे नाम बताएँ, जैसे '
          '"Gmail पासवर्ड बदलो", तो मैं फ़ॉर्म खोल दूँगा.'
    ],
    TalkText.howToDelete: [
      '"डिलीट" और रिकॉर्ड का पूरा नाम लिखें, जैसे "Gmail डिलीट करो". मैं पहले '
          'रिकॉर्ड दिखाता हूँ, और आपके बटन दबाने पर ही वह डिलीट होता है.'
    ],
    TalkText.howToBackUp: [
      'Settings में Backup & Data खोलें. वहाँ बैकअप फ़ाइल बना सकते हैं और नए '
          'फ़ोन में रिस्टोर कर सकते हैं.'
    ],
    TalkText.empty: [
      'आपकी तिजोरी अभी खाली है, इसलिए दिखाने को कुछ नहीं है. पहला रिकॉर्ड जोड़ें?'
    ],
    TalkText.perType: ['प्रकार के हिसाब से:'],
    TalkText.greeting: [
      'नमस्ते! आपकी तिजोरी के लिए क्या करूँ?',
      'हेलो! कोई पासवर्ड चाहिए, या जाँचूँ कि तिजोरी कितनी सुरक्षित है?',
      'नमस्कार! रिकॉर्ड का नाम लिखें, या ऐप के बारे में कुछ पूछें.',
    ],
    TalkText.howAreYou: [
      'मैं बढ़िया हूँ, शुक्रिया! क्या मदद करूँ?',
      'एकदम मस्त! आपको तिजोरी से क्या चाहिए?',
    ],
    TalkText.thanks: [
      'आपका भी शुक्रिया!',
      'मदद करके खुशी हुई. जब चाहें पूछें.',
      'कोई बात नहीं, कभी भी पूछें!',
    ],
    TalkText.bye: [
      'अलविदा! आप बंद करते हैं तो यह चैट मिट जाती है.',
      'फिर मिलेंगे!',
    ],
    TalkText.whoAreYou: [
      'मैं CodeLock का Vault Assistant हूँ. मैं इंसान नहीं हूँ: मैं बिना इंटरनेट '
          'के इसी फ़ोन पर तय नियमों से काम करता हूँ. मैं आपके रिकॉर्ड ढूँढता, '
          'जोड़ता, बदलता हूँ और जाँचता हूँ कि वे कितने सुरक्षित हैं.'
    ],
    TalkText.joke: [
      'पासवर्ड डॉक्टर के पास क्यों गया? क्योंकि वह कमज़ोर था!',
      'मेरे पास पासवर्ड का एक मस्त जोक है, पर सुना दिया तो पासवर्ड बदलना पड़ेगा.',
      '"123456" पार्टी में आया. सब उसे पहले से जानते थे!',
      'मैंने पासकोड को एक राज़ बताया. वह बोला: "चिंता मत करो, लॉक है."',
    ],
    TalkText.fun: [
      'गाने और कहानी से ज़्यादा मुझे पासवर्ड आते हैं, पर जोक सुना सकता हूँ. बस '
          '"जोक" लिखें.',
      'वह मुझे ज़्यादा नहीं आता, पर जोक आते हैं! "जोक" लिखें.',
    ],
    TalkText.praise: [
      'शुक्रिया! सुनकर अच्छा लगा.',
      'आपको पसंद आया, यह जानकर खुशी हुई! अब क्या करूँ?',
    ],
    TalkText.complaint: [
      'माफ़ कीजिए, वह जवाब काम का नहीं था. थोड़े छोटे शब्दों में लिखें, या इनमें '
          'से एक दबाएँ:'
    ],
    TalkText.general: [
      'यह मुझे नहीं पता. मैं बिना इंटरनेट के काम करता हूँ और सिर्फ़ आपकी तिजोरी '
          'और इस ऐप को जानता हूँ. आप ऐसा पूछ सकते हैं:',
      'यह मेरी दुनिया के बाहर है: मैं सिर्फ़ आपके रिकॉर्ड और CodeLock को जानता '
          'हूँ. पर इनमें मदद कर सकता हूँ:',
    ],
    TalkText.unclear: [
      'मुझे ठीक से समझ नहीं आया. मैं रिकॉर्ड ढूँढ, गिन, जोड़ या बदल सकता हूँ और '
          'जाँच सकता हूँ कि वे कितने सुरक्षित हैं. जैसे:',
      'आप क्या कहना चाहते हैं, समझ नहीं आया. इनमें से एक दबाएँ, या रिकॉर्ड का '
          'नाम लिखें:',
    ],
    TalkText.askCount: ['मेरे कितने रिकॉर्ड हैं?'],
    TalkText.askHowToAdd: ['बैंक खाता कैसे जोड़ें?'],
  },
};
