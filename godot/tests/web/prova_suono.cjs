// Il suono esce davvero dal browser? Gira la versione web esportata, tocca come un giocatore e misura con un analizzatore
// quello che arriva all'uscita, nel menu e in volo. Controlla anche che la pagina si dichiari «riproduzione»: senza, un
// iPhone con l'interruttore del silenzioso tace del tutto. Serve Playwright:
//   node godot/tests/web/prova_suono.cjs <cartella esportata>
'use strict';
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium } = require('playwright');

const cartella = process.argv[2];
const TIPI = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.wasm': 'application/wasm' };
const SILENZIO = 0.003;      // valore efficace sotto cui non si sente niente

const server = http.createServer((richiesta, risposta) => {
	let file = path.join(cartella, path.normalize(decodeURIComponent(richiesta.url.split('?')[0])));
	if (file.endsWith(path.sep)) file += 'index.html';
	fs.readFile(file, (errore, dati) => {
		if (errore) { risposta.writeHead(404); return risposta.end(); }
		risposta.writeHead(200, { 'Content-Type': TIPI[path.extname(file)] || 'application/octet-stream' });
		risposta.end(dati);
	});
});

// Nella pagina, prima di tutto il resto: un analizzatore su ciò che va all'uscita e il conto delle sorgenti vive.
function ascolta() {
	const vive = new Set(), prese = [];
	let contesto = null;
	const collega = AudioNode.prototype.connect;
	AudioNode.prototype.connect = function (verso, ...resto) {
		if (verso instanceof AudioDestinationNode) {
			contesto = this.context;
			const analizzatore = contesto.createAnalyser();
			analizzatore.fftSize = 2048;
			collega.call(this, analizzatore);
			prese.push(analizzatore);
		}
		return collega.call(this, verso, ...resto);
	};
	const avvia = AudioBufferSourceNode.prototype.start;
	AudioBufferSourceNode.prototype.start = function (...a) {
		vive.add(this);
		this.addEventListener('ended', () => vive.delete(this));
		return avvia.apply(this, a);
	};
	const ferma = AudioBufferSourceNode.prototype.stop;
	AudioBufferSourceNode.prototype.stop = function (...a) { vive.delete(this); return ferma.apply(this, a); };
	// Chromium non ha la sessione audio di Safari: se ne mette una finta per leggere che cosa chiede il gioco.
	if (!navigator.audioSession) Object.defineProperty(navigator, 'audioSession', { value: { type: 'auto' } });
	window.__suono = () => {
		let volume = 0;
		for (const analizzatore of prese) {
			const x = new Float32Array(analizzatore.fftSize);
			analizzatore.getFloatTimeDomainData(x);
			volume = Math.max(volume, Math.sqrt(x.reduce((s, v) => s + v * v, 0) / x.length));
		}
		const cicli = [...vive].filter((s) => s.loop && s.buffer);
		return {
			stato: contesto ? contesto.state : 'nessuno', volume, sessione: navigator.audioSession.type,
			occupato: window.auroraVersion ? window.auroraVersion.isBusy() : null,      // in volo la pagina non si ricarica
			musiche: cicli.filter((s) => s.buffer.duration >= 20).length,
			rumori: cicli.filter((s) => s.buffer.duration < 20).length,      // motore, mare, nemici
		};
	};
}

server.listen(0, async () => {
	const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
	const difetti = [];
	try {
		const pagina = await browser.newPage({ viewport: { width: 390, height: 844 }, hasTouch: true });
		await pagina.addInitScript(ascolta);
		pagina.on('console', (m) => { if (m.text().includes('SCRIPT ERROR')) difetti.push(m.text().slice(0, 200)); });
		await pagina.goto(`http://127.0.0.1:${server.address().port}/index.html`);
		// Non `pagina.evaluate`: conta come un tocco del giocatore e sbloccherebbe l'audio al posto suo.
		const cdp = await pagina.context().newCDPSession(pagina);
		const suono = async () => (await cdp.send('Runtime.evaluate', { expression: 'window.__suono && window.__suono()', returnByValue: true, userGesture: false })).result.value
			|| { stato: 'nessuno', volume: 0, sessione: '', occupato: null, musiche: 0, rumori: 0 };
		const aspetta = async (cosa, secondi, vale, ogni) => {
			let s;
			for (const fine = Date.now() + secondi * 1000; Date.now() < fine;) {
				s = await suono();
				if (vale(s)) { console.log('ok     ', cosa, JSON.stringify(s)); return true; }
				if (ogni) await ogni();
				await pagina.waitForTimeout(500);
			}
			difetti.push(`${cosa}: ${JSON.stringify(s)}`);
			return false;
		};
		if (!await aspetta('il gioco si avvia e prepara la musica', 150, (s) => s.musiche > 0)) return;
		await pagina.waitForTimeout(3000);
		await pagina.touchscreen.tap(195, 420);      // «tap to start»
		if (!await aspetta('dopo il primo tocco il menu si sente', 30, (s) => s.stato === 'running' && s.volume > SILENZIO)) return;
		await aspetta('nel menu la pagina può aggiornarsi', 5, (s) => s.occupato === false);
		await aspetta('la pagina suona anche con il silenzioso', 5, (s) => s.sessione === 'playback');
		await pagina.keyboard.press('m');
		await aspetta('col gioco muto torna «ambiente»', 10, (s) => s.sessione === 'ambient' && s.volume <= SILENZIO);
		await pagina.keyboard.press('m');
		await aspetta('tolto il muto si risente', 10, (s) => s.sessione === 'playback' && s.volume > SILENZIO);
		// Invio sceglie il pulsante principale di ogni schermata: missione, mappa, decollo.
		let premuto = 0;
		if (!await aspetta('in volo si sentono musica, motore e mare', 180, (s) => s.rumori >= 2 && s.musiche > 0 && s.volume > SILENZIO, async () => {
			if (Date.now() - premuto > 5000 && (await suono()).rumori === 0) {
				premuto = Date.now();
				await pagina.keyboard.press('Enter');
			}
		})) return;
		await aspetta('in volo la pagina non si ricarica', 5, (s) => s.occupato === true);
		// Si esce dal gioco senza che la finestra perda il fuoco, come può succedere su iPhone: conta solo la pagina nascosta.
		const nascosta = (si) => pagina.evaluate((si) => {
			Object.defineProperty(document, 'hidden', { configurable: true, get: () => si });
			document.dispatchEvent(new Event('visibilitychange'));
		}, si);
		await nascosta(true);
		await aspetta('a pagina nascosta non suona niente', 10, (s) => s.stato === 'suspended');
		await nascosta(false);
		await aspetta('tornati alla pagina si risente', 10, (s) => s.stato === 'running' && s.volume > SILENZIO);
	} finally {
		await browser.close();
		server.close();
		for (const d of difetti) console.log('DIFETTO', d);
		console.log(difetti.length ? `${difetti.length} difetti` : 'TUTTO BENE');
		process.exitCode = difetti.length ? 1 : 0;
	}
});
