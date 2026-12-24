// Il secondo giocatore, dalla parte di chi gioca: il pulsante «2P» apre una stanza con un codice; il telefono dell'amico (joy.html)
// lascia lì la sua richiesta, questa pagina risponde, e da quel momento i due si parlano da soli (WebRTC). Il punto d'incontro è
// incontro.php, accanto al gioco: ci passa solo lo scambio iniziale, mai la levetta.
// Il gioco legge window.auroraDue.read() a ogni fotogramma (scripts/services/remote_pad.gd) e dice con screen() dove si è.
// La riga che passa è quella di joy.js: dito e tasti del secondo giocatore.
(function () {
	'use strict';

	const MEET = 'incontro.php';
	let stick = '';
	let at = -1e9;
	const fresh = () => performance.now() - at < 1500;
	const api = window.auroraDue = { read: () => (fresh() ? stick : ''), screen: () => {}, can: () => false, open: () => {} };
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
	const close = add(card, 'button', 'Close');
	how.hidden = code.hidden = status.hidden = true;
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

	let channel = null;
	let peer = null;
	let seen = null;
	let room = '';
	const linked = () => channel !== null && channel.readyState === 'open' && fresh();

	async function answer(offer) {
		if (peer) peer.close();
		channel = null;
		peer = new RTCPeerConnection();
		const pc = peer;
		pc.ondatachannel = (event) => {
			channel = event.channel;
			channel.onmessage = (message) => {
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

	// Finché non c'è nessuno collegato si guarda nella stanza se è arrivata una richiesta.
	async function host() {
		for (;;) {
			if (!linked() && !document.hidden) {
				try {
					const found = await meet({ do: 'read', code: room });
					if (found.offer && found.offer.id !== seen) {
						seen = found.offer.id;
						await answer(found.offer);
					}
				} catch (e) {
					console.warn('2P', e.message);
					if (e.gone) await open();
				}
			}
			await wait(1500);
		}
	}

	async function open() {
		room = (await meet({ do: 'open' })).code;
		code.textContent = room;
	}

	invite.addEventListener('click', async () => {
		invite.disabled = true;
		try {
			await open();
		} catch (e) {
			status.hidden = false;
			status.textContent = 'The site did not answer. Sign in to tornil.it again, then retry.';
			invite.disabled = false;
			return;
		}
		invite.hidden = join.hidden = true;
		how.hidden = code.hidden = status.hidden = false;
		host();
	});

	setInterval(() => {
		chip.classList.toggle('on', fresh());
		if (room) status.textContent = fresh() ? 'Connected. You can close this and fly.' : 'Waiting… Both phones must be on the same Wi-Fi.';
	}, 500);
}());
