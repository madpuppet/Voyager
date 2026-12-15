# Shad for Visual Studio Code

Highlighting for Voyager's `.shad` files (the format `engine/core/shad.vc` reads):

- each field name in the colour of its indent level, a different colour for each level, repeating after the sixth
- field data in its own colour, with numbers, "quoted strings" and `#` comments each in theirs

The level is how many fields a line sits under, so tab- and space-indented files colour the same. The colours are
drawn by the extension rather than the theme, so they look the same in every theme, with one set for dark themes and
one for light. Change them in Settings under **Shad** (`shad.colors.dark`, `shad.colors.light`, `shad.italicComments`).
`Ctrl+/` toggles `#` comments, and blocks fold by indent.

## Installing or changing it

After changing anything here, run this and reload VS Code (**Developer: Reload Window**):

```
editors\vscode-shad\install.ps1
```

It packs the folder into `build\shad-<version>.vsix` and installs that with the `code` command. It doesn't need Node.
`-PackOnly` makes the `.vsix` without installing it.

| File | Role |
| --- | --- |
| `extension.js` | Reads each line like `shad.vc` and colours it with editor decorations |
| `syntaxes/shad.tmLanguage.json` | A plain TextMate grammar under it, for the moment before the extension starts |
| `language-configuration.json` | `#` comments, quote pairs, indenting after `field:` and folding by indent |
