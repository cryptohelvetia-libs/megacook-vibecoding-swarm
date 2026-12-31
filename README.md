# megacook-vibecoding-swarm

Orchestra più agenti in parallelo sullo stesso compito: sceglie gli angoli che servono, scrive un brief per ciascuno in una copia isolata, unisce solo ciò che ha girato e annota le lezioni per la volta dopo. Non crea commit né branch.

Fa parte della [Prompt Library di CH Labs](https://www.cryptohelvetia.com/ch-labs/prompt-library), dove la pagina di riferimento è [Megacook vibecoding swarm](https://www.cryptohelvetia.com/ch-labs/prompt-library/skills/megacook-vibecoding-swarm). Il repo contiene una copia della skill, rigenerata a ogni aggiornamento della libreria.

## Installare

In Claude Code aggiungi una volta il marketplace e installa il plugin.

```
/plugin marketplace add cryptohelvetia-libs/ch-libs
/plugin install megacook-vibecoding-swarm@ch-libs
```

Da shell i comandi sono `claude plugin marketplace add cryptohelvetia-libs/ch-libs` e `claude plugin install megacook-vibecoding-swarm@ch-libs`. Nell'app desktop premi + accanto al campo del prompt, apri Plugins, aggiungi il marketplace `cryptohelvetia-libs/ch-libs` con Add marketplace e poi il plugin con Add plugin.

Con altri agenti copia la cartella `skills/megacook-vibecoding-swarm` tra le skill dell'agente, per esempio in `~/.codex/skills/megacook-vibecoding-swarm`.

## Requisiti

Servono bash e git, in un repository con almeno un commit.

## Licenza

MIT, testo completo in [LICENSE](LICENSE).
