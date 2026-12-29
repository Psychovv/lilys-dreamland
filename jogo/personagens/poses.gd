class_name Poses
## O jeito do corpo de cada personagem em cada lugar. A posição no mapa fica em dados/lugares.gd.
## baixa: quanto o corpo desce por causa das pernas dobradas.
## rosto (opcional): a cara (personagens/expressoes.gd), ou um roteiro [cara, segundos à vista, próxima cara].
## encara (opcional): quanto o rosto se vira para a câmera, de 0 a 1. O normal é 1, e aí "cabeca" é só o ajuste por cima.
## alvo (opcional): para onde o rosto e o olho apontam, um ponto da sala, em vez da câmera.
## olho (opcional): quanto o olho segue a câmera, de 0 a 1. O normal é 1, ou 0 quando tem alvo ou "encara" é 0.
## escuro (opcional): a luz da sala não pega nele, só a dele.   brilho (opcional): o olho aceso no escuro.
## tranco (opcional): o que soma na pose quando ele treme (Animatronico.tremer). A cabeça pula entre a pose e isto, sem passar pelo meio.
## luz e cor (opcionais): a luz dura que pega só nele: Vector3(graus para o lado, graus para cima, força). Lado positivo é a direita da tela.
## Ângulos das juntas em graus: x inclina para a frente, y para o lado (positivo = direita da tela), z gira. "palp" x fecha a pálpebra.

const ANDANDO := {
	"coxaE": Vector3(-22, 0, 0), "canelaE": Vector3(26, 0, 0), "peE": Vector3(-4, 0, 0),
	"coxaD": Vector3(14, 0, 0), "canelaD": Vector3(10, 0, 0), "peD": Vector3(-22, 0, 0),
}
const ENGATINHANDO := {
	"quadril": Vector3(80, 0, 0), "tronco": Vector3(4, 0, 0), "pescoco": Vector3(-14, 0, 0), "cabeca": Vector3(4, 6, 0),
	"bracoE": Vector3(-118, 6, 0), "antebracoE": Vector3(-30, 0, 0), "bracoD": Vector3(-86, -6, 0), "antebracoD": Vector3(-60, 0, 0),
	"coxaE": Vector3(-80, 0, 0), "canelaE": Vector3(80, 0, 0), "coxaD": Vector3(-90, 0, 0), "canelaD": Vector3(90, 0, 0),
}

const AGACHADA := { ## a coruja, com os joelhos dobrados
	"coxaE": Vector3(-24, -3, 0), "canelaE": Vector3(46, 0, 0), "peE": Vector3(-22, 0, 0),
	"coxaD": Vector3(-10, 5, 0), "canelaD": Vector3(34, 0, 0), "peD": Vector3(-24, 0, 0),
}

const RASTEJANDO := { ## a coruja de bruços: um braço puxa, o outro e as pernas vêm largados
	"quadril": Vector3(84, 0, 0), "tronco": Vector3(-6, 0, 0), "pescoco": Vector3(-10, 0, 0),
	"bracoE": Vector3(-172, 8, 0), "antebracoE": Vector3(-14, 0, 0), "maoE": Vector3(-20, 0, 0), "bracoD": Vector3(-40, -40, 0), "antebracoD": Vector3(-70, 0, 0),
	"coxaE": Vector3(4, 14, 0), "canelaE": Vector3(4, 0, 0), "peE": Vector3(50, 0, 0), "coxaD": Vector3(-6, -34, 0), "canelaD": Vector3(6, 40, 0), "peD": Vector3(50, 0, 0),
}

const SOLTO := {"bracoE": Vector3(-6, 8, 0), "bracoD": Vector3(-6, -8, 0)} ## para lugar que ainda não tem pose

const LUZ := Vector3(62, 34, 5.0)
const COR_LUZ := Color(0.86, 0.90, 1.0)
const LUZ_CAMERA := 1.05 ## força da luz dura de todos nas câmeras. Menor é mais escuro
const LUZ_COLADO := 1.35 ## e de quem está com o rosto colado na câmera
const FOCO_CAMERA := 25.0 ## e o facho fecha no rosto e no peito, em graus

