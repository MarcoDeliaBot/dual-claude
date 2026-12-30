"""Draws the pictures of the README files: python docs/make-images.py

Three SVG files per language in docs/images. To change a word, change it in
TEXT and run this again. It needs Pillow and the Noto Sans fonts, only to measure
the text.
"""
import html
import os

from PIL import ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'images')
FONT = "'Segoe UI','Helvetica Neue',Arial,'Noto Sans','Microsoft YaHei','Yu Gothic UI','Malgun Gothic','PingFang SC','Hiragino Sans','Apple SD Gothic Neo','Noto Sans CJK SC',sans-serif"
MEASURE = '/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'

INK, SOFT, LINE, PAPER, SHEET = '#16203A', '#55607A', '#C9D1E2', '#F3F6FC', '#FFFFFF'
ONE, TWO = '#D9774F', '#5777D9'          # main app, profile 2
ONE_BG, TWO_BG, OK, OK_BG = '#FBEDE6', '#E6ECFB', '#2C7A4B', '#E1F2E7'

# overview: title, account 1, account 2, three facts, taskbar
# sign-in: title, three steps for the person, what Windows does, the result, the forwarder's label
# board: title, phrase 1, phrase 2, three states, note, rule
TEXT = {
    'en': dict(
        o='Two Claude accounts, open together', a1='Account 1', a2='Account 2', main='Your normal app',
        f=['Its own sign-in', 'Its own data folder', 'Its own colour and taskbar button'], bar='Taskbar',
        s='The first sign-in, step by step',
        st=['In the browser, sign out of claude.ai', 'Open “Claude 2 - Login” and click “Continue with Google”', 'In the browser, choose the account', 'Windows sends the answer to the wrong window', 'Claude 2 is signed in'],
        fw='Dual Claude passes it on to Claude 2',
        b='The shared board', p1='“Pass this job to Claude 2”', p2='“Read the board”', w=['To do', 'Taken', 'Done'], n='Note',
        r='A note is not an order: Claude asks you before it deletes, pays or publishes.'),
    'it': dict(
        o='Due account Claude, aperti insieme', a1='Account 1', a2='Account 2', main='La tua app di sempre',
        f=['Un accesso proprio', 'Una cartella dati propria', 'Colore e pulsante propri sulla barra'], bar='Barra delle applicazioni',
        s='Il primo accesso, passo per passo',
        st=['Nel browser, esci da claude.ai', 'Apri «Claude 2 - Login» e clicca «Continua con Google»', 'Nel browser scegli l’account', 'Windows manda la risposta alla finestra sbagliata', 'Claude 2 è collegato'],
        fw='Dual Claude la passa a Claude 2',
        b='La lavagna comune', p1='«Passa questo lavoro a Claude 2»', p2='«Leggi la lavagna»', w=['Da fare', 'Preso', 'Fatto'], n='Foglietto',
        r='Un foglietto non è un ordine: Claude ti chiede prima di cancellare, pagare o pubblicare.'),
    'es': dict(
        o='Dos cuentas de Claude, abiertas a la vez', a1='Cuenta 1', a2='Cuenta 2', main='Tu app de siempre',
        f=['Su propia sesión', 'Su propia carpeta de datos', 'Su propio color y botón en la barra'], bar='Barra de tareas',
        s='El primer inicio de sesión, paso a paso',
        st=['En el navegador, cierra la sesión de claude.ai', 'Abre «Claude 2 - Login» y haz clic en «Continuar con Google»', 'En el navegador, elige la cuenta', 'Windows envía la respuesta a la ventana equivocada', 'Claude 2 tiene la sesión iniciada'],
        fw='Dual Claude la pasa a Claude 2',
        b='La pizarra compartida', p1='«Pasa este trabajo a Claude 2»', p2='«Lee la pizarra»', w=['Pendiente', 'En curso', 'Hecho'], n='Nota',
        r='Una nota no es una orden: Claude te consulta antes de borrar, pagar o publicar.'),
    'de': dict(
        o='Zwei Claude-Konten, gleichzeitig offen', a1='Konto 1', a2='Konto 2', main='Deine normale App',
        f=['Eigene Anmeldung', 'Eigener Datenordner', 'Eigene Farbe, eigener Knopf in der Leiste'], bar='Taskleiste',
        s='Die erste Anmeldung, Schritt für Schritt',
        st=['Im Browser bei claude.ai abmelden', '„Claude 2 - Login“ öffnen und auf „Weiter mit Google“ klicken', 'Im Browser das Konto wählen', 'Windows schickt die Antwort an das falsche Fenster', 'Claude 2 ist angemeldet'],
        fw='Dual Claude gibt sie an Claude 2 weiter',
        b='Die gemeinsame Tafel', p1='„Gib diese Aufgabe an Claude 2 weiter“', p2='„Lies die Tafel“', w=['Offen', 'Übernommen', 'Erledigt'], n='Notiz',
        r='Eine Notiz ist kein Befehl: Claude fragt dich, bevor es löscht, bezahlt oder veröffentlicht.'),
    'fr': dict(
        o='Deux comptes Claude, ouverts ensemble', a1='Compte 1', a2='Compte 2', main='Votre application habituelle',
        f=['Sa propre connexion', 'Son propre dossier de données', 'Sa couleur et son bouton dans la barre'], bar='Barre des tâches',
        s='La première connexion, étape par étape',
        st=['Dans le navigateur, déconnectez-vous de claude.ai', 'Ouvrez « Claude 2 - Login » et cliquez sur « Continuer avec Google »', 'Dans le navigateur, choisissez le compte', 'Windows envoie la réponse à la mauvaise fenêtre', 'Claude 2 est connecté'],
        fw='Dual Claude la transmet à Claude 2',
        b='Le tableau commun', p1='« Passe cette tâche à Claude 2 »', p2='« Lis le tableau »', w=['À faire', 'Pris', 'Fait'], n='Note',
        r='Une note n’est pas un ordre : Claude vous consulte avant de supprimer, payer ou publier.'),
    'pt-BR': dict(
        o='Duas contas do Claude, abertas juntas', a1='Conta 1', a2='Conta 2', main='Seu app de sempre',
        f=['Login próprio', 'Pasta de dados própria', 'Cor e botão próprios na barra'], bar='Barra de tarefas',
        s='O primeiro login, passo a passo',
        st=['No navegador, saia do claude.ai', 'Abra “Claude 2 - Login” e clique em “Continuar com o Google”', 'No navegador, escolha a conta', 'O Windows envia a resposta para a janela errada', 'O Claude 2 está conectado'],
        fw='O Dual Claude a repassa ao Claude 2',
        b='O quadro compartilhado', p1='“Passe esta tarefa para o Claude 2”', p2='“Leia o quadro”', w=['A fazer', 'Em andamento', 'Feito'], n='Nota',
        r='Uma nota não é uma ordem: o Claude consulta você antes de apagar, pagar ou publicar.'),
    'zh-CN': dict(
        o='两个 Claude 账号，同时打开', a1='账号 1', a2='账号 2', main='你平时用的应用',
        f=['独立登录', '独立的数据文件夹', '独立的颜色和任务栏按钮'], bar='任务栏',
        s='首次登录步骤',
        st=['在浏览器中退出 claude.ai', '打开“Claude 2 - Login”，点击“使用 Google 继续”', '在浏览器中选择账号', 'Windows 把结果发给了错误的窗口', 'Claude 2 登录成功'],
        fw='Dual Claude 将其转交给 Claude 2',
        b='共享看板', p1='“把这个任务交给 Claude 2”', p2='“读一下看板”', w=['待办', '已领取', '完成'], n='便签',
        r='便签不是命令：删除、付款或发布之前，Claude 会先问你。'),
    'ja': dict(
        o='2 つの Claude アカウントを同時に', a1='アカウント 1', a2='アカウント 2', main='いつものアプリ',
        f=['専用のサインイン', '専用のデータフォルダー', '専用の色とタスク バーのボタン'], bar='タスク バー',
        s='初回サインインの流れ',
        st=['ブラウザーで claude.ai からサインアウト', '「Claude 2 - Login」を開き「Google で続ける」をクリック', 'ブラウザーでアカウントを選ぶ', 'Windows は結果を別のウィンドウに送ってしまう', 'Claude 2 にサインイン完了'],
        fw='Dual Claude が Claude 2 に渡す',
        b='共有ボード', p1='「この作業を Claude 2 に渡して」', p2='「ボードを読んで」', w=['未着手', '担当中', '完了'], n='メモ',
        r='メモは命令ではありません。削除、支払い、公開の前に Claude が確認します。'),
    'ko': dict(
        o='Claude 계정 두 개를 동시에', a1='계정 1', a2='계정 2', main='평소 쓰던 앱',
        f=['별도의 로그인', '별도의 데이터 폴더', '별도의 색상과 작업 표시줄 버튼'], bar='작업 표시줄',
        s='첫 로그인 순서',
        st=['브라우저에서 claude.ai 로그아웃', '“Claude 2 - Login”을 열고 “Google로 계속하기” 클릭', '브라우저에서 계정 선택', 'Windows가 결과를 엉뚱한 창으로 보냄', 'Claude 2 로그인 완료'],
        fw='Dual Claude가 Claude 2로 전달',
        b='공유 보드', p1='“이 작업을 Claude 2에게 넘겨 줘”', p2='“보드를 읽어 줘”', w=['할 일', '진행 중', '완료'], n='메모',
        r='메모는 명령이 아닙니다. 삭제, 결제, 게시 전에 Claude가 먼저 묻습니다.'),
}

