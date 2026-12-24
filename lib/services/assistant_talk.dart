import 'package:code_lock/services/assistant_command.dart';
import 'package:code_lock/services/assistant_language.dart';
import 'package:code_lock/services/assistant_talk_texts.dart';
import 'package:code_lock/services/folded_text.dart';
import 'package:code_lock/services/record_reader.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

export 'package:code_lock/services/assistant_talk_texts.dart' show TalkText;

/// Questions that are about no single record or security topic.
enum TalkTopic {
  howToAdd,
  howToChange,
  howToDelete,
  howToFind,
  howToBackUp,
  countRecords,
  listRecords,
  whereIsData,
  whatCanYouDo,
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

  /// Nothing about the vault or the app, such as the weather.
  general,

  /// Only everyday words, or a sentence that is not understood.
  unclear,
}

/// Reads questions in everyday words, with common typing mistakes, in English,
/// Gujarati and Hindi. Fixed rules on the phone, like the rest of the assistant.
///
/// It only decides what to explain: it never changes, deletes or reveals
/// anything, and none of its replies repeat what the user typed.
class AssistantTalk {
  AssistantTalk(String question, AssistantLanguage language)
      : _words = [
          for (final token in language.tokensOf(question)) token.text,
        ],
        _about = SettingRequest.wordsIn(
            language.tokensOf(question, isCommand: true), language),
        _language = language;

  final List<String> _words;
  final List<Set<AssistantWord>> _about;
  final AssistantLanguage _language;
  late final String _line = ' ${_words.join(' ')} ';

  // ------------------------------------------------------------------ words

  static final _how = _Words('how,hw,howto,hou,where,wher,steps,step,explain,'
      'kevi,kevirite,rite,rit,reet,kem,kyan,kyathi,samjavo,samjav,'
      'kaise,kese,kaisa,kahan,kaha,tarika,samjhao,'
      'કેવી,રીતે,રીત,કેમ,ક્યાં,ક્યાંથી,સમજાવો,कैसे,कहाँ,कहां,तरीका,समझाओ');

  static final _where = _Words('where,wher,kyan,kya,kahan,kaha,'
      'ક્યાં,कहाँ,कहां');

  /// Clearly about a new record.
  static final _add = _Words('add,ad,adding,insert,enter,umer*,nakh*,muku,'
      'mukvu,mukvo,mukvi,jod,jodu,jodna,jodne,jode,jodo,jodun,dalu,dale,dalna,'
      'daalna,daale,daalu,dalte,ઉમેર*,નાખ*,એડ,મૂકવું,મુકવું,जोड़*,डाल*,ऐड,एड');

  /// The same only next to a word such as "record" or "bank".
  static final _make = _Words('save,savw,saave,sav,store,create,'
      'creat,make,put,keep,new,register,sachv*,sachav*,banav*,banao,banau,'
      'banana,banaye,navu,navo,navi,naya,nayi,rakhvu,rakhu,rakhna,rakhe,'
      'સાચવ*,સેવ,બનાવ*,નવું,નવો,सेव,सहेज*,बना*,नया,नयी');

  static final _stored = _Words('saved,stored,save,store,sachv*,rakh*,kept,'
      'સાચવ*,સેવ,सेव,सहेज*');

  static final _change = _Words('change,chage,chagne,edit,edits,update,updte,'
      'modify,replace,correct,rename,badl*,badal*,sudhar*,ferfar,'
      'બદલ*,સુધાર*,અપડેટ,બદલાય,बदल*,सुधार*,अपडेट');

  static final _delete = _Words('delete,delet,dilit,dilet,remove,remov,erase,'
      'kadhvu,kadhu,kadhvo,kadhvi,dur,hatao,hatau,hatana,hataye,mitana,'
      'ડિલીટ,કાઢવું,કાઢવો,દૂર,हटा*,मिटा*,डिलीट');

  static final _find = _Words('find,search,look,locate,shodh*,gotvu,gotu,'
      'dhundh*,dhund*,dhoondh*,khoj*,શોધ*,ढूँढ*,ढूंढ*,खोज*');

