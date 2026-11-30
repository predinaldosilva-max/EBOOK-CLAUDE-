# Work Kit Lab — diagnóstico de apresentação no iPhone

O iPhone 11 com iOS 26.5.2 já iniciou ReplayKit e recebeu análises na Central. O cartão criado pelo Lab ficou aguardando ou expirou. O fallback usado pela versão anterior confirma que nenhum cartão passou pelo filtro da extensão. Isso ainda não separa ausência de visibilidade entre processos, filtros de elegibilidade ou políticas de apresentação do iOS.

O Demo não envia valores para o Lab. O SampleHandler recebe vídeo, valida a orientação, passa o quadro ao Vision e só aceita OCR com o marcador sintético. A partir dos números reconhecidos, JavaScriptCore executa o motor do Work Kit. A extensão ignora áudio, usa intervalo de 750 ms, libera os objetos temporários após cada leitura e exige duas leituras similares antes do envio. O log registra contagens, pausas e retomadas. A análise expira no próximo quadro depois de dez minutos. O piloto não salva imagens ou texto bruto.

## Mudanças no diagnóstico

- Notificações com ID único e nível ativo padrão. O ID anterior era compartilhado e as notificações podiam ser removidas na pausa ou no encerramento. Isso explica perda de histórico, sem comprovar a causa da falta de banner. O Lab lê os avisos que a Central atribui a ele com timestamp de entrega.
- ActivityKit seleciona um cartão elegível inequívoco, fixa seu ID, registra os estados visíveis à extensão e classifica a razão do fallback. A atualização do cartão de controle pelo próprio Lab ajuda a isolar o WidgetKit. A validade da oferta fica limitada ao menor prazo entre 12 segundos e a expiração da sessão.
- Sem App Groups, APNs, APIs privadas ou infraestrutura externa. A Apple controla a entrega de banners. Atividades ao Vivo podem ser apresentadas como banner em iPhones sem Dynamic Island, mas criar o cartão na tela bloqueada não comprova acesso ao cartão pela extensão. Não foi encontrada documentação que estabeleça supressão geral de banners durante ReplayKit. As opções de notificações ao compartilhar a tela documentadas para SharePlay e espelhamento não comprovam a mesma regra para este caso. Um overlay genérico não é oferecido pelas APIs públicas verificadas.

## Teste físico, com os dois novos IPAs

Use a mesma conta no Sideloadly e mantenha ambas as extensões. O Demo novo contém as ofertas aleatórias.

1. Com a captura desligada, acione **Controle A • captura desligada** e abra o Demo imediatamente. Observe por 8 segundos. Marque se apareceu banner ou apenas Central.
2. Ligue a transmissão, volte ao Lab com a captura ativa, acione **Controle B • captura ligada** e observe no mesmo Demo. Essa comparação usa avisos criados pelo app principal nas duas condições.
3. Com a captura ativa, toque uma vez em **Testar valores aleatórios** no Demo. Observe seis ofertas inéditas, alternando TAKE/SKIP. Compare os números visíveis com os resultados.
4. Prepare a Atividade ao Vivo. Use **Atualizar cartão de controle no Lab** e confira a fase na tela bloqueada. Depois prepare uma nova atividade, inicie a captura e escolha **Testar Atividade ao Vivo** no Demo. Observe se o cartão aparece enquanto a oferta está visível.
5. No Lab, toque em **Ler avisos entregues e estado do cartão** e copie o diagnóstico. Erros da API e estados observados pela extensão ficam também no log do sistema, sob com.usaworkkit.pilot. Os registros sintéticos incluem quadro, reconhecimento, solicitação, entrega na Central e motivo do fallback. A apresentação visível precisa de observação física.

Se A apresentar banner e B só entrar na Central, há evidência do efeito da condição de transmissão. Se A e B aparecerem, mas C só entrar na Central, investigue a diferença na origem da solicitação. A entrega na Central ou a fase interna da Atividade ao Vivo, separadamente, não valida o requisito do cartão sobre outro app.

## Referências

- [ReplayKit](https://developer.apple.com/documentation/replaykit/rpbroadcastsamplehandler)
- [Identificador e notificação local](https://developer.apple.com/documentation/usernotifications/unnotificationrequest/init(identifier:content:trigger:))
- [Nível ativo de interrupção](https://developer.apple.com/documentation/usernotifications/unnotificationinterruptionlevel/active)
- [Atividades ao Vivo](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities)
- [Notificações ao compartilhar a tela](https://support.apple.com/guide/iphone/change-notification-settings-iph7c3d96bab/ios)
