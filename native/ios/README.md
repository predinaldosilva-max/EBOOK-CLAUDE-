# Work Kit Lab para iPhone

Piloto nativo separado da PWA que os clientes usam. Ele testa a leitura de ofertas e a atualização de uma Atividade ao Vivo sem toque por oferta. O controle oficial do iOS solicita a autorização no início da sessão. O botão flutuante próprio não é necessário neste teste.

## Escopo

- O app de teste prepara uma sessão de 10 minutos e abre o seletor ReplayKit.
- A extensão usa Vision localmente, ignora áudio e aceita apenas telas marcadas `WORKKIT DEMO OFFER` pelo simulador de ofertas. A imagem e o texto não são gravados nem enviados.
- O JavaScriptCore carrega o mesmo motor usado no Work Kit publicado. Duas leituras completas e iguais são exigidas antes de atualizar a Atividade ao Vivo. O cartão de oferta expira em 12 segundos.
- A captura só deve ser usada com o app de teste. A integração com a conta do cliente, a distribuição e o suporte em outras versões do iOS dependem de validação posterior. A PWA, os serviços publicados e as chaves existentes não participam do piloto.

## Simulador e aparelho

O workflow iOS gera o projeto via XcodeGen e roda os testes do motor, sem assinatura e sem publicar. Esses testes não provam a captura nem a exibição do cartão enquanto outro app está ativo.

Para o teste físico, são necessários Xcode, assinatura dos alvos, dois apps instalados no iPhone e um App Group autorizado para o app principal e a extensão de captura. Use o mesmo grupo nos dois alvos. Os identificadores e o grupo estão nas configurações `WORKKIT_ID` e `WORKKIT_GROUP`. O app de ofertas fictícias tem um identificador separado. Não há credenciais de serviços no projeto.

1. Gere o projeto executando `xcodegen generate` neste diretório. Abra `WorkKitPilot.xcodeproj`.
2. No iPhone, habilite Atividades ao Vivo para o app de teste. Abra o Work Kit Lab, prepare a sessão e autorize a transmissão no seletor do sistema. Desative o microfone.
3. Abra o Work Kit Demo Offers e toque em **Simular ofertas com intervalo** uma vez. Com o app de testes em primeiro plano, observe as cinco ofertas. A partir daí, não toque mais em nada até concluir a medição.
4. Registre quais cartões aparecem, a latência, o valor, as taxas e se algum cartão repetiu para a mesma oferta. Confira também o comportamento quando a atividade estiver desabilitada ou a sessão for encerrada.
5. Se o cartão não aparecer, consulte **Estado do teste** no Work Kit Lab. O estado distingue captura iniciada, oferta detectada e Atividade ao Vivo não encontrada pela extensão. Mesmo o estado “Atualização enviada” exige confirmar visualmente que o sistema apresentou o cartão. Pare a transmissão no controle do iOS ao terminar.

O critério para avançar é demonstrar a oferta fictícia visível em outro app, o resultado correto antes de 12 segundos e nenhum toque por oferta. Um build bem-sucedido, por si só, não cumpre esse critério.