  static final _backUp = _Words('backup,backups,bakup,bacup,restore,restor,'
      'export,import,transfer,new phone,new mobile,nava phone,naye phone,'
      'naya phone,બેકઅપ,રિસ્ટોર,बैकअप,रिस्टोर');

  static final _records = _Words('record,records,recode,recodes,recod,recods,'
      'recrod,recrd,rekord,rekod,recored,reccord,entry,entries,entri,data,deta,'
      'datas,item,items,passwords,paswords,accounts,acounts,logins,vault,'
      'tijori,khata,mahiti,vigato,'
      'રેકોર્ડ*,ડેટા,માહિતી,વિગતો,તિજોરી,ખાતા,'
      'रिकॉर्ड*,रेकॉर्ड,डेटा,जानकारी,तिजोरी,खाते');

  /// One of them can be meant, so they count as records only after "all".
  static final _oneRecord = _Words('password,pasword,pass,account,acount,login,'
      'detail,details,khatu,vigat,'
      'પાસવર્ડ*,લોગિન,ખાતું,વિગત,पासवर्ड*,लॉगिन,खाता');

  static final _count = _Words('total,totle,totel,totl,totaly,count,cout,many,'
      'mny,ketla,ketli,ketlu,ketlo,ketala,kitne,kitna,kitni,ketna,kul,badha,'
      'badhi,badhu,badho,badhaj,sab,sabhi,saare,sare,all,'
      'કેટલા,કેટલી,કેટલું,કેટલાં,કુલ,બધા,બધી,બધું,બધો,ટોટલ,'
      'कितने,कितना,कितनी,कुल,सब,सभी,सारे,टोटल');

  static final _show = _Words('show,sho,shw,list,lists,check,chek,chck,cheak,'
      'see,view,display,give,batav*,batao,bataiye,dikha*,jov*,joi,joiye,joie,'
      'joye,aapo,apo,tapas*,dekh*,બતાવ*,જોવ*,જોઈ,જોઈએ,આપો,તપાસ*,લિસ્ટ,ચેક,'
      'दिखा*,बता*,देख*,जाँच*,जांच*,लिस्ट,चेक');

  /// Everyday words that name nothing by themselves.
  static final _everyday = _Words('id,ids,save,savw,saved,saves,saving,sav,'
      'store,stored,app,aap,ap,aps,apps,application,phone,mobile,mobil,this,'
      'thise,here,inside,codelock,code,put,pls,plz,plese,u,ur,your,yours,etc,'
      'so,also,just,now,there,like,something,anything,everything,thing,things,'
      'number,name,user,username,add,new,make,done,karela,karel,karelu,'
      'kareli,kari,karu,sachvela,sachvelo,sachveli,andar,thay,'
      'empty,last,recent,latest,old,kiye,gaye,hue,hua,hu,isme,mein,'
      'mai,abhi,bhi,hi,na,ye,'
      'સેવ,સાચવેલા,સાચવેલી,સાચવેલો,કરેલા,કરેલી,કરેલો,એપ,આમાં,એપમાં,ફોન,છે,'
      'सेव,सहेजे,किए,किये,गए,गये,हुए,ऐप,एप,फोन,इसमें,हैं,है');

  static final _lookUp = _Words('show,find,give,open,search,where,password,'
      'passwords,pasword,pass,pwd,pin,mpin,login,account,details,detail,number,'
      'otp,cvv,batav*,aapo,apo,shodh*,joiye,joie,joye,joiae,kholo,kadho,'
      'dikha*,dhund*,dhoond*,khoj*,chahiye,'
      'બતાવ*,આપો,શોધ*,જોઈએ,ખોલો,પાસવર્ડ*,दिखा*,ढूँढ*,ढूंढ*,खोज*,चाहिए,खोलो,'
      'पासवर्ड*');

  static final _asks = _Words('who,whos,why,when,what,whats,which,how,whose,'
      'kon,kone,kyare,shu,su,shun,kem,kaun,kab,kyu,kyun,kyon,kya,'
      'કોણ,ક્યારે,શું,કેમ,कौन,कब,क्यों,क्या');

  static final _mine = _Words('my,mara,maro,mari,maru,mera,mere,meri,'
      'મારા,મારો,મારી,મારું,मेरा,मेरे,मेरी');

