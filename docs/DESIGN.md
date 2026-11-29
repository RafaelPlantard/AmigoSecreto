# Design

Merged from three independent proposals (Codex GPT-6.2 Astra, Kimi K3.1 Pro, GLM 5.3) on 2026-11-28.

## Idea
One host holds the phone and reveals, one tap at a time, whose turn comes next in the gift exchange. Two viewing distances: the host's thumb reaches the button, and the family reads the name from across the table. The memorable surface, a paper gift tag with a gold eyelet, is reserved for the reveal.

## Revision 2 (2026-11-28): Apple-like light mode
Owner feedback: light mode looked "nothing like Apple apps"; dark mode, the draw animation and the reveal were liked. Second round with Fable 5.2, Codex GPT-6.2 Astra and Sol, Kimi K3.1 Pro and DeepSeek V4.1 Flash; all five converged on the same fix, applied from Fable's spec:
- Light mode uses system colors: `systemGroupedBackground`, `secondarySystemGroupedBackground`, `label`, `secondaryLabel`, `separator`. Dark mode keeps the warm custom palette below.
- One tint, brandRed #C62B3A (light). Pine and gold only for small accents (status, numerals, dots), never headings.
- Default SF Pro everywhere; rounded only for the revealed name, turn label, order numerals and initials.
- Inset-grouped lists, no strokes on cards, one soft shadow only on the gift tag.
- System buttons: `.glassProminent` / `.glass` on iOS 26+, `.borderedProminent` / `.bordered` before. No glass panel behind glass buttons.

## Original tokens (dark mode still uses these)
| Token | Light | Dark | Role |
|---|---|---|---|
| brandRed | #A52D3A | #FF9AA1 | Primary button, ribbon |
| pine | #215843 | #98D9B6 | Headings, progress, success |
| gold | #815810 | #FFD277 | Positions, eyelet, rings |
| cream | #FFF7EB | #211B1B | Background |
| card | #FFFFFF | #302625 | Rows, tag, label on brandRed |
| ink | #352521 | #FFF4E4 | Names and body |
| inkSoft | #6B5D50 | #D8CCC0 | Metadata |

Text pairs are at least 4.5:1. SF Pro Rounded for names, titles and buttons. Revealed name is 48 bold relative to `.largeTitle` and wraps, never truncates. Margins 20 pt, primary buttons 56 pt, targets at least 44 pt. Liquid Glass (`glassEffect`) only on the floating action bar on iOS 26+, `.regularMaterial` before, opaque card with Reduce Transparency.

## Screens
1. **Groups**: emoji tile, name, status ("3 de 8 sorteados", "Ordem pronta"), swipe delete with confirmation, empty state "Vamos sortear?".
2. **Group detail**: pinned entry field that keeps focus (Return adds), multi-line paste adds one name per line, duplicate warning, avatar circles with stable colors. Roster locks once a draw starts (restart unlocks). CTA: Iniciar / Continuar sorteio / Ver ordem.
3. **Live draw**: progress dots, gift tag stage ("Quem começa?"), floating "Sortear próximo" bar, numbered order below, Undo and Restart (confirmation, keeps participants). Screen stays awake.
4. **Finished**: "Tudo pronto para a troca!", confetti once, Share order (plain text), Undo still available.

## Reveal
Persist the pick before animating. 0 to 1.2 s roulette over remaining names (90 ms easing to 220 ms), light impact at start; land with spring (scale 0.88 to 1, response 0.42, damping 0.68), gold ring expands once, success haptic. VoiceOver hears only "Vez 3 de 8: Ana". Reduce Motion: 150 ms crossfade, no roulette, no confetti. Final draw: 48 red/pine/gold Canvas flecks for 1.8 s, never looped. No sound.

## Icon (revision 2: teal gift wearing a Santa hat, picked by the owner from 4 Codex-generated options)
Cranberry square, oversized cream gift tag tilted 12 degrees with a clipped corner and eyelet, thick gold ribbon through it, one pine stripe across the lower third.

## Pitfalls we avoid
Implying private pairings (copy always says "ordem da troca"), clipped names, double draws (button locked during reveal), rushing the family (result stays until the next tap), losing the order (saved on every draw, restart confirmed).
