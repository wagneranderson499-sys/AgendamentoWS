# WS Barbearia
Cópia local do Agendamento original (Spring Boot/Maven e frontend estático). Nenhum push ou alteração no projeto original.

## Configuração
1. Crie um projeto Supabase novo e vazio. No SQL Editor execute `supabase-setup.sql` uma vez. Não execute no banco original.
2. Em Authentication > Users crie/convide o administrador e Wellynson com e-mails reais e confirmados. Execute as duas instruções comentadas ao final do SQL substituindo os e-mails. Não compartilhe senha.
3. Em `src/main/resources/static/supabase-client.js`, preencha `WS_CONFIG.url`, `key` (publishable/anon, nunca service_role) e `whatsapp` (DDI+DDD+número). Ajuste endereço, Instagram e Maps no HTML quando informados.
4. No PowerShell, na raiz, execute `.\mvnw.cmd spring-boot:run` (Java compatível com pom.xml). Abra http://localhost:8080/agendamento.html (confira a porta em application.properties).
5. Login administrativo em cadastroLogin.html. Aba Barbeiros: cadastrar nome e e-mail opcional, editar foto/nome e ativar/desativar. Para acesso próprio, crie uma conta confirmada com o e-mail informado. O profissional entra pelo login normal e acessa perfil e agenda. Fotos são recortadas centralmente para 512x512 JPEG; sem ajuste manual nesta versão.
6. Teste reservas simultâneas para profissionais distintos, rejeição de conflito no mesmo profissional, bloqueios, cancelamento pelo histórico local, permissões e atualização de fotos. Os horários e preços iniciais foram herdados do original; confirme com o cliente.

## Estado da entrega
JavaScript validado sintaticamente; SQL e fluxo integrado ainda não executados em Supabase real. Sem credenciais reais, sem deploy. O histórico de reservas anônimas depende do navegador, como no original; não limpe o armazenamento se precisar cancelar. A foto inicial e a logo fornecidas estão incluídas. Contatos comerciais pendentes. O expediente padrão de 40 minutos foi preservado; bloqueios são individuais, mas não há editor de expediente semanal individual nesta versão. Não há recorte manual de fotos. Fotos ficam no banco como JPEG codificado, sem bucket externo. Antes de produção, testar políticas, concorrência, abuso de reservas públicas e autenticação.
