# Superpowers in questo repository

- Origine: https://github.com/obra/superpowers, versione 7.1.0, commit `522986dabe61efd8bee711a6ffe30df679cf6195`. Licenza MIT, testo in `LICENSE`.
- `.claude/skills/` è la cartella `skills/` originale, senza modifiche: non si corregge qui, si aggiorna.
- Si usa la copia e non il plugin perché le sessioni nel cloud non installano i plugin elencati in un repository.
- L'aggancio di avvio originale (`hooks/session-start`) non c'è: stampa soltanto la skill `using-superpowers`, e nei thread di un progetto
  non partirebbe. Fa lo stesso lavoro la sezione «Superpowers» di `CLAUDE.md`, letta in ogni sessione. Qui niente parte da solo.
- Script letti il 22/12/2026: lavorano nel repository (`.superpowers/`, ignorata da git) e in `/tmp`, senza usare la rete. L'eccezione è la pagina di
  `brainstorming`, un server locale che nel browser carica un logo da primeradiant.com: `SUPERPOWERS_DISABLE_TELEMETRY=1` lo toglie.

## Aggiornare
Dalla radice del repository, con la versione voluta al posto di `v7.1.0`:

```bash
git clone --depth 1 --branch v7.1.0 https://github.com/obra/superpowers.git /tmp/superpowers
diff -r /tmp/superpowers/skills .claude/skills   # che cosa cambia: leggere soprattutto gli script
cp -a /tmp/superpowers/skills/. .claude/skills/
cp /tmp/superpowers/LICENSE .claude/superpowers/LICENSE
```

Le skill che la versione nuova non ha più si cancellano a mano. Poi si scrivono qui versione e commit.
