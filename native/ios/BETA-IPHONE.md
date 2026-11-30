# USA Work Kit beta para iPhone

## Para quem vai usar

1. Abra o convite no iPhone, instale o TestFlight se solicitado e toque em **Instalar** no USA Work Kit. O aplicativo requer iOS 17 ou posterior.
2. Abra **Critérios gerais**. O Standard já vem configurado com US$ 23/h, US$ 1,25/mi, no máximo 15 mi e 60 min. Você pode deixar esse perfil ou escolher Casual, Standard ou Premium e editar os números.
3. Em **Critérios por aplicativo**, ajuste somente as plataformas que precisarem de regras diferentes. Você também pode desativar uma plataforma. Salve os critérios antes de iniciar a transmissão.
4. Autorize notificações e confirme a análise de tela para a sessão. Abra o seletor do iOS, escolha **USA Work Kit Capture**, toque em **Iniciar Transmissão** e volte para o aplicativo de trabalho. Use com o aparelho parado. Para encerrar, toque no indicador de captura do iOS. Encerre antes de abrir telas privadas.
5. Quando uma oferta puder ser lida, o iOS pode mostrar um banner com o total da oferta, os ganhos por hora e por milha e 🟢 TAKE, 🟡 MAYBE ou 🔴 SKIP. Se o banner faltar, confira a Central de Notificações e **Diagnóstico de avisos**. O aplicativo nunca aceita nem recusa uma oferta.
6. Abra **Enviar feedback**, selecione o app e o assunto e descreva o que aconteceu. Copie o texto e cole em **Enviar Feedback Beta**, na ficha do USA Work Kit no TestFlight. Informe se o banner apareceu, quais campos divergiram e o identificador do aviso, se houver. Evite dados de cliente, endereços, credenciais e imagens de telas privadas.

Se a duração, distância ou plataforma não estiver clara, o aplicativo pode descartar a oferta. Excluir o deslocamento até a coleta exige que os trechos possam ser separados. Quando você configurar custo por milha, os ganhos exibidos descontam esse custo estimado. O iOS determina quando apresenta o banner. A captura requer nova autorização para cada transmissão e termina após até 60 minutos de uso em tela ativa.

## Entrega técnica e TestFlight

O arquivo `USA-Work-Kit-Beta-xcarchive.zip` contém o archive compilado sem assinatura de distribuição. É um ponto de verificação e não um instalador. Para liberar, é necessário um Apple Developer Program ativo com acesso de distribuição. Use Xcode 26 ou posterior com SDK iOS 26 ou posterior, em um Mac compatível ou CI macOS. Prepare o projeto a partir desse código, gere-o com `xcodegen generate` em `native/ios` e archive com a equipe de distribuição configurada.

- Registre os identificadores `com.usaworkkit.beta`, `com.usaworkkit.beta.capture` e `com.usaworkkit.beta.livecard`, e o App Group `group.com.usaworkkit.beta`. Associe o grupo ao aplicativo e à extensão de captura. O widget não usa o grupo.
- No Xcode, selecione a mesma equipe nos três targets. Gere e assine o archive. Antes de enviar, confirme que aplicativo e extensão de captura têm o mesmo App Group efetivo na assinatura. Sem o grupo, a interface informa o problema e a captura recusa iniciar para evitar classificar com critérios diferentes dos salvos.
- No App Store Connect, crie o registro do app, configure dados de contato e privacidade e envie o build para TestFlight. A captura é autorizada e usa ReplayKit. Informe à revisão que não há login no beta, que a leitura é local e que o app não interage com as plataformas. Inclua um exemplo de tela de oferta sem dados pessoais que o revisor possa usar para exercitar a leitura.
- Crie os grupos interno e externo. Submeta o primeiro build externo à revisão do TestFlight. Após aprovação, convide os participantes por e-mail ou gere um link do grupo com limite de vagas. Configure o e-mail de feedback no App Store Connect. Os participantes usam apenas iPhone e TestFlight.
- No primeiro aparelho com o build assinado, salve um critério próprio de uma plataforma e compare o banner de uma oferta com esse critério. Esse teste confirma a assinatura e o compartilhamento real dos critérios entre o aplicativo e a extensão.

O piloto de campo anterior permanece independente. Esta beta não acessa licenças, banco de dados ou serviços de produção.
