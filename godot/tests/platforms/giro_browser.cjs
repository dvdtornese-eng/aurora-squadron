// Serve il sito di prova e segue giro_browser.gd: una foto a ogni «GIRO foto», errore se il motore si lamenta. Vedi giro_browser.sh
//     node giro_browser.cjs <cartella del sito> <cartella delle foto> chromium | safari | telefono | iphone
// Le righe della console arrivano qui dalla pagina stessa (/spia), perché Safari non le dà a chi lo comanda da fuori.
const http = require('http');
const fs = require('fs');
const path = require('path');
const { execFile, execFileSync } = require('child_process');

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

// Una pagina senza il gioco: un quadrato che gira, prima senza e poi con un blocco di dati («uniform block»), che ogni shader di Godot usa.
// Se il telefono simulato perde la grafica già qui, il gioco non c'entra.
const MINIMAL = String.raw`const canvas = document.getElementById('canvas');
const gl = canvas.getContext('webgl2');
let frames = 0;
canvas.addEventListener('webglcontextlost', () => console.log('GIRO minima: grafica persa dopo ' + frames + ' fotogrammi'));
const program = (block) => {
	const made = gl.createProgram();
	for (const [kind, text] of [
		[gl.VERTEX_SHADER, (block ? 'uniform Block { vec4 move; };' : 'uniform vec4 move;') + 'void main() { gl_Position = vec4(vec2(gl_VertexID & 1, gl_VertexID >> 1) * 0.5 + move.xy, 0.0, 1.0); }'],
		[gl.FRAGMENT_SHADER, 'precision highp float; out vec4 color; void main() { color = vec4(1.0, 0.5, 0.0, 1.0); }'],
	]) {
		const shader = gl.createShader(kind);
		gl.shaderSource(shader, '#version 300 es\n' + text);
		gl.compileShader(shader);
		gl.attachShader(made, shader);
	}
	gl.linkProgram(made);
	return made;
};
const plain = program(false);
const blocky = program(true);
const move = gl.getUniformLocation(plain, 'move');
gl.bindBufferBase(gl.UNIFORM_BUFFER, 0, gl.createBuffer());
(function draw() {
	if (gl.isContextLost()) return;
	const where = new Float32Array([Math.sin(frames / 30) * 0.5, Math.cos(frames / 30) * 0.5, 0, 0]);
	gl.clear(gl.COLOR_BUFFER_BIT);
	gl.useProgram(frames < 300 ? plain : blocky);
	if (frames < 300) gl.uniform4fv(move, where);
	else gl.bufferData(gl.UNIFORM_BUFFER, where, gl.DYNAMIC_DRAW);
	gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
	if (++frames % 300 === 0) console.log('GIRO minima: ' + frames + ' fotogrammi ' + (frames > 300 ? 'con' : 'senza') + ' blocco di dati, errore ' + gl.getError());
	requestAnimationFrame(draw);
})();`;

const run = (...command) => execFileSync(command[0], command.slice(1), { encoding: 'utf8', maxBuffer: 64 << 20 });
// La foto al telefono simulato può durare un minuto: intanto il sito deve continuare a rispondere.
const later = (...command) => new Promise((resolve, reject) => { execFile(command[0], command.slice(1), (error) => (error ? reject(error) : resolve())); });
const errors = [];
let finish;
const done = new Promise((resolve) => { finish = resolve; });
let work = Promise.resolve();
let shoot = async () => {};
let losses = 0;
let tried;
const minimal = new Promise((resolve) => { tried = resolve; });