  static final _small = _Words('the,a,an,my,me,i,is,are,am,was,do,does,did,'
      'have,has,had,can,could,you,to,of,for,in,on,at,and,or,with,it,that,what,'
      'which,how,please,tell,get,want,need,any,much,know,let,'
      'mara,maro,mari,maru,mane,mare,nu,no,ni,ne,shu,su,kai,kaya,ane,te,thi,'
      'aa,che,chhe,chh,ch,j,aama,ama,ma,pan,hoy,hoi,chhu,chu,joto,jota,mera,mere,meri,mujhe,ka,ki,ke,ko,kya,hai,hain,se,'
      'aur,karo,kare,karvu,karna,'
      'મારા,મારો,મારી,મારું,મને,મારે,નું,નો,ની,ને,શું,માં,'
      'मेरा,मेरे,मेरी,मुझे,का,की,के,को,क्या,में,से,और');

  static final _strong = _Words('strong,stronger,strng,majbut,majboot,mazboot,'
      'mazbut,generate,generator,random,safe,secure,2fa,otp,totp,backup,'
      'મજબૂત,मज़बूत,मजबूत');

  static final _plain = [_records, _count, _everyday, _add, _make];

  /// What to add, the more specific first.
  static final Map<DocumentKind, _Words> _kinds = {
    DocumentKind.aadhaar: _Words('aadhaar,aadhar,adhar,adhaar,aadhr,આધાર,आधार'),
    DocumentKind.pan: _Words('pancard,pan card,pan cards,પાન,पैन'),
    DocumentKind.passport: _Words('passport,pasport,પાસપોર્ટ,पासपोर्ट'),
    DocumentKind.licence: _Words('licence,license,lisence,licens,laysans,'
        'લાઇસન્સ,લાયસન્સ,लाइसेंस'),
    DocumentKind.insurance:
        _Words('insurance,insurence,vimo,vima,bima,વીમો,વીમા,बीमा'),
    DocumentKind.vehicle: _Words('vehicle,vehical,car,bike,gadi,ગાડી,गाड़ी'),
    DocumentKind.wifi: _Words('wifi,wi fi,wify,router,વાઇફાઇ,વાઈફાઈ,वाईफाई'),
    DocumentKind.card: _Words('card,cards,credit,debit,atm,કાર્ડ,कार्ड'),
    DocumentKind.bank: _Words('bank,banks,benk,bnk,banking,upi,ifsc,'
        'બેંક*,બેન્ક*,बैंक*'),
    DocumentKind.login: _Words('login,logins,password,passwords,pasword,'
        'website,site,gmail,email,mail,facebook,instagram,insta,netflix,social,'
        'પાસવર્ડ*,લોગિન,વેબસાઇટ,पासवर्ड*,लॉगिन,वेबसाइट'),
  };

