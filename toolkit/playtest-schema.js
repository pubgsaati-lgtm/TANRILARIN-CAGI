module.exports={validate(d){
 const errors=[];
 if(!d||d.schema_version!==1)return ['Deneme ayarı sürümü geçersiz.'];
 for(const [key,max] of [['hour',23],['gold',100000],['visitors',10]])if(!Number.isInteger(d[key])||d[key]<0||d[key]>max)errors.push(key+' sınır dışında.');
 if(!['auto','clear','rain'].includes(d.weather))errors.push('Hava seçimi geçersiz.');
 if(typeof d.show_targets!=='boolean')errors.push('Hedef görünümü geçersiz.');
 if(d.command!==undefined&&!['tea','none'].includes(d.command))errors.push("Deneme komutu geçersiz.");
 if(d.command_id!==undefined&&(!Number.isSafeInteger(d.command_id)||d.command_id<0))errors.push("Deneme komut kimliği geçersiz.");
 return errors;
}};
