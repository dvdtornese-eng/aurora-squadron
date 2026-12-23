// Serve il sito di prova e segue giro_browser.gd: una foto a ogni «GIRO foto», errore se il motore si lamenta. Vedi giro_browser.sh
//     node giro_browser.cjs <cartella del sito> <cartella delle foto> chromium | safari | iphone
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

// Una pagina senza il gioco: triangoli a gruppi, un blocco di dati e una tela più piccola. Se cade anche questa, non è colpa del gioco.
const MINIMAL = `const canvas = document.getElementById('canvas');
canvas.width = innerWidth * devicePixelRatio; canvas.height = innerHeight * devicePixelRatio;
canvas.addEventListener('webglcontextlost', () => console.warn('GIRO minima: grafica persa dopo ' + frames + ' fotogrammi'));
const gl = canvas.getContext('webgl2', { antialias: false });
let frames = 0;
const program = gl.createProgram();
for (const [kind, text] of [[gl.VERTEX_SHADER, 'layout(std140) uniform Data { vec4 shift[64]; }; out vec4 tint; void main() { vec2 p = vec2(gl_VertexID & 1, gl_VertexID >> 1); tint = vec4(p, float(gl_InstanceID) / 64.0, 0.5); gl_Position = vec4(p * 0.3 + shift[gl_InstanceID].xy, 0.0, 1.0); }'],
		[gl.FRAGMENT_SHADER, 'precision highp float; in vec4 tint; out vec4 color; void main() { color = tint; }']]) {
	const shader = gl.createShader(kind);
	gl.shaderSource(shader, '#version 300 es\\n' + text);
	gl.compileShader(shader);
	gl.attachShader(program, shader);
}
gl.linkProgram(program);
console.log('GIRO minima: ' + (gl.getProgramInfoLog(program) || 'programma pronto') + ' ' + canvas.width + 'x' + canvas.height);
gl.bindVertexArray(gl.createVertexArray());
gl.bindBufferBase(gl.UNIFORM_BUFFER, 0, gl.createBuffer());
const small = gl.createTexture();
gl.bindTexture(gl.TEXTURE_2D, small);
gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA8, 256, 256);
const frame = gl.createFramebuffer();
gl.bindFramebuffer(gl.FRAMEBUFFER, frame);
gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, small, 0);
gl.enable(gl.BLEND);
gl.blendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA);
gl.useProgram(program);
(function draw(now) {
	const data = new Float32Array(256);
	for (let i = 0; i < 64; i++) { data[i * 4] = Math.sin(now / 900 + i) - 0.15; data[i * 4 + 1] = Math.cos(now / 700 + i * 2) - 0.15; }
	gl.bufferData(gl.UNIFORM_BUFFER, data, gl.DYNAMIC_DRAW);
	for (const [target, w, h] of [[frame, 256, 256], [null, canvas.width, canvas.height]]) {
		gl.bindFramebuffer(gl.FRAMEBUFFER, target);
		gl.viewport(0, 0, w, h);
		gl.clear(gl.COLOR_BUFFER_BIT);
		gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, 64);
	}
	if (++frames % 300 === 0) console.log('GIRO minima: ' + frames + ' fotogrammi, errore ' + gl.getError());
	if (!gl.isContextLost()) requestAnimationFrame(draw);
})(0);`;

const run = (...command) => execFileSync(command[0], command.slice(1), { encoding: 'utf8' });
// La foto al telefono simulato può durare un minuto: intanto il sito deve continuare a rispondere.
const later = (...command) => new Promise((resolve, reject) => { execFile(command[0], command.slice(1), (error) => (error ? reject(error) : resolve())); });
const errors = [];
let finish;
const done = new Promise((resolve) => { finish = resolve; });
let work = Promise.resolve();
let shoot = async () => {};
let losses = 0;

function heard(text) {
	const shot = text.match(/GIRO foto (\w+)/);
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
		// Chi disegna: SimMetalHost sul Mac, per conto del processo grafico di Safari nel telefono. Quanta memoria usano, mentre si gioca.
		let before = '';
		const watch = setInterval(() => {
			const now = run('ps', '-axo', 'pid=,rss=,comm=').split('\n').filter((l) => /SimMetalHost|WebKit\.GPU|WebKit\.WebContent/.test(l))
				.map((l) => l.trim().replace(/^(\d+)\s+(\d+)\s+.*\/(.*)$/, (_, pid, kb, name) => `${name}(${pid}) ${Math.round(kb / 1024)} MB`)).join(', ');
			if (now !== before) console.log('GIRO memoria ' + (before = now));
		}, 2000);
		shoot = (name) => later('xcrun', 'simctl', 'io', phone.udid, 'screenshot', '--type=jpeg', name + '.jpg');
		// Appena acceso il telefono è lento e a volte non risponde: si riprova.
		for (let left = 5; ; left--) {
			try {
				run('xcrun', 'simctl', 'openurl', phone.udid, url + 'minima.html');
				await new Promise((resolve) => { setTimeout(resolve, 60000); });
				run('xcrun', 'simctl', 'openurl', phone.udid, url);
				break;
			} catch (error) {
				if (!left) throw error;
				await new Promise((resolve) => { setTimeout(resolve, 15000); });
			}
		}
		return () => {
			clearInterval(watch);
			// Se Safari ha perso la scheda grafica, il telefono simulato e il Mac che disegna per lui scrivono perché.
			const reports = path.join(require('os').homedir(), 'Library/Logs/DiagnosticReports');
			for (const name of fs.existsSync(reports) ? fs.readdirSync(reports).filter((n) => /WebKit|SimMetal/.test(n)) : []) {
				const text = fs.readFileSync(path.join(reports, name), 'utf8');
				const report = JSON.parse(text.slice(text.indexOf('\n')));
				const thread = (report.threads || []).find((t) => t.triggered) || { frames: [] };
				console.log('guasto: ' + [name, JSON.stringify(report.exception), JSON.stringify(report.termination), JSON.stringify(report.asi)].join(' '));
				console.log(thread.frames.slice(0, 25).map((f) => '    ' + (f.symbol || f.imageOffset)).join('\n'));
			}
			try {
				console.log(run('log', 'show', '--last', '15m', '--style', 'compact', '--predicate',
					'process == "SimMetalHost" OR (process == "launchd" AND eventMessage CONTAINS "SimMetalHost") OR (process == "kernel" AND eventMessage CONTAINS[c] "SimMetal")').split('\n').slice(-60).join('\n'));
			} catch (error) { console.log(error.message); }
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
