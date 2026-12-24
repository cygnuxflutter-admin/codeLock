/// Languages of western and northern Europe. See [AssistantLanguage] for the format.
const westernEurope = [
  r'''
code: es
name: Español
askHealth: ¿Qué tan segura es mi bóveda?
askWeak: Mostrar contraseñas débiles
askReused: Mostrar contraseñas repetidas
askExpiring: ¿Qué vence pronto?
askBackup: ¿Mi copia de seguridad está al día?
askStrong: ¿Cómo creo una contraseña segura?
askPrivacy: ¿Mis datos son privados?
askFind: Buscar {name}
found: Aquí está {name}. Toca el ojo para ver un valor oculto.
foundMany: Registros encontrados: {n}.
foundTop: Registros encontrados: {n}. Aquí están los {k} más parecidos. Escribe más del nombre para precisar.
notFound: No encontré ningún registro llamado "{name}". Revisa la ortografía o escribe parte del nombre.
findHelp: Escribe el nombre de un registro, por ejemplo "Gmail", y lo buscaré.
help: Puedo buscar un registro por su nombre, añadir uno nuevo y comprobar la seguridad de tu bóveda. Escribe un nombre, o algo como "Añade Netflix, usuario asha".
count: Registros: {n}. Contraseñas guardadas: {p}.
strong: Usa al menos 14 caracteres con letras, números y símbolos, y una contraseña distinta para cada cuenta. Evita nombres, cumpleaños y teléfonos. El generador crea una por ti.
privacy: Funciono sin internet. Leo tus registros en este teléfono para responderte, y CodeLock no guarda ni envía tus preguntas ni mis respuestas. Este chat se borra al cerrarlo. Las copias de seguridad solo salen del teléfono cuando tú las inicias.
forgot: CodeLock no puede recuperar un código olvidado, así que guárdalo en un lugar seguro. Si aún sabes el actual, puedes cambiarlo en Ajustes.
lock: En Ajustes puedes cambiar tu código, activar el desbloqueo con huella o rostro, bloquear las capturas de pantalla y elegir cuánto tarda la app en bloquearse.
score: Tu puntuación de seguridad es {n} de 100.
noPasswords: Todavía no hay contraseñas guardadas para revisar.
issues: Contraseñas débiles: {w}. Contraseñas repetidas: {d}.
allGood: Tus contraseñas guardadas son seguras y todas distintas.
nothingToDo: No hay nada que requiera tu atención.
toImprove: Para mejorarla:
turnOnBiometrics: Activa el desbloqueo con huella o rostro
turnOnScreenSecurity: Activa Screen Security
replacePasswords: Cambia las contraseñas débiles y repetidas
makeBackup: Haz una nueva copia de seguridad
noWeak: Buenas noticias: ninguna de tus contraseñas es débil.
noReused: Buenas noticias: todas tus contraseñas son distintas.
weak: Estas contraseñas son fáciles de adivinar. Abre una y cámbiala, primero en el sitio web y luego aquí.
reused: Estos registros comparten contraseña. Si una se filtra, las demás también corren riesgo. Pon una distinta a cada uno.
noExpiring: Nada vence en los próximos {n} días.
attention: Esto necesita tu atención:
noBackup: Aún no has hecho una copia de seguridad. Si pierdes este teléfono, pierdes tus registros.
oldBackup: Días desde tu última copia de seguridad: {n}. Haz una nueva para incluir los cambios recientes.
freshBackup: Sí, tu copia de seguridad está al día. Días desde la última: {n}.
noTwoFactor: No tienes códigos 2FA guardados. Añade un campo "2FA Secret" a un registro y su código aparecerá en CodeLock.
twoFactor: Estos registros tienen un código 2FA. Abre uno para verlo.
canAdd: Puedo añadir esto a {type}.
newType: {type} es un tipo nuevo. "{button}" lo añade, y se queda aunque canceles.
chooseType: Elige el tipo de registro.
filled: Rellenado: {fields}.
unclearSecret: No pude saber dónde empieza o termina la contraseña o el código, así que lo dejé vacío. Escríbelo tú.
nameWarning: Una palabra del nombre parece una contraseña. El nombre no está cifrado, así que quítala si lo es.
noField: Este tipo no tiene un campo para la contraseña o el código, así que lo omití.
checkFirst: No se guarda nada hasta que lo revises y toques Save.
checkAndSave: Revisar y guardar
chooseTheType: Elegir el tipo
chooseAnother: Elegir otro tipo
add: Añadir {name}
saved: Guardado en tu bóveda.
cleared: No guardado. CodeLock se bloqueó, así que se borró.
openBackup: Abrir copia de seguridad
openGenerator: Abrir generador de contraseñas
openSettings: Abrir Ajustes
closest: Lo más parecido: {name}.
words.filler: mi,mis,el,la,los,las,un,una,de,del,en,y,o,es,son,está,están,qué,que,cuál,cuáles,dónde,cuándo,cómo,muestra,mostrar,muéstrame,enseña,busca,buscar,encuentra,dame,dime,abre,quiero,necesito,por,favor,para,con,tengo,hay,registro,registros,cuenta,pronto,puedo,hago,se,su,al,me,todos,todas,caja fuerte
words.add: añade,añadir,agrega,agregar,guarda,guardar
words.user: usuario,nombre de usuario,correo,correo electrónico
words.password: contraseña,contraseñas,clave,claves,contraseña*,contra
words.pin: pin,nip
words.forgot: olvidé,olvidado,olvidada,olvido,recuperar
words.reused: repetidas,repetida,repetido,duplicadas,duplicados,iguales,misma,mismas,reutilizadas
words.weak: débil,débiles,mala,malas,insegura,inseguras
words.expiring: vence,vencen,vencimiento,caduca,caducan,expira,expiran,renovar
words.backup: copia,copias,respaldo,backup,restaurar
words.strong: fuerte,fuertes,crear,creo,generar,generador,nueva,mejorar,consejo,consejos
words.privacy: privado,privados,privada,privacidad,datos,internet,conexión,servidor,filtran,confiar
words.health: seguro,segura,seguros,seguras,seguridad,puntuación,riesgo,hackear,revisa,revisar,comprobar
words.count: cuántos,cuántas,total
words.lock: bloqueo,bloquear,huella,rostro,cara,captura,capturas,código
words.hello: hola,ayuda,gracias,buenas
setAsk: Puedo cambiar esto. Nada cambia hasta que toques el botón.
setSame: Ya está configurado así.
setUnclear: No entendí qué cambiar, así que no se cambió nada.
needPasscode: Esto hace que la app esté menos protegida, por eso necesito tu código de acceso.
setDone: Hecho.
undo: Deshacer
undone: Se ha vuelto a como estaba.
undoLost: Se cambió de nuevo más tarde, así que lo dejé como está.
change: Cambiar
on: Activado
off: Desactivado
ownScreen: Esto lo haces tú en su propia pantalla. Yo solo la abro.
openScreen: Abrir {screen}
editAsk: Puedo cambiar {name}.
editWhich: ¿Qué registro quieres cambiar? Tócalo.
editOpen: No entendí el valor nuevo. El formulario se abre con los valores guardados.
noDelete: No se ha borrado nada. Borro un registro cada vez, cuando escribes su nombre completo.
delAsk: ¿Borrar {name}? Se borra el registro entero, con sus fotos. Solo puedes deshacerlo hasta que cierres este chat.
delWhich: ¿Qué registro quieres borrar? Tócalo. Todavía no se ha borrado nada.
delDone: {name} se ha borrado.
delButton: Borrar registro
canChange: También puedo cambiar un registro o un ajuste, como el tema. Siempre pregunto antes.
xTheme: Elige colores claros u oscuros para la app.
xColor: Elige el color de los botones y los iconos.
xText: Hace el texto de la app más pequeño o más grande.
xScreen: Bloquea las capturas de pantalla y oculta la app en la lista de apps recientes.
xLock: Bloquea la app cuando no se toca durante el tiempo elegido. Siempre se bloquea al salir de la app.
xClip: Borra del portapapeles un valor copiado después del tiempo elegido.
xFinger: Abre la bóveda con tu huella o tu cara en lugar del código de acceso.
xAutofill: Rellena tus datos de acceso guardados en otras apps y sitios web.
words.edit: cambia,cambiar,cambie,edita,editar,actualiza,actualizar,modifica,modificar
words.delete: borra,borrar,elimina,eliminar
words.turnOn: activa,activar,enciende,encender,activado
words.turnOff: desactiva,desactivar,apaga,apagar,desactivado
words.bigger: más grande,grande,grandes,aumenta,aumentar,agranda
words.smaller: más pequeño,más pequeña,pequeño,pequeña,reduce,reducir
words.dark: modo oscuro,tema oscuro,oscuro,modo noche
words.light: modo claro,tema claro,claro
words.theme: tema,apariencia
words.color: color
words.textSize: tamaño del texto,tamaño de letra,tamaño de la letra,texto,letra,letras,fuente
words.screenshot: captura de pantalla,capturas de pantalla,capturas
words.autoLock: bloqueo automático,tiempo de bloqueo,autobloqueo
words.clipboard: portapapeles
words.finger: huella,huella digital,desbloqueo facial,biometría
words.passcode: código de acceso
words.language: idioma
words.autofill: autocompletar,autorrelleno
words.negation: no,nunca,sin,tampoco
words.seconds: segundos,segundo,seg
words.also: pon,poner,haz,hacer,ajuste,ajustes,app,modo,después,más,el,la,los,las,a,en,de,del
''',
  r'''
code: pt
name: Português
askHealth: Quão seguro é o meu cofre?
askWeak: Mostrar senhas fracas
askReused: Mostrar senhas repetidas
askExpiring: O que vence em breve?
askBackup: Meu backup está em dia?
askStrong: Como crio uma senha forte?
askPrivacy: Meus dados são privados?
askFind: Encontrar {name}
found: Aqui está {name}. Toque no olho para ver um valor oculto.
foundMany: Registros encontrados: {n}.
foundTop: Registros encontrados: {n}. Aqui estão os {k} mais próximos. Digite mais do nome para refinar.
notFound: Não encontrei nenhum registro chamado "{name}". Verifique a ortografia ou digite parte do nome.
findHelp: Digite o nome de um registro, por exemplo "Gmail", e eu o encontro.
help: Posso encontrar um registro pelo nome, adicionar um novo e verificar a segurança do seu cofre. Digite um nome, ou algo como "Adicionar Netflix, usuário asha".
count: Registros: {n}. Senhas salvas: {p}.
strong: Use pelo menos 14 caracteres com letras, números e símbolos, e uma senha diferente para cada conta. Evite nomes, aniversários e telefones. O gerador cria uma para você.
privacy: Funciono sem internet. Leio seus registros neste telefone para responder, e o CodeLock não salva nem envia suas perguntas ou minhas respostas. Esta conversa é apagada quando você a fecha. Os backups só saem do telefone quando você os inicia.
forgot: O CodeLock não consegue recuperar um código esquecido, então guarde-o em um lugar seguro. Se ainda souber o atual, você pode mudá-lo nas Configurações.
lock: Nas Configurações você pode mudar o código, ativar o desbloqueio por digital ou rosto, bloquear capturas de tela e escolher a rapidez do bloqueio do app.
score: Sua pontuação de segurança é {n} de 100.
noPasswords: Ainda não há senhas salvas para verificar.
issues: Senhas fracas: {w}. Senhas repetidas: {d}.
allGood: Suas senhas salvas são fortes e todas diferentes.
nothingToDo: Nada precisa da sua atenção.
toImprove: Para melhorar:
turnOnBiometrics: Ative o desbloqueio por digital ou rosto
turnOnScreenSecurity: Ative o Screen Security
replacePasswords: Troque as senhas fracas e repetidas
makeBackup: Faça um novo backup
noWeak: Boa notícia: nenhuma das suas senhas é fraca.
noReused: Boa notícia: todas as suas senhas são diferentes.
weak: Estas senhas são fáceis de adivinhar. Abra uma e troque, primeiro no site e depois aqui.
reused: Estes registros têm a mesma senha. Se uma vazar, as outras também ficam em risco. Dê uma senha diferente a cada um.
noExpiring: Nada vence nos próximos {n} dias.
attention: Isto precisa da sua atenção:
noBackup: Você ainda não fez um backup. Se perder este telefone, perde também os seus registros.
oldBackup: Dias desde o último backup: {n}. Faça um novo para incluir as mudanças recentes.
freshBackup: Sim, seu backup está em dia. Dias desde o último: {n}.
noTwoFactor: Você não tem códigos 2FA salvos. Adicione um campo "2FA Secret" a um registro e o código aparecerá no CodeLock.
twoFactor: Estes registros têm um código 2FA. Abra um para vê-lo.
canAdd: Posso adicionar isto a {type}.
newType: {type} é um tipo novo. "{button}" o adiciona, e ele fica mesmo se você cancelar.
chooseType: Escolha o tipo de registro.
filled: Preenchido: {fields}.
unclearSecret: Não consegui saber onde a senha ou o código começa ou termina, então deixei vazio. Digite você mesmo.
nameWarning: Uma palavra do nome parece uma senha. O nome não é criptografado, então retire-a se for uma senha.
noField: Este tipo não tem campo para a senha ou o código, então deixei de fora.
checkFirst: Nada é salvo até você conferir e tocar em Save.
checkAndSave: Conferir e salvar
chooseTheType: Escolher o tipo
chooseAnother: Escolher outro tipo
add: Adicionar {name}
saved: Salvo no seu cofre.
cleared: Não salvo. O CodeLock foi bloqueado, então isto foi apagado.
openBackup: Abrir backup
openGenerator: Abrir gerador de senhas
openSettings: Abrir Configurações
closest: O mais parecido: {name}.
words.filler: meu,meus,minha,minhas,o,a,os,as,um,uma,do,da,dos,das,em,no,na,e,ou,é,são,está,estão,que,qual,quais,onde,quando,como,mostrar,mostre,mostra,encontrar,encontre,procurar,procure,buscar,busque,abrir,abra,quero,preciso,por,favor,para,com,tenho,registro,registros,conta,breve,todos,todas,me,seu,sua,logo,eu,posso,faço,cofre
words.add: adicionar,adicione,adiciona,salvar,salve,guardar
words.user: usuário,nome de usuário,utilizador,e-mail
words.password: senha,senhas,palavra-passe,senha*,palavra passe
words.pin: pin
words.forgot: esqueci,esquecido,esquecida,recuperar
words.reused: repetidas,repetida,duplicadas,iguais,mesma,reutilizadas
words.weak: fraca,fracas,fraco,ruim,ruins
words.expiring: vence,vencem,vencimento,expira,expiram,validade,renovar
words.backup: backup,cópia,restaurar
words.strong: forte,fortes,criar,crio,gerar,gerador,nova,melhorar,dica,dicas
words.privacy: privado,privados,privada,privacidade,dados,internet,servidor,vazar,confiar,offline
words.health: seguro,segura,seguros,seguras,segurança,pontuação,risco,hackear,verificar
words.count: quantos,quantas,total
words.lock: bloqueio,bloquear,digital,rosto,captura,capturas,código
words.hello: olá,oi,ajuda,obrigado,obrigada
setAsk: Posso mudar isto. Nada muda até você tocar no botão.
setSame: Já está definido assim.
setUnclear: Não entendi o que mudar, então nada foi mudado.
needPasscode: Isto deixa o app menos protegido, por isso preciso do seu código de acesso.
setDone: Pronto.
undo: Desfazer
undone: Voltou a ser como antes.
undoLost: Isto foi mudado de novo depois, então deixei como está.
change: Mudar
on: Ativado
off: Desativado
ownScreen: Isto você faz na tela própria. Eu apenas a abro.
openScreen: Abrir {screen}
editAsk: Posso mudar {name}.
editWhich: Qual registro você quer mudar? Toque nele.
editOpen: Não entendi o novo valor. O formulário abre com os valores salvos.
noDelete: Nada foi apagado. Eu apago um registro por vez, quando você digita o nome completo.
delAsk: Apagar {name}? O registro inteiro será apagado, com as fotos. Só dá para desfazer até você fechar esta conversa.
delWhich: Qual registro você quer apagar? Toque nele. Nada foi apagado ainda.
delDone: {name} foi apagado.
delButton: Apagar registro
canChange: Também posso mudar um registro ou uma configuração, como o tema. Sempre pergunto antes.
xTheme: Escolha cores claras ou escuras para o app.
xColor: Escolha a cor dos botões e ícones.
xText: Deixa o texto do app menor ou maior.
xScreen: Bloqueia capturas de tela e oculta o app na lista de apps recentes.
xLock: Bloqueia o app quando ele não é tocado durante o tempo escolhido. Ele sempre bloqueia quando você sai do app.
xClip: Apaga um valor copiado da área de transferência depois do tempo escolhido.
xFinger: Abre o cofre com sua digital ou seu rosto em vez do código de acesso.
xAutofill: Preenche seus logins salvos em outros apps e sites.
words.edit: mude,mudar,muda,altere,alterar,altera,edite,editar,atualize,atualizar,trocar,troque
words.delete: apague,apagar,exclua,excluir,remova,remover
words.turnOn: ative,ativar,ativa,ligue,ligar,liga,ativado
words.turnOff: desative,desativar,desativa,desligue,desligar,desliga,desativado
words.bigger: maior,aumente,aumentar,grande
words.smaller: menor,diminua,diminuir,reduza,reduzir,pequeno
words.dark: modo escuro,tema escuro,escuro,modo noturno
words.light: modo claro,tema claro,claro
words.theme: tema,aparência
words.color: cor
words.textSize: tamanho do texto,tamanho da letra,tamanho da fonte,texto,letra,letras,fonte
words.screenshot: captura de tela,capturas de tela,capturas de ecrã
words.autoLock: bloqueio automático,tempo de bloqueio
words.clipboard: área de transferência
words.finger: digital,impressão digital,desbloqueio facial,biometria
words.passcode: código de acesso
words.language: idioma
words.autofill: preenchimento automático
words.negation: não,nunca,sem,nem
words.seconds: segundos,segundo,seg
words.also: coloque,colocar,deixe,deixar,faça,configuração,configurações,app,modo,depois,mais,o,a,os,as,em,de,do,da,para
''',
  r'''
code: fr
name: Français
askHealth: Mon coffre est-il bien protégé ?
askWeak: Afficher les mots de passe faibles
askReused: Afficher les mots de passe réutilisés
askExpiring: Qu'est-ce qui expire bientôt ?
askBackup: Ma sauvegarde est-elle à jour ?
askStrong: Comment créer un mot de passe fort ?
askPrivacy: Mes données restent-elles privées ?
askFind: Trouver {name}
found: Voici {name}. Touchez l'œil pour afficher une valeur masquée.
foundMany: Fiches trouvées : {n}.
foundTop: Fiches trouvées : {n}. Voici les {k} plus proches. Précisez le nom pour affiner.
notFound: Je n'ai trouvé aucune fiche nommée « {name} ». Vérifiez l'orthographe ou tapez une partie du nom.
findHelp: Tapez le nom d'une fiche, par exemple « Gmail », et je la trouverai.
help: Je peux trouver une fiche par son nom, en ajouter une et vérifier la sécurité de votre coffre. Tapez un nom, ou par exemple « Ajouter Netflix, identifiant asha ».
count: Fiches : {n}. Mots de passe enregistrés : {p}.
strong: Utilisez au moins 14 caractères avec des lettres, des chiffres et des symboles, et un mot de passe différent pour chaque compte. Évitez les noms, les anniversaires et les numéros de téléphone. Le générateur en crée un pour vous.
privacy: Je fonctionne sans internet. Je lis vos fiches sur ce téléphone pour vous répondre, et CodeLock n'enregistre ni n'envoie vos questions ou mes réponses. Cette discussion est effacée quand vous la fermez. Les sauvegardes ne quittent le téléphone que si vous en lancez une.
forgot: CodeLock ne peut pas récupérer un code oublié, alors gardez-le en lieu sûr. Si vous connaissez encore le code actuel, vous pouvez le changer dans les Paramètres.
lock: Dans les Paramètres, vous pouvez changer votre code, activer le déverrouillage par empreinte ou visage, bloquer les captures d'écran et choisir la rapidité du verrouillage.
score: Votre score de sécurité est de {n} sur 100.
noPasswords: Il n'y a pas encore de mots de passe à vérifier.
issues: Mots de passe faibles : {w}. Mots de passe réutilisés : {d}.
allGood: Vos mots de passe sont forts et tous différents.
nothingToDo: Rien ne demande votre attention.
toImprove: Pour l'améliorer :
turnOnBiometrics: Activez le déverrouillage par empreinte ou visage
turnOnScreenSecurity: Activez Screen Security
replacePasswords: Remplacez les mots de passe faibles et réutilisés
makeBackup: Faites une nouvelle sauvegarde
noWeak: Bonne nouvelle : aucun de vos mots de passe n'est faible.
noReused: Bonne nouvelle : tous vos mots de passe sont différents.
weak: Ces mots de passe sont faciles à deviner. Ouvrez-en un et changez-le, d'abord sur le site, puis ici.
reused: Ces fiches partagent un mot de passe. Si l'un fuite, les autres sont aussi en danger. Donnez à chacune le sien.
noExpiring: Rien n'expire dans les {n} prochains jours.
attention: Ces éléments demandent votre attention :
noBackup: Vous n'avez pas encore fait de sauvegarde. Si vous perdez ce téléphone, vos fiches sont perdues.
oldBackup: Jours depuis votre dernière sauvegarde : {n}. Faites-en une nouvelle pour inclure les changements récents.
freshBackup: Oui, votre sauvegarde est à jour. Jours depuis la dernière : {n}.
noTwoFactor: Vous n'avez aucun code 2FA enregistré. Ajoutez un champ « 2FA Secret » à une fiche et son code apparaîtra dans CodeLock.
twoFactor: Ces fiches ont un code 2FA. Ouvrez-en une pour le voir.
canAdd: Je peux ajouter ceci à {type}.
newType: {type} est un nouveau type. « {button} » l'ajoute, et il reste même si vous annulez.
chooseType: Choisissez le type de fiche.
filled: Rempli : {fields}.
unclearSecret: Je n'ai pas pu savoir où commence ou finit le mot de passe ou le code, je l'ai donc laissé vide. Saisissez-le vous-même.
nameWarning: Un mot du nom ressemble à un mot de passe. Le nom n'est pas chiffré, retirez donc ce mot si c'en est un.
noField: Ce type n'a pas de champ pour le mot de passe ou le code, je l'ai donc laissé de côté.
checkFirst: Rien n'est enregistré tant que vous n'avez pas vérifié et touché Save.
checkAndSave: Vérifier et enregistrer
chooseTheType: Choisir le type
chooseAnother: Choisir un autre type
add: Ajouter {name}
saved: Enregistré dans votre coffre.
cleared: Non enregistré. CodeLock s'est verrouillé, ceci a donc été effacé.
openBackup: Ouvrir la sauvegarde
openGenerator: Ouvrir le générateur
openSettings: Ouvrir les Paramètres
closest: Le plus proche : {name}.
words.filler: mon,ma,mes,le,la,les,un,une,de,du,des,en,et,ou,est,sont,que,quoi,quel,quelle,quels,quelles,où,quand,comment,affiche,afficher,montre,montrer,trouve,trouver,cherche,chercher,donne,ouvre,ouvrir,veux,voudrais,besoin,pour,avec,sur,je,moi,vous,votre,fiche,fiches,compte,bientôt,tous,toutes,il,elle,ce,qui,bien,reste,restent,s,l,d,j,ai,stp,svp,coffre fort,coffre
words.add: ajoute,ajouter,ajoutez,enregistre,enregistrer
words.user: identifiant,nom d'utilisateur,utilisateur,adresse mail
words.password: mot de passe,mots de passe,mdp
words.pin: pin,code confidentiel,code secret
words.forgot: oublié,oubliée,oublier,récupérer
words.reused: réutilisés,réutilisé,doublons,doublon,identiques,même,mêmes,répétés
words.weak: faible,faibles,mauvais
words.expiring: expire,expirent,expiration,renouveler,échéance
words.backup: sauvegarde,sauvegardes,restaurer
words.strong: fort,forts,créer,générer,générateur,nouveau,améliorer,conseil,conseils
words.privacy: privé,privés,privée,privées,confidentialité,données,internet,serveur,fuite,confiance,hors ligne
words.health: sûr,sûre,sécurité,sécurisé,protégé,protégée,score,risque,pirater,piraté,vérifier,vérifie
words.count: combien,total
words.lock: verrouillage,verrouiller,empreinte,visage,capture,captures,code
words.hello: bonjour,salut,aide,merci
setAsk: Je peux changer cela. Rien ne change tant que vous ne touchez pas le bouton.
setSame: C'est déjà réglé ainsi.
setUnclear: Je n'ai pas compris quoi changer, donc rien n'a été modifié.
needPasscode: L'application sera moins protégée, votre code d'accès est donc nécessaire.
setDone: C'est fait.
undo: Annuler
undone: Remis comme avant.
undoLost: Cela a été modifié à nouveau ensuite, je l'ai donc laissé tel quel.
change: Changer
on: Activé
off: Désactivé
ownScreen: Vous faites cela vous-même sur son écran. Je ne fais que l'ouvrir.
openScreen: Ouvrir {screen}
editAsk: Je peux modifier {name}.
editWhich: Quelle fiche voulez-vous modifier ? Touchez-la.
editOpen: Je n'ai pas compris la nouvelle valeur. Le formulaire s'ouvre avec les valeurs enregistrées.
noDelete: Rien n'a été supprimé. Je supprime une fiche à la fois, quand vous tapez son nom complet.
delAsk: Supprimer {name} ? Toute la fiche sera supprimée, avec ses photos. Vous ne pouvez annuler que jusqu'à la fermeture de ce chat.
delWhich: Quelle fiche voulez-vous supprimer ? Touchez-la. Rien n'est encore supprimé.
delDone: {name} est supprimé.
delButton: Supprimer la fiche
canChange: Je peux aussi modifier une fiche ou un réglage, comme le thème. Je demande toujours avant.
xTheme: Choisissez des couleurs claires ou sombres pour l'application.
xColor: Choisissez la couleur des boutons et des icônes.
xText: Rend le texte de l'application plus petit ou plus grand.
xScreen: Bloque les captures d'écran et masque l'application dans la liste des applications récentes.
xLock: Verrouille l'application quand elle n'est pas touchée pendant la durée choisie. Elle se verrouille toujours quand vous la quittez.
xClip: Efface une valeur copiée du presse-papiers après la durée choisie.
xFinger: Ouvre le coffre avec votre empreinte ou votre visage au lieu du code d'accès.
xAutofill: Remplit vos identifiants enregistrés dans d'autres applications et sites web.
words.edit: change,changer,changez,modifie,modifier,modifiez,mets à jour,mettre à jour
words.delete: supprime,supprimer,supprimez,efface,effacer
words.turnOn: active,activer,activez,allume,allumer,activé
words.turnOff: désactive,désactiver,désactivez,éteins,éteindre,désactivé
words.bigger: plus grand,plus grande,plus gros,agrandir,agrandis,augmente,augmenter
words.smaller: plus petit,plus petite,réduire,réduis,diminue,diminuer
words.dark: mode sombre,thème sombre,sombre,mode nuit
words.light: mode clair,thème clair,clair
words.theme: thème,apparence
words.color: couleur
words.textSize: taille du texte,taille de la police,texte,police,lettres
words.screenshot: capture d'écran,captures d'écran
words.autoLock: verrouillage automatique,délai de verrouillage
words.clipboard: presse-papiers,presse papiers
words.finger: empreinte,empreinte digitale,déverrouillage facial,biométrie
words.passcode: code d'accès
words.language: langue
words.autofill: remplissage automatique,saisie automatique
words.negation: ne,pas,n,jamais,sans,non,aucun
words.seconds: secondes,seconde,sec
words.also: mets,mettre,mettez,rends,rendre,réglage,réglages,application,appli,mode,après,le,la,les,l,en,de,du,des,à,sur,au
''',
  r'''
code: de
name: Deutsch
askHealth: Wie sicher ist mein Tresor?
askWeak: Schwache Passwörter zeigen
askReused: Mehrfach benutzte Passwörter zeigen
askExpiring: Was läuft bald ab?
askBackup: Ist mein Backup aktuell?
askStrong: Wie erstelle ich ein starkes Passwort?
askPrivacy: Bleiben meine Daten privat?
askFind: {name} finden
found: Hier ist {name}. Tippe auf das Auge, um einen verborgenen Wert zu sehen.
foundMany: Passende Einträge: {n}.
foundTop: Passende Einträge: {n}. Hier sind die {k} ähnlichsten. Gib mehr vom Namen ein.
notFound: Ich habe keinen Eintrag namens „{name}“ gefunden. Prüfe die Schreibweise oder gib einen Teil des Namens ein.
findHelp: Gib den Namen eines Eintrags ein, zum Beispiel „Gmail“, dann finde ich ihn.
help: Ich kann einen Eintrag nach Namen finden, einen neuen hinzufügen und prüfen, wie sicher dein Tresor ist. Gib einen Namen ein oder etwas wie „Netflix hinzufügen, Benutzername asha“.
count: Einträge: {n}. Gespeicherte Passwörter: {p}.
strong: Nimm mindestens 14 Zeichen mit Buchstaben, Zahlen und Symbolen und für jedes Konto ein anderes Passwort. Vermeide Namen, Geburtstage und Telefonnummern. Der Generator erstellt eins für dich.
privacy: Ich arbeite ohne Internet. Ich lese deine Einträge auf diesem Handy, um dir zu antworten, und CodeLock speichert oder sendet weder deine Fragen noch meine Antworten. Dieser Chat wird beim Schließen gelöscht. Backups verlassen das Handy nur, wenn du eins startest.
forgot: CodeLock kann einen vergessenen Code nicht wiederherstellen, also bewahre ihn sicher auf. Wenn du den aktuellen noch kennst, kannst du ihn in den Einstellungen ändern.
lock: In den Einstellungen kannst du deinen Code ändern, Entsperren per Fingerabdruck oder Gesicht einschalten, Screenshots sperren und wählen, wie schnell die App sperrt.
score: Dein Sicherheitswert ist {n} von 100.
noPasswords: Es gibt noch keine gespeicherten Passwörter zum Prüfen.
issues: Schwache Passwörter: {w}. Mehrfach benutzte Passwörter: {d}.
allGood: Deine gespeicherten Passwörter sind stark und alle verschieden.
nothingToDo: Es gibt nichts zu tun.
toImprove: So verbesserst du ihn:
turnOnBiometrics: Entsperren per Fingerabdruck oder Gesicht einschalten
turnOnScreenSecurity: Screen Security einschalten
replacePasswords: Schwache und mehrfach benutzte Passwörter ersetzen
makeBackup: Ein neues Backup machen
noWeak: Gute Nachricht: Keins deiner Passwörter ist schwach.
noReused: Gute Nachricht: Alle deine Passwörter sind verschieden.
weak: Diese Passwörter sind leicht zu erraten. Öffne eins und ändere es, zuerst auf der Website und dann hier.
reused: Diese Einträge haben dasselbe Passwort. Wird eins bekannt, sind auch die anderen in Gefahr. Gib jedem ein eigenes.
noExpiring: In den nächsten {n} Tagen läuft nichts ab.
attention: Hier solltest du etwas tun:
noBackup: Du hast noch kein Backup gemacht. Geht dieses Handy verloren, sind auch deine Einträge weg.
oldBackup: Tage seit deinem letzten Backup: {n}. Mach ein neues, damit neue Änderungen dabei sind.
freshBackup: Ja, dein Backup ist aktuell. Tage seit dem letzten: {n}.
noTwoFactor: Du hast keine 2FA-Codes gespeichert. Füge einem Eintrag ein Feld „2FA Secret“ hinzu, dann erscheint sein Code in CodeLock.
twoFactor: Diese Einträge haben einen 2FA-Code. Öffne einen, um ihn zu sehen.
canAdd: Ich kann das zu {type} hinzufügen.
newType: {type} ist ein neuer Typ. „{button}“ fügt ihn hinzu, und er bleibt auch, wenn du abbrichst.
chooseType: Wähle den Typ des Eintrags.
filled: Ausgefüllt: {fields}.
unclearSecret: Ich konnte nicht erkennen, wo das Passwort oder der Code anfängt oder endet, und habe das Feld leer gelassen. Gib es selbst ein.
nameWarning: Ein Wort im Namen sieht wie ein Passwort aus. Der Name ist nicht verschlüsselt, also entferne das Wort, falls es eins ist.
noField: Dieser Typ hat kein Feld für das Passwort oder den Code, also habe ich es weggelassen.
checkFirst: Nichts wird gespeichert, bis du es prüfst und auf Save tippst.
checkAndSave: Prüfen und speichern
chooseTheType: Typ wählen
chooseAnother: Anderen Typ wählen
add: {name} hinzufügen
saved: In deinem Tresor gespeichert.
cleared: Nicht gespeichert. CodeLock wurde gesperrt, darum wurde dies gelöscht.
openBackup: Backup öffnen
openGenerator: Passwortgenerator öffnen
openSettings: Einstellungen öffnen
closest: Ähnlichster Name: {name}.
words.filler: mein,meine,meinen,meiner,meinem,mir,ich,der,die,das,den,dem,ein,eine,einen,von,für,in,im,und,oder,ist,sind,was,welche,welches,wo,wann,wie,zeige,zeig,zeigen,finde,finden,suche,suchen,gib,öffne,öffnen,will,möchte,brauche,bitte,mit,auf,zu,habe,gibt,es,eintrag,einträge,konto,bald,alle,mal,du,sie,kann,läuft,ab,tresor
words.add: hinzufügen,füge hinzu,speichere,speichern,füge,hinzu
words.user: benutzername,benutzer,nutzername
words.password: passwort,passwörter,kennwort,kennwörter,passwort*,passwört*,kennwort*,kennwört*
words.pin: pin,geheimzahl*,geheimnummer*
words.forgot: vergessen,vergaß,wiederherstellen
words.reused: mehrfach,gleiche,gleichen,doppelt,doppelte,wiederverwendet
words.weak: schwach,schwache,schwachen,schlecht,schlechte
words.expiring: abgelaufen,ablauf,ablaufen,ablaufdatum,verlängern,fällig,läuft bald ab,läuft ab,laufen ab,laufen bald ab,abläuft
words.backup: backup,backups,sicherung,datensicherung
words.strong: stark,starkes,starke,erstelle,erstellen,generieren,generator,neues,verbessern,tipp,tipps
words.privacy: privat,datenschutz,daten,internet,server,vertrauen,offline
words.health: sicher,sichere,sicheres,sicherheit,risiko,gehackt,hacken,prüfe,prüfen
words.count: viele,anzahl,insgesamt
words.lock: sperre,sperren,fingerabdruck,gesicht,screenshot,screenshots,code
words.hello: hallo,hilfe,danke,moin,servus
setAsk: Ich kann das ändern. Es ändert sich nichts, bis du auf die Taste tippst.
setSame: Das ist bereits so eingestellt.
setUnclear: Ich habe nicht verstanden, was geändert werden soll, deshalb wurde nichts geändert.
needPasscode: Die App ist dann weniger geschützt, deshalb wird dein Zugangscode gebraucht.
setDone: Erledigt.
undo: Rückgängig
undone: Wieder wie vorher.
undoLost: Das wurde später noch einmal geändert, deshalb habe ich es so gelassen.
change: Ändern
on: Ein
off: Aus
ownScreen: Das machst du selbst auf dem eigenen Bildschirm dafür. Ich öffne ihn nur.
openScreen: {screen} öffnen
editAsk: Ich kann {name} ändern.
editWhich: Welchen Eintrag möchtest du ändern? Tippe ihn an.
editOpen: Ich habe den neuen Wert nicht verstanden. Das Formular öffnet sich mit den gespeicherten Werten.
noDelete: Es wurde nichts gelöscht. Ich lösche immer nur einen Eintrag, wenn du seinen vollen Namen tippst.
delAsk: {name} löschen? Der ganze Eintrag wird mit seinen Fotos gelöscht. Rückgängig machen geht nur, bis du diesen Chat schließt.
delWhich: Welchen Eintrag möchtest du löschen? Tippe ihn an. Noch ist nichts gelöscht.
delDone: {name} ist gelöscht.
delButton: Eintrag löschen
canChange: Ich kann auch einen Eintrag oder eine Einstellung ändern, zum Beispiel das Design. Ich frage immer vorher.
xTheme: Wähle helle oder dunkle Farben für die App.
xColor: Wähle die Farbe der Tasten und Symbole.
xText: Macht den Text in der App kleiner oder größer.
xScreen: Verhindert Screenshots und verbirgt die App in der Liste der letzten Apps.
xLock: Sperrt die App, wenn sie für die gewählte Zeit nicht berührt wird. Beim Verlassen der App wird sie immer gesperrt.
xClip: Löscht einen kopierten Wert nach der gewählten Zeit aus der Zwischenablage.
xFinger: Öffnet den Tresor mit Fingerabdruck oder Gesicht statt mit dem Zugangscode.
xAutofill: Füllt deine gespeicherten Zugangsdaten in anderen Apps und Websites aus.
words.edit: ändere,ändern,änder,bearbeite,bearbeiten,aktualisiere,aktualisieren
words.delete: lösche,löschen,entferne,entfernen
words.turnOn: ein,einschalten,aktiviere,aktivieren,an,anschalten
words.turnOff: aus,ausschalten,deaktiviere,deaktivieren,abschalten
words.bigger: größer,vergrößern,vergrößere,groß
words.smaller: kleiner,verkleinern,verkleinere,klein
words.dark: dunkelmodus,dunkler modus,dunkles design,dunkel,nachtmodus,dark mode
words.light: hellmodus,heller modus,helles design,hell,light mode
words.theme: design,theme,thema,darstellung
words.color: farbe
words.textSize: textgröße,schriftgröße,schrift,text
words.screenshot: screenshot,screenshots,bildschirmfotos
words.autoLock: automatische sperre,sperrzeit
words.clipboard: zwischenablage
words.finger: fingerabdruck,gesichtserkennung,biometrie
words.passcode: zugangscode
words.language: sprache
words.autofill: autofill,automatisches ausfüllen
words.negation: nicht,kein,keine,nie,ohne,nein
words.seconds: sekunden,sekunde,sek
words.also: schalte,schalten,stelle,stell,mach,mache,setze,auf,einstellung,einstellungen,app,modus,nach,den,die,das,der,dem,zu
''',
  r'''
code: it
name: Italiano
askHealth: Quanto è sicura la mia cassaforte?
askWeak: Mostra password deboli
askReused: Mostra password ripetute
askExpiring: Cosa scade presto?
askBackup: Il mio backup è aggiornato?
askStrong: Come creo una password sicura?
askPrivacy: I miei dati restano privati?
askFind: Trova {name}
found: Ecco {name}. Tocca l'occhio per vedere un valore nascosto.
foundMany: Voci trovate: {n}.
foundTop: Voci trovate: {n}. Ecco le {k} più simili. Scrivi una parte più lunga del nome.
notFound: Non ho trovato nessuna voce chiamata "{name}". Controlla l'ortografia o scrivi una parte del nome.
findHelp: Scrivi il nome di una voce, per esempio "Gmail", e la troverò.
help: Posso trovare una voce per nome, aggiungerne una nuova e controllare quanto è sicura la tua cassaforte. Scrivi un nome, o per esempio "Aggiungi Netflix, utente asha".
count: Voci: {n}. Password salvate: {p}.
strong: Usa almeno 14 caratteri con lettere, numeri e simboli, e una password diversa per ogni account. Evita nomi, compleanni e numeri di telefono. Il generatore ne crea una per te.
privacy: Funziono senza internet. Leggo le tue voci su questo telefono per risponderti, e CodeLock non salva né invia le tue domande o le mie risposte. Questa chat si cancella quando la chiudi. I backup lasciano il telefono solo quando ne avvii uno.
forgot: CodeLock non può recuperare un codice dimenticato, quindi conservalo in un posto sicuro. Se conosci ancora quello attuale, puoi cambiarlo nelle Impostazioni.
lock: Nelle Impostazioni puoi cambiare il codice, attivare lo sblocco con impronta o volto, bloccare gli screenshot e scegliere quanto velocemente si blocca l'app.
score: Il tuo punteggio di sicurezza è {n} su 100.
noPasswords: Non ci sono ancora password salvate da controllare.
issues: Password deboli: {w}. Password ripetute: {d}.
allGood: Le tue password salvate sono sicure e tutte diverse.
nothingToDo: Non c'è niente da fare.
toImprove: Per migliorarlo:
turnOnBiometrics: Attiva lo sblocco con impronta o volto
turnOnScreenSecurity: Attiva Screen Security
replacePasswords: Cambia le password deboli e ripetute
makeBackup: Fai un nuovo backup
noWeak: Buone notizie: nessuna delle tue password è debole.
noReused: Buone notizie: tutte le tue password sono diverse.
weak: Queste password sono facili da indovinare. Aprine una e cambiala, prima sul sito e poi qui.
reused: Queste voci hanno la stessa password. Se una viene scoperta, anche le altre sono a rischio. Dai a ognuna la sua.
noExpiring: Niente scade nei prossimi {n} giorni.
attention: Queste richiedono attenzione:
noBackup: Non hai ancora fatto un backup. Se perdi questo telefono, perdi anche le tue voci.
oldBackup: Giorni dall'ultimo backup: {n}. Fanne uno nuovo per includere le ultime modifiche.
freshBackup: Sì, il tuo backup è aggiornato. Giorni dall'ultimo: {n}.
noTwoFactor: Non hai codici 2FA salvati. Aggiungi un campo "2FA Secret" a una voce e il suo codice apparirà in CodeLock.
twoFactor: Queste voci hanno un codice 2FA. Aprine una per vederlo.
canAdd: Posso aggiungerlo a {type}.
newType: {type} è un tipo nuovo. "{button}" lo aggiunge, e resta anche se annulli.
chooseType: Scegli il tipo di voce.
filled: Compilato: {fields}.
unclearSecret: Non ho capito dove inizia o finisce la password o il codice, quindi l'ho lasciato vuoto. Scrivilo tu.
nameWarning: Una parola del nome sembra una password. Il nome non è cifrato, quindi toglila se lo è.
noField: Questo tipo non ha un campo per la password o il codice, quindi l'ho lasciato fuori.
checkFirst: Non si salva niente finché non controlli e tocchi Save.
checkAndSave: Controlla e salva
chooseTheType: Scegli il tipo
chooseAnother: Scegli un altro tipo
add: Aggiungi {name}
saved: Salvato nella tua cassaforte.
cleared: Non salvato. CodeLock si è bloccato, quindi è stato cancellato.
openBackup: Apri backup
openGenerator: Apri generatore di password
openSettings: Apri Impostazioni
closest: Il più simile: {name}.
words.filler: mio,mia,miei,mie,il,lo,la,i,gli,le,un,una,di,del,della,delle,dei,in,nel,e,o,è,sono,che,cosa,quale,quali,dove,quando,come,mostra,mostrami,trova,trovami,cerca,dammi,dimmi,apri,voglio,serve,per,favore,con,su,ho,voce,voci,account,presto,tutti,tutte,mi,quanto,restano,cassaforte
words.add: aggiungi,aggiungere,salva,salvare
words.user: utente,nome utente
words.password: password,parola d'ordine,parola chiave
words.pin: pin
words.forgot: dimenticato,dimenticata,dimentico,recuperare
words.reused: ripetute,ripetuta,duplicate,uguali,stessa,stesse,riutilizzate
words.weak: debole,deboli
words.expiring: scade,scadono,scadenza,scaduto,scaduti,rinnovare
words.backup: backup,copia,ripristinare,ripristino
words.strong: forte,forti,creo,creare,crea,generare,generatore,nuova,migliorare,consiglio,consigli
words.privacy: privato,privati,privata,privacy,dati,internet,server,fidarmi,offline
words.health: sicuro,sicura,sicuri,sicure,sicurezza,punteggio,rischio,hackerare,controlla,controllare
words.count: quanti,quante,totale
words.lock: blocco,bloccare,impronta,volto,screenshot,codice
words.hello: ciao,aiuto,grazie,salve
setAsk: Posso cambiarlo. Non cambia nulla finché non tocchi il pulsante.
setSame: È già impostato così.
setUnclear: Non ho capito cosa cambiare, quindi non è stato cambiato nulla.
needPasscode: Così l'app è meno protetta, quindi serve il tuo codice di accesso.
setDone: Fatto.
undo: Annulla
undone: Tornato come prima.
undoLost: È stato cambiato di nuovo in seguito, quindi l'ho lasciato com'è.
change: Cambia
on: Attivo
off: Disattivato
ownScreen: Questo lo fai tu nella sua schermata. Io la apro soltanto.
openScreen: Apri {screen}
editAsk: Posso cambiare {name}.
editWhich: Quale voce vuoi cambiare? Toccala.
editOpen: Non ho capito il nuovo valore. Il modulo si apre con i valori salvati.
noDelete: Non è stato eliminato nulla. Elimino una voce alla volta, quando scrivi il suo nome completo.
delAsk: Eliminare {name}? Viene eliminata l'intera voce, con le foto. Puoi annullare solo finché non chiudi questa chat.
delWhich: Quale voce vuoi eliminare? Toccala. Non è ancora stato eliminato nulla.
delDone: {name} è stato eliminato.
delButton: Elimina voce
canChange: Posso anche cambiare una voce o un'impostazione, come il tema. Chiedo sempre prima.
xTheme: Scegli colori chiari o scuri per l'app.
xColor: Scegli il colore di pulsanti e icone.
xText: Rende il testo dell'app più piccolo o più grande.
xScreen: Blocca gli screenshot e nasconde l'app nell'elenco delle app recenti.
xLock: Blocca l'app quando non viene toccata per il tempo scelto. Si blocca sempre quando esci dall'app.
xClip: Cancella un valore copiato dagli appunti dopo il tempo scelto.
xFinger: Apre la cassaforte con l'impronta o il volto invece del codice di accesso.
xAutofill: Compila i tuoi accessi salvati in altre app e siti web.
words.edit: cambia,cambiare,modifica,modificare,aggiorna,aggiornare
words.delete: elimina,eliminare,cancella,cancellare,rimuovi
words.turnOn: attiva,attivare,accendi,accendere,attivo
words.turnOff: disattiva,disattivare,spegni,spegnere,disattivato
words.bigger: più grande,ingrandisci,ingrandire,aumenta,aumentare,grande
words.smaller: più piccolo,rimpicciolisci,riduci,ridurre,piccolo
words.dark: modalità scura,tema scuro,scuro,scura,modalità notte
words.light: modalità chiara,tema chiaro,chiaro,chiara
words.theme: tema,aspetto
words.color: colore
words.textSize: dimensione del testo,dimensione testo,dimensione carattere,testo,carattere,caratteri
words.screenshot: screenshot,schermate
words.autoLock: blocco automatico,tempo di blocco
words.clipboard: appunti
words.finger: impronta,impronta digitale,sblocco con il volto,biometria
words.passcode: codice di accesso
words.language: lingua
words.autofill: compilazione automatica,riempimento automatico
words.negation: non,no,mai,senza
words.seconds: secondi,secondo,sec
words.also: metti,mettere,rendi,fai,imposta,impostazione,impostazioni,app,modalità,dopo,il,la,lo,le,i,gli,l,di,del,su,a
''',
  r'''
code: nl
name: Nederlands
askHealth: Hoe veilig is mijn kluis?
askWeak: Toon zwakke wachtwoorden
askReused: Toon hergebruikte wachtwoorden
askExpiring: Wat verloopt binnenkort?
askBackup: Is mijn back-up actueel?
askStrong: Hoe maak ik een sterk wachtwoord?
askPrivacy: Blijven mijn gegevens privé?
askFind: Zoek {name}
found: Hier is {name}. Tik op het oog om een verborgen waarde te zien.
foundMany: Gevonden items: {n}.
foundTop: Gevonden items: {n}. Dit zijn de {k} beste. Typ meer van de naam.
notFound: Ik vond geen item met de naam "{name}". Controleer de spelling of typ een deel van de naam.
findHelp: Typ de naam van een item, bijvoorbeeld "Gmail", dan zoek ik het op.
help: Ik kan een item op naam vinden, een nieuw item toevoegen en nagaan hoe veilig je kluis is. Typ een naam, of iets als "Netflix toevoegen, gebruikersnaam asha".
count: Items: {n}. Opgeslagen wachtwoorden: {p}.
strong: Gebruik minstens 14 tekens met letters, cijfers en symbolen, en voor elk account een ander wachtwoord. Vermijd namen, verjaardagen en telefoonnummers. De generator maakt er een voor je.
privacy: Ik werk zonder internet. Ik lees je items op deze telefoon om te antwoorden, en CodeLock bewaart of verstuurt je vragen en mijn antwoorden niet. Deze chat wordt gewist als je hem sluit. Back-ups verlaten de telefoon alleen als je er zelf een start.
forgot: CodeLock kan een vergeten code niet herstellen, dus bewaar die op een veilige plek. Weet je de huidige nog, dan kun je die in Instellingen wijzigen.
lock: In Instellingen kun je je code wijzigen, ontgrendelen met vingerafdruk of gezicht aanzetten, schermafbeeldingen blokkeren en kiezen hoe snel de app vergrendelt.
score: Je veiligheidsscore is {n} van 100.
noPasswords: Er zijn nog geen opgeslagen wachtwoorden om te controleren.
issues: Zwakke wachtwoorden: {w}. Hergebruikte wachtwoorden: {d}.
allGood: Je opgeslagen wachtwoorden zijn sterk en allemaal verschillend.
nothingToDo: Je hoeft niets te doen.
toImprove: Zo wordt die beter:
turnOnBiometrics: Zet ontgrendelen met vingerafdruk of gezicht aan
turnOnScreenSecurity: Zet Screen Security aan
replacePasswords: Vervang zwakke en hergebruikte wachtwoorden
makeBackup: Maak een nieuwe back-up
noWeak: Goed nieuws: geen van je wachtwoorden is zwak.
noReused: Goed nieuws: al je wachtwoorden zijn verschillend.
weak: Deze wachtwoorden zijn makkelijk te raden. Open er een en wijzig het, eerst op de website en dan hier.
reused: Deze items delen een wachtwoord. Lekt er een uit, dan lopen de andere ook gevaar. Geef elk item een eigen wachtwoord.
noExpiring: De komende {n} dagen verloopt er niets.
attention: Hier moet je iets doen:
noBackup: Je hebt nog geen back-up gemaakt. Raakt deze telefoon kwijt, dan ben je je items ook kwijt.
oldBackup: Dagen sinds je laatste back-up: {n}. Maak een nieuwe, zodat recente wijzigingen erin zitten.
freshBackup: Ja, je back-up is actueel. Dagen sinds de laatste: {n}.
noTwoFactor: Je hebt geen 2FA-codes opgeslagen. Voeg een veld "2FA Secret" toe aan een item, dan verschijnt de code in CodeLock.
twoFactor: Deze items hebben een 2FA-code. Open er een om die te zien.
canAdd: Ik kan dit toevoegen aan {type}.
newType: {type} is een nieuw type. "{button}" voegt het toe, en het blijft ook als je annuleert.
chooseType: Kies het type item.
filled: Ingevuld: {fields}.
unclearSecret: Ik kon niet zien waar het wachtwoord of de code begint of eindigt, dus ik liet het leeg. Typ het zelf.
nameWarning: Een woord in de naam lijkt op een wachtwoord. De naam is niet versleuteld, dus haal dat woord weg als het er een is.
noField: Dit type heeft geen veld voor het wachtwoord of de code, dus ik liet het weg.
checkFirst: Er wordt niets opgeslagen tot je het controleert en op Save tikt.
checkAndSave: Controleren en opslaan
chooseTheType: Kies het type
chooseAnother: Kies een ander type
add: {name} toevoegen
saved: Opgeslagen in je kluis.
cleared: Niet opgeslagen. CodeLock werd vergrendeld, dus dit is gewist.
openBackup: Back-up openen
openGenerator: Wachtwoordgenerator openen
openSettings: Instellingen openen
closest: Lijkt het meest: {name}.
words.filler: mijn,de,het,een,van,voor,in,en,of,is,zijn,wat,welke,waar,wanneer,hoe,toon,laat,zien,zoek,vind,geef,open,wil,heb,nodig,graag,met,op,ik,je,me,item,items,account,binnenkort,alle,blijven,er,aub,alsjeblieft
words.add: toevoegen,voeg toe,bewaar,opslaan,voeg,toe
words.user: gebruikersnaam,gebruiker
words.password: wachtwoord,wachtwoorden,wachtwoord*,ww
words.pin: pin,pincode*
words.forgot: vergeten,herstellen
words.reused: hergebruikte,hergebruikt,dubbele,dubbel,zelfde,dezelfde
words.weak: zwak,zwakke,slecht,slechte
words.expiring: verloopt,verlopen,vervalt,vervaldatum,verlengen
words.backup: back-up,backup,back-ups,reservekopie
words.strong: sterk,sterke,maak,maken,genereer,generator,nieuw,nieuwe,verbeteren,tip,tips
words.privacy: privé,privacy,gegevens,internet,server,vertrouwen,offline
words.health: veilig,veilige,veiligheid,beveiliging,risico,gehackt,controleer
words.count: hoeveel,aantal,totaal
words.lock: vergrendelen,vergrendeling,vingerafdruk,gezicht,schermafbeelding,code
words.hello: hallo,hoi,help,dank,bedankt
setAsk: Ik kan dit wijzigen. Er verandert niets totdat je op de knop tikt.
setSame: Het is al zo ingesteld.
setUnclear: Ik begreep niet wat ik moest wijzigen, dus er is niets gewijzigd.
needPasscode: Hierdoor is de app minder beschermd, dus je toegangscode is nodig.
setDone: Klaar.
undo: Ongedaan maken
undone: Weer zoals het was.
undoLost: Het is later nog eens gewijzigd, dus ik heb het zo gelaten.
change: Wijzigen
on: Aan
off: Uit
ownScreen: Dit doe je zelf op het eigen scherm ervan. Ik open het alleen.
openScreen: {screen} openen
editAsk: Ik kan {name} wijzigen.
editWhich: Welk item wil je wijzigen? Tik erop.
editOpen: Ik begreep de nieuwe waarde niet. Het formulier opent met de opgeslagen waarden.
noDelete: Er is niets verwijderd. Ik verwijder één item tegelijk, als je de volledige naam typt.
delAsk: {name} verwijderen? Het hele item gaat weg, met de foto's. Je kunt dit alleen ongedaan maken tot je deze chat sluit.
delWhich: Welk item wil je verwijderen? Tik erop. Er is nog niets verwijderd.
delDone: {name} is verwijderd.
delButton: Item verwijderen
canChange: Ik kan ook een item of een instelling wijzigen, zoals het thema. Ik vraag het altijd eerst.
xTheme: Kies lichte of donkere kleuren voor de app.
xColor: Kies de kleur van knoppen en pictogrammen.
xText: Maakt de tekst in de app kleiner of groter.
xScreen: Blokkeert schermafbeeldingen en verbergt de app in de lijst met recente apps.
xLock: Vergrendelt de app als die gedurende de gekozen tijd niet wordt aangeraakt. De app vergrendelt altijd als je hem verlaat.
xClip: Wist een gekopieerde waarde na de gekozen tijd van het klembord.
xFinger: Opent de kluis met je vingerafdruk of gezicht in plaats van de toegangscode.
xAutofill: Vult je opgeslagen logins in bij andere apps en websites.
words.edit: wijzig,wijzigen,verander,veranderen,bewerk,bewerken,bijwerken
words.delete: verwijder,verwijderen,wis,wissen
words.turnOn: aan,aanzetten,inschakelen,schakel in,activeer
words.turnOff: uit,uitzetten,uitschakelen,schakel uit
words.bigger: groter,vergroot,vergroten,groot
words.smaller: kleiner,verklein,verkleinen,klein
words.dark: donkere modus,donker thema,donker,nachtmodus,dark mode
words.light: lichte modus,licht thema,licht,light mode
words.theme: thema,weergave
words.color: kleur
words.textSize: tekstgrootte,lettergrootte,tekst,letters,lettertype
words.screenshot: schermafbeelding,schermafbeeldingen,screenshot,screenshots
words.autoLock: automatisch vergrendelen,automatische vergrendeling,vergrendeltijd
words.clipboard: klembord
words.finger: vingerafdruk,gezichtsherkenning,biometrie
words.passcode: toegangscode
words.language: taal
words.autofill: automatisch invullen,autofill
words.negation: niet,geen,nooit,zonder,nee
words.seconds: seconden,seconde,sec
words.also: zet,zetten,maak,maken,stel,instelling,instellingen,app,modus,na,de,het,op,naar
''',
  r'''
code: sv
name: Svenska
askHealth: Hur säkert är mitt valv?
askWeak: Visa svaga lösenord
askReused: Visa återanvända lösenord
askExpiring: Vad går ut snart?
askBackup: Är min säkerhetskopia aktuell?
askStrong: Hur gör jag ett starkt lösenord?
askPrivacy: Förblir mina uppgifter privata?
askFind: Hitta {name}
found: Här är {name}. Tryck på ögat för att visa ett dolt värde.
foundMany: Hittade poster: {n}.
foundTop: Hittade poster: {n}. Här är de {k} närmaste. Skriv mer av namnet.
notFound: Jag hittade ingen post som heter "{name}". Kontrollera stavningen eller skriv en del av namnet.
findHelp: Skriv namnet på en post, till exempel "Gmail", så hittar jag den.
help: Jag kan hitta en post efter namn, lägga till en ny och kontrollera hur säkert ditt valv är. Skriv ett namn, eller något som "Lägg till Netflix, användarnamn asha".
count: Poster: {n}. Sparade lösenord: {p}.
strong: Använd minst 14 tecken med bokstäver, siffror och symboler, och ett eget lösenord för varje konto. Undvik namn, födelsedagar och telefonnummer. Generatorn skapar ett åt dig.
privacy: Jag fungerar utan internet. Jag läser dina poster i den här telefonen för att svara, och CodeLock sparar eller skickar varken dina frågor eller mina svar. Chatten rensas när du stänger den. Säkerhetskopior lämnar telefonen bara när du startar en.
forgot: CodeLock kan inte återställa en glömd kod, så förvara den på ett säkert ställe. Om du kan den nuvarande kan du byta den i Inställningar.
lock: I Inställningar kan du byta kod, slå på upplåsning med fingeravtryck eller ansikte, blockera skärmbilder och välja hur snabbt appen låses.
score: Din säkerhetspoäng är {n} av 100.
noPasswords: Det finns inga sparade lösenord att kontrollera än.
issues: Svaga lösenord: {w}. Återanvända lösenord: {d}.
allGood: Dina sparade lösenord är starka och alla olika.
nothingToDo: Du behöver inte göra något.
toImprove: Så blir den bättre:
turnOnBiometrics: Slå på upplåsning med fingeravtryck eller ansikte
turnOnScreenSecurity: Slå på Screen Security
replacePasswords: Byt svaga och återanvända lösenord
makeBackup: Gör en ny säkerhetskopia
noWeak: Goda nyheter: inget av dina lösenord är svagt.
noReused: Goda nyheter: alla dina lösenord är olika.
weak: De här lösenorden är lätta att gissa. Öppna ett och byt det, först på webbplatsen och sedan här.
reused: De här posterna har samma lösenord. Om ett läcker är de andra också i fara. Ge varje post ett eget.
noExpiring: Inget går ut de närmaste {n} dagarna.
attention: Det här behöver åtgärdas:
noBackup: Du har inte gjort någon säkerhetskopia än. Om telefonen försvinner är dina poster också borta.
oldBackup: Dagar sedan din senaste säkerhetskopia: {n}. Gör en ny så att de senaste ändringarna kommer med.
freshBackup: Ja, din säkerhetskopia är aktuell. Dagar sedan den senaste: {n}.
noTwoFactor: Du har inga sparade 2FA-koder. Lägg till ett fält "2FA Secret" i en post så visas koden i CodeLock.
twoFactor: De här posterna har en 2FA-kod. Öppna en för att se den.
canAdd: Jag kan lägga till detta i {type}.
newType: {type} är en ny typ. "{button}" lägger till den, och den finns kvar även om du avbryter.
chooseType: Välj typ av post.
filled: Ifyllt: {fields}.
unclearSecret: Jag kunde inte avgöra var lösenordet eller koden börjar eller slutar, så jag lämnade det tomt. Skriv det själv.
nameWarning: Ett ord i namnet ser ut som ett lösenord. Namnet är inte krypterat, så ta bort ordet om det är ett.
noField: Den här typen har inget fält för lösenordet eller koden, så jag utelämnade det.
checkFirst: Inget sparas förrän du kontrollerar det och trycker på Save.
checkAndSave: Kontrollera och spara
chooseTheType: Välj typ
chooseAnother: Välj en annan typ
add: Lägg till {name}
saved: Sparat i ditt valv.
cleared: Inte sparat. CodeLock låstes, så detta rensades.
openBackup: Öppna säkerhetskopia
openGenerator: Öppna lösenordsgenerator
openSettings: Öppna Inställningar
closest: Närmaste träff: {name}.
words.filler: min,mitt,mina,den,det,de,en,ett,av,för,i,och,eller,är,vad,vilka,vilken,var,när,hur,visa,hitta,sök,ge,öppna,vill,behöver,med,på,till,jag,mig,har,post,poster,konto,snart,alla,tack,snälla
words.add: lägg till,lägga till,spara
words.user: användarnamn,användare
words.password: lösenord,lösenordet,lösenorden,lösenord*
words.pin: pin,pinkod*
words.forgot: glömt,glömde,glömd,återställa
words.reused: återanvända,återanvänt,samma,dubbletter,dubbla
words.weak: svag,svaga,svagt,dåliga
words.expiring: går ut,utgår,utgång,utgångna,förnya
words.backup: säkerhetskopia,säkerhetskopior,säkerhetskopiera,backup
words.strong: stark,starkt,starka,skapa,gör,generera,generator,nytt,förbättra,tips
words.privacy: privat,privata,integritet,uppgifter,internet,server,lita,offline
words.health: säker,säkert,säkra,säkerhet,poäng,risk,hackad,hacka,kontrollera
words.count: många,antal,totalt
words.lock: lås,låsa,låser,fingeravtryck,ansikte,skärmbild,kod
words.hello: hej,hjälp,tjena
setAsk: Jag kan ändra det här. Inget ändras förrän du trycker på knappen.
setSame: Det är redan inställt så.
setUnclear: Jag förstod inte vad som skulle ändras, så inget ändrades.
needPasscode: Det här gör appen mindre skyddad, så din lösenkod behövs.
setDone: Klart.
undo: Ångra
undone: Ändrat tillbaka.
undoLost: Det ändrades igen senare, så jag lät det vara som det är.
change: Ändra
on: På
off: Av
ownScreen: Det här gör du själv på dess egen skärm. Jag öppnar den bara.
openScreen: Öppna {screen}
editAsk: Jag kan ändra {name}.
editWhich: Vilken post vill du ändra? Tryck på den.
editOpen: Jag förstod inte det nya värdet. Formuläret öppnas med de sparade värdena.
noDelete: Inget raderades. Jag raderar en post i taget, när du skriver hela namnet.
delAsk: Radera {name}? Hela posten försvinner, med sina bilder. Du kan bara ångra tills du stänger den här chatten.
delWhich: Vilken post vill du radera? Tryck på den. Inget är raderat än.
delDone: {name} är raderad.
delButton: Radera posten
canChange: Jag kan också ändra en post eller en inställning, till exempel temat. Jag frågar alltid först.
xTheme: Välj ljusa eller mörka färger för appen.
xColor: Välj färg på knappar och ikoner.
xText: Gör texten i appen mindre eller större.
xScreen: Blockerar skärmbilder och döljer appen i listan över senaste appar.
xLock: Låser appen när den inte rörs under den valda tiden. Den låses alltid när du lämnar appen.
xClip: Rensar ett kopierat värde från urklipp efter den valda tiden.
xFinger: Öppnar valvet med ditt fingeravtryck eller ansikte i stället för lösenkoden.
xAutofill: Fyller i dina sparade inloggningar i andra appar och på webbplatser.
words.edit: ändra,byt,byta,redigera,uppdatera
words.delete: radera,ta bort
words.turnOn: på,sätt på,slå på,aktivera
words.turnOff: av,stäng av,slå av,inaktivera
words.bigger: större,förstora,öka
words.smaller: mindre,förminska,minska
words.dark: mörkt läge,mörkt tema,mörkt,mörk,nattläge
words.light: ljust läge,ljust tema,ljust,ljus
words.theme: tema,utseende
words.color: färg
words.textSize: textstorlek,teckenstorlek,text,texten,bokstäver
words.screenshot: skärmbild,skärmbilder,skärmdump,skärmdumpar
words.autoLock: automatiskt lås,autolås,låstid
words.clipboard: urklipp
words.finger: fingeravtryck,ansiktsupplåsning,biometri
words.passcode: lösenkod
words.language: språk
words.autofill: autofyll
words.negation: inte,ej,aldrig,utan,nej
words.seconds: sekunder,sekund,sek
words.also: gör,göra,sätt,slå,inställning,inställningar,app,appen,läge,efter,till,den,det
''',
  r'''
code: da
name: Dansk
askHealth: Hvor sikker er min boks?
askWeak: Vis svage adgangskoder
askReused: Vis genbrugte adgangskoder
askExpiring: Hvad udløber snart?
askBackup: Er min sikkerhedskopi opdateret?
askStrong: Hvordan laver jeg en stærk adgangskode?
askPrivacy: Forbliver mine data private?
askFind: Find {name}
found: Her er {name}. Tryk på øjet for at vise en skjult værdi.
foundMany: Fundne poster: {n}.
foundTop: Fundne poster: {n}. Her er de {k} nærmeste. Skriv mere af navnet.
notFound: Jeg fandt ingen post med navnet "{name}". Tjek stavningen, eller skriv en del af navnet.
findHelp: Skriv navnet på en post, for eksempel "Gmail", så finder jeg den.
help: Jeg kan finde en post efter navn, tilføje en ny og tjekke, hvor sikker din boks er. Skriv et navn, eller noget som "Tilføj Netflix, brugernavn asha".
count: Poster: {n}. Gemte adgangskoder: {p}.
strong: Brug mindst 14 tegn med bogstaver, tal og symboler, og en forskellig adgangskode til hver konto. Undgå navne, fødselsdage og telefonnumre. Generatoren laver en til dig.
privacy: Jeg virker uden internet. Jeg læser dine poster på denne telefon for at svare, og CodeLock gemmer eller sender hverken dine spørgsmål eller mine svar. Chatten slettes, når du lukker den. Sikkerhedskopier forlader kun telefonen, når du starter en.
forgot: CodeLock kan ikke gendanne en glemt kode, så gem den et sikkert sted. Kender du stadig den nuværende, kan du ændre den i Indstillinger.
lock: I Indstillinger kan du ændre din kode, slå oplåsning med fingeraftryk eller ansigt til, blokere skærmbilleder og vælge, hvor hurtigt appen låser.
score: Din sikkerhedsscore er {n} af 100.
noPasswords: Der er endnu ingen gemte adgangskoder at tjekke.
issues: Svage adgangskoder: {w}. Genbrugte adgangskoder: {d}.
allGood: Dine gemte adgangskoder er stærke og alle forskellige.
nothingToDo: Du behøver ikke gøre noget.
toImprove: Sådan bliver den bedre:
turnOnBiometrics: Slå oplåsning med fingeraftryk eller ansigt til
turnOnScreenSecurity: Slå Screen Security til
replacePasswords: Skift svage og genbrugte adgangskoder
makeBackup: Lav en ny sikkerhedskopi
noWeak: Gode nyheder: ingen af dine adgangskoder er svage.
noReused: Gode nyheder: alle dine adgangskoder er forskellige.
weak: Disse adgangskoder er lette at gætte. Åbn en, og skift den, først på webstedet og så her.
reused: Disse poster deler adgangskode. Hvis en lækkes, er de andre også i fare. Giv hver post sin egen.
noExpiring: Intet udløber de næste {n} dage.
attention: Disse kræver handling:
noBackup: Du har ikke lavet en sikkerhedskopi endnu. Mister du telefonen, mister du også dine poster.
oldBackup: Dage siden din seneste sikkerhedskopi: {n}. Lav en ny, så de seneste ændringer kommer med.
freshBackup: Ja, din sikkerhedskopi er opdateret. Dage siden den seneste: {n}.
noTwoFactor: Du har ingen gemte 2FA-koder. Tilføj et felt "2FA Secret" til en post, så vises koden i CodeLock.
twoFactor: Disse poster har en 2FA-kode. Åbn en for at se den.
canAdd: Jeg kan tilføje dette til {type}.
newType: {type} er en ny type. "{button}" tilføjer den, og den bliver, selv hvis du annullerer.
chooseType: Vælg typen af post.
filled: Udfyldt: {fields}.
unclearSecret: Jeg kunne ikke se, hvor adgangskoden eller koden begynder eller slutter, så jeg lod den være tom. Skriv den selv.
nameWarning: Et ord i navnet ligner en adgangskode. Navnet er ikke krypteret, så fjern ordet, hvis det er en.
noField: Denne type har intet felt til adgangskoden eller koden, så jeg udelod den.
checkFirst: Intet gemmes, før du tjekker det og trykker på Save.
checkAndSave: Tjek og gem
chooseTheType: Vælg typen
chooseAnother: Vælg en anden type
add: Tilføj {name}
saved: Gemt i din boks.
cleared: Ikke gemt. CodeLock blev låst, så dette blev slettet.
openBackup: Åbn sikkerhedskopi
openGenerator: Åbn adgangskodegenerator
openSettings: Åbn Indstillinger
closest: Nærmeste match: {name}.
words.filler: min,mit,mine,den,det,de,en,et,af,for,i,og,eller,er,hvad,hvilke,hvilken,hvor,hvornår,hvordan,vis,find,søg,giv,åbn,vil,skal,bruge,med,på,til,jeg,mig,har,post,poster,konto,snart,alle,tak,venligst
words.add: tilføj,tilføje,gem
words.user: brugernavn,bruger
words.password: adgangskode,adgangskoder,kodeord,kodeordet,adgangskod*,kodeord*
words.pin: pin,pinkode*
words.forgot: glemt,glemte,gendanne
words.reused: genbrugte,genbrugt,samme,dubletter,ens
words.weak: svag,svage,svagt,dårlige
words.expiring: udløber,udløb,udløbet,udløbsdato,forny
words.backup: sikkerhedskopi,sikkerhedskopier,backup
words.strong: stærk,stærkt,stærke,lave,laver,lav,opret,generer,generator,ny,forbedre,tips
words.privacy: privat,private,privatliv,data,internet,server,stole,offline
words.health: sikker,sikkert,sikre,sikkerhed,score,risiko,hacket,tjek
words.count: mange,antal,total
words.lock: lås,låse,låser,fingeraftryk,ansigt,skærmbillede,kode
words.hello: hej,hjælp
setAsk: Jeg kan ændre dette. Intet ændres, før du trykker på knappen.
setSame: Det er allerede indstillet sådan.
setUnclear: Jeg forstod ikke, hvad der skulle ændres, så intet blev ændret.
needPasscode: Det gør appen mindre beskyttet, så din adgangskode til appen er nødvendig.
setDone: Færdig.
undo: Fortryd
undone: Ændret tilbage.
undoLost: Det blev ændret igen senere, så jeg lod det være, som det er.
change: Skift
on: Til
off: Fra
ownScreen: Det gør du selv på dens egen skærm. Jeg åbner den kun.
openScreen: Åbn {screen}
editAsk: Jeg kan ændre {name}.
editWhich: Hvilken post vil du ændre? Tryk på den.
editOpen: Jeg forstod ikke den nye værdi. Formularen åbner med de gemte værdier.
noDelete: Intet blev slettet. Jeg sletter én post ad gangen, når du skriver hele navnet.
delAsk: Slet {name}? Hele posten forsvinder med sine billeder. Du kan kun fortryde, indtil du lukker denne chat.
delWhich: Hvilken post vil du slette? Tryk på den. Intet er slettet endnu.
delDone: {name} er slettet.
delButton: Slet posten
canChange: Jeg kan også ændre en post eller en indstilling, for eksempel temaet. Jeg spørger altid først.
xTheme: Vælg lyse eller mørke farver til appen.
xColor: Vælg farven på knapper og ikoner.
xText: Gør teksten i appen mindre eller større.
xScreen: Blokerer skærmbilleder og skjuler appen på listen over seneste apps.
xLock: Låser appen, når den ikke berøres i den valgte tid. Den låser altid, når du forlader appen.
xClip: Rydder en kopieret værdi fra udklipsholderen efter den valgte tid.
xFinger: Åbner boksen med dit fingeraftryk eller ansigt i stedet for koden.
xAutofill: Udfylder dine gemte login i andre apps og på websteder.
words.edit: skift,skifte,ændr,ændre,rediger,redigere,opdater,opdatere
words.delete: slet,slette,fjern,fjerne
words.turnOn: til,tænd,tænde,slå til,aktiver,aktivere
words.turnOff: fra,sluk,slukke,slå fra,deaktiver,deaktivere
words.bigger: større,forstør,forstørre
words.smaller: mindre,formindsk,formindske
words.dark: mørk tilstand,mørkt tema,mørk,mørkt,nattilstand
words.light: lys tilstand,lyst tema,lys,lyst
words.theme: tema,udseende
words.color: farve
words.textSize: tekststørrelse,skriftstørrelse,tekst,teksten,skrift,bogstaver
words.screenshot: skærmbillede,skærmbilleder
words.autoLock: automatisk lås,autolås,låsetid
words.clipboard: udklipsholder
words.finger: fingeraftryk,ansigtsoplåsning,biometri
words.passcode: kode til appen
words.language: sprog
words.autofill: autofyld
words.negation: ikke,ingen,aldrig,uden,nej
words.seconds: sekunder,sekund,sek
words.also: gør,gøre,sæt,slå,indstilling,indstillinger,app,appen,tilstand,efter,den,det
''',
  r'''
code: no
name: Norsk
askHealth: Hvor trygt er hvelvet mitt?
askWeak: Vis svake passord
askReused: Vis gjenbrukte passord
askExpiring: Hva utløper snart?
askBackup: Er sikkerhetskopien min oppdatert?
askStrong: Hvordan lager jeg et sterkt passord?
askPrivacy: Forblir dataene mine private?
askFind: Finn {name}
found: Her er {name}. Trykk på øyet for å vise en skjult verdi.
foundMany: Oppføringer funnet: {n}.
foundTop: Oppføringer funnet: {n}. Her er de {k} nærmeste. Skriv mer av navnet.
notFound: Jeg fant ingen oppføring som heter "{name}". Sjekk stavemåten, eller skriv en del av navnet.
findHelp: Skriv navnet på en oppføring, for eksempel "Gmail", så finner jeg den.
help: Jeg kan finne en oppføring etter navn, legge til en ny og sjekke hvor trygt hvelvet ditt er. Skriv et navn, eller noe som "Legg til Netflix, brukernavn asha".
count: Oppføringer: {n}. Lagrede passord: {p}.
strong: Bruk minst 14 tegn med bokstaver, tall og symboler, og et eget passord for hver konto. Unngå navn, bursdager og telefonnumre. Generatoren lager et for deg.
privacy: Jeg virker uten internett. Jeg leser oppføringene dine på denne telefonen for å svare, og CodeLock lagrer eller sender verken spørsmålene dine eller svarene mine. Chatten slettes når du lukker den. Sikkerhetskopier forlater telefonen bare når du starter en.
forgot: CodeLock kan ikke gjenopprette en glemt kode, så oppbevar den trygt. Husker du den nåværende, kan du endre den i Innstillinger.
lock: I Innstillinger kan du endre koden, slå på opplåsing med fingeravtrykk eller ansikt, blokkere skjermbilder og velge hvor raskt appen låses.
score: Sikkerhetspoengene dine er {n} av 100.
noPasswords: Det finnes ingen lagrede passord å sjekke ennå.
issues: Svake passord: {w}. Gjenbrukte passord: {d}.
allGood: De lagrede passordene dine er sterke og alle forskjellige.
nothingToDo: Du trenger ikke gjøre noe.
toImprove: Slik blir det bedre:
turnOnBiometrics: Slå på opplåsing med fingeravtrykk eller ansikt
turnOnScreenSecurity: Slå på Screen Security
replacePasswords: Bytt svake og gjenbrukte passord
makeBackup: Lag en ny sikkerhetskopi
noWeak: Gode nyheter: ingen av passordene dine er svake.
noReused: Gode nyheter: alle passordene dine er forskjellige.
weak: Disse passordene er lette å gjette. Åpne ett og endre det, først på nettstedet og så her.
reused: Disse oppføringene deler passord. Lekker ett, er de andre også i fare. Gi hver oppføring sitt eget.
noExpiring: Ingenting utløper de neste {n} dagene.
attention: Disse må du se på:
noBackup: Du har ikke laget en sikkerhetskopi ennå. Mister du telefonen, mister du også oppføringene.
oldBackup: Dager siden siste sikkerhetskopi: {n}. Lag en ny, så de siste endringene kommer med.
freshBackup: Ja, sikkerhetskopien din er oppdatert. Dager siden den siste: {n}.
noTwoFactor: Du har ingen lagrede 2FA-koder. Legg til et felt "2FA Secret" i en oppføring, så vises koden i CodeLock.
twoFactor: Disse oppføringene har en 2FA-kode. Åpne en for å se den.
canAdd: Jeg kan legge dette til i {type}.
newType: {type} er en ny type. "{button}" legger den til, og den blir værende selv om du avbryter.
chooseType: Velg type oppføring.
filled: Fylt ut: {fields}.
unclearSecret: Jeg kunne ikke se hvor passordet eller koden begynner eller slutter, så jeg lot det stå tomt. Skriv det selv.
nameWarning: Et ord i navnet ligner et passord. Navnet er ikke kryptert, så fjern ordet hvis det er et.
noField: Denne typen har ikke noe felt for passordet eller koden, så jeg utelot det.
checkFirst: Ingenting lagres før du sjekker det og trykker på Save.
checkAndSave: Sjekk og lagre
chooseTheType: Velg type
chooseAnother: Velg en annen type
add: Legg til {name}
saved: Lagret i hvelvet ditt.
cleared: Ikke lagret. CodeLock ble låst, så dette ble slettet.
openBackup: Åpne sikkerhetskopi
openGenerator: Åpne passordgenerator
openSettings: Åpne Innstillinger
closest: Nærmeste treff: {name}.
words.filler: min,mitt,mine,den,det,de,en,et,av,for,i,og,eller,er,hva,hvilke,hvilken,hvor,når,hvordan,vis,finn,søk,gi,åpne,vil,trenger,med,på,til,jeg,meg,har,oppføring,oppføringer,konto,snart,alle,takk
words.add: legg til,legge til,lagre
words.user: brukernavn,bruker
words.password: passord,passordet,passordene,passord*
words.pin: pin,pinkode*
words.forgot: glemt,glemte,gjenopprette
words.reused: gjenbrukte,gjenbrukt,samme,duplikater,like
words.weak: svak,svake,svakt,dårlige
words.expiring: utløper,utløp,utløpt,utløpsdato,fornye
words.backup: sikkerhetskopi,sikkerhetskopien,sikkerhetskopier,backup
words.strong: sterk,sterkt,sterke,lage,lager,lag,opprett,generer,generator,nytt,forbedre,tips
words.privacy: privat,private,personvern,data,dataene,internett,server,stole,offline
words.health: trygt,trygg,trygge,sikker,sikkert,sikkerhet,poeng,risiko,hacket,sjekk
words.count: mange,antall,totalt
words.lock: lås,låse,låser,fingeravtrykk,ansikt,skjermbilde,kode
words.hello: hei,hjelp
setAsk: Jeg kan endre dette. Ingenting endres før du trykker på knappen.
setSame: Det er allerede stilt inn slik.
setUnclear: Jeg forsto ikke hva som skulle endres, så ingenting ble endret.
needPasscode: Dette gjør appen mindre beskyttet, så koden din trengs.
setDone: Ferdig.
undo: Angre
undone: Endret tilbake.
undoLost: Det ble endret igjen senere, så jeg lot det være som det er.
change: Endre
on: På
off: Av
ownScreen: Dette gjør du selv på den egne skjermen. Jeg bare åpner den.
openScreen: Åpne {screen}
editAsk: Jeg kan endre {name}.
editWhich: Hvilken oppføring vil du endre? Trykk på den.
editOpen: Jeg forsto ikke den nye verdien. Skjemaet åpnes med de lagrede verdiene.
noDelete: Ingenting ble slettet. Jeg sletter én oppføring om gangen, når du skriver hele navnet.
delAsk: Slette {name}? Hele oppføringen forsvinner med bildene. Du kan bare angre til du lukker denne chatten.
delWhich: Hvilken oppføring vil du slette? Trykk på den. Ingenting er slettet ennå.
delDone: {name} er slettet.
delButton: Slett oppføringen
canChange: Jeg kan også endre en oppføring eller en innstilling, for eksempel temaet. Jeg spør alltid først.
xTheme: Velg lyse eller mørke farger for appen.
xColor: Velg fargen på knapper og ikoner.
xText: Gjør teksten i appen mindre eller større.
xScreen: Blokkerer skjermbilder og skjuler appen i listen over nylige apper.
xLock: Låser appen når den ikke berøres i den valgte tiden. Den låses alltid når du forlater appen.
xClip: Fjerner en kopiert verdi fra utklippstavlen etter den valgte tiden.
xFinger: Åpner hvelvet med fingeravtrykk eller ansikt i stedet for koden.
xAutofill: Fyller ut de lagrede innloggingene dine i andre apper og på nettsteder.
words.edit: endre,bytt,bytte,rediger,redigere,oppdater,oppdatere
words.delete: slett,slette,fjern,fjerne
words.turnOn: på,slå på,skru på,aktiver,aktivere
words.turnOff: av,slå av,skru av,deaktiver,deaktivere
words.bigger: større,forstørr,forstørre,øk
words.smaller: mindre,forminsk,forminske
words.dark: mørk modus,mørkt tema,mørk,mørkt,nattmodus
words.light: lys modus,lyst tema,lys,lyst
words.theme: tema,utseende
words.color: farge
words.textSize: tekststørrelse,skriftstørrelse,tekst,teksten,skrift,bokstaver
words.screenshot: skjermbilde,skjermbilder
words.autoLock: automatisk lås,autolås,låsetid
words.clipboard: utklippstavle
words.finger: fingeravtrykk,ansiktsopplåsing,biometri
words.passcode: appkode
words.language: språk
words.autofill: autofyll
words.negation: ikke,ingen,aldri,uten,nei
words.seconds: sekunder,sekund,sek
words.also: gjør,gjøre,sett,slå,skru,innstilling,innstillinger,app,appen,modus,etter,til,den,det
''',
  r'''
code: fi
name: Suomi
askHealth: Kuinka turvallinen holvini on?
askWeak: Näytä heikot salasanat
askReused: Näytä uudelleen käytetyt salasanat
askExpiring: Mikä vanhenee pian?
askBackup: Onko varmuuskopioni ajan tasalla?
askStrong: Miten teen vahvan salasanan?
askPrivacy: Pysyvätkö tietoni yksityisinä?
askFind: Etsi {name}
found: Tässä on {name}. Näytä piilotettu arvo napauttamalla silmää.
foundMany: Löydetyt tietueet: {n}.
foundTop: Löydetyt tietueet: {n}. Tässä {k} lähintä. Kirjoita nimeä pidemmälle.
notFound: En löytänyt tietuetta nimeltä "{name}". Tarkista kirjoitusasu tai kirjoita osa nimestä.
findHelp: Kirjoita tietueen nimi, esimerkiksi "Gmail", niin etsin sen.
help: Voin etsiä tietueen nimellä, lisätä uuden ja tarkistaa holvisi turvallisuuden. Kirjoita nimi tai vaikka "Lisää Netflix, käyttäjätunnus asha".
count: Tietueita: {n}. Tallennettuja salasanoja: {p}.
strong: Käytä vähintään 14 merkkiä, joissa on kirjaimia, numeroita ja symboleja, ja eri salasanaa jokaisella tilillä. Vältä nimiä, syntymäpäiviä ja puhelinnumeroita. Generaattori tekee salasanan puolestasi.
privacy: Toimin ilman internetiä. Luen tietueesi tässä puhelimessa vastatakseni, eikä CodeLock tallenna tai lähetä kysymyksiäsi tai vastauksiani. Keskustelu tyhjenee, kun suljet sen. Varmuuskopiot lähtevät puhelimesta vain, kun aloitat sellaisen.
forgot: CodeLock ei voi palauttaa unohtunutta koodia, joten säilytä se turvassa. Jos muistat nykyisen, voit vaihtaa sen asetuksissa.
lock: Asetuksissa voit vaihtaa koodin, ottaa käyttöön avauksen sormenjäljellä tai kasvoilla, estää kuvakaappaukset ja valita, kuinka nopeasti sovellus lukittuu.
score: Turvallisuuspisteesi: {n}/100.
noPasswords: Tarkistettavia salasanoja ei ole vielä tallennettu.
issues: Heikkoja salasanoja: {w}. Uudelleen käytettyjä salasanoja: {d}.
allGood: Tallennetut salasanasi ovat vahvoja ja kaikki erilaisia.
nothingToDo: Sinun ei tarvitse tehdä mitään.
toImprove: Näin parannat sitä:
turnOnBiometrics: Ota käyttöön avaus sormenjäljellä tai kasvoilla
turnOnScreenSecurity: Ota Screen Security käyttöön
replacePasswords: Vaihda heikot ja uudelleen käytetyt salasanat
makeBackup: Tee uusi varmuuskopio
noWeak: Hyviä uutisia: yksikään salasanasi ei ole heikko.
noReused: Hyviä uutisia: kaikki salasanasi ovat erilaisia.
weak: Nämä salasanat on helppo arvata. Avaa yksi ja vaihda se, ensin verkkosivustolla ja sitten täällä.
reused: Näillä tietueilla on sama salasana. Jos yksi vuotaa, muutkin ovat vaarassa. Anna jokaiselle oma salasana.
noExpiring: Mikään ei vanhene seuraavien {n} päivän aikana.
attention: Nämä vaativat huomiota:
noBackup: Et ole vielä tehnyt varmuuskopiota. Jos puhelin katoaa, tietueesikin katoavat.
oldBackup: Päiviä viime varmuuskopiosta: {n}. Tee uusi, niin viimeisimmät muutokset tulevat mukaan.
freshBackup: Kyllä, varmuuskopiosi on ajan tasalla. Päiviä edellisestä: {n}.
noTwoFactor: Sinulla ei ole tallennettuja 2FA-koodeja. Lisää tietueeseen kenttä "2FA Secret", niin koodi näkyy CodeLockissa.
twoFactor: Näissä tietueissa on 2FA-koodi. Avaa yksi nähdäksesi sen.
canAdd: Voin lisätä tämän tyyppiin {type}.
newType: {type} on uusi tyyppi. "{button}" lisää sen, ja se jää, vaikka peruisit.
chooseType: Valitse tietueen tyyppi.
filled: Täytetty: {fields}.
unclearSecret: En tiennyt, mistä salasana tai koodi alkaa tai mihin se päättyy, joten jätin sen tyhjäksi. Kirjoita se itse.
nameWarning: Yksi nimen sana näyttää salasanalta. Nimeä ei salata, joten poista sana, jos se on salasana.
noField: Tässä tyypissä ei ole kenttää salasanalle tai koodille, joten jätin sen pois.
checkFirst: Mitään ei tallenneta, ennen kuin tarkistat sen ja napautat Save.
checkAndSave: Tarkista ja tallenna
chooseTheType: Valitse tyyppi
chooseAnother: Valitse toinen tyyppi
add: Lisää {name}
saved: Tallennettu holviisi.
cleared: Ei tallennettu. CodeLock lukittui, joten tämä tyhjennettiin.
openBackup: Avaa varmuuskopiointi
openGenerator: Avaa salasanageneraattori
openSettings: Avaa asetukset
closest: Lähin osuma: {name}.
words.filler: minun,mun,minä,on,ovat,ja,tai,mikä,mitkä,mitä,missä,milloin,miten,kuinka,näytä,etsi,hae,anna,avaa,haluan,tarvitsen,kaikki,pian,tietue,tietueet,tili,tilin,ole,onko,kiitos,mulla,minulla
words.add: lisää,tallenna
words.user: käyttäjätunnus,käyttäjänimi,käyttäjä
words.password: salasana,salasanat,salasanan,salasanani,salasanaa,salasanoja,salasan*
words.pin: pin,pinkoodi*,tunnusluku,tunnusluvun,tunnuslukuni
words.forgot: unohd*,unohtu*,palauttaa
words.reused: uudelleen,samat,sama,toistuvat
words.weak: heikko,heikot,heikkoja,huono,huonot
words.expiring: vanhen*,erääntyy,umpeutuu,uusia
words.backup: varmuuskop*
words.strong: vahva,vahvan,vahvat,teen,tee,luo,luon,generaattori,uusi,paranna,vinkki,vinkit
words.privacy: yksityi*,tietoni,tiedot,internet,palvelin,luottaa,offline
words.health: turvalli*,turvassa,turva,pisteet,riski,hakkeroi*,tarkista
words.count: montako,monta,yhteensä
words.lock: lukitus,lukitse,lukittuu,sormenjälki,sormenjäljellä,kasvot,kuvakaappaus,koodi
words.hello: hei,moi,apua,terve
setAsk: Voin muuttaa tämän. Mikään ei muutu, ennen kuin napautat painiketta.
setSame: Se on jo asetettu näin.
setUnclear: En ymmärtänyt, mitä pitäisi muuttaa, joten mitään ei muutettu.
needPasscode: Tämä heikentää sovelluksen suojausta, joten tarvitaan pääsykoodisi.
setDone: Valmis.
undo: Kumoa
undone: Palautettu ennalleen.
undoLost: Sitä muutettiin myöhemmin uudelleen, joten jätin sen ennalleen.
change: Muuta
on: Päällä
off: Pois
ownScreen: Teet tämän itse sen omassa näkymässä. Minä vain avaan sen.
openScreen: Avaa {screen}
editAsk: Voin muuttaa tietuetta {name}.
editWhich: Mitä tietuetta haluat muuttaa? Napauta sitä.
editOpen: En ymmärtänyt uutta arvoa. Lomake avautuu tallennetuilla arvoilla.
noDelete: Mitään ei poistettu. Poistan yhden tietueen kerrallaan, kun kirjoitat sen koko nimen.
delAsk: Poistetaanko {name}? Koko tietue poistuu kuvineen. Voit kumota tämän vain, kunnes suljet tämän keskustelun.
delWhich: Minkä tietueen haluat poistaa? Napauta sitä. Mitään ei ole vielä poistettu.
delDone: {name} on poistettu.
delButton: Poista tietue
canChange: Voin myös muuttaa tietuetta tai asetusta, kuten teemaa. Kysyn aina ensin.
xTheme: Valitse sovellukselle vaaleat tai tummat värit.
xColor: Valitse painikkeiden ja kuvakkeiden väri.
xText: Tekee sovelluksen tekstistä pienempää tai suurempaa.
xScreen: Estää kuvakaappaukset ja piilottaa sovelluksen viimeisimpien sovellusten luettelosta.
xLock: Lukitsee sovelluksen, kun siihen ei kosketa valittuna aikana. Se lukittuu aina, kun poistut sovelluksesta.
xClip: Tyhjentää kopioidun arvon leikepöydältä valitun ajan kuluttua.
xFinger: Avaa holvin sormenjäljellä tai kasvoilla pääsykoodin sijaan.
xAutofill: Täyttää tallennetut kirjautumistietosi muissa sovelluksissa ja verkkosivustoilla.
words.edit: muuta,vaihda,muokkaa,päivitä
words.delete: poista
words.turnOn: päälle,ota käyttöön,laita päälle,käyttöön
words.turnOff: pois päältä,pois,ota pois käytöstä,poista käytöstä
words.bigger: suuremmaksi,isommaksi,suurempi,isompi,suurenna
words.smaller: pienemmäksi,pienempi,pienennä
words.dark: tumma tila,tumma teema,tumma,yötila
words.light: vaalea tila,vaalea teema,vaalea
words.theme: teema,ulkoasu
words.color: väri
words.textSize: tekstin koko,fonttikoko,teksti,fontti,kirjaimet
words.screenshot: kuvakaappaus,kuvakaappaukset
words.autoLock: automaattinen lukitus,automaattilukitus,lukitusaika
words.clipboard: leikepöytä
words.finger: sormenjälki,kasvojentunnistus,biometriikka
words.passcode: pääsykoodi
words.language: kieli
words.autofill: automaattinen täyttö
words.negation: ei,älä,ilman,en,koskaan
words.seconds: sekuntia,sekunti,sek
words.also: laita,aseta,tee,ota,asetus,asetukset,sovellus,tila,jälkeen
''',
];