  /// Whole phrases, in this order.
  static final Map<TalkTopic, _Words> _phrases = {
    TalkTopic.complaint: _Words('wrong answer,wrong reply,bad answer,bad reply,'
        'you are wrong,you are bad,not helpful,useless,stupid,idiot,bekar,'
        'bakwas,khotu,khoto javab,khota javab,barabar nathi,samajto nathi,'
        'not working,nathi chaltu,nathi chalti,nahi chal,'
        'samajta nathi,samajh nahi,galat,bewakuf,'
        'ખોટું,ખોટો જવાબ,બેકાર,બરાબર નથી,गलत,बेकार,बकवास'),
    TalkTopic.joke: _Words('joke,jokes,jock,jok,joks,chutkul*,tuchk*,hasav*,'
        'hasao,make me laugh,funny,majak,mazak,જોક,જોક્સ,ટુચકો,હસાવો,મજાક,'
        'जोक,जोक्स,चुटकुला,चुटकुले,हँसाओ,हंसाओ,मजाक'),
    TalkTopic.howAreYou: _Words('how are you,how are u,how r u,how r you,'
        'how is it going,how s it going,whats up,what s up,what is up,wassup,'
        'kem cho,kem chho,kem che,kem chhe,maja ma,majama,su chale,shu chale,'
        'kaise ho,kese ho,kaise hai,kya haal,kya hal,'
        'કેમ છો,કેમ છે,મજામાં,શું ચાલે,कैसे हो,कैसे हैं,क्या हाल'),
    TalkTopic.whatCanYouDo: _Words('what can you do,what can u do,'
        'what you can do,what do you do,what do u do,what can i ask,'
        'what is this app,what does this app do,about this app,'
        'what is codelock,app shu chhe,app su che,app shu che,app su chhe,'
        'app me kya,app mein kya,app kya hai,kai rite use,kai rite vapar*,'
        'how can you help,help me,how to use,how do i use,how does this work,'
        'how does it work,how does this app work,how do you work,tu shu kari,'
        'tu su kari,tame shu kari,tame su kari,shu kari shake,su kari shake,'
        'shu kari shako,su kari shako,kevi rite vapar*,kya kar sakte,'
        'kya kar sakta,kya karte ho,kaise use,kaise istemal,'
        'શું કરી શકે,શું કરી શકો,કેવી રીતે વાપર*,'
        'क्या कर सकते,क्या कर सकता,क्या करते हो,कैसे इस्तेमाल'),
    TalkTopic.whoAreYou: _Words(
        'about yourself,about you,who are you,who are u,who r u,who r you,'
        'what are you,your name,ur name,who made you,who created you,'
        'who built you,are you human,are you a human,are you real,are you a bot,'
        'are you bot,are you robot,are you a robot,are you ai,are you an ai,'
        'are you chatgpt,how old are you,your age,tu kon,tame kon,kon chhe tu,'
        'kon che tu,kon chho,kon cho,taru naam,taru nam,tamaru naam,tamaru nam,'
        'tane kone,tum kaun,tu kaun,aap kaun,kaun ho,tera naam,tumhara naam,'
        'aapka naam,tumhe kisne,tujhe kisne,તું કોણ,તમે કોણ,કોણ છો,તારું નામ,'
        'તમારું નામ,તને કોણે,तुम कौन,तू कौन,आप कौन,कौन हो,तेरा नाम,'
        'तुम्हारा नाम,आपका नाम,तुम्हें किसने'),
    TalkTopic.fun: _Words('i love you,love you,love u,do you love me,marry me,'
        'sing,song,dance,poem,story,bored,i am sad,play a game,play game,'
        'prem karu,prem kare,geet,gito,vaarta,varta,kantalo,kavita,pyar karta,pyar karti,'
        'gana,gaana,kahani,bore,'
        'ગીત,વાર્તા,કંટાળો,કવિતા,गाना,कहानी,कविता'),
    TalkTopic.praise: _Words('good job,well done,nice work,great work,'
        'very good,very nice,awesome,amazing,excellent,you are good,'
        'you are great,you are smart,good bot,nice,great,good,haha,hahaha,'
        'lol,wow,saras,mast,jordar,'
        'bahut achha,bahut accha,badhiya,shabash,'
        'સરસ,મસ્ત,જોરદાર,बहुत अच्छा,बढ़िया,शाबाश'),
    TalkTopic.thanks: _Words('thanks,thank you,thank u,thankyou,thnks,thx,thnx,'
        'tnx,ty,aabhar,abhar,dhanyavad,dhanyavaad,dhanyawad,shukriya,'
        'આભાર,ધન્યવાદ,धन्यवाद,शुक्रिया,थैंक्स'),
    TalkTopic.bye: _Words('bye,goodbye,good bye,good night,gn,see you,see u,'
        'aavjo,avjo,shubh ratri,alvida,phir milenge,'
        'આવજો,બાય,શુભ રાત્રી,अलविदा,बाय,शुभ रात्रि,फिर मिलेंगे'),
    TalkTopic.greeting: _Words('hi,hii,hiii,hy,hello,helo,hallo,hellow,hey,'
        'heyy,good morning,good afternoon,good evening,gm,namaste,namaskar,'
        'jai shree krishna,jay shree krishna,jai shri krishna,jsk,ram ram,'
        'suprabhat,shubh savar,નમસ્તે,નમસ્કાર,હેલો,હાય,જય શ્રી કૃષ્ણ,શુભ સવાર,'
        'नमस्ते,नमस्कार,हेलो,हाय,राम राम,सुप्रभात'),
  };

