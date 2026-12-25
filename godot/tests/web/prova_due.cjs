// Il secondo giocatore nel browser: due pagine, un punto d'incontro finto (quello vero è in tornil, incontro.php).
// Chi gioca apre la stanza, l'altro scrive il codice; poi arrivano la strada del dito (quanta ne fa, non di più) e i tasti.
//   node godot/tests/web/prova_due.cjs <cartella esportata> [cartella delle foto]
'use strict';
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium } = require('playwright');

const cartella = process.argv[2];
const foto = process.argv[3];
const TIPI = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.css': 'text/css', '.wasm': 'application/wasm' };
const stanze = {};

const server = http.createServer((richiesta, risposta) => {
	const via = richiesta.url.split('?')[0];
	if (via === '/gioco/incontro.php') {
		let corpo = '';
		richiesta.on('data', (d) => { corpo += d; });
		return richiesta.on('end', () => {
			const q = JSON.parse(corpo);
			// Come incontro.php: chi ospitava può riavere il suo codice, e «close» lo butta.
			if (q.do === 'open') stanze.PR42 = { offer: null, answer: null };
			if (q.do === 'close') { delete stanze[q.code]; return risposta.end('{"closed":true}'); }
			const stanza = stanze[q.do === 'open' ? 'PR42' : q.code];
			if (!stanza) { risposta.writeHead(404); return risposta.end('{"errore":"codice"}'); }
			if (q.do === 'offer') Object.assign(stanza, { offer: { id: q.id, sdp: q.sdp }, answer: null });
			if (q.do === 'answer') stanza.answer = { id: q.id, sdp: q.sdp };
			risposta.end(JSON.stringify(q.do === 'open' ? { code: 'PR42' } : stanza));
		});
	}
	let file = path.join(cartella, path.normalize(decodeURIComponent(via.replace(/^\/gioco/, ''))));
	if (file.endsWith(path.sep)) file += 'index.html';
	fs.readFile(file, (errore, dati) => {
		if (errore) { risposta.writeHead(404); return risposta.end(); }
		risposta.writeHead(200, { 'Content-Type': TIPI[path.extname(file)] || 'application/octet-stream' });
		risposta.end(dati);
	});
});

