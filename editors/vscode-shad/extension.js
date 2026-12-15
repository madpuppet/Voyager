// Colours .shad files with editor decorations, so it looks the same in every theme: each field name in the colour of
// its indent level (repeating after the last colour), and its data, numbers, strings and comments in their own.
// The lines are read the way engine/core/shad.vc reads them.
const vscode = require('vscode');

const NUMBER = /^[-+]?(?:0[xX][0-9a-fA-F]+|(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][-+]?\d+)?)$/;

// The ranges of one line, as [kind, start, end] with kind 'field', 'data', 'number', 'string' or 'comment'.
// Field and value tokens end at the separator, at # or at the line's end, outside quotes; \ escapes the next character.
function scanLine(text, start, out)
{
    let at = start;
    const n = text.length;
    let stop = ':';
    let kind = 'field';
    while (at < n)
    {
        while (at < n && (text[at] === ' ' || text[at] === '\t')) { at++; }
        if (at >= n) { break; }
        if (text[at] === '#') { out.push(['comment', at, n]); return; }
        // One token: plain runs and quoted runs, up to the separator or a comment.
        let runStart = -1, runEnd = -1;           // the plain text, without the spaces around it
        const plain = [];
        while (at < n)
        {
            const c = text[at];
            if (c === stop || c === '#') { break; }
            if (c === '"')
            {
                if (runStart >= 0) { plain.push([runStart, runEnd]); runStart = -1; }
                const q = at++;
                while (at < n && text[at] !== '"') { at += text[at] === '\\' ? 2 : 1; }
                at = Math.min(at + 1, n);
                out.push(['string', q, at]);
                continue;
            }
            if (c !== ' ' && c !== '\t') { if (runStart < 0) { runStart = at; } runEnd = at + (c === '\\' ? 2 : 1); }
            at += c === '\\' ? 2 : 1;
        }
        if (runStart >= 0) { plain.push([runStart, Math.min(runEnd, n)]); }
        for (const [s, e] of plain)
        {
            let k = kind;
            if (k === 'data' && plain.length === 1 && NUMBER.test(text.slice(s, e))) { k = 'number'; }
            out.push([k, s, e]);
        }
        if (at < n && text[at] === stop) { at++; }
        stop = ',';
        kind = 'data';
    }
}

// Each field's level is how many fields it sits under: the indents of the open parents are kept on a stack.
function scanDocument(document)
{
    const ranges = [];                             // [line, kind or level, start, end]
    const stack = [];
    const line = [];
    for (let i = 0; i < document.lineCount; i++)
    {
        const text = document.lineAt(i).text;
        let indent = 0;
        while (indent < text.length && (text[indent] === ' ' || text[indent] === '\t')) { indent++; }
        if (indent >= text.length) { continue; }
        line.length = 0;
        scanLine(text, indent, line);
        let level = -1;
        if (line.length > 0 && line[0][0] === 'field')
        {
            while (stack.length > 0 && stack[stack.length - 1] > indent) { stack.pop(); }
            if (stack.length === 0 || stack[stack.length - 1] < indent) { stack.push(indent); }
            level = stack.length - 1;
        }
        for (const [kind, s, e] of line) { ranges.push([i, kind === 'field' ? level : kind, s, e]); }
    }
    return ranges;
}

let types = null;                                  // { fields: [], data, number, string, comment }

function makeTypes()
{
    disposeTypes();
    const config = vscode.workspace.getConfiguration('shad');
    const kind = vscode.window.activeColorTheme.kind;
    const light = kind === vscode.ColorThemeKind.Light || kind === vscode.ColorThemeKind.HighContrastLight;
    const inspect = config.inspect(light ? 'colors.light' : 'colors.dark');
    const colors = Object.assign({}, inspect.defaultValue, config.get(light ? 'colors.light' : 'colors.dark'));
    const fields = Array.isArray(colors.fields) && colors.fields.length > 0 ? colors.fields : inspect.defaultValue.fields;
    const make = (color, extra) => vscode.window.createTextEditorDecorationType(Object.assign({ color }, extra));
    types = {
        fields: fields.map(c => make(c)),
        data: make(colors.data),
        number: make(colors.number),
        string: make(colors.string),
        comment: make(colors.comment, config.get('italicComments') ? { fontStyle: 'italic' } : {}),
    };
}

function disposeTypes()
{
    if (!types) { return; }
    types.fields.forEach(t => t.dispose());
    ['data', 'number', 'string', 'comment'].forEach(k => types[k].dispose());
    types = null;
}

function decorate(editor)
{
    if (!editor || editor.document.languageId !== 'shad') { return; }
    if (!types) { makeTypes(); }
    const fields = types.fields.map(() => []);
    const other = { data: [], number: [], string: [], comment: [] };
    for (const [line, kind, s, e] of scanDocument(editor.document))
    {
        const range = new vscode.Range(line, s, line, e);
        if (typeof kind === 'number') { fields[Math.max(kind, 0) % fields.length].push(range); }
        else { other[kind].push(range); }
    }
    types.fields.forEach((t, i) => editor.setDecorations(t, fields[i]));
    for (const k of Object.keys(other)) { editor.setDecorations(types[k], other[k]); }
}

function decorateAll() { vscode.window.visibleTextEditors.forEach(decorate); }

function activate(context)
{
    let timer = null;
    const later = () => { clearTimeout(timer); timer = setTimeout(decorateAll, 30); };
    context.subscriptions.push(
        vscode.window.onDidChangeVisibleTextEditors(decorateAll),
        vscode.workspace.onDidChangeTextDocument(e => { if (e.document.languageId === 'shad') { later(); } }),
        vscode.workspace.onDidOpenTextDocument(later),
        vscode.window.onDidChangeActiveColorTheme(() => { makeTypes(); decorateAll(); }),
        vscode.workspace.onDidChangeConfiguration(e => { if (e.affectsConfiguration('shad')) { makeTypes(); decorateAll(); } }),
        { dispose: () => { clearTimeout(timer); disposeTypes(); } });
    decorateAll();
}

module.exports = { activate, deactivate: disposeTypes };