  static final _okay = _Words('ok,okay,okey,okk,k,yes,no,ya,yeah,yep,nope,hmm,'
      'hm,ohh,oh,ha,haa,haan,han,na,nahi,saru,sari,thik,theek,thik che,'
      'barabar,achha,accha,acha,hai,chhe,che,'
      'હા,ના,સારું,બરાબર,ઠીક,ઓકે,हाँ,हां,नहीं,ठीक,अच्छा,है,ओके');

  static final _languageNames = _Words('gujarati,hindi,english,language,bhasha,'
      'marathi,tamil,telugu,bengali,urdu,punjabi,'
      'ગુજરાતી,હિન્દી,અંગ્રેજી,ભાષા,हिंदी,हिन्दी,गुजराती,अंग्रेजी,भाषा');
  static final _speak = _Words('speak,talk,understand,know,reply,answer,aavde,'
      'avde,aave,bolo,bol,samjo,samje,aati,ati,aata,bolte,jawab,javab,'
      'આવડે,બોલો,સમજો,જવાબ,आती,बोलते,बोलो,समझते,जवाब');

  /// These can also be a part of a name, as in "Hello Bank".
  static const _onlyAlone = {
    TalkTopic.thanks,
    TalkTopic.bye,
    TalkTopic.greeting,
    TalkTopic.praise,
    TalkTopic.fun,
  };

  static final _around = _Words('there,bot,assistant,sir,bhai,ben,dost,friend,'
      'bro,dear,yaar,ji,very,much,so,you,u,all,for,the,help,a,lot,good,ok,okay,'
      'to,me,tell,please,can,sambhlav*,suna*,kaho,kahe,gao,mane,ek,mujhe,am,i,'
      'write,feeling,is,was,it,that,this,one,khub,bahu,bahut,tamaro,tamari,'
      'aapka,chhe,che,hai,aave,ho,raha,rahi,'
      'ભાઈ,બહેન,છે,ખૂબ,મને,એક,કહો,भाई,जी,है,बहुत,आपका,मुझे,एक,सुनाओ');

  static final _general = _Words('weather,wether,temperature,rain,news,cricket,'
      'football,ipl,movie,film,actor,actress,president,prime minister,minister,'
      'capital of,population,recipe,cook,meaning of,translate,my name,time now,'
      'what time,the time,math,gold price,bitcoin,'
      'havaman,mosam,samachar,varsad,vadapradhan,pradhanmantri,rajdhani,'
      'ketla vagya,maru naam,maru nam,mera naam,mausam,khabar,barish,'
      'kitne baje,'
      'હવામાન,સમાચાર,વરસાદ,વડાપ્રધાન,રાજધાની,કેટલા વાગ્યા,મારું નામ,'
      'मौसम,समाचार,बारिश,प्रधानमंत्री,राजधानी,कितने बजे,मेरा नाम');

  // ---------------------------------------------------------------- reading

  static const _settings = {
    AssistantWord.finger,
    AssistantWord.theme,
    AssistantWord.dark,
    AssistantWord.light,
    AssistantWord.color,
    AssistantWord.textSize,
    AssistantWord.screenshot,
    AssistantWord.autoLock,
    AssistantWord.clipboard,
    AssistantWord.language,
    AssistantWord.passcode,
    AssistantWord.autofill,
  };

  static final _howMany =
      RegExp(r' (?:how|hw|hou) (?:many|mny|much|meny|manny) ');

  bool _has(_Words words) => words.isIn(_line);

  late final bool _isAboutSetting =
      _about.any((about) => about.any(_settings.contains));

  /// "How do I", "where can I", "kevi rite", but not "how many".
  late final bool isHowTo = _has(_how) && !_howMany.hasMatch(_line);

  /// "Mare bank account add karvu chhe", "can I add a card".
  late final bool _wantsTo = _has(_wish);

  static final _wish = _Words('can i,could i,i want to,i need to,karvu,karvi,'
      'karvo,karna,karni,umervu,umervi,umervo,jodna,jodni,dalna,'
      'કરવું,કરવી,કરવો,ઉમેરવું,ઉમેરવો,ઉમેરવી,करना,करनी,जोड़ना,जोड़नी');

