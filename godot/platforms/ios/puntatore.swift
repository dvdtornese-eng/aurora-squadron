// Sul Mac il gioco è l'app per iPad, e Godot su iOS non sa dov'è il puntatore finché non si preme, né vede lo scorrimento con due dita, e perde il rilascio dei tasti.
// Qui lo si dice al gioco, che ne fa un mouse vero: scripts/native/mac_pointer.gd. Su iPhone e iPad non parte.
import UIKit
import UIKit.UIGestureRecognizerSubclass

private final class Puntatore: UIGestureRecognizer, UIPointerInteractionDelegate {
	static let uno = Puntatore()
	private var dove = CGPoint(x: -1, y: -1)
	private var tasto = 0
	private var scorsi: CGFloat = 0
	private var freccia: UIPointerInteraction?
	private var nascosta = false

	/// Dov'è il puntatore e di quanto si è scorso, in frazioni della finestra, e il pulsante giù. Sempre lungo uguale: così la memoria è sempre la stessa.
	func segnala() {
		setenv("AURORA_POINTER", String(format: "%+.5f %+.5f %d %+012.4f", max(-9, min(9, dove.x)), max(-9, min(9, dove.y)), tasto, scorsi), 1)
	}

	/// Il gioco la nasconde in volo e la rivuole in pausa e nei menu, anche a mano ferma: per questo si guarda ogni decimo di secondo.
	private func guarda() {
		let via = getenv("AURORA_CURSOR").map { String(cString: $0) == "0" } ?? false
		if via != nascosta {
			nascosta = via
			freccia?.invalidate()
		}
	}

	private func sposta(_ p: CGPoint) {
		guard let v = view, v.bounds.width > 0, v.bounds.height > 0 else { return }
		dove = CGPoint(x: p.x / v.bounds.width, y: p.y / v.bounds.height)
	}

	func segui(_ finestra: UIWindow) {
		let due = UIPanGestureRecognizer(target: self, action: #selector(scorre))
		due.allowedScrollTypesMask = .all
		due.allowedTouchTypes = []
		for gesto in [self, UIHoverGestureRecognizer(target: self, action: #selector(passa)), due] {
			gesto.cancelsTouchesInView = false
			gesto.delaysTouchesEnded = false
			finestra.addGestureRecognizer(gesto)
		}
		if let gioco: AnyClass = NSClassFromString("GDTViewController") { Muro.uno.chiudi(gioco) }
		freccia = UIPointerInteraction(delegate: self)
		(finestra.rootViewController?.view ?? finestra).addInteraction(freccia!)
		Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in MainActor.assumeIsolated { Puntatore.uno.guarda() } }
	}

	func pointerInteraction(_ i: UIPointerInteraction, styleFor r: UIPointerRegion) -> UIPointerStyle? { nascosta ? .hidden() : nil }

	@objc private func passa(_ gesto: UIHoverGestureRecognizer) {
		guard gesto.state == .began || gesto.state == .changed else { return }
		sposta(gesto.location(in: view))
		segnala()
	}

	@objc private func scorre(_ gesto: UIPanGestureRecognizer) {
		scorsi += gesto.translation(in: view).y / max(1, view?.bounds.height ?? 1)
		gesto.setTranslation(.zero, in: view)
		segnala()
	}

	private func premi(_ tocchi: Set<UITouch>, _ quale: Int) {
		guard let t = tocchi.first else { return }
		sposta(t.location(in: view))
		tasto = quale
		segnala()
	}

	private func quale(_ e: UIEvent) -> Int { e.buttonMask.contains(.secondary) ? 2 : e.buttonMask.contains(.button(3)) ? 3 : 1 }

	override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent) { premi(t, quale(e)) }
	override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent) { premi(t, tasto) }
	override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent) { premi(t, 0); state = .failed }
	override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent) { premi(t, 0); state = .failed }
}

/// Godot passa ogni tasto anche a chi viene dopo di lui. Sul Mac, se nessuno lo vuole, il sistema suona e annulla la pressione, e di un tasto
/// annullato Godot non sa nulla: resterebbe premuto per sempre. Qui i tasti si fermano, e uno annullato davvero vale come lasciato.
private final class Muro: UIResponder {
	static let uno = Muro()
	private var dopo: ((AnyObject) -> UIResponder?)?
	private weak var gioco: UIResponder?

	override var next: UIResponder? { gioco.flatMap { dopo?($0) } }
	override func pressesBegan(_ p: Set<UIPress>, with e: UIPressesEvent?) {}
	override func pressesChanged(_ p: Set<UIPress>, with e: UIPressesEvent?) {}
	override func pressesEnded(_ p: Set<UIPress>, with e: UIPressesEvent?) {}
	override func pressesCancelled(_ p: Set<UIPress>, with e: UIPressesEvent?) {}

	func chiudi(_ classe: AnyClass) {
		let segue = #selector(getter: UIResponder.next)
		let lasciato = #selector(UIResponder.pressesEnded(_:with:))
		let annullato = #selector(UIResponder.pressesCancelled(_:with:))
		guard let a = class_getInstanceMethod(classe, segue), let b = class_getInstanceMethod(classe, annullato) else { return }
		typealias Segue = @convention(c) (AnyObject, Selector) -> UIResponder?
		let prima = unsafeBitCast(method_getImplementation(a), to: Segue.self)
		dopo = { prima($0, segue) }
		let muro: @convention(block) (UIResponder) -> UIResponder? = { [unowned self] vc in
			self.gioco = vc
			return self
		}
		let lascia: @convention(block) (UIResponder, NSSet, UIPressesEvent?) -> Void = { vc, tasti, evento in
			_ = vc.perform(lasciato, with: tasti, with: evento)
		}
		class_addMethod(classe, segue, imp_implementationWithBlock(muro), method_getTypeEncoding(a))
		class_addMethod(classe, annullato, imp_implementationWithBlock(lascia), method_getTypeEncoding(b))
	}
}

@_cdecl("aurora_puntatore")
public func auroraPuntatore() {
	guard ProcessInfo.processInfo.isiOSAppOnMac else { return }
	setenv("AURORA_POINTER", "-1 -1 0 0", 1)
	Task { @MainActor in
		var finestra: UIWindow?
		while finestra == nil {
			try? await Task.sleep(nanoseconds: 200_000_000)
			finestra = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
		}
		Puntatore.uno.segui(finestra!)
	}
}
