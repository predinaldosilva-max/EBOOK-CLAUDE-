# Work Kit Lab — piloto iOS sem App Group

O Work Kit Lab e o Demo Offers são apps de laboratório. O piloto recebe a autorização pelo seletor ReplayKit do iOS. A extensão processa localmente os quadros de vídeo, ingere apenas ofertas fictícias marcadas pelo laboratório e ignora áudio. Imagem e texto de OCR não são gravados nem enviados. Uma leitura completa precisa se repetir em dois quadros. A extensão tem limite de análise de 10 minutos por sessão e elimina avisos duplicados.

A versão anterior compartilhava a identidade da sessão e o ID da Atividade ao Vivo por App Group. O novo piloto remove o contêiner compartilhado e os entitlements correspondentes. O seletor de captura resolve o identificador da extensão instalada, inclusive quando o instalador muda o identificador do bundle.

## Teste no iPhone

1. Instale os dois IPAs usando o Sideloadly com a mesma conta Apple e mantenha **as duas extensões**. Os IPAs foram preparados para assinatura de desenvolvimento pelo instalador. Use apenas a conta de teste.
2. No Work Kit Lab, permita notificações com banners e, opcionalmente, dispare o **aviso de controle em 5 segundos**. Abra outro app para confirmar apenas a entrega de uma notificação criada pelo app principal. Esse aviso não analisa oferta.
3. Prepare a Atividade ao Vivo, inicie a transmissão no seletor oficial do iOS e mantenha o microfone desligado. No Demo Offers, selecione **Testar Atividade ao Vivo** uma vez. Aguarde as cinco ofertas fictícias sem tocar em cada uma.
4. Se a extensão encontrar a Atividade ao Vivo, solicita a atualização por ActivityKit. Se não encontrar, tenta enviar uma notificação local identificada como **fallback**. O iOS decide se aparece como banner. O envio da solicitação não confirma exibição.
5. Para testar a segunda via isoladamente, selecione **Testar banner de notificação** no Demo Offers. Esse modo solicita somente notificação da extensão. Se o aviso de controle apareceu, mas o banner de oferta não apareceu, o teste ainda não confirma se o bloqueio foi captura, OCR ou entrega a partir da extensão.
6. Pare a transmissão pelo controle do iOS e encerre a Atividade ao Vivo no Work Kit Lab.

Para validar uma via, confirme que valor, líquido/hora, líquido/milha e faixa aparecem enquanto a oferta fictícia ainda está aberta e sem tocar em cada pedido. A Atividade ao Vivo expira em 12 segundos; o tempo de exibição de uma notificação é controlado pelo iOS. O tratamento de ofertas reais e o vínculo com a conta Work Kit ficam fora deste teste.

## Testes de compilação

O GitHub roda os testes do motor no simulador e gera pacotes para dispositivos físicos com ambas as extensões. A assinatura ad hoc de empacotamento é verificada e os pacotes são conferidos para ausência do entitlement de App Group. O processo não provisiona nem assina para o iPhone do usuário; essa etapa ocorre exclusivamente durante a instalação de desenvolvimento. O simulador não comprova execução do ReplayKit em segundo plano, visibilidade de uma Atividade ao Vivo pela extensão, nem entrega de banner.
