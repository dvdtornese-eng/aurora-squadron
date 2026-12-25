<?php
/**
 * Secondo giocatore: il punto d'incontro fra i due telefoni. Chi gioca apre una stanza con un codice di quattro caratteri,
 * l'amico ci lascia la sua richiesta di collegamento, il primo risponde; poi i due si parlano da soli (WebRTC).
 * Di qui passa solo quello scambio: non il gioco, non la levetta. Gira dentro il sito che ospita il gioco, dietro il suo
 * accesso, e le stanze durano dieci minuti dall'ultimo uso (chi ospita le tiene vive finché la partita in due dura). Protocollo in docs/DUE_GIOCATORI.md.
 */
declare(strict_types=1);

const DURATA_STANZA = 600;
const STANZE_MASSIME = 50;
const LETTERE_CODICE = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // senza 0 O 1 I, che a voce si confondono

function esci(int $stato, array $dati): never
{
    http_response_code($stato);
    echo json_encode($dati);
    exit;
}

// La sessione non serve più: tenerla aperta metterebbe in fila le altre richieste della stessa persona.
if (session_status() === PHP_SESSION_ACTIVE) session_write_close();
header('Content-Type: application/json; charset=utf-8');

// L'intestazione propria la può mandare solo una pagina di questo sito.
if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST' || ($_SERVER['HTTP_X_AURORA_DUE'] ?? '') !== '1') esci(400, ['errore' => 'richiesta']);
$grezzo = (string) file_get_contents('php://input', false, null, 0, 20001);
$chiesta = strlen($grezzo) <= 20000 ? json_decode($grezzo, true) : null;
if (!is_array($chiesta)) esci(400, ['errore' => 'richiesta']);
$azione = $chiesta['do'] ?? '';
// Dal link pubblico si entra soltanto nella stanza di un altro, col suo codice: aprirla e rispondere restano a chi ha l'accesso.
if (defined('TORNIL_APP_PUBBLICA') && $azione !== 'offer' && $azione !== 'read') esci(403, ['errore' => 'accesso']);
$cartella = cartella_dati('aurora-due');

if ($azione === 'open') {
    $aperte = 0;
    foreach (glob($cartella . '/*.json') ?: [] as $vecchia) {
        if (time() - (int) @filemtime($vecchia) > DURATA_STANZA) @unlink($vecchia);
        else $aperte++;
    }
    if ($aperte >= STANZE_MASSIME) esci(429, ['errore' => 'troppe stanze']);
    // Chi ospitava riprende il suo codice se la stanza nel frattempo è scaduta: il telefono dell'amico non deve riscriverlo.
    $voluto = $chiesta['code'] ?? null;
    if (is_string($voluto) && preg_match('/^[A-HJ-NP-Z2-9]{4}$/', $voluto) === 1 && !is_file("$cartella/$voluto.json")) {
        $f = @fopen("$cartella/$voluto.json", 'x');
        if ($f !== false) {
            fwrite($f, '{"offer":null,"answer":null}');
            fclose($f);
            esci(200, ['code' => $voluto]);
        }
    }
    for ($prova = 0; $prova < 5; $prova++) {
        $codice = '';
        for ($i = 0; $i < 4; $i++) $codice .= LETTERE_CODICE[random_int(0, strlen(LETTERE_CODICE) - 1)];
        $f = @fopen("$cartella/$codice.json", 'x');
        if ($f === false) continue;
        fwrite($f, '{"offer":null,"answer":null}');
        fclose($f);
        esci(200, ['code' => $codice]);
    }
    esci(500, ['errore' => 'stanza']);
}

$codice = $chiesta['code'] ?? '';
if (!is_string($codice) || preg_match('/^[A-Z2-9]{4}$/', $codice) !== 1) esci(404, ['errore' => 'codice']);
$file = "$cartella/$codice.json";
clearstatcache();
if (!is_file($file) || time() - (int) filemtime($file) > DURATA_STANZA) esci(404, ['errore' => 'codice']);
if ($azione === 'close') { // la partita in due è finita: il codice non vale più
    @unlink($file);
    esci(200, ['closed' => true]);
}
$f = fopen($file, 'r+');
if ($f === false || !flock($f, LOCK_EX)) esci(500, ['errore' => 'stanza']);
$stanza = json_decode((string) stream_get_contents($f), true);
if (!is_array($stanza)) $stanza = ['offer' => null, 'answer' => null];

if ($azione === 'offer' || $azione === 'answer') {
    $id = $chiesta['id'] ?? null;
    $sdp = $chiesta['sdp'] ?? null;
    if (!is_string($id) || !is_string($sdp) || strlen($id) > 40 || strlen($sdp) > 16000) esci(400, ['errore' => 'richiesta']);
    $stanza[$azione] = ['id' => $id, 'sdp' => $sdp];
    if ($azione === 'offer') $stanza['answer'] = null; // una richiesta nuova: la risposta di prima non vale più
    ftruncate($f, 0);
    rewind($f);
    fwrite($f, (string) json_encode($stanza));
} elseif ($azione === 'read') {
    touch($file); // chi aspetta tiene aperta la stanza
} else {
    esci(400, ['errore' => 'richiesta']);
}
flock($f, LOCK_UN);
fclose($f);
esci(200, $stanza);