server.listen(0, async () => {
	const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
	const difetti = [];
	const controlla = (cosa, vale) => { if (vale) console.log('ok     ', cosa); else difetti.push(cosa); };
	const sito = `http://localhost:${server.address().port}/gioco/`;
	const telefono = () => browser.newContext({ viewport: { width: 390, height: 780 }, hasTouch: true, isMobile: true });
	const chi = await (await telefono()).newPage();
	const contesto = await telefono();
	const amico = await contesto.newPage();
	for (const p of [chi, amico]) p.on('pageerror', (e) => difetti.push(e.message));
	await chi.goto(sito);
	await chi.waitForFunction(() => !document.getElementById('loading'), null, { timeout: 120000 });
	// L'invito si fa dai menu del gioco, senza toccare niente di HTML: menu, TWO PLAYERS, INVITE, GET A CODE.
	const premi = async (tasto) => {
		await chi.keyboard.down(tasto);
		await chi.waitForTimeout(120);
		await chi.keyboard.up(tasto);
		await chi.waitForTimeout(900);
	};
	await chi.waitForFunction(() => window.auroraDue.can(), null, { timeout: 30000 }).catch(() => {});
	controlla('si può invitare', await chi.evaluate(() => window.auroraDue.can()));
	await chi.waitForTimeout(1500);
	await premi('Enter');
	await chi.waitForTimeout(1500);
	controlla('nel menu niente pulsanti HTML sopra al gioco', !await chi.isVisible('#due-chip'));
	for (const tasto of ['ArrowDown', 'ArrowDown', 'Enter', 'ArrowDown', 'Enter', 'Enter']) await premi(tasto);
	await chi.waitForFunction(() => window.auroraDue.state() === 'PR42|waiting', null, { timeout: 15000 }).catch(() => {});
	controlla('INVITE nei menu del gioco dà il codice', await chi.evaluate(() => window.auroraDue.state()) === 'PR42|waiting' && !await chi.isVisible('#due-card'));
	if (foto) await chi.screenshot({ path: path.join(foto, 'codice.jpg') });
	await amico.goto(sito + 'joy.html');
	await amico.fill('#code', 'zzzz');
	await amico.click('button[type=submit]');
	await amico.waitForSelector('text=That code is not open', { timeout: 20000 });
	controlla('un codice sbagliato si dice', true);
	await amico.fill('#code', 'pr42');
	await amico.click('button[type=submit]');
	await chi.waitForFunction(() => window.auroraDue.read() !== '', null, { timeout: 40000 });
	controlla('i due si collegano col codice', true);
	const dita = await contesto.newCDPSession(amico);
	const tocco = (type, x, y) => dita.send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x, y }] });
	const riga = () => chi.evaluate(() => window.auroraDue.read().split(',').map(Number));
	const vale = (r, atteso) => r.length === 6 && r.every((n, i) => Math.abs(n - atteso[i]) < 0.002);
	await tocco('touchStart', 150, 400);
	await tocco('touchMove', 228, 400);      // un quinto dello schermo (390 punti)
	await chi.waitForTimeout(500);
	controlla('la strada del dito arriva, tale e quale', vale(await riga(), [0.2, 0, 0, 0, 0, 0]));
	if (foto) {
		await amico.screenshot({ path: path.join(foto, 'joy.jpg') });
		await chi.screenshot({ path: path.join(foto, 'invito.jpg') });
	}
	await tocco('touchEnd');
	await tocco('touchStart', 300, 300);
	await tocco('touchEnd');
	await chi.waitForTimeout(400);
	controlla('rimettendo il dito altrove l\'aereo non salta', vale(await riga(), [0.2, 0, 0, 0, 0, 0]));
	for (const tasto of ['#bomb', '#missiles', '#missiles', '#special', '#pause']) await amico.tap(tasto);
	await chi.waitForTimeout(500);
	controlla('i tasti arrivano, contati', vale(await riga(), [0.2, 0, 1, 2, 1, 1]));
	await amico.fill('#sens', '2');
	await tocco('touchStart', 100, 400);
	await tocco('touchMove', 139, 400);      // un decimo, con sensibilità doppia
	await tocco('touchEnd');
	await chi.waitForTimeout(400);
	controlla('la sensibilità del telefono moltiplica la strada', vale(await riga(), [0.4, 0, 1, 2, 1, 1]));
	// La partita in due dura finché i due ci sono.
	const collegati = (p) => p.waitForFunction(() => document.getElementById('status').textContent === 'Connected. Fly!', null, { timeout: 45000 }).then(() => true, () => false);
	const arriva = () => chi.waitForFunction(() => window.auroraDue.read() !== '', null, { timeout: 45000 }).then(() => true, () => false);
	controlla('il telefono si dice collegato', await collegati(amico));
	// il telefono chiude la pagina e la riapre: rientra senza riscrivere il codice
	await amico.reload();
	controlla('ricaricato, il secondo rientra da solo', await collegati(amico) && await arriva());
	// la stanza sul sito è scaduta e il telefono si ricarica: chi ospita la riapre con lo stesso codice
	delete stanze.PR42;
	await amico.reload();
	controlla('stanza scaduta: stesso codice, si rientra da soli', await collegati(amico) && await arriva() && await amico.isHidden('#enter'));
	// chi gioca si ricarica (versione nuova): riprende la partita in due con lo stesso codice
	await chi.reload();
	await chi.waitForFunction(() => !document.getElementById('loading'), null, { timeout: 120000 });
	controlla('ricaricato chi ospita, stesso codice e secondo dentro', await arriva() && await collegati(amico)
		&& await chi.evaluate(() => window.auroraDue.state()) === 'PR42|linked');
	for (const [nome, largo, alto] of [['verticale', 390, 780], ['piccolo', 375, 600], ['orizzontale', 844, 390], ['orizzontale-piccolo', 667, 330]]) {
		await amico.setViewportSize({ width: largo, height: alto });
		await amico.waitForTimeout(300);
		const dentro = await amico.evaluate(() => {
			const r = (s) => document.querySelector(s).getBoundingClientRect();
			const tasti = ['#special', '#bomb', '#missiles', '#pause', '#leave', '#sens'].map(r);
			const levetta = r('#stick');
			return tasti.every((t) => t.width > 0 && t.left >= 0 && t.top >= 0 && t.right <= innerWidth && t.bottom <= innerHeight)
				&& tasti.slice(0, 3).every((t) => t.left > levetta.right - 4) && levetta.left >= 0 && levetta.bottom <= innerHeight;
		});
		controlla(`${nome}: tutto dentro, levetta e tasti separati`, dentro);
		if (foto) await amico.screenshot({ path: path.join(foto, nome + '.jpg') });
	}
	await amico.click('#leave');
	await chi.waitForTimeout(600);
	controlla('LEAVE: il secondo esce subito', await chi.evaluate(() => window.auroraDue.read()) === '' && await amico.isVisible('#enter'));
	await amico.reload();
	await amico.waitForTimeout(800);
	controlla('dopo LEAVE non rientra da solo', await amico.isVisible('#enter'));
	await amico.fill('#code', 'pr42');
	await amico.click('button[type=submit]');
	controlla('con lo stesso codice si rientra', await collegati(amico) && await arriva());
	await chi.evaluate(() => window.auroraDue.leave());
	await amico.waitForSelector('text=ended the session', { timeout: 10000 }).catch(() => {});
	controlla('chi ospita chiude: il secondo lo sa', await amico.isVisible('#enter') && !stanze.PR42);
	// Quello che usano i menu del gioco: aprire, leggere lo stato e chiudere senza il riquadro.
	const stato = () => chi.evaluate(() => window.auroraDue.state());
	controlla('chiusa, lo stato è fermo', await stato() === '|idle');
	await chi.evaluate(() => { window.auroraDue.invite(); window.auroraDue.leave(); });
	await chi.waitForTimeout(800);
	controlla('chiusa mentre si apriva, non riparte', await stato() === '|idle' && !stanze.PR42 && await chi.evaluate(() => localStorage.getItem('aurora-due-room')) === null);
	await chi.evaluate(() => window.auroraDue.invite());
	await chi.waitForFunction(() => window.auroraDue.state() === 'PR42|waiting', null, { timeout: 10000 }).catch(() => {});
	controlla('invite() apre la stanza', await stato() === 'PR42|waiting');
	await amico.fill('#code', 'pr42');
	await amico.click('button[type=submit]');
	await amico.click('#leave');      // esce e rientra mentre il primo tentativo è ancora in aria
	await amico.fill('#code', 'pr42');
	await amico.click('button[type=submit]');
	controlla('uscito e rientrato subito, si collega', await collegati(amico) && await arriva());
	await chi.waitForTimeout(12000);
	controlla('e il collegamento resta', await stato() === 'PR42|linked' && await amico.textContent('#status') === 'Connected. Fly!');
	await chi.evaluate(() => window.auroraDue.leave());
	controlla('leave() chiude', await stato() === '|idle');
	await amico.close();
	await browser.close();
	server.close();
	console.log(difetti.length ? 'ERRORI:\n' + difetti.join('\n') : 'TUTTO BENE');
	process.exit(difetti.length ? 1 : 0);
});