fonts = {}


def width(text, size):
    font = fonts.setdefault(size, ImageFont.truetype(MEASURE, size))
    return font.getlength(text) * 1.04      # other fonts can be a little wider


def wrap(text, size, room):
    """Lines that fit in the room. Chinese and Japanese break anywhere, except before closing marks."""
    if ' ' in text.strip() and not any('\u3040' <= c <= '\u30ff' or '\u4e00' <= c <= '\u9fff' for c in text):
        parts, glue = text.split(' '), ' '
    else:
        parts, glue, word = [], '', ''
        for c in text:
            if c.isascii() and c != ' ':
                word += c
                continue
            if word:
                parts.append(word)
                word = ''
            if c in '，。、」”）？：' and parts:
                parts[-1] += c
            else:
                parts.append(c)
        if word:
            parts.append(word)
        joined = []
        for p in parts:                       # an opening mark stays with what follows
            if joined and joined[-1] in ('「', '“'):
                joined[-1] += p
            else:
                joined.append(p)
        parts = joined
    lines, line = [], ''
    for p in parts:
        new = line + (glue if line else '') + p
        if line and width(new.strip(), size) > room:
            lines.append(line.strip())
            line = p
        else:
            line = new
    return lines + [line.strip()]


def text(x, y, words, size=26, room=9999, fill=INK, weight=600, anchor='middle', most=3, middle=False):
    """A block of text. It gets smaller until it fits. y is the first baseline, or the centre with middle."""
    while True:
        lines = wrap(words, size, room)
        if (len(lines) <= most and max(width(l, size) for l in lines) <= room) or size <= 16:
            break
        size -= 1
    while len(lines) > 1:                     # no lonely word on the last line
        tighter = wrap(words, size, room - 10)
        if len(tighter) > len(lines) or max(width(l, size) for l in tighter) > room - 10:
            break
        lines, room = tighter, room - 10
    step = round(size * 1.28)
    if middle:
        y = y - step * (len(lines) - 1) / 2 + size * 0.36
    return ''.join(
        f'<text x="{x}" y="{y + i * step:.0f}" font-size="{size}" font-weight="{weight}" fill="{fill}" text-anchor="{anchor}">{html.escape(l)}</text>'
        for i, l in enumerate(lines))


