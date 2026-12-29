// Il secondo telefono senza il sito: il gioco installato (qui Godot su questo computer) apre la porta, un browser vero apre l'indirizzo del QR e
// diventa il controller. Nessuna pagina esterna: se la chiedesse, la prova fallisce.
//   GODOT=~/godot/godot node godot/tests/web/prova_rete.cjs <progetto, una copia> [cartella delle foto]      (mezzo minuto)
'use strict';
const fs = require('fs'), os = require('os'), path = require('path');
const { spawn } = require('child_process');
const { chromium } = require('playwright');

const progetto = process.argv[2];
const foto = process.argv[3];
const ordini = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'rete-')), 'ordini');
const attesa = (ms) => new Promise((r) => setTimeout(r, ms));

(async () => {
	const difetti = [];
	const controlla = (cosa, vale) => { if (vale) console.log('ok     ', cosa); else difetti.push(cosa); };
	let detto = '';
	const gioco = spawn(process.env.GODOT || 'godot', ['--headless', '--path', progetto, '--script', 'res://tests/web/ospite_rete.gd', '--', ordini]);
	gioco.stdout.on('data', (d) => { detto += d; });
	gioco.stderr.on('data', (d) => { detto += d; });
	const finche = async (prova, secondi = 10) => {
		for (let i = 0; i < secondi * 20; i++) {
			if (await prova()) return true;
			await attesa(50);
		}
		return false;
	};
	const stato = () => (detto.match(/STATO .*/g) || ['']).pop();
	const riga = () => stato().split(' ')[2].split(',').map(Number);
	await finche(() => /LINK HTTP/.test(detto), 60);
	const link = (detto.match(/LINK (\S+)/) || [])[1];
	const browser = await chromium.launch();
	const contesto = await browser.newContext({ viewport: { width: 390, height: 780 }, hasTouch: true, isMobile: true });
	const amico = await contesto.newPage();
	const casa = new URL(link).hostname;
	amico.on('pageerror', (e) => difetti.push(e.message));
	amico.on('request', (r) => { if (new URL(r.url()).hostname !== casa) difetti.push('chiede fuori: ' + r.url()); });
	const dice = () => amico.textContent('#status');
	await amico.goto(link);
	controlla('inquadrato il QR si è collegati, senza scrivere niente', await finche(() => stato().includes('|linked')));
	await attesa(1500);
	controlla('e lo dice: ' + await dice(), (await dice()).includes('Connected') && !(await amico.isVisible('#code')));
	if (foto) await amico.screenshot({ path: path.join(foto, 'rete.jpg') });
	const prima = riga();
	await amico.mouse.move(120, 600);
	await amico.mouse.down();
	await amico.mouse.move(159, 561, { steps: 4 });
	await amico.mouse.up();
	await attesa(200);
	const dopo = riga();
	controlla(`un decimo di schermo di dito è un decimo di strada: ${dopo}`, Math.abs(dopo[0] - prima[0] - 0.1) < 0.002 && Math.abs(dopo[1] - prima[1] + 0.1) < 0.002);
	await amico.tap('#bomb');
	await amico.tap('#special');
	await attesa(200);
	controlla('i tasti arrivano, una volta sola', riga()[2] === 1 && riga()[4] === 1 && riga()[3] === 0);
	await amico.reload();
	controlla('ricaricata la pagina si rientra da soli', await finche(() => /\|linked 0\.0000/.test(stato())));
	fs.writeFileSync(ordini, 'muto');
	await attesa(5000);
	controlla('se il gioco tace lo dice: ' + await dice(), (await dice()).includes('Reconnecting'));
	// Lo dice la pagina: il gioco, finché tace, resta fermo su «linked» e non prova niente.
	controlla('e quando torna ci si ricollega', await finche(async () => (await dice()).includes('Connected') && stato().includes('|linked'), 15));
	await amico.tap('#leave');
	controlla('LEAVE: il suo aereo esce subito', await finche(() => stato().includes('|lost'), 1));
	controlla('e resta solo il pulsante per rientrare', await amico.isVisible('#enter button') && !(await amico.isVisible('#code')) && !(await amico.isVisible('#enter a')));
	if (foto) await amico.screenshot({ path: path.join(foto, 'rete_uscito.jpg') });
	await amico.tap('#enter button');
	controlla('che funziona', await finche(() => stato().includes('|linked')));
	await attesa(300);
	fs.writeFileSync(ordini, 'via');
	await attesa(1500);
	controlla('DISCONNECT: il telefono lo sa: ' + await dice(), (await dice()).includes('ended the session'));
	controlla('niente errori nel gioco', !/ERROR/.test(detto));
	await browser.close();
	gioco.kill();
	for (const d of difetti) console.log('DIFETTO', d);
	console.log(difetti.length ? `${difetti.length} DIFETTI` : 'TUTTO BENE');
	process.exit(difetti.length ? 1 : 0);
})();
