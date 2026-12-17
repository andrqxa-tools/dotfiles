import html
import sys

OUT = sys.argv[1]

# rows: (keys, description) | ("#", subheading) | ("!", note)
# keys: several alternatives separated by " | "; "␣" is the leader (Space)
S = []


def sec(title, color, rows, cls=""):
    S.append((title, color, rows, cls))


BASE = "#3b6ea5"
NAV = "#2f855a"
LSP = "#805ad5"
DBG = "#c05621"
GO = "#00838f"
RS = "#b7410e"
C = "#4a5568"
OB = "#8b1e3f"
CMD = "#2d3748"

sec("Основы", BASE, [
    ("!", "Leader = <b>Space</b> (обозначен ␣). ␣wK — все клавиши, ␣ch — встроенная шпаргалка NvChad. "
          "Обычные команды работают и в русской/украинской раскладке (langmap), ␣-комбинации — только в английской."),
    (";", "командная строка (вместо :)"),
    ("jk", "выйти в Normal (из Insert)"),
    ("Ctrl-s", "сохранить файл"),
    ("Ctrl-c", "скопировать весь файл в системный буфер"),
    ("Esc", "убрать подсветку поиска"),
    ("␣n | ␣rn", "номера строк / относительные"),
    ("␣/ | gcc | gc{motion}", "закомментировать строку / выделение"),
    ("␣fm", "форматировать файл (conform)"),
    ("␣th", "выбрать тему"),
    ("!", "Буфер обмена общий с системой (clipboard=unnamedplus): y / p работают с ОС."),
    ("#", "Буферы и окна"),
    ("Tab | Shift-Tab", "следующий / предыдущий буфер"),
    ("␣b | ␣x", "новый буфер / закрыть буфер"),
    ("Ctrl-h j k l", "в окно слева/вниз/вверх/вправо, и в панели tmux"),
    ("Ctrl-w s | Ctrl-w v", "разделить окно горизонтально / вертикально"),
    ("#", "Insert-режим"),
    ("Ctrl-b | Ctrl-e", "в начало / конец строки"),
    ("Ctrl-h j k l", "курсор влево/вниз/вверх/вправо"),
    ("Ctrl-s", "подпись функции (signature help)"),
])

sec("Файлы и поиск", NAV, [
    ("Ctrl-n | ␣e", "дерево файлов: открыть/закрыть / фокус"),
    ("␣ff | ␣fa", "найти файл / включая скрытые и .gitignore"),
    ("␣fw", "поиск текста по проекту (live grep)"),
    ("␣fz", "поиск в текущем буфере"),
    ("␣fb | ␣fo", "открытые буферы / недавние файлы"),
    ("␣fh | ␣ma", "справка / метки"),
    ("␣pt", "скрытые терминалы"),
    ("!", "В Telescope: Ctrl-n/p или стрелки — выбор, Enter — открыть, Ctrl-v/Ctrl-x — в сплите, "
          "Esc → Normal, <b>q</b> — закрыть."),
    ("#", "Дерево (nvim-tree)"),
    ("Enter | o", "открыть"),
    ("Ctrl-v | Ctrl-x | Ctrl-t", "открыть в вертикальном / горизонтальном сплите / вкладке"),
    ("Tab", "предпросмотр"),
    ("a", "создать файл (имя/ — каталог)"),
    ("r | d | D", "переименовать / удалить / в корзину"),
    ("x | c | p", "вырезать / копировать / вставить"),
    ("y | Y | gy", "скопировать имя / отн. путь / абс. путь"),
    ("H | I", "показать скрытые / игнорируемые git"),
    ("f | F", "фильтр по имени / сбросить"),
    ("- | BS | P", "на уровень вверх / свернуть каталог / к родителю"),
    ("E | W", "развернуть всё / свернуть всё"),
    ("[c ]c | [e ]e", "к изменению git / к диагностике"),
    ("R | g? | q", "обновить / справка / закрыть"),
])

sec("Терминал", NAV, [
    ("␣h | ␣v", "новый терминал снизу / справа"),
    ("Alt-h | Alt-v", "переключаемый терминал снизу / справа"),
    ("Alt-i", "плавающий терминал"),
    ("Ctrl-x", "выйти из режима терминала (в Normal)"),
])

sec("Git", NAV, [
    ("␣gd", "Diffview: изменения рабочего дерева (повтор — закрыть)"),
    ("␣gf", "история текущего файла"),
    ("␣gt | ␣cm", "git status / коммиты (Telescope)"),
    ("!", ":Gitsigns preview_hunk · blame_line · reset_hunk · stage_hunk — операции над hunk'ами."),
])

