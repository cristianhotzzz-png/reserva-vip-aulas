# Reserva VIP — Controle interno de aulas | v1.1

## Teste imediato
Abra index.html no Chrome ou Edge. A agenda começa vazia, sem dados reais. Em Configurações, clique em Carregar exemplos fictícios para testar. Clique em + aula num horário, digite o nome e salve. A versão local guarda dados somente no navegador; não use como base oficial ou para dados pessoais reais. Para executar por HTTP local: `python -m http.server 8080` nesta pasta e acesse http://localhost:8080.

## Incluído
- Quadro semanal de segunda a sábado com horários da folha (50 min, pausas de 5 min, intervalos fixos).
- Cadastro direto ao agendar, busca, edição de aluno, categorias A/B/AB e totais separados.
- Agendamento em sequência no mesmo dia ou em dias úteis; número automático editável.
- Validação de conflito de veículo/instrutor/aluno, bloqueio de horário, arrastar para remarcar, status de aula e histórico.
- Modo TV e layout responsivo, impressão e backup JSON.
- Conector opcional Supabase com acesso staff (leitura/escrita) e TV (somente leitura com nomes abreviados); atualização a cada 10 segundos e revisão otimista para evitar sobrescrever alterações concorrentes. A configuração não foi implantada nem testada contra uma instância remota.

## Publicação e sincronização
1. Crie um projeto Supabase separado da gestão existente. Não execute o SQL no sistema atual sem revisão.
2. Execute supabase.sql no SQL Editor. A criação das tabelas é intencionalmente não idempotente; não execute duas vezes.
3. Em Authentication > Users, crie um usuário por instrutor e uma conta exclusiva para a TV. Desabilite inscrições públicas. Execute os INSERTs exemplificados no fim do SQL com os e-mails corretos. Nunca use a chave secreta ou service_role no HTML.
4. Envie index.html, README.md e supabase.sql a um novo repositório privado no GitHub. No Render crie um Static Site, escolha o repositório e branch, build command `echo ok`, publish directory `.`. O site de entrada é público, os registros remotos exigem login e autorização. O SQL não deve ser publicado na pasta pública em produção; mova apenas index.html para `public/` e publique `public`.
5. No site, Configurações: URL do Supabase, chave pública (publishable/anon), e-mail e senha. Faça login em cada aparelho. Sessão mantida na memória da página; recarregar exige novo login. Na TV, use a conta tv e Tela cheia. O painel local não substitui a conta TV remota.
6. Valide em dois aparelhos: agende em um, confira sincronização no outro, tente conflito, edite simultaneamente e verifique aviso de revisão. Entre como TV e confirme que não consegue consultar rv_board nem escrever. Antes de produção, audite segurança e políticas RLS, configure backup regular e teste restauração. Faça um piloto com nomes fictícios.

## Limitações da v1
- Não é registro oficial DETRAN; somente controle interno. Não importa nomes da gestão nem interpreta fotos manuscritas.
- Instrutores e veículos iniciais são fixos no código; edição de equipe, turnos e horários será aprimorada depois. Intervalos e horários baseados na folha; sábado inicialmente tem os mesmos horários e pode ser bloqueado.
- Todos usuários staff têm o mesmo nível de edição; não há perfil administrador separado, auditoria individual ou validação de conflitos no servidor. As verificações estão no cliente; o banco garante apenas acesso e revisão de escrita. Antes de usar em produção, implementar validação transacional no banco, trilha de auditoria e papéis separados.
- Snapshot do quadro e atualização por consulta a cada 10 s; não é Realtime via websocket. Não há sincronização offline. Backup local não é backup automático na nuvem.
- O modo TV mostra agenda de hoje, com nomes abreviados e sem observações; a projeção remota mantém dados abreviados de aulas futuras para não depender de alteração na virada do dia. Não compartilhe o login da TV fora da unidade.
- Sem publicação, sem credenciais criadas e sem alterações nos projetos existentes.

## Agendamento por texto (v1.1)
No quadro semanal, clique em Agendar por texto. Escreva `Juliana, 3 aulas 07/12/26 13:00 até 15:45` ou `Carlos, 10 aulas, 1 por dia, todo dia 13:00 iniciando dia 30/11/26 e terminando dia 11/12/26`. Escolha veículo e instrutor, interprete, confira e confirme. O parser local reconhece quantidade, datas DD/MM/AA ou DD/MM/AAAA, horário HH:MM e repetição por dia; não utiliza IA externa. A recorrência considera segunda a sexta, com sábado opcional. Domingo e intervalos fixos são bloqueados; divergência entre quantidade, datas e horários exige ajuste. Novos alunos são cadastrados na confirmação; alunos existentes têm numeração continuada, sem alteração automática do pacote existente. Conflito bloqueia todo o lote. Se o quadro mudar após a prévia, é necessário confirmar novamente. Testes automatizados da lógica executados em Node; teste visual no navegador não concluído devido ao bloqueio do ambiente.
