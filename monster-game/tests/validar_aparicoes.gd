extends SceneTree
## Checagem das aparições decorativas. Não inicializa a campanha nem carrega o perfil.
const Arte=preload("res://scripts/torre_aparicoes.gd")
var donos:={}
var erros:=0
var medidas:=0

func conferir(ok:bool,msg:String)->void:
	medidas+=1
	if not ok:
		erros+=1
		push_error(msg)

func incluir(id:int,setor:int)->void:
	conferir(id>=0 and id<Arte.Ator.size(),"Índice fora do elenco")
	conferir(not donos.has(id),"Repetição na rota de duas voltas ou entre mapas, índice %d"%id)
	donos[id]=setor
	if Arte.GRUPOS.has(id):incluir(Arte.GRUPOS[id],setor)

func _initialize()->void:
	for setor in 3:
		var planos:={}
		for volta in [1,2]:
			for indice in 8:
				var ficha:=Arte.roteiro(setor,volta,indice)
				incluir(ficha[0],setor)
				planos[ficha[1]]=true
				conferir(ficha[2]>=72. and ficha[2]<=300.,"Altura fora dos planos de cena")
		conferir(planos.size()==4,"Falta um plano de profundidade no setor %d"%setor)
		for volta in range(3,11):
			var vistos:={}
			for indice in 8:
				var id:int=Arte.roteiro(setor,volta,indice)[0]
				conferir(not vistos.has(id) and donos.get(id,-1)==setor,"Elenco de reposição inválido")
				vistos[id]=true
	for plano in Arte.CANAL:
		var anterior:=-1000.
		for cena in plano:
			incluir(cena[0],3)
			conferir(cena[1]>anterior and cena[1]<Arte.REFLUXO,"Ordem incorreta no canal")
			anterior=cena[1]
	conferir(donos.size()==64 and Arte.REGIOES.size()==63,"Aparições não distribuídas")
	conferir(donos.get(Arte.Ator.MERGULHADOR)==3,"Mergulhador fora da água")
	for folha in Arte.FOLHAS.size():
		var img:=Image.new()
		var nome:String=Arte.FOLHAS[folha]
		var arq:="res://assets/art/avenida/badalada-"+nome+".webp"
		conferir(img.load_webp_from_buffer(FileAccess.get_file_as_bytes(arq))==OK,nome)
		if img.is_empty():continue
		var todo:=Rect2(Vector2.ZERO,img.get_size())
		for j in 9:
			var uv:Rect2=Arte.REGIOES[folha*9+j]
			conferir(todo.encloses(uv) and uv.has_area(),"Recorte fora de "+nome)
			var ultimo:=false
			for x in range(int(uv.position.x),int(uv.end.x)):
				if img.get_pixel(x,int(uv.end.y)-1).a>.38:
					ultimo=true
					break
			conferir(ultimo,"Há transparência sob a base de %s, figura %d"%[nome,j])
	var dist:=[0,0,0,0]
	for i in donos:dist[donos[i]]+=1
	print("ELENCO total=",donos.size()," distribuicao=",dist," verificacoes=",medidas," erros=",erros)
	quit(int(erros!=0))

