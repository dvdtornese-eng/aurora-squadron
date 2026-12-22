// Apre la versione web in Chromium e segue giro_browser.gd: una foto a ogni «GIRO foto», errore se il motore si lamenta. Vedi giro_browser.sh
const { chromium } = require('playwright');
const http = require('http');
const fs = require('fs');
const path = require('path');

const [folder, shots] = process.argv.slice(2);
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.png': 'image/png' };
const CSP = "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; connect-src 'self' blob:";

const server = http.createServer((request, response) => {
	const file = path.join(folder, request.url === '/' ? 'index.html' : path.basename(request.url.split('?')[0]));
	if (!fs.existsSync(file)) {
		response.writeHead(404);
		return response.end('{}');
	}
	response.writeHead(200, { 'content-type': TYPES[path.extname(file)] || 'application/octet-stream', 'content-security-policy': CSP });
	return response.end(fs.readFileSync(file));
});

server.listen(0, async () => {
	const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
	const page = await browser.newPage({ viewport: { width: 390, height: 844 } });
	const errors = [];
	let finish;
	const done = new Promise((resolve) => { finish = resolve; });
	let work = Promise.resolve();
	page.on('pageerror', (error) => errors.push(error.message));
	page.on('console', (message) => {
		const text = message.text();
		const shot = text.match(/GIRO foto (\w+)/);
		if (shot) work = work.then(() => page.screenshot({ path: path.join(shots, shot[1] + '.jpg'), type: 'jpeg', quality: 80 })).catch(() => {});
		else if (text.startsWith('GIRO')) console.log(text);
		else if (/SCRIPT ERROR|^ERROR|WARNING/.test(text)) errors.push(text);
		if (text.includes('GIRO finito')) finish(true);
	});
	await page.goto(`http://127.0.0.1:${server.address().port}/`);
	const ended = await Promise.race([done, new Promise((resolve) => { setTimeout(resolve, 25 * 60000, false); })]);
	await work;
	await browser.close();
	if (!ended) errors.push('il giro non è arrivato in fondo');
	console.log(errors.length ? [...new Set(errors)].join('\n') : 'TUTTO BENE');
	process.exit(errors.length ? 1 : 0);
});
