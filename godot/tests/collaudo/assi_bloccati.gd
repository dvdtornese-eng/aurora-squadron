extends SceneTree
## Boss con la vita divisa tra le parti (quadri 2, 5, 10): caduti tutti gli assi il boss deve morire, con ogni pilota e ogni arma.
## godot --headless --path . --script res://tests/collaudo/assi_bloccati.gd

func _init() -> void:
	var bloccati := 0
	var prove := 0
	for q: int in [2, 5, 10]:
		for pilota in Campaign.PILOT_IDS:
			for arma in range(1, 7):
				var s := Sim.new(Campaign.pilot(pilota))
				s.start(q)
				BossFight.begin(s)
				var b := s.boss
				b.phase = Boss.Phase.FIGHT
				s.boost = arma - 1
				var colpi := 0
				while b.parts_alive() > 0 and colpi < 5000:
					for p in b.parts:
						if p.alive:
							BossFight.hit(s, p.x, p.y, s.pilot.damage)
							break
					colpi += 1
				prove += 1
				if b.phase != Boss.Phase.DYING:
					bloccati += 1
					if bloccati <= 6:
						print("BLOCCATO quadro %d %s arma %d: assi vivi %d, vita rimasta %.17f" % [q, pilota, arma, b.parts_alive(), b.hp])
	print("%s: %d bloccati su %d" % ["ERRORI" if bloccati else "TUTTO BENE", bloccati, prove])
	quit(1 if bloccati else 0)