const POSES := {
	"lily": {
		# no palco: desligada, olhando para longe. De vez em quando ("raro", em noite.gd) as duas viram para a câmera
		&"palco": {"luz": Vector3(84, 48, 3.6), "alvo": Vector3(-3.4, 1.0, 4.0), "pose": {
			"tronco": Vector3(4, 0, 0), "bracoE": Vector3(-20, 10, 0), "antebracoE": Vector3(-64, 0, 10), "bracoD": Vector3(-3, -7, 0), "antebracoD": Vector3(-10, 0, 0), "cabeca": Vector3(4, -7, 0), "palp": Vector3(12, 0, 0)}},
		# na frente da câmera, contra a luz: só o contorno
		&"salao": {"escuro": true, "luz": Vector3(152, 38, 5.5), "pose": {
			"tronco": Vector3(8, 4, 0), "cabeca": Vector3(4, 15, 0), "bracoE": Vector3(-4, 7, 0), "bracoD": Vector3(-14, -7, 0)}},
		# sobe pela beirada de baixo da imagem: as orelhas e um olho
		&"salao.b": {"luz": Vector3(-112, 26, 5.0), "pose": {
			"tronco": Vector3(8, 0, 0), "cabeca": Vector3(0, -14, 0), "bracoE": Vector3(-6, 8, 0), "bracoD": Vector3(-6, -8, 0)}},
		# lá no fundo, só o olho aceso
		&"duto": {"engatinha": true, "brilho": 2.2, "luz": Vector3(-70, 15, 0.5), "pose": {"cabeca": Vector3(0, 16, 0)}},
		# cara colada na câmera do duto, metade no escuro
		&"duto2": {"engatinha": true, "luz": Vector3(104, 12, 4.5), "pose": {
			"antebracoE": Vector3(-20, 0, 0), "antebracoD": Vector3(-55, 0, 0), "cabeca": Vector3(6, -15, 0), "boca": Vector3(6, 0, 0), "palp": Vector3(6, 0, 0)}},
		# espia pelo canto da ventilação, com metade do rosto. O corpo fica no escuro
		&"grade": {"luz": Vector3(-70, 4, 0.7), "cor": Color(1, 0.86, 0.70), "brilho": 0.15, "pose": {
			"quadril": Vector3(80, 0, 0), "pescoco": Vector3(-16, 0, 0), "cabeca": Vector3(3, 26, 0), "boca": Vector3(8, 0, 0),
			"bracoE": Vector3(-14, 0, 0), "antebracoE": Vector3(-20, 0, 0), "bracoD": Vector3(-14, 0, 0), "antebracoD": Vector3(-20, 0, 0)}},
		# no escuro do duto, só os olhos acesos
		&"vulto": {"escuro": true, "luz": Vector3.ZERO, "brilho": 0.9, "pose": {
			"quadril": Vector3(80, 0, 0), "pescoco": Vector3(-16, 0, 0), "cabeca": Vector3(3, 17, 0),
			"bracoE": Vector3(-126, -20, 0), "antebracoE": Vector3(-8, 0, 0), "bracoD": Vector3(-126, 20, 0), "antebracoD": Vector3(-8, 0, 0)}},
		&"apagao": {"pose": {
			"cabeca": Vector3(6, -14, 0), "boca": Vector3(12, 0, 0), "bracoE": Vector3(-6, 8, 0), "bracoD": Vector3(-6, -8, 0)}},
	},
	"lola": {
		&"palco": {"luz": Vector3(-84, 48, 3.6), "alvo": Vector3(3.2, 1.0, 4.0), "pose": {
			"tronco": Vector3(4, 0, 0), "bracoD": Vector3(-10, -34, 0), "antebracoD": Vector3(-40, -50, 0), "bracoE": Vector3(-14, 9, 0), "antebracoE": Vector3(-58, 0, 0), "cabeca": Vector3(4, 8, 0), "palp": Vector3(12, 0, 0), "orelhaE2": Vector3(28, 0, 0)}},
		# em pé ao lado da mesa, com a cabeça tombada
		&"salao": {"luz": Vector3(-108, 30, 6.5), "pose": {
			"tronco": Vector3(8, -4, 0), "pescoco": Vector3(6, 0, 0), "cabeca": Vector3(4, -19, 0), "bracoE": Vector3(-2, 5, 0), "bracoD": Vector3(-24, -7, 0), "antebracoD": Vector3(-30, 0, 0), "orelhaD2": Vector3(34, 0, 0)}},
		# lá no fundo, contra a luz da porta, com o pescoço quebrado para o lado
		&"salao.b": {"escuro": true, "luz": Vector3(150, 26, 7.0), "pose": {
			"pescoco": Vector3(4, 20, 0), "cabeca": Vector3(4, 34, 0), "bracoE": Vector3(-2, 5, 0), "bracoD": Vector3(-2, -5, 0), "orelhaD2": Vector3(34, 0, 0)}},
		# de costas, parada na bancada. Não se vira
		&"cozinha.b": {"luz": Vector3(124, 44, 5.0), "encara": 0.0, "pose": {
			"tronco": Vector3(10, 0, 0), "pescoco": Vector3(14, 0, 0), "cabeca": Vector3(16, 12, 0), "bracoE": Vector3(-26, 6, 0), "antebracoE": Vector3(-40, 0, 0), "bracoD": Vector3(-2, -5, 0), "orelhaE2": Vector3(26, 0, 0)}},
		# de frente, a cabeça tombada e a boca aberta: metade da cara no escuro
		&"cozinha": {"luz": Vector3(112, 18, 5.4), "pose": {
			"tronco": Vector3(8, 0, 0), "cabeca": Vector3(4, 24, 0), "boca": Vector3(15, 0, 0), "orelhaE2": Vector3(26, 0, 0)}},
		# encostada na parede, metade da cara no escuro. Daqui ela vai para a porta, e treme
		&"corredor_e.b": {"escuro": true, "luz": Vector3(150, 36, 8.0), "tranco": {"cabeca": Vector3(-10, -70, 26), "pescoco": Vector3(0, -30, 0)}, "pose": {
			"tronco": Vector3(4, 0, 0), "pescoco": Vector3(4, 16, 0), "cabeca": Vector3(4, 36, 0), "bracoE": Vector3(-2, 4, 0), "bracoD": Vector3(-2, -4, 0), "orelhaE2": Vector3(30, 0, 0)}},
		&"corredor_e": {"luz": Vector3(112, 22, 5.0), "tranco": {"cabeca": Vector3(-10, -48, 26), "boca": Vector3(20, 0, 0), "pescoco": Vector3(0, -8, 0)}, "pose": {
			"quadril": Vector3(0, 3, 0), "tronco": Vector3(10, 6, 0), "pescoco": Vector3(6, 4, 0), "cabeca": Vector3(4, 16, 0), "bracoE": Vector3(-3, 6, 0), "bracoD": Vector3(-18, -6, 0), "antebracoD": Vector3(-24, 0, 0), "orelhaD2": Vector3(35, 0, 0)}},
		# metade atrás do batente, o corpo pendendo para dentro
		&"porta_e": {"luz": Vector3(62, 46, 4.2), "pose": {
			"quadril": Vector3(0, 5, 0), "tronco": Vector3(6, 13, 0), "pescoco": Vector3(0, 5, 0), "cabeca": Vector3(3, 14, 0), "palp": Vector3(7, 0, 0),
			"bracoD": Vector3(-34, -6, 0), "antebracoD": Vector3(-42, 0, 0), "bracoE": Vector3(-6, 8, 0), "boca": Vector3(4, 0, 0), "orelhaE2": Vector3(30, 0, 0)}},
	},
	"kiki": {
		# o corpo virado para outro lado e o pescoço dobrado para olhar
		&"playground": {"luz": Vector3(-104, 30, 6.5), "pose": {
			"tronco": Vector3(10, 0, 0), "pescoco": Vector3(20, -24, 0), "cabeca": Vector3(4, -16, 0), "bracoE": Vector3(-34, 10, 0), "antebracoE": Vector3(-52, 0, 0), "bracoD": Vector3(-8, -8, 0), "antebracoD": Vector3(-18, 0, 0)}},
		# parada na porta do fundo, alta demais para ela, com a cabeça deitada no ombro: o contorno e os olhos
		&"playground.b": {"escuro": true, "brilho": 2.0, "luz": Vector3(-146, 30, 8.0), "pose": {
			"pescoco": Vector3(6, 30, 0), "cabeca": Vector3(4, 52, 0), "bracoE": Vector3(-2, 4, 0), "bracoD": Vector3(-2, -4, 0)}},
		# atrás do escorregador, só o pescoço comprido passa por cima
		&"playground.c": {"luz": Vector3(-100, 24, 7.0), "pose": {
			"pescoco": Vector3(8, -18, 0), "cabeca": Vector3(4, -26, 0), "bracoE": Vector3(-2, 4, 0), "bracoD": Vector3(-2, -4, 0)}},
		# o pescoço entra deitado pela beirada da imagem
		&"playground2.b": {"luz": Vector3(-104, 30, 5.2), "pose": {
			"pescoco": Vector3(8, 0, 0), "cabeca": Vector3(0, 0, 10), "boca": Vector3(7, 0, 0)}},
		# e às vezes desce do teto, de ponta-cabeça
		&"playground2.c": {"luz": Vector3(106, 16, 5.2), "pose": {
			"pescoco": Vector3(8, 0, 0), "cabeca": Vector3(0, 0, -8), "boca": Vector3(14, 0, 0)}},
		# passa de perfil na frente da câmera e só o olho vira
		&"playground2": {"luz": Vector3(-108, 16, 5.4), "pose": {
			"tronco": Vector3(10, 0, 0), "pescoco": Vector3(16, 10, 0), "cabeca": Vector3(6, -7, 24), "palp": Vector3(12, 0, 0), "boca": Vector3(3, 0, 0)}},
		# curvada para caber no corredor, com a cara na altura da câmera. Daqui ela vai para a porta, e treme
		# no fim do corredor, contra a lâmpada: o pescoço dobrado porque ela não cabe
		&"corredor_d.b": {"escuro": true, "brilho": 1.6, "luz": Vector3(-146, 36, 9.0), "tranco": {"cabeca": Vector3(-8, -60, 0), "pescoco": Vector3(4, -40, 0)}, "pose": {
			"pescoco": Vector3(10, 36, 0), "cabeca": Vector3(4, 62, 0), "bracoE": Vector3(-2, 4, 0), "bracoD": Vector3(-2, -4, 0)}},
		# o pescoço atravessa o corredor na frente da câmera
		&"corredor_d.c": {"luz": Vector3(104, 26, 5.2), "tranco": {"cabeca": Vector3(-8, 40, -24), "boca": Vector3(20, 0, 0)}, "pose": {
			"pescoco": Vector3(8, 0, 0), "cabeca": Vector3(0, 0, -10), "boca": Vector3(4, 0, 0)}},
		&"corredor_d": {"luz": Vector3(-110, 24, 5.0), "tranco": {"cabeca": Vector3(-8, 52, -24), "boca": Vector3(20, 0, 0), "pescoco": Vector3(6, 16, 0)}, "pose": {
			"quadril": Vector3(6, 0, 0), "tronco": Vector3(16, 0, 0), "pescoco": Vector3(26, -10, 0), "cabeca": Vector3(0, -18, 0), "bracoE": Vector3(-14, 6, 0), "bracoD": Vector3(-30, -8, 0), "antebracoD": Vector3(-30, 0, 0)}},
		# desce por cima do batente, de ponta-cabeça, olhando direto para você
		&"porta_d.b": {"luz": Vector3(-64, 10, 4.2), "pose": {
			"pescoco": Vector3(10, 0, 0), "cabeca": Vector3(4, 10, 0), "boca": Vector3(12, 0, 0), "bracoE": Vector3(-4, 4, 0), "bracoD": Vector3(-4, -4, 0)}},
		# estica o pescoço para dentro e procura, sem achar você
		&"porta_d": {"luz": Vector3(-60, 46, 4.2), "alvo": Vector3(-0.6, 1.2, -1.6), "pose": {
			"quadril": Vector3(2, -3, 0), "tronco": Vector3(8, -9, 0), "pescoco": Vector3(12, -22, 0), "cabeca": Vector3(4, 14, 0), "palp": Vector3(6, 0, 0),
			"bracoE": Vector3(-36, 8, 0), "antebracoE": Vector3(-44, 0, 0), "bracoD": Vector3(-6, -8, 0)}},
	},
	"cao": {
		# acena parado: a mão nunca desce
		&"sala_jogos": {"luz": Vector3(-106, 30, 6.2), "pose": {
			"bracoE": Vector3(-10, 78, 0), "antebracoE": Vector3(-6, 62, 0), "bracoD": Vector3(-5, -7, 0), "cabeca": Vector3(2, -13, 0), "palp": Vector3(8, 0, 0)}},
		# perto demais, só metade da cara
		&"sala_jogos.b": {"luz": Vector3(-114, 18, 5.2), "pose": {
			"bracoE": Vector3(-3, 6, 0), "bracoD": Vector3(-3, -6, 0), "cabeca": Vector3(2, -16, 0), "palp": Vector3(4, 0, 0)}},
		&"salao.b": {"escuro": true, "brilho": 3.0, "luz": Vector3(158, 30, 3.6), "pose": {
			"bracoE": Vector3(-3, 6, 0), "bracoD": Vector3(-3, -6, 0), "cabeca": Vector3(4, 26, 0)}},
		&"corredor_e.b": {"escuro": true, "brilho": 2.0, "luz": Vector3(150, 36, 7.5), "pose": {
			"bracoE": Vector3(-3, 6, 0), "bracoD": Vector3(-3, -6, 0), "cabeca": Vector3(4, 0, 0)}},
		# entre as mesas, no escuro: o contorno e os dois olhos
		&"salao": {"escuro": true, "brilho": 4.0, "luz": Vector3(160, 30, 2.2), "pose": {
			"bracoE": Vector3(-3, 6, 0), "bracoD": Vector3(-3, -6, 0), "cabeca": Vector3(4, 12, 0)}},
		# de pé atrás do bolo, com a luz das velas por baixo e as mãos quase juntas, no meio de uma palma
		&"festas": {"luz": Vector3(-24, -34, 5.4), "cor": Color(1.0, 0.62, 0.30), "pose": {
			"tronco": Vector3(10, 0, 0), "bracoE": Vector3(-44, -6, 0), "antebracoE": Vector3(-58, -26, 0), "bracoD": Vector3(-44, 6, 0), "antebracoD": Vector3(-58, 26, 0), "cabeca": Vector3(4, 0, 14)}},
		&"festas.b": {"luz": Vector3(112, 14, 5.0), "pose": {
			"bracoE": Vector3(-3, 6, 0), "bracoD": Vector3(-3, -6, 0), "cabeca": Vector3(2, 12, -6), "palp": Vector3(4, 0, 0)}},
		&"corredor_e": {"luz": Vector3(110, 26, 4.8), "pose": {
			"tronco": Vector3(8, 0, 0), "bracoE": Vector3(-3, 6, 0), "bracoD": Vector3(-3, -6, 0), "cabeca": Vector3(4, 22, 0), "boca": Vector3(8, 0, 0)}},
		# de frente, no meio da porta, sem disfarçar
		&"porta_e": {"luz": Vector3(70, 48, 4.2), "pose": {
			"quadril": Vector3(4, 5, 0), "tronco": Vector3(10, 12, 0), "bracoE": Vector3(-4, 6, 0), "bracoD": Vector3(-4, -6, 0), "cabeca": Vector3(4, 18, 0), "boca": Vector3(9, 0, 0)}},
	},
	"ed": {
		# largado no chão, sentado como peça quebrada
		&"estoque": {"luz": Vector3(42, 56, 6.0), "encara": 0.0, "baixa": 0.72, "pose": {
			"quadril": Vector3(-6, 3, 0), "tronco": Vector3(20, 8, 0), "pescoco": Vector3(14, 0, 0), "cabeca": Vector3(26, 14, 0), "palp": Vector3(18, 0, 0), "bracoE": Vector3(-6, 8, 0), "antebracoE": Vector3(-10, 0, 0), "bracoD": Vector3(-30, -10, 0), "antebracoD": Vector3(-20, 0, 0), "coxaE": Vector3(-84, 8, 0), "canelaE": Vector3(6, 0, 0), "peE": Vector3(-10, 8, 0), "coxaD": Vector3(-88, -10, 0), "canelaD": Vector3(14, 0, 0), "peD": Vector3(-14, -10, 0)}},
		# levantou: a cara colada na câmera. Dá um tranco ao acordar
		&"estoque2": {"luz": Vector3(108, 18, 7.4), "tranco": {"cabeca": Vector3(-6, -50, -20), "boca": Vector3(16, 0, 0)}, "pose": {
			"tronco": Vector3(10, 0, 0), "cabeca": Vector3(6, 18, 10), "boca": Vector3(12, 0, 0)}},
		&"corredor_d": {"luz": Vector3(50, 55, 5.0), "pose": {
			"quadril": Vector3(14, 0, 0), "tronco": Vector3(16, -8, 0), "cabeca": Vector3(3, 8, 0), "boca": Vector3(22, 0, 0),
			"bracoE": Vector3(-105, 8, 0), "antebracoE": Vector3(-25, 0, 0), "bracoD": Vector3(-85, -14, 0), "antebracoD": Vector3(-40, 0, 0)}},
		&"porta_d": {"luz": Vector3(-64, 42, 4.6), "pose": {
			"quadril": Vector3(10, -4, 0), "tronco": Vector3(20, -10, 0), "cabeca": Vector3(0, -18, 0), "boca": Vector3(24, 0, 0), "bracoE": Vector3(-95, 10, 0), "antebracoE": Vector3(-30, 0, 0),
			"bracoD": Vector3(-78, -10, 0), "antebracoD": Vector3(-45, 0, 0), "coxaE": Vector3(-35, 0, 0), "canelaE": Vector3(35, 0, 0)}},
	},
	"coruja": {
		# estágios na passagem da oficina: no primeiro ela está fora da vista
		&"oficina": {"escuro": true, "luz": Vector3.ZERO, "pose": {}},
		# um brilho de olho, lá no fundo
		&"oficina2": {"escuro": true, "luz": Vector3.ZERO, "brilho": 4.0, "baixa": 0.055, "agacha": true, "pose": {"tronco": Vector3(14, 0, 0), "cabeca": Vector3(4, 12, 0)}},
		# metade da cara e a garra no batente
		&"oficina3": {"escuro": true, "brilho": 0.12, "luz": Vector3(-72, 30, 3.0), "baixa": 0.055, "agacha": true, "pose": {
			"tronco": Vector3(12, -4, 0), "cabeca": Vector3(4, -16, 0), "boca": Vector3(-4, 0, 0),
			"bracoE": Vector3(-14, 10, 0), "antebracoE": Vector3(-34, 0, 8), "bracoD": Vector3(-74, 4, 0), "antebracoD": Vector3(-30, 0, 0)}},
		# meio corpo para fora, a cabeça torta demais
		&"oficina4": {"escuro": true, "brilho": 0.3, "luz": Vector3(-66, 24, 4.0), "baixa": 0.055, "agacha": true, "pose": {
			"tronco": Vector3(26, -12, 0), "cabeca": Vector3(6, -78, 0), "boca": Vector3(8, 0, 0),
			"bracoE": Vector3(-34, 14, 0), "antebracoE": Vector3(-50, 0, 8), "bracoD": Vector3(-70, 0, 0), "antebracoD": Vector3(-36, 0, 0)}},
		# largada no chão onde a imagem voltou, com a cabeça deitada demais
		&"cozinha": {"rasteja": true, "brilho": 0.25, "luz": Vector3(-40, 68, 3.6), "pose": {"cabeca": Vector3(0, 84, 0), "boca": Vector3(10, 0, 0)}},
		&"salao": {"rasteja": true, "brilho": 0.25, "luz": Vector3(-40, 50, 5.4), "pose": {"cabeca": Vector3(-8, 104, 0)}},
		&"corredor_e": {"rasteja": true, "brilho": 0.25, "luz": Vector3(-60, 60, 4.0), "pose": {"cabeca": Vector3(0, 70, 0), "boca": Vector3(14, 0, 0)}},
		&"corredor_d": {"rasteja": true, "brilho": 0.25, "luz": Vector3(60, 60, 4.0), "pose": {"cabeca": Vector3(0, -110, 0), "boca": Vector3(14, 0, 0)}},
		# nas portas só aparece um pedaço
		# esquerda: ainda no chão, metade da cara encostada no piso e a garra já do lado de dentro
		&"porta_e": {"rasteja": true, "brilho": 0.2, "luz": Vector3(70, 40, 3.0), "pose": {"cabeca": Vector3(0, 80, 0), "boca": Vector3(12, 0, 0)}},
		# direita: subiu no batente, a cabeça desce de ponta-cabeça
		&"porta_d": {"baixa": 0.052, "agacha": true, "brilho": 0.2, "luz": Vector3(-70, 20, 3.0), "pose": {
			"tronco": Vector3(16, -30, 0), "pescoco": Vector3(0, -24, 0), "cabeca": Vector3(3, -158, 0), "boca": Vector3(12, 0, 0),
			"bracoE": Vector3(-46, 16, 0), "antebracoE": Vector3(-44, 0, 0), "bracoD": Vector3(4, 0, 0), "antebracoD": Vector3(-14, 0, 0)}},
	},
}