function heard(text) {
	const shot = text.match(/GIRO foto (\w+)/);
	if (/GIRO minima: (grafica persa|600)/.test(text)) tried(/: 600/.test(text));
	if (shot) work = work.then(() => shoot(path.join(shots, shot[1]))).catch((error) => console.log('foto: ' + error.message));
	else if (text.startsWith('GIRO') || text.startsWith('OpenGL')) console.log(text);
	else if (text.startsWith('WebGL')) {
		console.log('  ! ' + text);
		errors.push(text);
		// La pagina si ricarica da sola una volta: persa di nuovo, resta ferma ed è inutile aspettare.
		if (++losses === 2) finish(false);
	}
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
	if (name === 'minima.html') {
		response.writeHead(200, { 'content-type': 'text/html' });
		response.end('<!doctype html><script src="spia.js"></script><canvas id="canvas"></canvas><script src="minima.js"></script>');
	} else if (name === 'minima.js') {
		response.writeHead(200, { 'content-type': TYPES['.js'] });
		response.end(MINIMAL);
	} else if (name === 'spia.js') {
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

// Se Safari ha perso la scheda grafica, i processi caduti sul Mac (quello che disegna per la pagina, il telefono simulato) scrivono perché.
function faults() {
	const reports = path.join(require('os').homedir(), 'Library/Logs/DiagnosticReports');
	for (const name of fs.existsSync(reports) ? fs.readdirSync(reports).filter((n) => /WebKit|SimMetal/.test(n)) : []) {
		const text = fs.readFileSync(path.join(reports, name), 'utf8');
		const report = JSON.parse(text.slice(text.indexOf('\n')));
		const thread = (report.threads || []).find((t) => t.triggered) || { frames: [] };
		console.log('guasto: ' + [name, JSON.stringify(report.exception), JSON.stringify(report.termination), JSON.stringify(report.asi)].join(' '));
		console.log(thread.frames.slice(0, 25).map((f) => '    ' + (f.symbol || f.imageOffset)).join('\n'));
	}
	if (!losses) return;
	// Senza un processo caduto, il perché sta nel registro del Mac: scheda grafica ripartita, comando troppo lungo, memoria finita.
	const words = ['GPU', 'Metal', 'context', 'jetsam', 'memorystatus'].map((w) => `eventMessage CONTAINS[c] "${w}"`).join(' OR ');
	const text = run('log', 'show', '--style', 'compact', '--last', '12m', '--predicate',
		`(process CONTAINS "WebKit" OR process == "kernel" OR process == "Playwright") AND messageType IN {error, fault} AND (${words})`);
	const lines = text.split('\n').map((l) => l.slice(0, 260));
	console.log(lines.length > 80 ? lines.slice(0, 40).concat('…', lines.slice(-40)).join('\n') : lines.join('\n'));
}

// Quanta memoria (MB) tengono i processi del motore di Safari: la pagina e chi disegna per lei. Se cresce di quadro in quadro, prima o poi cade.
function memory() {
	execFile('ps', ['-axo', 'rss=,comm='], (error, text) => {
		if (error) return;
		const all = text.split('\n').map((l) => l.trim().match(/^(\d+) .*WebKit\.?(GPU|WebContent)/)).filter(Boolean);
		console.log('GIRO memoria ' + all.map((m) => m[2] + ' ' + Math.round(m[1] / 1024)).join(', '));
	});
}

const OPEN = {
	async chromium(url) {
		const { chromium } = require('playwright');
		const app = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
		const page = await app.newPage({ viewport: { width: 390, height: 844 } });
		shoot = (name) => page.screenshot({ path: name + '.jpg', type: 'jpeg', quality: 80 });
		await page.goto(url);
		return () => app.close();
	},
	// Il motore di Safari con lo schermo, il tocco e il nome di un iPhone: il gioco si crede sul telefono.
	async telefono(url) {
		const { webkit, devices } = require('playwright');
		const app = await webkit.launch();
		const page = await (await app.newContext(devices['iPhone 15'])).newPage();
		shoot = (name) => page.screenshot({ path: name + '.jpg', type: 'jpeg', quality: 80 });
		await page.goto(url);
		setInterval(memory, 5000).unref();
		return async () => { await app.close(); try { faults(); } catch (error) { console.log('registro: ' + error.message); } };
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
		shoot = (name) => later('xcrun', 'simctl', 'io', phone.udid, 'screenshot', '--type=jpeg', name + '.jpg');
		// Appena acceso il telefono è lento e a volte non risponde: si riprova.
		for (let left = 5; ; left--) {
			try {
				run('xcrun', 'simctl', 'openurl', phone.udid, url + 'minima.html');
				break;
			} catch (error) {
				if (!left) throw error;
				await new Promise((resolve) => { setTimeout(resolve, 15000); });
			}
		}
		if (await Promise.race([minimal, new Promise((resolve) => { setTimeout(resolve, 120000, false); })])) {
			run('xcrun', 'simctl', 'openurl', phone.udid, url);
		} else {
			errors.push("il telefono simulato non regge nemmeno la pagina minima: qui il gioco non si può provare");
			finish(false);
		}
		return () => {
			faults();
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