  /// What the user wants to add.
  late final DocumentKind? kind = _kindOf();

  DocumentKind? _kindOf() {
    for (final entry in _kinds.entries) {
      if (_has(entry.value)) return entry.key;
    }
    return null;
  }

  late final bool _isHowToAdd = (isHowTo || _wantsTo) &&
      !_howMany.hasMatch(_line) &&
      !_has(_strong) &&
      !_has(_backUp) &&
      !_has(_delete) &&
      !_isAboutSetting &&
      (_has(_add) && isHowTo ||
          (_has(_add) || _has(_make)) &&
              (kind != null || _has(_records) || _has(_oneRecord)));

  /// "Give me your id and password save": only everyday words, so nothing can be
  /// added, although the last word looks like it.
  late final bool isOnlyAsking = _words.length > 3 &&
      const {'give', 'show', 'tell', 'send'}.contains(_words.first) &&
      isAllKnown;

  /// Words that are in none of the lists here, so they can name something.
  late final List<String> _unknown = [
    for (final word in _words)
      if (![..._plain, _small, _oneRecord, _show, _lookUp, _how, _asks]
          .any((list) => list.contains(word)))
        word,
  ];

  /// Whether [word] names nothing when it stands in a longer sentence.
  bool isPlain(String word) =>
      _words.length > 2 && _plain.any((list) => list.contains(word));

  /// Every word is one of the app's own, so none of them can be a secret.
  bool get isAllKnown => _unknown.isEmpty;

  /// Small talk, which has nothing to do with the vault.
  late final TalkTopic? smallTalk = _smallTalk();

  TalkTopic? _smallTalk() {
    if (_words.length < 4 && _words.every(_okay.contains)) {
      return TalkTopic.okay;
    }
    if (_has(_languageNames) && _has(_speak)) return TalkTopic.languages;
    for (final entry in _phrases.entries) {
      if (!_has(entry.value)) continue;
      if (_onlyAlone.contains(entry.key)) {
        final rest = entry.value.without(_line);
        if (!rest.every((word) =>
            _around.contains(word) ||
            _phrases[TalkTopic.greeting]!.contains(word))) continue;
      }
      return entry.key;
    }
    return null;
  }

  /// A question about using the app, or about all records together.
  late final TalkTopic? appQuestion = _appQuestion();

  TalkTopic? _appQuestion() {
    final isData = _has(_records);
    if (isData &&
        _has(_where) &&
        isAllKnown &&
        _has(_stored) &&
        !_has(_count) &&
        !_has(_add)) {
      return TalkTopic.whereIsData;
    }
    if (_isHowToAdd) return TalkTopic.howToAdd;
    if (isHowTo && !_isAboutSetting) {
      if (_has(_delete)) return TalkTopic.howToDelete;
      if (_has(_backUp)) return TalkTopic.howToBackUp;
      if (_has(_change)) return TalkTopic.howToChange;
      return _has(_find) && _unknown.every(_find.contains)
          ? TalkTopic.howToFind
          : null;
    }
    if (!isAllKnown) return null;
    final isAll = _has(_count) || _howMany.hasMatch(_line);
    if (isData && (isAll || _has(_show) || _words.length < 4) ||
        isAll && _has(_oneRecord)) {
      return _has(_show) && !_howMany.hasMatch(_line)
          ? TalkTopic.listRecords
          : TalkTopic.countRecords;
    }
    return null;
  }

  /// About the world, not the vault.
  late final bool isGeneral = _has(_general) && !_has(_oneRecord);

  /// What the question is when no record and no topic fits it. Null when it
  /// looks for a record.
  TalkTopic? get otherwise {
    if (isGeneral || !RegExp(r'\p{L}', unicode: true).hasMatch(_line)) {
      return TalkTopic.general;
    }
    if (isAllKnown) {
      return _words.any(isPlain) ? TalkTopic.unclear : null;
    }
    if (_unknown.length <= 3 && _has(_lookUp) ||
        _words.length <= 2 ||
        _unknown.length == 1 && _has(_mine)) {
      return null;
    }
    return _has(_asks) && !isHowTo ? TalkTopic.general : TalkTopic.unclear;
  }