## Pose de um lugar: a própria, a emprestada em Lugares ("como") ou em pé com os braços soltos.
static func de(id: String, lugar: StringName) -> Dictionary:
	var p: Dictionary = POSES[id]
	return p.get(lugar, p.get(Lugares.como(id, lugar), {"pose": SOLTO}))


## Coloca o boneco no lugar, na pose certa. `camera` é usada por quem encara o jogador. Com `raro`, quem olharia para outro lado encara também.
static func colocar(b: Animatronico, id: String, lugar: StringName, no_sala: Node3D, camera: Vector3, raro := false) -> void:
	Lugares.por(b, id, lugar, no_sala, camera)
	var d := de(id, lugar)
	if raro and d.has("alvo"):
		d = d.duplicate()
		d.erase("alvo")
	b.tranco = d.get("tranco", {})
	# pernas dobradas: desce o corpo para o pé encostar no chão, sem levar a sombra junto
	var baixa := float(d.get("baixa", 0.0))
	b.global_position.y -= baixa
	b.sombra.position.y = 0.012 + baixa / b.scale.y
	var p := {}
	if d.get("anda", false):
		p.merge(ANDANDO)
	if d.get("agacha", false):
		p.merge(AGACHADA)
	if d.get("engatinha", false):
		p.merge(ENGATINHANDO)
	if d.get("rasteja", false):
		p.merge(RASTEJANDO)
	p.merge(d.pose, true)
	b.sombra.visible = not d.get("engatinha", false) and not d.get("rasteja", false) and lugar != &"grade" and not Lugares.colado(id, lugar)
	b.encarar(camera, 0.0)
	b.posar(p, true)
	b.expressao(d.get("rosto", &"neutro"), true)
	Lugares.aproximar(b, id, lugar, no_sala)
	var alvo := no_sala.to_global(d.alvo) if d.has("alvo") else camera
	b.persegue = d.get("olho", 0.0 if d.has("alvo") or d.get("encara", 1.0) <= 0.0 else 1.0)
	b.olho_acoes("brilho", d.get("brilho", 0.0))
	b.encarar(alvo, d.get("encara", 1.0))
	Lugares.aproximar(b, id, lugar, no_sala) # virar a cabeça tira o rosto do lugar


## A luz dura de cada um naquele lugar: [graus para o lado, graus para cima, força] e a cor.
static func iluminar(b: Animatronico, id: String, lugar: StringName, camera: Vector3, camada: int) -> void:
	var d := de(id, lugar)
	var l: Vector3 = d.get("luz", Vector3.ZERO if lugar == &"apagao" else LUZ)
	var na_camera := Lugares.sala(lugar) != &"escritorio"
	if na_camera:
		l.z *= LUZ_COLADO if Lugares.colado(id, lugar) else LUZ_CAMERA
	b.iluminar(camera, l, d.get("cor", COR_LUZ), camada, FOCO_CAMERA if na_camera and not d.get("rasteja", false) else 34.0)
