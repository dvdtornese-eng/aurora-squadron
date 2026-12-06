<?php
/**
 * Classifica di Aurora Squadron, legata agli account del portale.
 * Viene eseguita da gate.php solo dopo l'accesso (le funzioni del nucleo sono già caricate).
 *
 *   GET  /apps/aurora-squadron/classifica.php         → { ok, io: {id, nome}, mio: record|null, righe: [primi 10] }
 *   POST /apps/aurora-squadron/classifica.php (JSON)  → registra un volo; il record personale si aggiorna solo se migliora
 *        corpo: { punti, dist, lvl, pilota, combo, gun }   intestazione: X-CSRF-Token
 *
 * I dati stanno nello stesso database SQLite del portale (tabella aurora_punteggi, una riga per persona),
 * quindi finiscono nei backup automatici e nel backup ZIP del gestionale.
 */
declare(strict_types=1);
require_once TORNIL_PRIVATO . '/db.php';
require_once TORNIL_PRIVATO . '/traguardi.php';

$u = utente_corrente();
$pubblica = defined('TORNIL_APP_PUBBLICA');
// dal link pubblico la classifica si legge soltanto; per salvare un record serve un account del portale
if ($u === null && !$pubblica) rispondi_json(['ok' => false, 'errore' => 'Accesso richiesto.'], 401);

db()->exec(<<<'SQL'
    CREATE TABLE IF NOT EXISTS aurora_punteggi (
        utente_id INTEGER PRIMARY KEY REFERENCES utenti(id) ON DELETE CASCADE,
        best      INTEGER NOT NULL DEFAULT 0,
        dist      INTEGER NOT NULL DEFAULT 0,
        max_dist  INTEGER NOT NULL DEFAULT 0,
        lvl       INTEGER NOT NULL DEFAULT 1,
        pilota    TEXT    NOT NULL DEFAULT '',
        combo     INTEGER NOT NULL DEFAULT 0,
        gun       INTEGER NOT NULL DEFAULT 1,
        voli      INTEGER NOT NULL DEFAULT 0,
        aggiornato TEXT   NOT NULL DEFAULT (datetime('now'))
    )
SQL);

$metodo = $_SERVER['REQUEST_METHOD'] ?? 'GET';

if ($metodo === 'POST') {
    if ($u === null) rispondi_json(['ok' => false, 'errore' => 'Per entrare in classifica serve un account di tornil.'], 401);
    if (!origine_valida() || !csrf_valido($_SERVER['HTTP_X_CSRF_TOKEN'] ?? null)) {
        rispondi_json(['ok' => false, 'errore' => 'Sessione scaduta: ricarica la pagina.'], 419);
    }
    $d = leggi_json();
    // valori interi, con limiti ragionevoli contro richieste costruite a mano
    $punti = max(0, min(99_999_999, (int) ($d['punti'] ?? 0)));
    $dist  = max(0, min(9_999_999, (int) ($d['dist'] ?? 0)));
    $lvl   = max(1, min(11, (int) ($d['lvl'] ?? 1)));
    $combo = max(0, min(9_999, (int) ($d['combo'] ?? 0)));
    $gun   = max(1, min(9, (int) ($d['gun'] ?? 1)));
    $pilota = preg_replace('/[^a-z0-9_-]/i', '', (string) ($d['pilota'] ?? ''));
    $pilota = substr($pilota, 0, 24);

    $mio = db_uno('SELECT * FROM aurora_punteggi WHERE utente_id = ?', [$u['id']]);
    $migliore = $mio === null || $punti > (int) $mio['best'];
    if ($mio === null) {
        db_esegui('INSERT INTO aurora_punteggi (utente_id, best, dist, max_dist, lvl, pilota, combo, gun, voli) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1)',
            [$u['id'], $punti, $dist, $dist, $lvl, $pilota, $combo, $gun]);
    } else {
        db_esegui('UPDATE aurora_punteggi SET best = ?, dist = ?, max_dist = ?, lvl = ?, pilota = ?, combo = ?, gun = ?, voli = voli + 1, aggiornato = datetime(\'now\') WHERE utente_id = ?', [
            $migliore ? $punti : (int) $mio['best'],
            $migliore ? $dist : (int) $mio['dist'],
            max((int) $mio['max_dist'], $dist),
            max((int) $mio['lvl'], $lvl),
            $migliore ? $pilota : (string) $mio['pilota'],
            max((int) $mio['combo'], $combo),
            $migliore ? $gun : (int) $mio['gun'],
            $u['id'],
        ]);
    }
    if ($migliore) assegna_xp((int) $u['id'], 'aurora', oggi_locale()); // traguardi: XP per il record (una volta al giorno)
    // I trofei Aurora vengono valutati sul record persistente lato server a ogni volo registrato.
    controlla_trofei((int) $u['id']);
}

$righe = db_tutti('SELECT p.*, u.nome, u.username FROM aurora_punteggi p JOIN utenti u ON u.id = p.utente_id WHERE u.attivo = 1 ORDER BY p.best DESC, p.max_dist DESC LIMIT 10');
$mio = $u ? db_uno('SELECT * FROM aurora_punteggi WHERE utente_id = ?', [$u['id']]) : null;
$riga = static fn(array $r): array => [
    'id' => (int) $r['utente_id'], 'nome' => (string) ($r['nome'] ?? ''), 'best' => (int) $r['best'], 'dist' => (int) $r['dist'],
    'maxDist' => (int) $r['max_dist'], 'lvl' => (int) $r['lvl'], 'pilot' => (string) $r['pilota'], 'combo' => (int) $r['combo'], 'runs' => (int) $r['voli'],
];
rispondi_json([
    'ok' => true,
    'io' => $u ? ['id' => (int) $u['id'], 'nome' => (string) $u['nome']] : null,
    'pubblica' => $pubblica,
    'migliore' => $metodo === 'POST' ? $migliore : null,
    'mio' => $mio ? $riga($mio) : null,
    'trofei' => $u ? elenco_trofei((int) $u['id'], true) : [],
    'righe' => array_map($riga, $righe),
]);
