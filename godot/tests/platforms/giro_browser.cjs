// Serve il sito di prova e segue giro_browser.gd: una foto a ogni «GIRO foto», errore se il motore si lamenta. Vedi giro_browser.sh
//     node giro_browser.cjs <cartella del sito> <cartella delle foto> chromium | safari | iphone
// Le righe della console arrivano qui dalla pagina stessa (/spia), perché Safari non le dà a chi lo comanda da fuori.
const http = require('http');
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');

const [folder, shots, browser = 'chromium'] = process.argv.slice(2);
const LIMIT = 15 * 60000;
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.png': 'image/png', '.webp': 'image/webp' };
const CSP = "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; connect-src 'self' blob:";
const SPY = `for (const kind of ['log', 'warn', 'error']) {
	const say = console[kind].bind(console);
	console[kind] = (...words) => { say(...words); navigator.sendBeacon('/spia', words.join(' ')); };
}
// Che cosa c'è sopra il gioco e quanto è grande la sua tela.
const told = console.log;
console.log = (...words) => {
	told(...words);
	if (!/GIRO foto/.test(words.join(' '))) return;
	const game = document.getElementById('canvas');
	const box = game.getBoundingClientRect();
	const over = document.elementFromPoint(innerWidth / 2, innerHeight / 2);
	console.warn('GIRO tela ' + [game.width, game.height, 'nella pagina', box.x, box.y, box.width, box.height, 'finestra', innerWidth, innerHeight, 'densità', devicePixelRatio, 'davanti', over && over.id].join(' '));
};
// Ogni dieci secondi: quanti fotogrammi, a che punto sono i pacchi, che cosa dice la pagina. Se il giro si ferma, si vede dove.
let beats = 0;
(function count() { beats++; requestAnimationFrame(count); })();
setInterval(() => {
	const packs = window.auroraPacks && ['menu', 'hangar', 'flight', 'music', 'planes', 'gallery', 'charts', 'chapter_1', 'music_1', 'chapter_2', 'music_2', 'chapter_3', 'music_3', 'chapter_4', 'music_4', 'zombies', 'music_zombies'].map((n) => auroraPacks.status(n) + ':' + (auroraPacks.received(n) / 1e6).toFixed(1));
	const note = document.getElementById('note');
	navigator.sendBeacon('/spia', 'GIRO battito ' + [beats, document.visibilityState, packs, note && note.textContent].join(' '));
}, 10000);
addEventListener('error', (e) => navigator.sendBeacon('/spia', 'ERROR: ' + e.message));
addEventListener('unhandledrejection', (e) => navigator.sendBeacon('/spia', 'ERROR: ' + e.reason));`;

const run = (...command) => execFileSync(command[0], command.slice(1), { encoding: 'utf8' });
const errors = [];
let finish;
const done = new Promise((resolve) => { finish = resolve; });
let work = Promise.resolve();
let shoot = async () => {};

function heard(text) {
	const shot = text.match(/GIRO foto (\w+)/);
	if (shot) work = work.then(() => shoot(path.join(shots, shot[1]))).catch((error) => console.log('foto: ' + error.message));
	else if (text.startsWith('GIRO') || text.startsWith('OpenGL')) console.log(text);
	else if (text.startsWith('WebGL')) { console.log('  ! ' + text); errors.push(text); }
	else if (/SCRIPT ERROR|^ERROR|WARNING/.test(text) && !text.includes("can't grab focus")) {
		if (!errors.includes(text)) console.log('  ! ' + text.slice(0, 300));
		errors.push(text);
	}
	if (text.includes('GIRO finito')) finish(true);
}