sec("Автодополнение", BASE, [
    ("Ctrl-Space", "вызвать меню"),
    ("Tab | Shift-Tab", "следующий / предыдущий пункт; прыжок по сниппету"),
    ("Ctrl-n | Ctrl-p", "следующий / предыдущий пункт"),
    ("Enter", "принять"),
    ("Ctrl-e", "закрыть меню"),
    ("Ctrl-d | Ctrl-f", "прокрутить документацию"),
])

sec("LSP — во всех языках", LSP, [
    ("gd | gD", "определение / объявление"),
    ("K", "документация под курсором (в Rust — с действиями)"),
    ("grr", "ссылки (references)"),
    ("gri", "реализации"),
    ("grt | ␣D", "определение типа"),
    ("grn | ␣ra", "переименовать символ"),
    ("gra | ␣ca", "code action (n и visual)"),
    ("gO", "символы документа"),
    ("Ctrl-] | Ctrl-t", "к определению через tagfunc / назад"),
    ("Ctrl-o | Ctrl-i", "назад / вперёд по прыжкам"),
    ("#", "Диагностика"),
    ("]d | [d", "следующая / предыдущая"),
    ("Ctrl-w d", "диагностика под курсором (float)"),
    ("␣ds", "все диагностики в loclist"),
    ("#", "Подсказки и прочее"),
    ("␣ih", "вкл/выкл inlay hints"),
    ("␣cl | grx", "выполнить codelens под курсором"),
    ("␣wa | ␣wr | ␣wl", "workspace: добавить / убрать / список каталогов"),
    ("an | in", "(visual) выделить родительский / дочерний узел синтаксиса"),
])

sec("Отладка (nvim-dap)", DBG, [
    ("␣db | ␣dB", "точка останова / снять все"),
    ("␣dc", "запустить / продолжить (выбор конфигурации)"),
    ("␣do | ␣di | ␣dO", "шаг через / внутрь / наружу"),
    ("␣dl", "повторить последнюю конфигурацию"),
    ("␣dt", "завершить сессию"),
    ("␣du", "панели dap-ui (открываются сами при старте)"),
    ("␣dr", "REPL / вывод программы"),
])

sec("Тесты (neotest)", DBG, [
    ("␣tt | ␣tf", "ближайший тест / весь файл"),
    ("␣td", "ближайший тест под отладчиком"),
    ("␣ts | ␣to", "панель тестов / вывод"),
    ("!", "Go — через gotestsum, Rust — через cargo (адаптер rustaceanvim)."),
])

sec("Go", GO, [
    ("!", "gopls + staticcheck, gofumpt. При сохранении: <b>goimports + gofumpt</b>. "
          "Inlay hints и codelens включаются сами (generate, test, tidy, gc_details)."),
    ("␣gsj | ␣gsy", "добавить json / yaml теги к struct"),
    ("␣gie", "вставить if err != nil"),
    ("␣dgt | ␣dgl", "отладить тест под курсором / последний"),
    ("␣tt ␣tf ␣td", "тесты через neotest"),
    ("#", "Команды gopher.nvim"),
    (":GoTagAdd json,xml | :GoTagRm | :GoTagClear", "теги struct"),
    (":GoImpl r Reader io.Reader", "сгенерировать методы интерфейса"),
    (":GoIfErr | :GoCmt", "if err / doc-комментарий"),
    (":GoTestAdd | :GoTestsAll | :GoTestsExp", "заготовки тестов (gotests)"),
    (":GoMod tidy | :GoGet pkg | :GoWork", "модули"),
    (":GoGenerate [%]", "go generate (проект / файл)"),
    (":GoJson", "JSON → Go struct"),
    ("#", "Отладка уже запущенного сервиса"),
    ("!", "В соседней панели: <code>dlv debug --headless --listen=127.0.0.1:38697 --accept-multiclient .</code>, "
          "затем ␣dc → «Attach to headless dlv»."),
])