  // --------------------------------------------------------------- answering

  static final _gujarati = _Words('chho,cho,chhe,che,tame,taru,tamaru,kon,kaho,'
      'mane,mara,maru,mare,shu,su,kevi,rite,saras,aabhar,abhar,aavjo,avjo,badha,'
      'ketla,nathi,batavo,majama,khotu');
  static final _hindi = _Words(
      'ho,hai,hain,kaisa,kaise,kese,kaun,tum,tera,tumhara,'
      'aapka,sunao,suna,mujhe,mera,kya,haal,shukriya,bahut,achha,accha,kitne,'
      'galat,bakwas,alvida,dikhao,batao');

  /// The language to answer in: a few words such as "kaise ho" are too short for
  /// [AssistantLanguage.of].
  late final AssistantLanguage language = _answerLanguage();

  AssistantLanguage _answerLanguage() {
    final isEnglish = _language == AssistantLanguage.english;
    // "Aaj mausam kaisa hai" has words that others know too.
    final isOther = _language.isLatin &&
        !hasTexts(_language) &&
        (isGeneral ||
            _english.hasMatch(_line) ||
            smallTalk != null ||
            appQuestion != null);
    if (!isEnglish && !isOther) return _language;
    final gujarati = _words.where(_gujarati.contains).length;
    final hindi = _words.where(_hindi.contains).length;
    if (isOther && _english.hasMatch(_line)) return AssistantLanguage.english;
    if (gujarati == hindi || isOther && gujarati < 2 && hindi < 2) {
      return _language;
    }
    return AssistantLanguage.all.firstWhere((language) =>
        language.code == (gujarati > hindi ? 'gu-Latn' : 'hi-Latn'));
  }

  static final _english = RegExp(r'^ (?:how (?:to|do|can|i|many)|'
      r'what (?:is|are|can|do)|where (?:is|are|do|can)|who (?:is|are)|'
      r'(?:tell|show|give) me|can (?:i|you)|do you) ');

  /// Like [AssistantLanguage.of], for questions too short or too mixed for it.
  static AssistantLanguage languageOf(String question,
      {required AssistantLanguage current,
      Set<String> names = const {},
      String? phone}) {
    // "Ok" says nothing about the language.
    if (AssistantTalk(question, current).smallTalk == TalkTopic.okay) {
      return current;
    }
    final language = AssistantLanguage.of(question,
        current: current, names: names, phone: phone);
    return hasTexts(language)
        ? language
        : AssistantTalk(question, language).language;
  }

  static bool hasTexts(AssistantLanguage language) =>
      assistantTalkTexts.containsKey(language.code);

  static int _turn = 0;

  /// One of the wordings of [text], another one each time. Null in a language
  /// that has none.
  static String? text(TalkText text, AssistantLanguage language) {
    final wordings = assistantTalkTexts[language.code]?[text];
    return wordings == null ? null : wordings[_turn++ % wordings.length];
  }

  @visibleForTesting
  static List<String> wordingsOf(TalkText text, String code) =>
      assistantTalkTexts[code]?[text] ?? const [];
}

/// Words and phrases, folded like the question. `*` stands for any ending.
class _Words {
  _Words(String list) {
    for (final word in list.split(',')) {
      final folded = FoldedText.of(word.replaceAll('*', '')).trim();
      (word.endsWith('*') ? _starts : _whole).add(folded);
    }
  }

  final Set<String> _whole = {};
  final Set<String> _starts = {};

  bool contains(String word) =>
      _whole.contains(word) || _starts.any(word.startsWith);

  /// Whether a word or phrase stands in [line], which has a space at both ends.
  bool isIn(String line) =>
      _whole.any((phrase) => line.contains(' $phrase ')) ||
      _starts.any((start) => line.contains(' $start'));

  /// The words of [line] that are not part of a phrase of this list.
  List<String> without(String line) {
    var rest = line;
    final phrases = _whole.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final phrase in phrases) {
      while (rest.contains(' $phrase ')) {
        rest = rest.replaceFirst(' $phrase ', ' ');
      }
    }
    return [
      for (final word in rest.split(' '))
        if (word.isNotEmpty && !_starts.any(word.startsWith)) word,
    ];
  }
}