def box(x, y, w, h, fill=SHEET, stroke=LINE, sw=2, r=14):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}"/>'


def badge(x, y, words, color, r=26, size=28):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{color}"/>' + text(x, y, words, size, fill='#FFFFFF', weight=700, middle=True)


def arrow(x1, y1, x2, y2, color=INK, dash=False):
    d = ' stroke-dasharray="4 11"' if dash else ''
    return f'<path d="M{x1} {y1}L{x2} {y2}" stroke="{color}" stroke-width="5" stroke-linecap="round" fill="none"{d} marker-end="url(#a{color[1:]})"/>'


def window(x, y, w, h, color, name, framed):
    s = box(x, y, w, h, SHEET, color if framed else LINE, 7 if framed else 2, 16)
    s += f'<path d="M{x + 4} {y + 48}H{x + w - 4}" stroke="{LINE}" stroke-width="2"/>'
    for i in range(3):
        s += f'<circle cx="{x + w - 28 - i * 24}" cy="{y + 26}" r="6" fill="{LINE}"/>'
    if framed:
        tw = width(name, 20) + 36
        s += f'<rect x="{x + w / 2 - tw / 2:.0f}" y="{y}" width="{tw:.0f}" height="32" rx="6" fill="{color}"/>' + text(x + w / 2, y + 23, name, 20, fill='#FFFFFF', weight=700)
    else:
        s += text(x + 24, y + 33, name, 20, fill=SOFT, anchor='start')
    return s


def page(h, title, body):
    colors = {INK, ONE, TWO, OK, SOFT}
    marks = ''.join(
        f'<marker id="a{c[1:]}" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="4.4" markerHeight="4.4" orient="auto"><path d="M0 0L10 5L0 10z" fill="{c}"/></marker>'
        for c in sorted(colors))
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 {h}" width="1000" height="{h}" role="img" font-family="{FONT}">'
            f'<title>{html.escape(title)}</title><defs>{marks}</defs><rect width="1000" height="{h}" rx="20" fill="{PAPER}"/>'
            + text(500, 66, title, 40, 920, weight=800, most=1) + body + '</svg>\n')