sec("Rust", RS, [
    ("!", "rustaceanvim + rust-analyzer (из rustup), clippy при проверке, <b>rustfmt</b> при сохранении. "
          "Клавиши ниже — только в .rs-буферах."),
    ("␣rr | ␣rR", "runnables (cargo run …) / повторить"),
    ("␣rt | ␣rT", "testables (cargo test …) / повторить"),
    ("␣rd", "debuggables — запуск под codelldb / lldb-dap"),
    ("␣rb | ␣rc", "cargo build / cargo clippy в терминале"),
    ("␣re", "раскрыть макрос"),
    ("␣rx", "объяснить ошибку (rustc --explain)"),
    ("␣df", "диагностика так, как её показывает cargo"),
    ("␣rm | ␣rp", "открыть Cargo.toml / родительский модуль"),
    ("␣ca", "code action (сгруппированные)"),
    ("K", "hover с действиями"),
    ("␣tt ␣tf ␣td", "тесты через neotest; Space dc — отладка"),
    ("#", "Cargo.toml (crates.nvim)"),
    ("!", "Версии крейтов показываются справа, имена и features дополняются. "
          "K / ␣ca — информация и действия над крейтом."),
    (":Crates upgrade_all_crates", "обновить все зависимости"),
    (":Crates show_features_popup", "features крейта"),
    (":Crates open_documentation", "docs.rs"),
    ("#", "Команды"),
    (":RustLsp flyCheck | :RustLsp ssr", "запустить проверку / structural replace"),
    (":RustLsp renderDiagnostic | relatedDiagnostics", "диагностика"),
    (":RustAnalyzer restart", "перезапустить сервер"),
])

sec("C и ARM-ассемблер", C, [
    ("!", "clangd (--clang-tidy, --query-driver для кросс-gcc). Нужен <b>compile_commands.json</b>: "
          "<code>bear -- make</code>, в ядре — <code>scripts/clang-tools/gen_compile_commands.py</code>."),
    ("!", "Формат при сохранении <b>выключен</b> (upstream-код). Вручную — ␣fm (clang-format)."),
    ("#", "Отладка (␣dc → выбор)"),
    ("Launch a local binary (codelldb)", "локально через codelldb"),
    ("Launch a local binary", "локально через gdb (DAP, gdb ≥ 14)"),
    ("Attach to a remote target", "gdbserver --multi :2000 · vgdb :1234 · kgdb /dev/pts/N"),
    ("!", "<code>$GDB</code> — кросс-gdb (по умолчанию gdb-multiarch); <code>$SYSROOT</code> — библиотеки цели "
          "(buildroot output/staging). Экспортировать до запуска nvim."),
])

sec("Active Oberon (*.Mod)", OB, [
    ("!", "Сервер <code>ob lsp --live</code> (из <code>$A2_OB</code> или PATH): диагностика на лету, "
          "полная строка ошибки под курсором. Формат при сохранении <b>выключен</b>."),
    ("gh", "hover (повтор — закрыть)"),
    ("gd | Ctrl-Click", "определение"),
    ("gy | gi", "тип символа / реализации и переопределения"),
    ("gr", "ссылки по проекту (Telescope)"),
    ("g0 | gO", "outline: Telescope / боковая панель"),
    ("gS", "символ проекта по имени"),
    ("␣ra | ␣ca", "переименовать / code action"),
    ("␣df", "диагностика текущей строки"),
    ("␣rr | ␣rb", "ob run % / ob build в $TMPDIR"),
    ("␣rt | ␣rT", "все {TEST} модуля / тест под курсором → quickfix"),
    ("␣dc", "отладка: «Run this module» (процедура Do), ob dap"),
    ("za zc zR zM", "складки от сервера (процедуры, IMPORT, комментарии)"),
    (":ObFoldImports | :ObFoldComments", "свернуть IMPORT / комментарии"),
    (":ObRestart", "перезапустить ob после обновления SDK"),
    ("!", "Красный фон — SYSTEM/UNSAFE-код, бирюзовый — ASSERT, серый — #IF/#END."),
])

sec("Команды и обслуживание", CMD, [
    (":Lazy | :Lazy sync", "плагины / обновить"),
    (":Mason | :MasonInstallAll", "инструменты / доставить недостающие"),
    (":TSUpdate | :TSInstall lang", "парсеры tree-sitter"),
    (":checkhealth vim.lsp", "какие серверы подключены"),
    (":lsp restart", "перезапустить LSP-клиенты"),
    (":Outline", "панель символов (любой язык)"),
    (":DiffviewOpen | :DiffviewClose", "diff рабочего дерева"),
    (":WhichKey | :NvCheatsheet", "все клавиши"),
    ("#", "Установка / обновление окружения"),
    ("!", "<code>~/dotfiles/install.sh</code> (Linux, WSL, Termux) · <code>install.ps1</code> (Windows). "
          "Пропуск шагов: <code>--skip a2,fonts</code>."),
    ("!", "Конфиг: <code>~/.config/nvim</code> → <code>Editors/NeoVim/NvChad</code>; "
          "правки в репозитории действуют сразу."),
])


