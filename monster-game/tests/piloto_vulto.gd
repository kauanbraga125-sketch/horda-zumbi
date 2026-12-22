extends RefCounted
## Só usado pelo teste, escolhe o instante de pressionar e soltar o botão.
var acionado:=-1.
var soltar:=-1.
var queda_planejada:=false
var pad:=-1.
var divisa:=-1.
var alvo:=-1.
var gatilho:=-1.
func escolher(d)->int:
	if d.atraso>0.: return -1 if d.segurando else 0
	if d.segurando and d.idade>=soltar:return -1
	if d.segurando:return 0
	if d.fase<3:
		if d.aparencia()==1 or d.tempo>[.59,0.,.62,.365][d.aparencia()] or d.idade-acionado<.91:return 0
		acionado=d.idade
		soltar=d.idade+(.034 if d.poder==3 else .62)
		return 1
	if not d.sky.active:
		if d.ate_mola()<.57 and pad!=d.sky.pad_world:
			pad=d.sky.pad_world
			soltar=d.idade+.048
			return 1
		return 0
	if queda_planejada and d.lancamentos==1 and d.acertos>=2:return 0
	var tempo:float=d.proxima-d.idade
	if d.proxima!=alvo:
		alvo=d.proxima
		var melhor:=INF
		var s=d.sky
		var grav:float=s.GRAVITY
		for i in range(roundi(tempo*120.)):
			var u:=float(i)/120.
			if u<s.cooldown or u<.32:continue
			var v:float=maxf(850.,s.velocity-grav*u)
			var h:float=s.altitude+s.velocity*u-.5*grav*u*u
			var altura:float=h+v*(tempo-u)-.5*grav*(tempo-u)*(tempo-u)
			var custo:=absf(altura-d.altura_alvo)
			if custo<melhor:
				melhor=custo
				gatilho=d.idade+u
	if d.idade>=gatilho and divisa!=alvo:
		divisa=alvo
		soltar=d.idade+.05
		return 1
	return 0
