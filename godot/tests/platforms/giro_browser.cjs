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
// La foto del telefono o dello schermo dice che cosa si vede; questa, presa dalla tela, dice che cosa il gioco ha disegnato.
// Il quadratino rosso in basso a sinistra è un'altra tela WebGL: se manca anche lui, è la foto che non sa riprendere le tele.
const told = console.log;
console.log = (...words) => {
	told(...words);
	const shot = words.join(' ').match(/GIRO foto (\\w+)/);
	if (shot) requestAnimationFrame(() => {
		const game = document.getElementById('canvas');
		const copy = Object.assign(document.createElement('canvas'), { width: 320, height: Math.round(320 * game.height / game.width) });
		copy.getContext('2d').drawImage(game, 0, 0, copy.width, copy.height);
		fetch('/tela?' + shot[1], { method: 'POST', body: copy.toDataURL('image/jpeg', 0.8) });
		const box = game.getBoundingClientRect();
		const over = document.elementFromPoint(innerWidth / 2, innerHeight / 2);
		console.warn('GIRO tela ' + [game.width, game.height, 'nella pagina', box.x, box.y, box.width, box.height, 'finestra', innerWidth, innerHeight, 'densità', devicePixelRatio, 'davanti', over && over.id].join(' '));
	});
};
addEventListener('DOMContentLoaded', () => {
	const test = document.body.appendChild(Object.assign(document.createElement('canvas'), { width: 40, height: 40 }));
	test.style.cssText = 'position:fixed;left:0;bottom:0;z-index:9;pointer-events:none';
	const gl = test.getContext('webgl2');
	const paint = () => { gl.clearColor(1, 0, 0, 1); gl.clear(gl.COLOR_BUFFER_BIT); requestAnimationFrame(paint); };
	paint();
});
// Ogni dieci secondi: quanti fotogrammi, a che punto sono i pacchi, che cosa dice la pagina. Se il giro si ferma, si vede dove.
let beats = 0;
(function count() { beats++; requestAnimationFrame(count); })();
setInterval(() => {
	const packs = window.auroraPacks && ['hangar', 'flight', 'charts', 'front', 'far_front'].map((n) => auroraPacks.status(n) + ':' + (auroraPacks.received(n) / 1e6).toFixed(1));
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
	if (name === 'tela') {
		let body = '';
		request.on('data', (piece) => { body += piece; });
		request.on('end', () => {
			fs.writeFileSync(path.join(shots, request.url.split('?')[1].replace(/\W/g, '') + '_tela.jpg'), Buffer.from(body.split(',')[1], 'base64'));
			response.end();
		});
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
		return () => run('xcrun', 'simctl', 'shutdown', phone.udid);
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
