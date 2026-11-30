# USA WORK KIT — Assistente de ofertas

## Navegação e dados

O Assistente é a tela inicial da PWA autenticada. A navegação exibe Analisar oferta e Proteção de Conta. O código do Worker, os bindings D1, o domínio, as senhas, as sessões, os dados antigos, o cofre e as rotinas de backup existentes continuam com os mesmos formatos e destinos. Os registros anteriores não são apagados. Os três perfis do Assistente são locais e separados pela identidade que já é usada no Work Kit. A configuração de custo por milha anterior pode sugerir um valor inicial. Confira esse custo antes de comparar as ofertas.

O cartão mostra o pagamento total, o estimado após custos operacionais informados e as taxas líquidas estimadas. A distância e duração refletem a inclusão ou exclusão do trajeto até a coleta. Quando faltam números, existem inconsistências ou a leitura ainda não foi conferida, o cartão indica MAYBE. Com números confirmados, os limites máximos de tempo e distância são eliminatórios. A faixa de até 10% abaixo dos mínimos de ganho também indica MAYBE.

## Captura

- **Android** — instale a PWA pelo Chrome. Com o veículo parado, compartilhe a captura com USA WORK KIT quando ele aparecer como destino. No teste de navegador, o Service Worker recebeu o formulário de imagem sem transmitir o arquivo ao servidor, cifrou a passagem local entre telas e entregou a imagem à sessão autenticada. Também é possível selecionar uma captura dentro do app.
- **iPhone** — tire a captura e selecione-a no painel do Work Kit. Para usar o Atalhos, crie uma ação que receba uma imagem da folha de compartilhamento, execute “Extrair Texto da Imagem” e copie o resultado. Cole-o em “Colar texto reconhecido” no Work Kit. O Atalho deve ser criado no próprio aparelho. A instalação da PWA ou o navegador devem ser os mesmos da ativação existente para manter a identidade local.
- O OCR usa Tesseract local com o modelo inglês, adequado para ofertas dos EUA. A interface está em português, espanhol e inglês. A interpretação aceita os formatos documentados de unidades e rótulos desses idiomas. Confira diferenças de layout e números antes de confirmar.
- A captura compartilhada fica cifrada na caixa de entrada local durante a transferência, com validade de três minutos. A entrada é removida ao consumir ou na limpeza da próxima captura. A imagem, o texto da oferta e as decisões não entram no histórico nem são enviados a APIs.
- O analisador nunca toca nos botões de aceitar ou recusar dos aplicativos de trabalho.

## Escopo da validação

A referência mostra um cartão compacto sobre a oferta, perfis de mínimos e um acionamento rápido. A PWA implementa o cartão na sua própria tela, o ajuste de mínimos e os fluxos de captura acima. Os interpretadores foram feitos separadamente para Uber, Lyft, Uber Eats, Instacart e DoorDash. Quando um formato de oferta não informa tempo, coleta ou entrega, o usuário pode completar o dado mostrado pela plataforma antes de avaliar.

Sobreposição Android depende de um complemento nativo, autorização de sobreposição, MediaProjection iniciada com consentimento, serviço em primeiro plano e teste de captura interrompida e janelas protegidas. Para aproveitar uma instalação existente, seria necessário validar um mecanismo de sessão pareada e de curta duração. A WebView de um complemento tem armazenamento separado e não deve reaproveitar a senha em uma segunda ativação. A extensão iOS depende de um app hospedeiro assinado, revalidação da sessão e teste do fluxo de compartilhamento em iPhone. Esses recursos nativos não fazem parte deste código.

## Build e revisão

1. Use Node.js 24 e rode `npm ci`. Os arquivos de OCR são copiados das versões fixadas no lockfile para a distribuição do Worker.
2. Rode `npm test` e `python3 -m unittest discover -s tests -p 'test_*.py' -v`.
3. Para OCR de ponta a ponta, use `node tests/trip-assistant-browser.mjs` com os navegadores Playwright instalados. O teste usa as rotas reais do Worker com SQLite descartável e imagens sintéticas. Nenhuma credencial de produção é utilizada.
4. Faça a preparação do Worker com `npm run prepare:ocr` e `wrangler deploy --dry-run`. O laboratório local pode usar `npm run seed:preview` e `npm run dev`. Valide no aparelho com instalação de teste antes de autorizar qualquer publicação.

O espelho histórico da PWA no GitHub Pages continua servindo apenas arquivos estáticos. A distribuição com OCR e autenticação é a do Worker Cloudflare.