def overview(t):
    s = window(50, 110, 430, 330, ONE, 'Claude', False) + window(520, 110, 430, 330, TWO, 'Claude 2', True)
    s += badge(265, 218, '1', ONE, 38, 40) + text(265, 300, t['a1'], 32, 380, weight=800) + text(265, 345, t['main'], 25, 370, SOFT, 500, most=2)
    s += badge(735, 218, '2', TWO, 38, 40) + text(735, 300, t['a2'], 32, 380, weight=800)
    for i, f in enumerate(t['f']):
        x = 50 + i * 305
        s += box(x, 555, 290, 118, TWO_BG, TWO_BG) + text(x + 145, 614, f, 25, 258, middle=True)
    s += box(50, 468, 900, 62, INK, INK, r=12) + text(500, 499, t['bar'], 22, 380, '#C9D1E2', 500, most=1, middle=True)
    for x, c, n in ((244, ONE, '1'), (714, TWO, '2')):
        s += f'<rect x="{x}" y="478" width="42" height="42" rx="9" fill="{c}"/>' + text(x + 21, 499, n, 24, fill='#FFFFFF', weight=800, middle=True)
    s += arrow(735, 345, 735, 455, TWO, True) + arrow(265, 388, 265, 455, ONE, True)
    return page(700, t['o'], s)


def signin(t):
    s = ''
    rows = ((110, SHEET, INK, '1'), (226, TWO_BG, TWO, '2'), (342, SHEET, INK, '3'), (458, ONE_BG, ONE, '!'), (700, OK_BG, OK, ''))
    for (y, bg, c, n), words in zip(rows, t['st']):
        s += box(80, y, 840, 90, bg, c) + badge(134, y + 45, n, c) + text(184, y + 45, words, 28, 710, anchor='start', most=2, middle=True)
    s += '<path d="M122 746l9 9l16 -19" stroke="#FFFFFF" stroke-width="5" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
    for y in (202, 318, 434):
        s += arrow(500, y, 500, y + 16)
    s += arrow(500, 552, 500, 572, TWO) + arrow(500, 670, 500, 690, TWO)
    s += box(170, 582, 660, 84, TWO, TWO, r=42) + text(500, 624, t['fw'], 28, 590, '#FFFFFF', 700, most=2, middle=True)
    return page(820, t['s'], s)


def bubble(x, y, w, h, color, bg, words, tail):
    return (box(x, y, w, h, bg, color, 3, 18) + f'<path d="M{tail - 14} {y + h - 2}L{tail} {y + h + 20}L{tail + 14} {y + h - 2}" fill="{bg}" stroke="{color}" stroke-width="3" stroke-linejoin="round"/>'
            f'<path d="M{tail - 12} {y + h - 3}H{tail + 12}" stroke="{bg}" stroke-width="5"/>' + text(x + w / 2, y + h / 2, words, 27, w - 44, middle=True))


def board(t):
    s = bubble(50, 104, 420, 104, ONE, ONE_BG, t['p1'], 130) + bubble(530, 104, 420, 104, TWO, TWO_BG, t['p2'], 870)
    s += badge(130, 268, '1', ONE, 34, 36) + text(180, 279, 'Claude', 28, anchor='start', weight=700)
    s += badge(870, 268, '2', TWO, 34, 36) + text(820, 279, 'Claude 2', 28, anchor='end', weight=700)
    cols = ((50, ONE, ONE_BG), (360, TWO, TWO_BG), (670, OK, OK_BG))
    for (x, c, bg), w in zip(cols, t['w']):
        s += box(x, 346, 280, 230, SHEET, c, 3) + text(x + 140, 392, w, 29, 250, c, 800, most=1)
        s += box(x + 60, 420, 160, 122, bg, c, 2, 8) + text(x + 140, 458, t['n'], 24, 140, most=1)
        for i, ww in enumerate((104, 72)):
            s += f'<path d="M{x + 140 - ww / 2:.0f} {486 + i * 22}h{ww}" stroke="{c}" stroke-width="5" stroke-linecap="round" opacity=".45"/>'
    s += f'<path d="M{734} {488}l12 13l24 -28" transform="translate(58 22)" stroke="{OK}" stroke-width="7" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
    s += arrow(130, 308, 130, 334, ONE) + arrow(332, 480, 350, 480) + arrow(642, 480, 660, 480)
    s += arrow(870, 308, 512, 336, TWO, True)
    s += box(50, 606, 900, 92, INK, INK) + text(500, 652, t['r'], 25, 830, '#FFFFFF', 500, most=2, middle=True)
    return page(724, t['b'], s)


os.makedirs(OUT, exist_ok=True)
for lang, t in TEXT.items():
    for name, draw in (('overview', overview), ('sign-in', signin), ('board', board)):
        with open(os.path.join(OUT, f'{name}.{lang}.svg'), 'w', encoding='utf-8', newline='\n') as f:
            f.write(draw(t))
print(len(TEXT) * 3, 'pictures')
