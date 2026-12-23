// I progressi fatti su un dispositivo si ritrovano sull'altro? Due browser separati, un computer e un iPhone, con lo stesso accesso.
// Le regole dell'unione le prova tests/prova_salvataggi.gd; qui si guarda che nel browser vero il giro si chiuda.
//   node godot/tests/web/prova_progressi.cjs <cartella esportata>
//   node godot/tests/web/prova_progressi.cjs <indirizzo di una copia locale di tornil> <utente> <password>   (il gioco in /apps/aurora-squadron-2d/gioco/)
'use strict';
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium, devices } = require('playwright');

const [dove, utente, password] = process.argv.slice(2);
const vero = dove.startsWith('http://');
const TIPI = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.css': 'text/css', '.wasm': 'application/wasm' };
const conto = { dati: null, giro: 0, acceso: true };

// Il sito finto segue le regole di giochi_salva() in tornil: chi scrive dice quale giro ha letto.
function api(richiesta, corpo) {
	if (richiesta.url.startsWith('/api/sessione.php')) return { ok: true, autenticato: true, utente: 'prova', csrf: 'gettone' };
	if (richiesta.url.includes('azione=giochi.salvataggio')) return { ok: true, dati: conto.dati, giro: conto.giro };
	if (richiesta.url.includes('azione=giochi.salva') && richiesta.headers['x-csrf-token'] === 'gettone') {
		const d = JSON.parse(corpo);
		if (d.giro !== conto.giro) return { ok: true, salvato: false, dati: conto.dati, giro: conto.giro };
		conto.dati = d.dati;
		return { ok: true, salvato: true, giro: ++conto.giro };
	}
	return { ok: false };
}