def fix_notes(t):
    return t.replace("<b>␣", '<b><b class="ldr">Spc</b>').replace("␣", '<b class="ldr">Spc</b>')


def render_keys(k):
    parts = [p.strip() for p in k.split(" | ")]
    out = []
    for p in parts:
        cls = "cmd" if p.startswith(":") else "k"
        txt = html.escape(p)
        if cls == "k":
            # the leader as a visible key cap of its own, not a lookalike of "_"
            txt = " ".join(
                (f'<b class="ldr">Spc</b>{w[1:]}' if w.startswith("␣") else w) for w in txt.split(" ")
            )
        out.append(f'<span class="{cls}">{txt}</span>')
    return '<span class="or">/</span>'.join(out)


blocks = []
for title, color, rows, cls in S:
    body = []
    for a, b in rows:
        if a == "#":
            body.append(f'<tr class="sub"><td colspan="2">{fix_notes(html.escape(b))}</td></tr>')
        elif a == "!":
            body.append(f'<tr class="note"><td colspan="2">{fix_notes(b)}</td></tr>')
        else:
            body.append(f"<tr><td class='keys'>{render_keys(a)}</td><td>{html.escape(b)}</td></tr>")
    blocks.append(
        f'<section style="--c:{color}" class="{cls}"><h2>{html.escape(title)}</h2>'
        f'<table>{"".join(body)}</table></section>'
    )

page = f"""<!DOCTYPE html>
<html lang="ru"><head><meta charset="utf-8">
<title>Neovim — шпаргалка</title>
<style>
@page {{ size: A4 landscape; margin: 8mm; }}
* {{ box-sizing: border-box; }}
body {{ font-family: "Segoe UI", "DejaVu Sans", Arial, sans-serif; font-size: 7.4pt; color: #1a202c;
       margin: 0; -webkit-print-color-adjust: exact; print-color-adjust: exact; }}
header {{ display: flex; align-items: baseline; gap: 10px; border-bottom: 2px solid #1a202c;
         padding-bottom: 3px; margin-bottom: 5px; }}
header h1 {{ font-size: 14pt; margin: 0; }}
header .meta {{ color: #4a5568; font-size: 7.5pt; }}
.cols {{ column-count: 4; column-gap: 7px; }}
section {{ break-inside: avoid; border: 1px solid #e2e8f0; border-top: 3px solid var(--c);
          border-radius: 3px; margin: 0 0 6px; padding: 0 0 2px; }}
h2 {{ font-size: 8.6pt; margin: 0; padding: 2px 5px; color: var(--c); background: #f7fafc; }}
table {{ width: 100%; border-collapse: collapse; }}
td {{ padding: 1.3px 4px; vertical-align: top; line-height: 1.25; }}
tr:nth-child(even):not(.sub):not(.note) td {{ background: #f9fafb; }}
td.keys {{ white-space: normal; width: 42%; }}
.k, .cmd {{ font-family: "JetBrains Mono", "Cascadia Mono", Consolas, monospace; font-size: 6.9pt;
           border: 1px solid #cbd5e0; border-bottom-width: 1.5px; border-radius: 3px; padding: 0 2.5px;
           background: #fff; white-space: nowrap; display: inline-block; margin: 0.5px 0; }}
.cmd {{ border-color: transparent; background: #edf2f7; color: #2d3748; white-space: normal; }}
.ldr {{ font-weight: 700; color: #fff; background: #4a5568; border-radius: 2px; padding: 0 2px;
        margin-right: 2px; font-size: 6.2pt; font-family: "JetBrains Mono", Consolas, monospace; }}
.or {{ color: #a0aec0; margin: 0 2px; }}
tr.sub td {{ font-weight: 600; color: var(--c); padding-top: 3px; border-bottom: 1px solid #e2e8f0; }}
tr.note td {{ color: #4a5568; font-size: 6.9pt; background: #fffbea; border-left: 2px solid #ecc94b; }}
code {{ font-family: "JetBrains Mono", Consolas, monospace; font-size: 6.6pt; background: #edf2f7;
        padding: 0 2px; border-radius: 2px; }}
</style></head><body>
<header><h1>Neovim — шпаргалка</h1>
<span class="meta">NvChad 2.5 · dotfiles/Editors/NeoVim/NvChad · Go · Rust · C / ARM asm · Active Oberon ·
<b class="ldr">Spc</b> = Space (leader)</span></header>
<div class="cols">{"".join(blocks)}</div>
</body></html>"""

open(OUT, "w", encoding="utf-8").write(page)
print("wrote", OUT)
