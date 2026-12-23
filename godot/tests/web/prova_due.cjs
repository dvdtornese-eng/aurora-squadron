// Il secondo giocatore nel browser: due pagine, un punto d'incontro finto (quello vero è in tornil, incontro.php).
// Chi gioca apre la stanza, l'altro scrive il codice, la levetta arriva e, alzato il dito, torna al centro.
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
			if (q.do === 'open') stanze.PR42 = { offer: null, answer: null };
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
	await chi.waitForSelector('#due-chip', { state: 'visible', timeout: 30000 }).catch(() => {});
	controlla('nel menu c\'è il pulsante 2P', await chi.isVisible('#due-chip'));
	await chi.click('#due-chip');
	await chi.click('text=Invite a second phone');
	await chi.waitForFunction(() => document.querySelector('#due-card strong').textContent.length === 4);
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
	await tocco('touchStart', 200, 500);
	await tocco('touchMove', 290, 500);
	await chi.waitForTimeout(500);
	controlla('la levetta arriva', await chi.evaluate(() => window.auroraDue.read()) === '1.00,0.00');
	if (foto) {
		await amico.screenshot({ path: path.join(foto, 'joy.jpg') });
		await chi.screenshot({ path: path.join(foto, 'invito.jpg') });
	}
	await tocco('touchEnd');
	await chi.waitForTimeout(500);
	controlla('alzato il dito torna al centro', await chi.evaluate(() => window.auroraDue.read()) === '0.00,0.00');
	await amico.close();
	await chi.waitForTimeout(2500);
	controlla('chiusa la pagina, il secondo se ne va', await chi.evaluate(() => window.auroraDue.read()) === '');
	await browser.close();
	server.close();
	console.log(difetti.length ? 'ERRORI:\n' + difetti.join('\n') : 'TUTTO BENE');
	process.exit(difetti.length ? 1 : 0);
});
