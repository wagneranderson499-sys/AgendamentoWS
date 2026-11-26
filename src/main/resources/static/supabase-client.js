// Configure exclusivamente o novo projeto WS. Nunca use as credenciais da Odivelas.
const WS_CONFIG = {url:'', key:'', whatsapp:''};
const supabaseClient = window.supabase.createClient(WS_CONFIG.url || 'https://ws-nao-configurado.invalid', WS_CONFIG.key || 'nao-configurado');
async function wsFoto(file){if(!file.type.startsWith('image/')||file.size>10000000)throw Error('Selecione uma imagem de até 10 MB.');const img=await createImageBitmap(file);const c=document.createElement('canvas');c.width=c.height=512;const n=Math.min(img.width,img.height);c.getContext('2d').drawImage(img,(img.width-n)/2,(img.height-n)/2,n,n,0,0,512,512);img.close();return c.toDataURL('image/jpeg',.8);}
document.addEventListener('DOMContentLoaded',()=>{for(const a of document.querySelectorAll('a[href^="https://wa.me/"]')){if(WS_CONFIG.whatsapp)a.href=a.href.replace('https://wa.me/','https://wa.me/'+WS_CONFIG.whatsapp);else a.onclick=e=>{e.preventDefault();alert('WhatsApp ainda não configurado.');};}});
