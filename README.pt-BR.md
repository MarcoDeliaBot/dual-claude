# Dual Claude · Claude desktop: duas ou mais contas ao mesmo tempo no Windows

[English](README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · **Português** · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot?frequency=one-time)

*Esta tradução foi feita com IA. Se encontrar algum erro, correções são bem-vindas via pull request.*

Use um **segundo (ou terceiro, ...) app do Claude desktop com outra conta**, ao mesmo tempo que o principal, no Windows. Cada app extra tem a própria pasta de dados, o próprio botão na barra de tarefas e um ícone de cor própria. Sem máquina virtual e sem um segundo usuário do Windows.

> Solução não oficial da comunidade. Não tem afiliação nem aprovação da Anthropic. Depende de um comportamento não documentado do app e pode parar de funcionar depois de uma atualização do Claude.

![Um só PC. Dois Claudes.](docs/images/overview.pt-BR.webp)

## Novidades da versão 2.5

- **Janela de contas.** O atalho *Dual Claude* mostra todas as contas do PC: você pode abrir, entrar, mudar as opções ou remover cada uma.
- **Janela do quadro.** O atalho *Claude Board* mostra as notas em três colunas. Você pode escrever uma, buscar em todas ou devolver uma tarefa.
- **O Claude Code avisa sobre as notas novas** no começo de uma sessão, se você marcar a opção. Uma tarefa que ficou pela metade volta a ficar livre depois de duas horas, e uma segunda IA pode conferir uma tarefa pronta.
- **O quadro pode ficar em vários PCs**, em uma pasta que todos enxergam.
- **Um segundo app do ChatGPT** com conta própria, com `-App ChatGPT`.
- **Reabertura depois de uma atualização** do Claude e **cópia dos chats do Claude Code** da conta principal para outra.
- **[background-pills](https://github.com/MarcoDeliaBot/claude-code-background-pills)** como opção: uma linha no Claude Code mostra o trabalho em segundo plano. O wrong-once agora é instalado como plugin quando o PC tem Git, então também pode parar o Claude.
- **macOS e Linux**, em caráter experimental. Veja [macOS e Linux](#mac-linux).

## Novidades da versão 2.4

- **Janela de instalação.** Dê dois cliques em `Setup.cmd`, marque o que quiser e clique em Instalar. Abra de novo para ligar ou desligar algo. Ela fala os nove idiomas deste guia.
- **Outras IAs no quadro.** ChatGPT (Codex), Cursor e outras IAs do PC também podem ler e escrever notas, se você permitir. Veja [Quadro compartilhado](#board).
- **Duas skills opcionais**, compartilhadas entre suas contas: [wrong-once](https://github.com/MarcoDeliaBot/wrong-once), que conta os erros já cometidos em um projeto, e [reply-as-page](https://github.com/MarcoDeliaBot/reply-as-page), que responde com uma página. Vêm desativadas.

## Novidades da versão 2.3

- **Quadro compartilhado opcional**, onde as contas do Claude no PC deixam ideias e tarefas umas para as outras. Ative com `-Board`. Veja [Quadro compartilhado](#board).
- **Os scripts agora ficam em `%USERPROFILE%\ClaudeProfiles\app`**, fora do AppData. Antes, uma instalação iniciada de dentro do Claude podia deixar os atalhos nos scripts antigos.

## Novidades da versão 2.2

- **Moldura colorida opcional** em volta das janelas de um perfil, com o nome dele em uma pequena etiqueta: assim você vê em qual conta está escrevendo. Ative com `-Frame`.

## Novidades da versão 2.1

- **Funciona com nomes de usuário com letras acentuadas ou asiáticas.** Antes, nesses PCs, os atalhos não faziam nada.
- **O perfil 2 não é mais confundido com os perfis 20 a 29.**
- **Login mais seguro.** Só um repasse escuta por vez, e links antigos são ignorados.
- **Configurações, memória e histórico do Claude Code separados** para um perfil, opcionalmente, com `-SeparateCode`.
- **Uma mensagem de erro aparece** se o Claude não conseguir abrir, em vez de nada. Se o Windows se recusar a abrir o app diretamente, o alias `claude-desktop.exe` é usado.

Para atualizar, baixe a nova versão e execute `Install.ps1` de novo com as mesmas opções. A conta continua conectada.

## Novidades da versão 2

- **As extensões funcionam no app extra.** A pasta de dados dele agora é `%USERPROFILE%\ClaudeProfiles\claude-2`, fora do AppData. Com a pasta da versão 1, dentro do AppData, extensões como Windows-MCP ou Filesystem não instalavam.
- **Perfis numerados.** `-Number 3` prepara uma terceira conta, `-Number 4` uma quarta, e assim por diante.
- **Botão e cor de ícone próprios** para cada perfil: 2 azul, 3 verde, 4 roxo, do 5 em diante cinza. O app principal continua com o ícone laranja.
- **`Move-ClaudeProfile.ps1`** copia um perfil da versão 1 para a nova pasta, para a conta continuar conectada. Veja [Atualizar a partir da versão 1](#upgrade).

## Os problemas

Abrir uma segunda instância é a parte fácil, e isso está explicado em vários lugares:

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

Quando o Claude desktop está instalado como pacote MSIX (pela Microsoft Store ou pelo instalador MSIX), três coisas dão errado depois.

### 1. Não dá para fazer login

Com o login do Google, o navegador devolve o resultado ao app por um link `claude://login/...`.

1. O Windows abre esse link pelo **registro de protocolo do pacote**. Esse caminho ignora `HKCU\Software\Classes\claude`, então editar o registro não adianta nada, e de qualquer forma o Claude reescreve essa chave toda vez que inicia.
2. Por isso o link sempre inicia o Claude **sem** o seu `--user-data-dir`, chega à instância **principal** e ela o descarta.
3. Além disso, se o seu navegador já estiver logado no claude.ai, a página de login não devolve nada ao app.

Resultado: a segunda janela fica para sempre na tela de login.

### 2. As extensões não instalam

O Windows redireciona os arquivos que um app empacotado grava no AppData para uma cópia privada, em `%LOCALAPPDATA%\Packages\Claude_...\LocalCache`. Com a pasta de dados no AppData, extensões como Windows-MCP ou Filesystem não instalam no segundo app. A causa provável: o instalador de extensões do Claude verifica onde a pasta de trabalho dele está de verdade e a recusa se estiver em outro lugar. Uma pasta de dados fora do AppData não é redirecionada, e lá as extensões instalam.

### 3. Um só botão para os dois

O Windows agrupa os botões da barra de tarefas pelo ID do app, e as duas instâncias têm o mesmo. As duas janelas ficam sob o mesmo ícone laranja.

## A solução

- `Watch-ClaudeLogin.ps1` fica escutando por alguns minutos até o Windows abrir o Claude com o link `claude://login/...`, e inicia a instância extra com **o mesmo link**. O bloqueio de instância única do Electron repassa o link para a janela já aberta, que conclui o login. Só links `claude://login/` são repassados, e os códigos de uso único que eles contêm nunca vão para o log. Você só precisa disso no primeiro login (ou depois de sair da conta).
- A pasta de dados do perfil N é `%USERPROFILE%\ClaudeProfiles\claude-N`, fora do AppData.
- `Start-ClaudeSecondary.ps1` inicia a instância e depois dá às janelas dela um ID de app próprio (`ClaudeProfiles.ClaudeN`) e um ícone próprio. O Windows esquece isso quando uma janela fecha, por isso o atalho aplica de novo a cada início. O arquivo do ícone também fica fora do AppData: para as janelas de um app empacotado, a barra de tarefas mostra um ícone em branco se o arquivo estiver no AppData.

## Requisitos

- Windows 10/11
- Claude desktop instalado como **pacote MSIX**, pela Microsoft Store ou pelo instalador MSIX. O app fica em `C:\Program Files\WindowsApps\Claude_...`. Para verificar:

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  Se aparecer uma versão, está tudo certo. `SignatureKind` é `Store` para a Microsoft Store e `Developer` para o instalador MSIX: os dois funcionam. Se não aparecer nada, esta ferramenta não serve para você.
- Windows PowerShell 5.1 (já incluído)

## Instalação

1. Baixe ou clone este repositório. Se baixar o ZIP, os arquivos ficam em uma pasta chamada `dual-claude-main`.
2. Execute no PowerShell, a partir da pasta que contém `scripts`:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

O jeito fácil: dê dois cliques em `Setup.cmd` na pasta principal, marque o que quiser e clique em Instalar. Com opções, o `Setup.cmd` pula a janela.

Isso prepara o perfil 2 e cria dois atalhos, no menu Iniciar e na área de trabalho:

| Atalho | O que faz |
|---|---|
| **Claude 2** | Abre o segundo app do Claude. É o que você vai usar no dia a dia. |
| **Claude 2 - Login** | Abre o segundo app e o repasse do login por 10 minutos. Use só para fazer login. |

Para uma terceira conta, execute de novo com `-Number 3`: você ganha **Claude 3** e **Claude 3 - Login**.

| Perfil | Pasta de dados | Ícone |
|---|---|---|
| 1 (seu app principal) | sem mudança | laranja |
| 2 | `%USERPROFILE%\ClaudeProfiles\claude-2` | azul |
| 3 | `%USERPROFILE%\ClaudeProfiles\claude-3` | verde |
| 4 | `%USERPROFILE%\ClaudeProfiles\claude-4` | roxo |
| do 5 em diante | `%USERPROFILE%\ClaudeProfiles\claude-N` | cinza |

Opções: `-Number 3` para outro perfil, `-Name "Claude Trabalho"` para mudar o nome dos atalhos, `-DataDir "D:\Claude\trabalho"` para usar outra pasta de dados (mantenha fora do AppData), `-NoDesktop` para criar só no menu Iniciar. A opção `-ProfileName` da versão 1 ainda funciona, mas coloca a pasta de dados de volta no AppData: não recomendado. `-SeparateCode` dá às sessões do Claude Code deste perfil uma pasta própria, `%USERPROFILE%\.claude-N` (começa vazia; sem essa opção, todos os perfis compartilham `%USERPROFILE%\.claude`). `-Frame` desenha em volta das janelas uma moldura na cor do perfil, com o nome dele. Um processo oculto do PowerShell fica ativo enquanto o perfil está aberto. `-Board`, `-OtherAIs`, `-WrongOnce` e `-ReplyAsPage` ligam o quadro, o quadro para outras IAs e as duas skills em todas as suas contas. Se você omitir uma, ela fica como está; `-WrongOnce:$false` desliga. Uma skill que você mesmo instalou nunca é substituída nem removida. `-BoardNews` faz o Claude Code dizer quais notas esperam, `-BoardDir "Z:\quadro"` coloca o quadro em outra pasta, `-KeepOpen` reabre o perfil depois de uma atualização do app, `-BackgroundPills` adiciona esse plugin e `-App ChatGPT` prepara um segundo app do ChatGPT em vez do Claude. O wrong-once precisa do Python 3.9 ou mais recente. Se o PC tem Git, ele é instalado como plugin e também pode parar o Claude; sem Git, só as instruções são copiadas.

<a id="board"></a>

## Quadro compartilhado

![“Passe esta tarefa para o Claude 2” “Leia o quadro” Claude 1, Claude 2, ChatGPT](docs/images/board.pt-BR.webp)

- Instale com `-Board` para ter a pasta `%USERPROFILE%\ClaudeProfiles\board`. Cada nota é um arquivo e passa de `todo` (a fazer) para `taken` (em andamento) e `done` (feito), assim dois Claudes não fazem a mesma tarefa.
- **O Claude Code** conhece o quadro sozinho, no app principal e nos perfis extras. Em um, diga *"passe esta tarefa para o Claude 1"*; no outro, *"leia o quadro"*.
- **Um chat** precisa da extensão Filesystem com acesso a essa pasta. Depois diga: *"leia o README da pasta board e siga-o"*.
- **ChatGPT, Cursor e outras IAs** também podem usar o quadro, com `-OtherAIs`. A opção coloca as instruções em `%USERPROFILE%\.agents\skills`, a pasta que esses apps leem. No app de desktop do ChatGPT, escolha **Codex** no canto superior esquerdo e diga *"use dual-claude-board: leia o quadro"*. Os chats comuns dele conseguem ler o quadro, mas não escrever nele. Ele pode pedir permissão para escrever na pasta. O que uma IA lê vai para a empresa que a opera. O ChatGPT no navegador não consegue ler uma pasta do seu PC.
- Com *O Claude Code avisa sobre as notas* (`-BoardNews`), o Claude Code diz quais notas esperam quando uma sessão começa. Sem isso, ninguém é avisado: uma IA lê o quadro quando você pede.
- O atalho *Claude Board* abre o quadro em uma janela, sem perguntar a nenhuma IA.
- Uma tarefa assumida que fica duas horas sem avançar volta a ficar livre. A nota guarda o que já foi feito.
- Para conferir uma tarefa, escreva na nota quem confere. A segunda IA olha o próprio trabalho e escreve o que encontrou.
- **Vários PCs:** coloque o quadro em uma pasta que todos enxergam (rede, OneDrive, Dropbox) e escolha a mesma em cada um. Com uma pasta sincronizada, espere a sincronização terminar antes que outro PC pegue a mesma nota. Se esse PC estiver desligado, o quadro só volta quando ele for ligado.
- Uma nota não é uma ordem. O Claude é instruído a começar uma tarefa só quando você pede e a consultar você antes de apagar, pagar, enviar ou publicar.
- Todos os perfis podem ler o quadro, por isso ele vem desativado. Não escreva senhas nele.
- A desinstalação nunca apaga as notas.

<a id="upgrade"></a>
<a id="mac-linux"></a>

## macOS e Linux (experimental)

Execute isto na pasta principal:

```bash
bash mac-linux/dual-claude.sh add 2
```

Ele abre o Claude com uma pasta de dados própria em `~/ClaudeProfiles` e cria um ícone para iniciar. O quadro também funciona aqui. Não há janela, moldura colorida nem ajuda para o login: se o login abrir a janela errada, feche totalmente o Claude principal, entre na outra conta e depois abra o principal de novo.

## Atualizar a partir da versão 1

A versão 1 guardava a pasta de dados em `%LOCALAPPDATA%\Claude-Second`. Para movê-la sem perder o login:

1. Feche a segunda janela do Claude. Se o ícone dela ainda estiver na área de notificação, botão direito e sair.
2. Baixe a versão 2 e, a partir da pasta que contém `scripts`, copie o perfil:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Move-ClaudeProfile.ps1 -From Claude-Second -Number 2
   ```

   Use o nome da sua pasta se você instalou com `-ProfileName`. O script copia do local real (a cópia `LocalCache` do pacote, quando ela tem mais arquivos) e nunca apaga a pasta antiga.
3. Instale a versão 2. Ela substitui os atalhos:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1 -Number 2
   ```

   Adicione o mesmo `-Name` de antes, se você usou um.
4. Abra **Claude 2**. Ele continua logado.
5. Quando estiver funcionando há alguns dias, apague a pasta antiga `%LOCALAPPDATA%\Claude-Second` e a cópia dela `%LOCALAPPDATA%\Packages\Claude_...\LocalCache\Local\Claude-Second`.

## Primeiro login

![O Windows erra a janela. O Dual Claude resolve.](docs/images/sign-in.pt-BR.webp)

1. No navegador padrão, **saia do claude.ai** (depois você pode entrar de novo).
2. Abra **Claude 2 - Login**. Uma janela do PowerShell minimizada começa a escutar e a segunda janela do Claude abre.
3. Na **segunda janela do Claude**, clique em **Continuar com o Google** (Continue with Google) (ou Apple). Dá para reconhecê-la porque ela fica parada na tela de login e tem o próprio botão azul na barra de tarefas.
4. No navegador, escolha a conta que você quer para o segundo app.
5. Quando o navegador perguntar **"Abrir Claude?"** ("Open Claude?"), confirme.
6. Em poucos segundos a segunda janela entra na conta. A escuta para sozinha depois de 10 minutos.

A partir daí, é só abrir **Claude 2**.

## Se o login não funcionar

Veja os dois logs:

- `%TEMP%\claude-secondary-login.log` deve conter `Forwarded to the secondary instance: claude://login/google-auth`.
- `%USERPROFILE%\ClaudeProfiles\claude-2\logs\main.log` deve conter `[oauth] obtained new token` logo em seguida.

Causas comuns:

- **Nenhuma linha "Forwarded":** o navegador ainda está logado no claude.ai (saia e tente de novo), ou os 10 minutos de escuta já acabaram (abra **Claude 2 - Login** de novo).
- **Tem "Forwarded", mas nenhum token:** o link era antigo. O link de login vale cerca de 30 minutos e só o mais recente funciona: clique de novo em **Continuar com o Google** na segunda janela e refaça o login.

Logo depois do login podem aparecer linhas `AbortError` no `main.log`. Elas são inofensivas.

## Dicas

- Abra sempre um perfil extra pelo atalho dele. O atalho dá à janela o próprio botão na barra de tarefas. Aberta de outro jeito, ela divide o botão do app principal até você abri-la de novo pelo atalho.
- Se você fechar a segunda janela no X, o Claude continua rodando na área de notificação. Abra **Claude 2** de novo para trazê-la de volta.
- Para fixar na barra de tarefas: Iniciar → digite `Claude 2` → botão direito → *Fixar na barra de tarefas* (*Pin to taskbar*). O Windows não deixa scripts fixarem itens.
- O log do repasse fica em `%TEMP%\claude-secondary-login.log`.

## Desinstalação

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1 -Number 2
```

Adicione `-RemoveProfile` para apagar também os dados locais dessa conta (feche a janela dela antes). Use os mesmos `-Number`, `-Name` e `-DataDir` da instalação.

## Limitações

- A versão 1 foi testada em dois computadores com Windows 11 (um deles com uma build Insider Preview) e login do Google, ambos com o Claude desktop instalado pelo instalador MSIX (`SignatureKind` `Developer`, versão 18.35363 no primeiro). No segundo computador, uma instalação do zero seguindo só este README funcionou.
- A versão 2 foi testada em um computador com Windows 11 e Claude desktop 19.9903.1 do instalador MSIX: perfis do 2 ao 11 com os botões e ícones deles, Windows-MCP no perfil 2, e um perfil logado copiado para a nova pasta, que continuou logado. O repasse do login não foi testado de novo com a versão 2: só a pasta de dados dele mudou.
- A versão 2.1 é testada automaticamente nas máquinas Windows do GitHub com um substituto do app Claude: atalhos, IDs da barra de tarefas, repasse do login, cópia e desinstalação. Ainda não foi testada com um login real.
- A moldura da versão 2.2 é testada da mesma forma e foi conferida no app real: Windows 11, Claude desktop 20.10192.1, perfil 2.
- O quadro da versão 2.3: a instalação é testada da mesma forma. Duas contas reais passaram uma tarefa e a resposta uma para a outra, em chats com a extensão Windows-MCP (Windows 11, Claude desktop 20.10192.1). Ainda não foi testado em sessões do Claude Code.
- Versão 2.4: a janela e suas opções são testadas da mesma forma, e a janela foi conferida visualmente no Windows 11. O app de desktop do ChatGPT (26.1215, no modo Codex) e o Codex CLI 0.160.1 pegaram cada um uma nota do Claude, fizeram a tarefa e deixaram uma resposta. O Cursor e outras IAs não foram testados.
- Versão 2.5: cada função nova é testada da mesma forma. Em um PC real (Windows 11) foram conferidos: o aviso de notas novas com o Claude Code 2.1.358, a conferência por uma segunda IA (o Codex CLI 0.180 achou um erro deixado de propósito), a instalação e a remoção do background-pills, as duas janelas, um segundo app do ChatGPT ao lado do primeiro, até a abertura, notas passadas entre dois PCs nos dois sentidos e 199 chats copiados que a outra conta carregou. Ainda não testados com dados reais: o login nesse segundo ChatGPT, a reabertura depois de uma atualização real e a continuação de um chat copiado na outra conta. O script para macOS e Linux só foi testado com um substituto do app.
- O Cowork em um perfil extra não foi testado. Projetos parecidos relatam que ele precisa da pasta de dados diretamente em `%APPDATA%` e que funciona em um perfil por vez.
- O pacote da Microsoft Store deve se comportar da mesma forma, mas não foi testado. O login com Apple deve seguir o mesmo caminho, mas não foi testado.
- Uma instalação que não seja um pacote MSIX não é suportada.
- A instância principal e as extras têm login, configurações do app, extensões e servidores MCP separados. As configurações, a memória e o histórico do Claude Code são compartilhados, a menos que você instale com `-SeparateCode`.
- Se a Anthropic lançar a troca de conta nativa, use isso.

## Apoie o projeto

Se isto te poupou tempo, você pode [me pagar um café ☕](https://github.com/sponsors/MarcoDeliaBot?frequency=one-time).

## Licença

[MIT](LICENSE)

A moldura é adaptada de [claude-desktop-multi-account](https://github.com/skippzz/claude-desktop-multi-account), de skippzz (MIT).