const server = http.createServer((richiesta, risposta) => {
	let corpo = '';
	richiesta.on('data', (pezzo) => { corpo += pezzo; });
	richiesta.on('end', () => {
		if (richiesta.url.startsWith('/api/')) {
			if (!conto.acceso) return richiesta.socket.destroy();
			risposta.writeHead(200, { 'Content-Type': 'application/json' });
			return risposta.end(JSON.stringify(api(richiesta, corpo)));
		}
		let file = path.join(dove, path.normalize(decodeURIComponent(richiesta.url.split('?')[0])));
		if (file.endsWith(path.sep)) file += 'index.html';
		fs.readFile(file, (errore, dati) => {
			risposta.writeHead(errore ? 404 : 200, { 'Content-Type': TIPI[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-cache' });
			risposta.end(errore ? undefined : dati);
		});
	});
});

// Il salvataggio sta nel database del browser, dove lo mette Godot. Con `monete` se ne aggiungono, come dopo un volo.
// Si risponde a transazione chiusa: se la pagina cambia prima, il browser la annulla e le monete aggiunte spariscono (succede una volta ogni tanto).
const salvataggio = (pagina, monete = 0) => pagina.evaluate((quante) => new Promise((fatto, no) => {
	const apri = indexedDB.open('/userfs');
	apri.onerror = () => no(apri.error);
	apri.onsuccess = () => {
		const scrittura = apri.result.transaction('FILE_DATA', 'readwrite');
		let letto = null;
		scrittura.oncomplete = () => { apri.result.close(); fatto(letto); };
		scrittura.onabort = () => no(scrittura.error);
		const cerca = scrittura.objectStore('FILE_DATA').openCursor();
		cerca.onsuccess = () => {
			const c = cerca.result;
			if (!c) return;
			if (!String(c.key).endsWith('/profile.json')) return c.continue();
			const d = JSON.parse(new TextDecoder().decode(c.value.contents));
			if (quante) {
				d.total_coins += quante;
				c.update({ ...c.value, timestamp: new Date(), contents: new TextEncoder().encode(JSON.stringify(d)) });
			}
			letto = d;
		};
	};
}), monete);

async function prova(indirizzo) {
	const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
	const difetti = [];
	const controlla = (cosa, vale, letto = '') => { if (vale) console.log('ok     ', cosa); else difetti.push(`${cosa} ${letto}`); };
	const apri = async (profilo) => {
		const contesto = await browser.newContext(profilo);
		if (vero) {
			const s = await (await contesto.request.get(`${dove}/api/sessione.php`)).json();
			const r = await contesto.request.post(`${dove}/api/accesso.php`, { data: { utente, password, csrf: s.csrf }, headers: { Origin: dove } });
			if (!r.ok()) throw new Error(`accesso non riuscito: ${r.status()} ${(await r.text()).slice(0, 200)}`);
		}
		const pagina = await contesto.newPage();
		pagina.on('console', (m) => { if (/SCRIPT ERROR|Content Security/.test(m.text())) difetti.push(m.text().slice(0, 300)); });
		await pagina.goto(indirizzo);
		return pagina;
	};
	const avviato = (pagina) => pagina.waitForFunction(() => window.auroraVersion && !document.getElementById('loading'), null, { timeout: 150000 });
	const aspetta = async (pagina, monete) => {
		let letto = null;
		for (let i = 0; i < 40; i++) {
			letto = await salvataggio(pagina);
			if (letto && letto.total_coins === monete) return [true, monete];
			await pagina.waitForTimeout(500);
		}
		return [false, letto && letto.total_coins];
	};
	// A gioco chiuso, altrimenti il gioco riscriverebbe il suo sopra: ci si sposta su una pagina qualsiasi dello stesso sito.
	const gioca = async (pagina, monete) => {
		await pagina.goto(new URL('shell.css', indirizzo).href);
		await salvataggio(pagina, monete);
		await pagina.goto(indirizzo);
		await avviato(pagina);
	};
	try {
		const mac = await apri({ viewport: { width: 1280, height: 800 } });
		await avviato(mac);
		let prima = 0;      // la copia del sito può avere già i progressi di una prova precedente
		if (vero) {
			const conto = await (await mac.context().request.get(`${dove}/api/gestione.php?azione=giochi.salvataggio&app=aurora-squadron-2d`)).json();
			prima = conto.dati ? conto.dati.profile.total_coins : 0;
		}
		controlla('il computer si collega all\'account', ...await aspetta(mac, prima));
		await gioca(mac, 30);
		const telefono = await apri({ ...devices['iPhone 15'], deviceScaleFactor: 1 });
		await avviato(telefono);
		controlla('aperto l\'iPhone, ci sono le monete del computer', ...await aspetta(telefono, prima + 30));
		await gioca(telefono, 12);
		await mac.reload();
		await avviato(mac);
		controlla('riaperto il computer, ci sono anche quelle dell\'iPhone', ...await aspetta(mac, prima + 42));
		if (!vero) {
			conto.acceso = false;
			await gioca(telefono, 5);
			controlla('senza rete il gioco si apre e tiene tutto', ...await aspetta(telefono, prima + 47));
			conto.acceso = true;
			await telefono.reload();
			await avviato(telefono);
			await telefono.waitForTimeout(3000);
			await mac.reload();
			await avviato(mac);
			controlla('tornata la rete, arriva anche il resto', ...await aspetta(mac, prima + 47));
		}
		if (process.env.FOTO) await telefono.screenshot({ path: process.env.FOTO });
	} catch (errore) {
		difetti.push(String(errore).slice(0, 400));
	} finally {
		await browser.close();
		server.close();
		for (const d of difetti) console.log('DIFETTO', d);
		console.log(difetti.length ? `${difetti.length} difetti` : 'TUTTO BENE');
		process.exitCode = difetti.length ? 1 : 0;
	}
}

if (vero) prova(`${dove}/apps/aurora-squadron-2d/gioco/`);
else server.listen(0, () => prova(`http://127.0.0.1:${server.address().port}/index.html`));