const server = http.createServer((request, response) => {
	const name = request.url === '/' ? 'index.html' : path.basename(request.url.split('?')[0]);
	if (name === 'spia') {
		let body = '';
		request.on('data', (piece) => { body += piece; });
		request.on('end', () => { heard(body); response.end(); });
		return;
	}
	const file = path.join(folder, name);
	response.setHeader('content-security-policy', CSP);
	if (name === 'spia.js') {
		response.writeHead(200, { 'content-type': TYPES['.js'] });
		response.end(SPY);
	} else if (!fs.existsSync(file)) {
		response.writeHead(404);
		response.end('{}');
	} else {
		response.writeHead(200, { 'content-type': TYPES[path.extname(name)] || 'application/octet-stream' });
		const data = fs.readFileSync(file);
		response.end(name === 'index.html' ? data.toString().replace('<script', '<script src="spia.js"></script><script') : data);
	}
});

const OPEN = {
	async chromium(url) {
		const { chromium } = require('playwright');
		const app = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
		const page = await app.newPage({ viewport: { width: 390, height: 844 } });
		shoot = (name) => page.screenshot({ path: name + '.jpg', type: 'jpeg', quality: 80 });
		await page.goto(url);
		return () => app.close();
	},
	async safari(url) {
		shoot = async (name) => run('screencapture', '-x', '-t', 'jpg', name + '.jpg');
		run('open', '-a', 'Safari', url);
		return () => run('osascript', '-e', 'quit app "Safari"');
	},
	async iphone(url) {
		const all = Object.values(JSON.parse(run('xcrun', 'simctl', 'list', 'devices', 'available', '-j')).devices).flat();
		const phone = all.filter((d) => /^iPhone/.test(d.name)).pop();
		console.log('telefono simulato: ' + phone.name);
		run('xcrun', 'simctl', 'bootstatus', phone.udid, '-b');
		shoot = async (name) => run('xcrun', 'simctl', 'io', phone.udid, 'screenshot', '--type=jpeg', name + '.jpg');
		// Appena acceso il telefono è lento e a volte non risponde: si riprova.
		for (let left = 5; ; left--) {
			try {
				run('xcrun', 'simctl', 'openurl', phone.udid, url);
				break;
			} catch (error) {
				if (!left) throw error;
				await new Promise((resolve) => { setTimeout(resolve, 15000); });
			}
		}
		return () => {
			// Se Safari ha perso la scheda grafica, il telefono simulato scrive perché.
			const reports = path.join(require('os').homedir(), 'Library/Logs/DiagnosticReports');
			for (const name of fs.existsSync(reports) ? fs.readdirSync(reports).filter((n) => /WebKit/.test(n)) : []) {
				const text = fs.readFileSync(path.join(reports, name), 'utf8');
				const report = JSON.parse(text.slice(text.indexOf('\n')));
				const thread = (report.threads || []).find((t) => t.triggered) || { frames: [] };
				console.log('guasto: ' + [name, JSON.stringify(report.exception), JSON.stringify(report.termination), JSON.stringify(report.asi)].join(' '));
				console.log(thread.frames.slice(0, 25).map((f) => '    ' + (f.symbol || f.imageOffset)).join('\n'));
			}
			run('xcrun', 'simctl', 'shutdown', phone.udid);
		};
	},
};

fs.mkdirSync(shots, { recursive: true });
server.listen(0, async () => {
	const close = await OPEN[browser](`http://localhost:${server.address().port}/`);
	for (let minute = 1; minute <= 4; minute++) {
		setTimeout(() => { work = work.then(() => shoot(path.join(shots, 'minuto' + minute))).catch(() => {}); }, minute * 60000).unref();
	}
	const ended = await Promise.race([done, new Promise((resolve) => { setTimeout(resolve, LIMIT, false); })]);
	await work;
	if (!ended) {
		errors.push('il giro non è arrivato in fondo');
		await shoot(path.join(shots, 'ultima'));
	}
	try { await close(); } catch (error) { console.log(error.message); }
	console.log(errors.length ? [...new Set(errors)].join('\n') : 'TUTTO BENE');
	process.exit(errors.length ? 1 : 0);
});
