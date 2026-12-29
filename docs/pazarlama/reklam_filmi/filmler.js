// Her filmin sahne planı. Süreler "çizelge saniyesi"dir: yap.mjs konuşmaya göre
// uzatıp kısaltır. isaret[i] = i. cümlenin başladığı an; sonuncusu kapanış.
// ekr: [an, ekran, geçiş]  (x: yandan, y: alttan, yoksa yumuşak)
// dok: [an, x, y] dokunuş, 440x956 ekran koordinatı.  tel: telefonun üst kenarı.
// bas: [giriş, çıkış, üst satır, el yazısı satır, renk, büyük mü]
const T='#9A3412', A='#047857';
window.FILMLER={
 ana:{isaret:[0,3.5,8,10.5,13.2,17.35,19.7,22],sure:25.5,kanca:'tencere',kancaSon:3.2,ucus:4.6,tencere2:7.85,pirilti:10.3,
  bas:[[-1,3.25,'Akşam oldu…','Bugün ne<br>pişirsem?',T,1],[3.6,7.7,'Dolabındakileri yaz,','tarifi anında al.',T],[8,10.3,'Yapay zekâ şefin','tarifini hazırlasın.',T,2],[10.7,13,'Her tarif,','düzenli ve hazır.',A],[13.3,17.1,'Adım adım pişir,','elin boş kalsın.',A],[17.45,19.5,'Eksikleri listene ekle,','markette unutma.',T],[19.8,21.85,'Tüm tariflerin,','tek bir yerde.',A]],
  tel:[[3.3,2000],[4.1,570],[7.6,570],[8.05,2000],[10.35,2000],[11,570],[12.2,570],[12.75,170],[13.05,170],[13.45,570],[15.2,570],[15.65,170],[17.05,170],[17.45,570],[21.8,570],[22.25,2000]],
  ekr:[[0,'sef_0'],[5,'sef_1'],[5.5,'sef_2'],[6,'sef_3'],[6.5,'sef_4'],[9,'tarif'],[13.1,'yemek_0','x'],[14,'yemek_1'],[14.35,'yemek_2'],[14.7,'yemek_3'],[15.05,'yemek_4'],[15.95,'adim_1','x'],[16.75,'adim_2','x'],[17.5,'alisveris_0','x'],[18.35,'alisveris_1'],[18.95,'alisveris_2'],[19.9,'defterim','x'],[21,'klasor','x']],
  dok:[[12.95,306,887],[13.9,54,498],[14.25,54,579],[14.6,54,660],[14.95,54,741],[15.8,220,887],[16.6,270,887],[18.2,50,407],[18.8,50,524],[20.85,324,501]]},
 ne_pisirsem:{isaret:[0,3.5,7,10.6,13.4],sure:16.9,kanca:'tencere',kancaSon:3.2,ucus:4.3,pirilti:10.6,
  bas:[[-1,3.25,'Dolap dolu ama…','Ne pişirsem<br>ki?',T,1],[3.6,6.8,'Malzemelerini yaz,','gerisini şefe bırak.',T],[7.05,10.4,'Yapay zekâ şefin','tarifini hazırlasın.',T],[10.7,13.2,'Malzemeler, adımlar,','hepsi hazır.',A]],
  tel:[[3.3,2000],[4,570],[6.85,570],[7.25,170],[10.5,170],[10.95,570],[13.2,570],[13.65,2000]],
  ekr:[[0,'sef_0'],[4.7,'sef_1'],[5.2,'sef_2'],[5.7,'sef_3'],[6.2,'sef_4'],[6.95,'sef_dugme','y'],[8,'bekle'],[10.6,'tarif']],
  dok:[[7.85,220,781]]},
 yemek_modu:{isaret:[0,3.6,6.2,8.7,12.2],sure:15.7,kanca:'tek',kancaSon:3.3,
  bas:[[-1,3.35,'Tarifin içinde','kaybolmaya<br>son.',T,1],[3.7,6,'Malzemeleri','tek tek işaretle.',A],[6.3,8.5,'Adımları','sırayla takip et.',A],[8.8,12,'Zamanlayıcıyı kur,','çorban taşmasın.',T]],
  tel:[[3.4,2000],[4.05,570],[5.9,570],[6.3,170],[8.6,170],[9,570],[9.55,570],[9.95,170],[11.05,170],[11.45,570],[12,570],[12.45,2000]],
  ekr:[[0,'yemek_0'],[4.35,'yemek_1'],[4.75,'yemek_2'],[5.15,'yemek_3'],[5.55,'yemek_4'],[6.65,'adim_1','x'],[7.45,'adim_2','x'],[8.25,'adim_3','x'],[9.55,'zaman_0'],[10.15,'zaman_1'],[10.6,'zaman_2'],[11.1,'zaman_3'],[11.8,'zaman_4']],
  dok:[[4.25,54,498],[4.65,54,579],[5.05,54,660],[5.45,54,741],[6.5,220,887],[7.3,270,887],[8.1,270,887],[9.4,106,240],[10.05,97,810],[10.5,304,689],[10.95,220,879]]},
 alisveris:{isaret:[0,3,7.2,11],sure:14.5,kanca:'sepet',kancaSon:2.7,
  bas:[[-1,2.75,'Marketteyim ama…','ne alacaktım?',T,1],[3.1,7,'Malzemeye dokun,','listene eklensin.',T],[7.3,10.8,'Aldıklarını işaretle,','eksik kalmasın.',A]],
  tel:[[2.8,2000],[3.5,570],[3.95,570],[4.4,330],[7.05,330],[7.45,570],[10.8,570],[11.25,2000]],
  ekr:[[0,'tarif'],[4.95,'sepet_1'],[7.2,'liste_0','x'],[8.2,'liste_1'],[9,'liste_2'],[9.8,'liste_3']],
  dok:[[4.8,385,677],[5.9,385,773],[8.05,49,291],[8.85,49,291],[9.65,49,291]]},
 defter:{isaret:[0,4.4,7.1,9.7,12.6],sure:16.1,kanca:'kartlar',kancaSon:4.1,balon:10.35,
  bas:[[-1,4.1,'Tariflerin','nerede<br>kaldı?',T,1],[4.5,6.9,'Hepsini topla,','klasörlere ayır.',A],[7.2,9.5,'Favorilerin','hep elinin altında.',T],[9.8,12.4,'Beğendiğini','bağlantıyla paylaş.',A]],
  tel:[[4,2000],[4.65,570],[12.4,570],[12.85,2000]],
  ekr:[[0,'defterim'],[5.95,'klasor','x'],[7.1,'favoriler','x'],[9.45,'tarif','x']],
  dok:[[5.8,324,501],[9.3,160,222],[10.15,305,91]]}
};
