// Il secondo giocatore, dalla parte di chi gioca: il pulsante «2P» apre una stanza con un codice; il telefono dell'amico (joy.html)
// lascia lì la sua richiesta, questa pagina risponde, e da quel momento i due si parlano da soli (WebRTC). Il punto d'incontro è
// incontro.php, accanto al gioco: ci passa solo lo scambio iniziale, mai la levetta.
// I menu del gioco usano gli altri di window.auroraDue: invite() apre la stanza, state() dà «codice|stato» (idle, opening,
// waiting, linked, lost, error), join() porta questo telefono al joystick, leave() chiude, guest() dice se si è dal link pubblico.
// Il gioco legge window.auroraDue.read() a ogni fotogramma (scripts/services/remote_pad.gd) e dice con screen() dove si è.
// La riga che passa è quella di joy.js: dito e tasti del secondo giocatore.
(function () {
	'use strict';

	const MEET = 'incontro.php';
	let stick = '';
	let at = -1e9;
	const fresh = () => performance.now() - at < 1500;
	const api = window.auroraDue = { read: () => (fresh() ? stick : ''), screen: () => {}, can: () => false, open: () => {},
		invite: () => {}, state: () => '|idle', join: () => {}, leave: () => {}, guest: () => false };
	// Dove il browser non ha il collegamento diretto il pulsante non compare. Dal link pubblico si può solo fare da joystick.
	if (!('RTCPeerConnection' in window)) return;
	const guest = location.pathname.startsWith('/p/');

	const add = (parent, tag, text) => {
		const el = parent.appendChild(document.createElement(tag));
		if (text) el.textContent = text;
		return el;
	};
	const chip = add(document.body, 'button', '2P');
	chip.hidden = true; // lo mostra il gioco, quando il menu c'è
	const card = add(document.body, 'div');
	chip.id = 'due-chip';
	card.id = 'due-card';
	card.hidden = true;
	add(card, 'h2', 'PLAYER 2');
	const invite = add(card, 'button', 'Invite a second phone');
	const how = add(card, 'p', 'On the other phone open this game, tap 2P, choose “joystick” and type:');
	const code = add(card, 'strong');
	const status = add(card, 'p');
	const join = add(card, 'a', 'Use this phone as the joystick');
	join.href = 'joy.html';
	const stop = add(card, 'button', 'End 2-player session');
	const close = add(card, 'button', 'Close');
	how.hidden = code.hidden = status.hidden = stop.hidden = true;
	invite.hidden = guest; // una stanza la apre solo chi è entrato nel sito

	chip.addEventListener('click', () => { card.hidden = !card.hidden; });
	close.addEventListener('click', () => { card.hidden = true; });
	// Solo nel menu e in pausa: in volo coprirebbe il campo.
	let there = false; // il punto d'incontro risponde: senza, il pulsante non serve a niente
	let inMenu = false;
	// `own`: la schermata ha già il suo pulsante per invitare, quello tondo non serve.
	let ownButton = false;
	api.screen = (menu, own = false) => {
		inMenu = menu;
		ownButton = own;
		chip.hidden = !(menu && there) || own;
		if (!menu) card.hidden = true;
	};

	api.can = () => there;
	api.open = () => { card.hidden = false; };

	const meet = (body) => fetch(MEET, { method: 'POST', headers: { 'X-Aurora-Due': '1' }, body: JSON.stringify(body), cache: 'no-store' })
		.then((r) => {
			if (!r.ok) throw Object.assign(new Error('HTTP ' + r.status), { gone: r.status === 404 });
			return r.json();
		});
	const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

	// Dove il sito non esegue il punto d'incontro il pulsante non compare: se c'è, a una richiesta senza codice risponde «codice».
	fetch(MEET, { method: 'POST', headers: { 'X-Aurora-Due': '1' }, body: '{"do":"read"}', cache: 'no-store' })
		.then((r) => r.json())
		.then((d) => {
			there = d.errore === 'codice';
			api.screen(inMenu, ownButton);
		})
		.catch(() => {});

	// Una partita in due dura finché i due ci sono: il codice resta quello, anche se la pagina si ricarica o il telefono si blocca,
	// e si chiude con «End 2-player session» o dopo mezz'ora senza nessuno collegato.
	const KEPT = 'aurora-due-room';
	const ALONE = 30 * 60 * 1000;
	const TOUCH = 30 * 1000;      // la stanza sul sito scade dopo dieci minuti che nessuno la guarda
	let channel = null;
	let peer = null;
	let seen = null;
	let room = '';
	let turn = 0;         // cambia a ogni partita in due aperta o chiusa: chi aspettava una risposta di prima si ferma
	let opening = false;
	let failed = false;
	let met = false;      // con questo codice qualcuno si è già collegato
	let company = 0;      // l'ultima volta che c'era qualcuno
	let touched = 0;
	const linked = () => channel !== null && channel.readyState === 'open' && fresh();
	const remember = () => {
		try { localStorage.setItem(KEPT, JSON.stringify({ code: room, at: Date.now() })); } catch (e) { /* navigazione privata */ }
	};
	const recall = () => {
		try {
			const kept = JSON.parse(localStorage.getItem(KEPT));
			return kept && Date.now() - kept.at < ALONE ? String(kept.code) : '';
		} catch (e) { return ''; }
	};

	function drop() {
		const old = peer;
		peer = channel = null;
		stick = '';
		at = -1e9;
		if (old) setTimeout(() => old.close(), 200);      // il tempo di far partire un eventuale «bye»
	}

	async function answer(offer) {
		drop();
		peer = new RTCPeerConnection();
		const pc = peer;
		pc.ondatachannel = (event) => {
			channel = event.channel;
			const mine = channel;
			mine.onmessage = (message) => {
				if (channel !== mine) return;
				if (message.data === 'bye') return drop();      // è uscito lui: il suo aereo esce subito
				stick = String(message.data);
				at = performance.now();
			};
		};
		await pc.setRemoteDescription({ type: 'offer', sdp: offer.sdp });
		await pc.setLocalDescription(await pc.createAnswer());
		// Un solo scambio: si aspetta di avere tutti gli indirizzi prima di mandarlo.
		if (pc.iceGatheringState !== 'complete') {
			await Promise.race([wait(2000), new Promise((resolve) => pc.addEventListener('icegatheringstatechange', () => {
				if (pc.iceGatheringState === 'complete') resolve();
			}))]);
		}
		await meet({ do: 'answer', code: room, id: offer.id, sdp: pc.localDescription.sdp });
	}

	// Finché la partita in due è aperta: chi è collegato tiene viva la stanza, se non c'è nessuno si guarda se qualcuno bussa.
	async function host(mine) {
		company = Date.now();
		touched = 0;
		while (turn === mine) {
			if (!document.hidden) {
				try {
					if (linked()) {
						company = Date.now();
						if (company - touched > TOUCH) {
							touched = company;
							remember();
							await meet({ do: 'read', code: room });
						}
					} else if (Date.now() - company > ALONE) {
						return end();
					} else {
						const found = await meet({ do: 'read', code: room });
						if (turn === mine && found.offer && found.offer.id !== seen) {
							seen = found.offer.id;
							await answer(found.offer);
						}
					}
				} catch (e) {
					console.warn('2P', e.message);
					if (e.gone && turn === mine) {
						try {
							await open(mine, room);
						} catch (again) { console.warn('2P', again.message); }
					}
				}
			}
			await wait(1500);
		}
	}

	// Il codice di prima, se il sito lo può ridare; altrimenti uno nuovo. Falso se intanto la partita in due è stata chiusa.
	async function open(mine, wanted) {
		const got = (await meet({ do: 'open', code: wanted })).code;
		if (turn !== mine) {
			meet({ do: 'close', code: got }).catch(() => {});
			return false;
		}
		room = got;
		code.textContent = room;
		remember();
		return true;
	}

	async function begin() {
		if (guest || room || opening) return;
		const mine = ++turn;
		opening = true;
		failed = met = false;
		invite.disabled = true;
		status.hidden = true;
		try {
			if (!(await open(mine))) return;
		} catch (e) {
			if (turn !== mine) return;
			opening = false;
			failed = true;
			status.hidden = false;
			status.textContent = 'The site did not answer. Sign in to tornil.it again, then retry.';
			invite.disabled = false;
			return;
		}
		opening = false;
		view(true);
		host(mine);
	}

	function view(hosting) {
		invite.hidden = hosting || guest;
		invite.disabled = false;
		join.hidden = hosting;
		how.hidden = code.hidden = status.hidden = stop.hidden = !hosting;
	}

	function end() {
		const old = room;
		turn++;
		room = '';
		opening = failed = met = false;
		try { localStorage.removeItem(KEPT); } catch (e) { /* come sopra */ }
		if (channel !== null && channel.readyState === 'open') channel.send('bye');
		drop();
		view(false);
		if (old) meet({ do: 'close', code: old }).catch(() => {});
	}

	invite.addEventListener('click', begin);
	stop.addEventListener('click', end);
	api.invite = () => { begin(); };
	api.leave = end;
	api.join = () => { location.href = 'joy.html'; };
	api.guest = () => guest;
	api.state = () => room + '|' + (opening ? 'opening' : room ? (fresh() ? 'linked' : met ? 'lost' : 'waiting') : failed ? 'error' : 'idle');

	// La pagina si è ricaricata (una versione nuova, il telefono che l'aveva chiusa): la partita in due riprende da sola.
	const kept = guest ? '' : recall();
	if (kept) {
		room = kept;
		code.textContent = room;
		view(true);
		host(++turn);
	}

	// Lo schermo non si spegne mentre si gioca in due: col joystick nessuno lo tocca.
	let lock = null;
	let asked = false;      // una richiesta alla volta: ogni blocco in più resterebbe acceso per sempre
	async function awake(on) {
		try {
			if (on && lock === null && !asked && 'wakeLock' in navigator && !document.hidden) {
				asked = true;
				lock = await navigator.wakeLock.request('screen');
				lock.addEventListener('release', () => { lock = null; });
			} else if (!on && lock !== null) {
				await lock.release();
			}
		} catch (e) { /* il telefono lo nega con poca batteria: si gioca lo stesso */ }
		asked = false;
	}

	// Il battito: l'altro telefono capisce da qui che ci siamo ancora.
	setInterval(() => {
		if (channel !== null && channel.readyState === 'open') channel.send('hb');
	}, 1000);

	setInterval(() => {
		chip.classList.toggle('on', fresh());
		if (room && fresh()) met = true;
		awake(fresh());
		if (room) status.textContent = fresh() ? 'Connected. You can close this and fly.' : 'Waiting… Both phones must be on the same Wi-Fi.';
	}, 500);
}());
