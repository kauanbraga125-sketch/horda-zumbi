extends RefCounted
## Todos os pontos de interação são desenhados no mesmo espaço da simulação.
const Biblioteca=preload("res://scripts/avenue_art.gd")
const MEL=Color("ffd47c")
const AZUL=Color("62ecff")
const NEVE=Color("fffae4")
const FRIO=Color("ab93ff")
const RUBI=Color("ff4c76")
const MUSGO=Color("91ffcd")
const BREU=Color("08081d")
const ROXO=Color("e583ff")
const BRANCO=Color.WHITE
const TELA=Rect2(0,0,1280,720)
const RODA=Rect2(1450,0,722,716)
const FUS=Rect2(951,0,270,719)
const GUARDIAO=[Rect2(32,149,672,562),Rect2(774,7,589,705),Rect2(1423,0,745,713)]
const PONTE=[Rect2(75,11,338,416),Rect2(522,12,292,415),Rect2(989,14,213,416),Rect2(1360,10,370,417),
	Rect2(116,456,242,422),Rect2(550,454,236,424),Rect2(987,455,192,423),Rect2(1390,453,245,425)]
var tex = {}
var halo:Texture2D
var sombra:Texture2D
var c:Node2D
var font:Font
var fala:Font
var serifa:Font
var rel:=0.

func limpar()->void:
	tex.clear()
	halo=null
	sombra=null
	c=null

func gradiente(redondo:bool)->GradientTexture2D:
	var gr:=Gradient.new()
	gr.offsets=PackedFloat32Array([0.,.15,.46,.8,1.])
	gr.colors=PackedColorArray([BRANCO,Color(1,1,1,.74),Color(1,1,1,.28),Color(1,1,1,.054),Color(1,1,1,0.)])
	var a:=GradientTexture2D.new()
	a.width=192 if redondo else 12
	a.height=192
	a.gradient=gr
	a.fill=GradientTexture2D.FILL_RADIAL if redondo else GradientTexture2D.FILL_LINEAR
	a.fill_from=Vector2(.5,.5) if redondo else Vector2(0,1)
	a.fill_to=Vector2(1,.5) if redondo else Vector2(0,0)
	return a

func carregar_fachada()->Texture2D:
	# Algumas zonas vazias do atlas conservam um véu claro no canal alfa.
	# Normalizar uma só vez, antes de gerar os níveis menores de textura.
	var imagem:=Image.new()
	if imagem.load_webp_from_buffer(FileAccess.get_file_as_bytes(Biblioteca.PATH+"badalada-escadaria.webp"))!=OK:
		push_error("Falha ao carregar a fachada da orla")
		return null
	var dados:=imagem.get_data()
	var opacidade:=PackedByteArray()
	for i in 256:opacidade.append(roundi(255.*smoothstep(86.,217.,i)))
	var recorte:=PackedByteArray()
	for i in 256:recorte.append(roundi(255.*(1.-smoothstep(72.,142.,i))))
	for j in range(3,dados.size(),4):
		var valor:=opacidade[dados[j]]
		# Véu cinza exclusivamente nas frestas entre os galhos, na silhueta
		# do telhado e nos arbustos. Preservar as janelas de cor âmbar.
		if valor>0 and dados[j-3]-dados[j-1]<55:
			valor=mini(valor,recorte[mini(dados[j-3],dados[j-1])])
		dados[j]=valor
	imagem.set_data(imagem.get_width(),imagem.get_height(),false,Image.FORMAT_RGBA8,dados)
	imagem.fix_alpha_edges()
	imagem.generate_mipmaps()
	return ImageTexture.create_from_image(imagem)

func carregar()->void:
	if not tex.is_empty():return
	for a in ["guarda","patio","canal","campanario","janela","torre","relogio","circuito","fecho","abraco","linhas","usina","mar","forca","espectros","criaturas","mare","hotel","laboratorio","jogos","porto","atores","cidade","saloes","cais","locais","salas","estruturas","anexos","enseada","ribanceira","margem","galeria","estrada","garagem","cripta","clareira","fugitivos","perseguidor","arcos","metamorfose","estacao","dormida","mareta","sentinela","usinaferrea","predadores","tesla","aeronautas","multidao","feras","vigias","garagens","titas","portico","furia"]:
		tex[a]=Biblioteca.picture("badalada-"+a)
	for a in ["sinal-pisos","sinal-pecas","cena-ponte","cena-atores","cena-vigia"]:
		tex[a]=Biblioteca.picture(a)
	tex.escadaria=carregar_fachada()
	halo=gradiente(true)
	sombra=gradiente(false)
	serifa=load("res://assets/fonts/Cinzel-Variable.ttf")

func usar(g,canvas:Node2D,s:float)->void:
	c=canvas
	rel=s
	font=g.art.title_font
	fala=g.art.body_font

func texto(msg:String,p:Vector2,tam:int,cor:Color=NEVE,estilo:=0,borda:=5)->void:
	var fonte:Font=font if estilo==0 else (fala if estilo==1 else serifa)
	var base:=Vector2(round(p.x-fonte.get_string_size(msg,0,-1,tam).x*.5),round(p.y))
	if borda>0:c.draw_string_outline(fonte,base,msg,0,-1,tam,borda,Color(BREU,cor.a))
	c.draw_string(fonte,base,msg,0,-1,tam,cor)

func linha(a:Vector2,b:Vector2,cor:Color,l:=2.)->void:
	c.draw_line(a,b,cor,l,true)

func arco(p:Vector2,r:float,de:float,ate:float,cor:Color,l:=2.)->void:
	c.draw_arc(p,r,de,ate,clampi(ceili(absf(ate-de)*r*.18),12,140),cor,l,true)

func disco(p:Vector2,r:float,cor:Color)->void:
	c.draw_circle(p,r,cor,true,-1.,true)

func luz(p:Vector2,r:float,cor:Color,alfa:=1.,y:=1.)->void:
	var d:=Vector2(r,r*y)
	c.draw_texture_rect(halo,Rect2(p-d,d*2.),false,Color(cor,alfa))

func estrela(p:Vector2,r:float,cor:Color,alfa:=1.)->void:
	luz(p,r*2.3,cor,.66*alfa)
	luz(p,r*1.58,cor,alfa,.12)
	luz(p,r*.1,NEVE,.88*alfa,7.)
	disco(p,r*.083,Color(NEVE,alfa))

func peca(id:String,uv:Rect2,p:Vector2,h:float,ang:=0.,flip:=false,cor:=BRANCO,ancora:=Vector2(.5,.5))->void:
	var sz:=uv.size*(h/uv.size.y)
	c.draw_set_transform(p,ang,Vector2(-1 if flip else 1,1))
	c.draw_texture_rect_region(tex[id],Rect2(-sz*ancora,sz),uv,cor)
	c.draw_set_transform(Vector2.ZERO)

func fundo(id:String,zoom:=1.,centro:=Vector2(.5,.5),cor:=BRANCO,metade:=-1)->void:
	var size:Vector2=tex[id].get_size()
	var top:=0.
	if metade>=0:
		size.y*=.5
		top=metade*size.y+4.
		size.y-=8.
	var rec:=TELA.size*minf(size.x/1280.,size.y/720.)/zoom
	var pos:Vector2=(centro*size-rec*.5).clamp(Vector2.ZERO,size-rec)
	c.draw_texture_rect_region(tex[id],TELA,Rect2(pos+Vector2(0,top),rec),cor)

func chuva(n:int,caixa:=TELA,forca:=.3)->void:
	for i in n:
		var j:=float(i%6)/5.
		var y:=fposmod(i*83.3+rel*(675.+j*510.),caixa.size.y+55.)
		var p:=caixa.position+Vector2(fposmod(52.+i*173.1-y*.23-rel*41.,caixa.size.x),y-32.)
		linha(p,p+Vector2(-.22,1.)*(10.+21.*j),Color("a8dfff",forca*(.38+.6*j)),.85+.74*j)

func faiscas(p:Vector2,s:float,cor:Color,raio:=168.,num:=29)->void:
	if s<0. or s>1.28:return
	for i in num:
		var u:=s*(.81+.048*(i%13))
		if u>1.:continue
		var d:=Vector2.from_angle(2.4*i)*raio*(.47+.07*(i%12))
		var ponto:=p+d*u+Vector2(0,166.*u*u)
		var v:=d*.063+Vector2(0,28.*u)
		linha(ponto-v,ponto,Color(cor,1.-u),1.4+i%3)
		if i%3==0:luz(ponto,13.,cor,.76*(1.-u))

func raio(a:Vector2,b:Vector2,cor:Color,esp:=1.,k:=9.)->void:
	var pts:=PackedVector2Array()
	for i in 21:
		var u:=i/20.
		var j:=k*sin(PI*u)*sin(floor(rel*25.)*1.94+float(i*i)*.55)
		pts.append(a.lerp(b,u)+(b-a).normalized().orthogonal()*j)
	for z in [14.,6.,1.8]:
		c.draw_polyline(pts,Color(cor,.2 if z>8 else .82) if z>3 else BRANCO,z*esp,true)

func vinheta()->void:
	c.draw_texture_rect(sombra,Rect2(0,438,1280,282),false,Color("03051a",.96))
	c.draw_set_transform(Vector2(0,124),0.,Vector2(1,-1))
	c.draw_texture_rect(sombra,Rect2(0,0,1280,124),false,Color("03041b",.91))
	c.draw_set_transform(Vector2.ZERO)

func faixa(p:Vector2,w:float,h:float,cor:Color,op:=.88)->void:
	var m:=Vector2(w,h)*.5
	var arr:=PackedVector2Array()
	for v in [Vector2(10,0),Vector2(w-10,0),Vector2(w,10),Vector2(w,h-10),Vector2(w-10,h),Vector2(10,h),Vector2(0,h-10),Vector2(0,10)]:
		arr.append(v+p-m)
	c.draw_colored_polygon(arr,Color(BREU,op))
	arr.append(arr[0])
	c.draw_polyline(arr,Color(cor,.67),1.8,true)

func legenda(nome:String,msg:String,cor:=MEL)->void:
	c.draw_texture_rect(sombra,Rect2(0,425,1280,295),false,Color(BREU,.97))
	c.draw_rect(Rect2(0,0,1280,36),BREU)
	c.draw_rect(Rect2(0,684,1280,36),BREU)
	for a in [-1.,1.]:
		linha(Vector2(640+a*84.,585),Vector2(640+a*175.,585),Color(cor,.56),1.3)
		disco(Vector2(640+a*84.,585),2.5,cor)
	texto(nome,Vector2(640,591),18,cor,2,3)
	texto(msg,Vector2(640,642),34,NEVE,1,6)

func dica(a:String,b:String,cor:Color)->void:
	c.draw_texture_rect(sombra,Rect2(0,535,1280,185),false,Color("030518",.99))
	var w:=clampf(font.get_string_size(a,0,-1,28).x+114.,375.,1096.)
	for i in [-1,1]:
		var x:float=640.+w*.5*i
		linha(Vector2(x-19*i,642),Vector2(x+60*i,642),Color(cor,.81),1.5)
		estrela(Vector2(x-18*i,642),8.,cor)
	texto(a,Vector2(640,653),29,cor)
	texto(b,Vector2(640,688),21,NEVE,1,4)


# Regiões justas dos sprites, sem a folga transparente do atlas.
const POSTE=Rect2(110,9,200,395)
const MOTOR=Rect2(421,4,411,393)
const BOBINA=Rect2(882,36,334,367)
const PORTAL=Rect2(9,424,396,393)
const PONTE_FERRO=Rect2(418,526,419,203)
const LAMPIAO=Rect2(983,420,132,405)
const CARGA=Rect2(15,882,381,337)
const ELO=Rect2(425,902,405,272)
const TRAVA=Rect2(889,832,324,417)

# Cabos e máquinas de passagem. Todos os encaixes abaixo são medidos no atlas original.
const CHAVE=Rect2(45,35,561,540)
const PENDENTE=Rect2(652,65,558,498)
const GERADOR=Rect2(39,634,565,578)
const RESERVATORIO=Rect2(636,636,587,576)

func contato_uv(rec:Rect2,base:Vector2,h:float,xy:Vector2)->Vector2:
	return base+(xy-Vector2(rec.get_center().x,rec.end.y))*(h/rec.size.y)

func arco_vivo(a:Vector2,b:Vector2,cor:Color,escala:float=1.,amplitude:float=16.)->void:
	# Os extremos ficam aparafusados. A descarga se bifurca, troca de caminho e persiste no ar.
	var normal:Vector2=(b-a).normalized().orthogonal()
	var frame:=floorf(rel*16.0)
	var fase:=fposmod(rel*16.,1.)
	var pulso:=.82+.18*cos(rel*28.)
	var pontos:=PackedVector2Array()
	for i in 25:
		var u:=i/24.
		var k:=sin(u*PI)*amplitude
		var v:=sin(i*1.712+frame*17.)*.46+sin(i*.68-frame*2.8)*.56+cos(i*5.8+frame*1.87)*.23
		var w:=sin(i*1.712+(frame+1.)*17.)*.46+sin(i*.68-(frame+1.)*2.8)*.56+cos(i*5.8+(frame+1.)*1.87)*.23
		pontos.append(a.lerp(b,u)+normal*k*lerpf(v,w,smoothstep(.56,1.,fase)))
	luz(a.lerp(b,.5),maxf(38.,a.distance_to(b)*.86),cor,.42*pulso,.44)
	for j in 3:
		var m:=4+j*6
		var dir:=1. if posmod(int(frame)+m+j,2)==0 else -1.
		var curva:=PackedVector2Array([pontos[m],pontos[m]+normal*dir*amplitude*.63,pontos[m+1]+normal*dir*amplitude*.43,pontos[m+4]+normal*dir*amplitude*1.32])
		c.draw_polyline(curva,Color(cor,.82*pulso),1.43*escala,true)
		if j==1:estrela(curva[-1],6.,cor,.66)
	for i in 4:
		c.draw_polyline(pontos,Color(cor,[.11,.26,.83,1.][i]) if i!=3 else NEVE,[22.,11.,5.,2.][i]*escala*pulso,true)
	for p in [a,b]:
		estrela(p,24.*escala,cor)
		disco(p,3.5*escala,NEVE)

func fio(a:Vector2,b:Vector2,barriga:float,fase:float,cor:Color,grossura:=1.)->void:
	var v:=PackedVector2Array()
	var normal:=(b-a).normalized().orthogonal()
	var iluminado:=PackedVector2Array()
	var folga:=barriga+sin(rel*1.85+fase)*minf(4.,absf(barriga)*.06)
	var n:=clampi(ceili(a.distance_to(b)/21.),12,64)
	for i in n+1:
		var u:=float(i)/n
		var p:=a.lerp(b,u)-normal*(folga*4.*u*(1.-u)+1.4*sin(rel*3.5-u*9.+fase)*sin(PI*u))
		v.append(p)
		iluminado.append(p+normal*2.1*grossura)
	c.draw_polyline(v,Color("100e20"),10.*grossura,true)
	c.draw_polyline(v,Color("754752"),6.6*grossura,true)
	c.draw_polyline(v,Color("311e36"),4.5*grossura,true)
	c.draw_polyline(iluminado,Color("db9970",.72),1.2*grossura,true)
	# Fitas nos cabos reforçam escala e curvatura mesmo com a câmara parada.
	for i in range(1,n,5):
		var f:=(v[i+1]-v[i-1]).normalized().orthogonal()*4.9*grossura
		linha(v[i]-f,v[i]+f,Color("1b192d"),6.*grossura)
		linha(v[i]-f,v[i]+f,Color("db9561"),2.3*grossura)
	var cursor:=fposmod(rel*.62+fase,1.32)*n
	var anterior:=b
	for k in 12:
		var s:=clampf(cursor-k*.013*n,0.,n)
		var i:=mini(n-1,floori(s))
		var p:=v[i].lerp(v[i+1],s-i)
		if s<n and s>0.:
			var peso:=1.-float(k)/12.
			if k:
				linha(p,anterior,Color(cor,.30*peso),11.*grossura)
				linha(p,anterior,Color(cor,peso),3.9*grossura)
				linha(p,anterior,Color(NEVE,peso),1.5*grossura)
			else:estrela(p,18.*grossura,cor,.9)
		anterior=p

func sapata(p:Vector2,w:float)->void:
	luz(p,w*.78,BREU,.84,.12)
	c.draw_rect(Rect2(p-Vector2(w*.5,9),Vector2(w,11)),Color("120e22"))
	c.draw_rect(Rect2(p-Vector2(w*.5-3,8),Vector2(w-6.,7)),Color("61404a"))
	linha(p-Vector2(w*.5-3,8),p+Vector2(w*.5-3,-8),Color("f1b467"),1.8)
	for lado in [-1,1]:
		disco(p+Vector2((w*.5-9.)*lado,-4.5),2.2,MEL)

func transformador(p:Vector2,energia:bool)->void:
	var h:=155.
	var base:=p-Vector2(0,6)
	sapata(p,176.)
	peca("forca",CHAVE,base,h,.0,false,BRANCO if energia else Color("878198"),Vector2(.5,1))
	var a:=contato_uv(CHAVE,base,h,Vector2(198,65))
	var b:=contato_uv(CHAVE,base,h,Vector2(461,65))
	if energia:
		arco_vivo(a,b,RUBI,1.16,21.)
		var q:=contato_uv(CHAVE,base,h,Vector2(326,297))
		estrela(q,19.+5.*cos(rel*14),RUBI)
		luz(p-Vector2(0,5),146.,RUBI,.43,.16)
		for j in 8:
			var u:=fposmod(rel*1.34+j*.127,1.)
			var de:=a if j%2 else b
			var f:=de+Vector2((-1. if j%2 else 1.)*u*(34.+4*j),107.*u*u-98.*u)
			linha(f,f+Vector2(3,5.*u),Color(MEL,(1.-u)*.95),1.7)

func suspenso(p:Vector2,energia:bool)->void:
	var h:=177.
	var base:=p-Vector2(0,160.)
	var a:=contato_uv(PENDENTE,base,h,Vector2(747,521))
	var b:=contato_uv(PENDENTE,base,h,Vector2(1116,521))
	for lado in [-1,1]:
		var q:=contato_uv(PENDENTE,base,h,Vector2(726 if lado<0 else 1134,89))
		var alto:=q+Vector2(lado*22.,-99.)
		for j in 3:linha(q,alto,[Color("100e21"),Color("a1653a"),Color("54313b")][j],[13.,8.,4.][j])
		for j in range(1,4):
			var s:=q.lerp(alto,j*.23)
			linha(s-Vector2(6,0),s+Vector2(6,0),Color("cf9562"),3.5)
		fio(alto+Vector2(lado*45,0),q,14.*lado,.03,RUBI,.88)
		# A carga descansa no travessão e os dois tirantes partem dele.
		var pino:=alto+Vector2(lado*18.,-19.)
		for j in 3:linha(pino,pino-Vector2(0,375),[BREU,Color("bf8454"),Color("543340")][j],[15.,9.,5.][j])
	c.draw_texture_rect_region(tex.usina,Rect2(p.x-159,p.y-462,318,69),PONTE_FERRO,Color("a08b99"))
	for lado in [-1.,1.]:
		var borne:=p+Vector2(lado*111.,-400)
		estrela(borne,18.,RUBI,.63)
	peca("forca",PENDENTE,base,h,0.,false,BRANCO if energia else Color("908496"),Vector2(.5,1))
	if energia:arco_vivo(a,b,RUBI,1.15,22.)
	for lado in [-1.,1.]:
		var q:=base+Vector2(85.*lado,-144.)
		estrela(q,13.,MEL,.6+.3*cos(rel*10.))

func isolador(base:Vector2,h:float,k:int,maquina:bool)->Vector2:
	return contato_uv(GERADOR,base,h,Vector2(324+k*137,660)) if maquina else contato_uv(POSTE,base,h,Vector2(210+k*59,26.+8.*abs(k)))

func altura_poste(i:int,tipo:int)->float:
	if posmod(i+tipo,3)==0:return 283.+9.*cos(i)
	return 304.+sin(i*2.8)*14.

# Contato no pavimento molhado. Cada faixa se projeta a partir da própria peça.
# O desenho nunca é recoberto por um trilho que atravesse a cena.
func reflexo_molhado(id:String,rec:Rect2,p:Vector2,h:float,alcance:float,op:float,agua:=false)->void:
	if alcance<2.:return
	var w:=h*rec.size.x/rec.size.y
	var fatias:=12 if agua else 8
	var inc:=alcance/fatias
	var parte:=minf(rec.size.y,rec.size.y*alcance/h*(2. if agua else 1.68))/fatias
	c.draw_set_transform(p,0.,Vector2(1.,-1.))
	for j in fatias:
		var v:=float(j)/fatias
		var des:=(.55+v*5.1)*(sin(j*2.65+rel*3.6)+.45*cos(j*1.75-rel*4.))*(1.56 if agua else .52)
		var uv:=Rect2(rec.position.x,rec.end.y-parte*(j+1),rec.size.x,parte)
		var destino:=Rect2(-w*.5+des,-(j+1)*inc,w,inc+.2)
		c.draw_texture_rect_region(tex[id],destino,uv,Color(.65,.69,.93,op*(1.-v)*(1.-v)))
	c.draw_set_transform(Vector2.ZERO)

func sombra_piso(p:Vector2,w:float,esc:=1.)->void:
	luz(p+Vector2(3.,0.),w*.82,BREU,.83*esc,.105)
	luz(p+Vector2(.0,1.),w*.54,Color("06051b"),.99*esc,.047)

func fundacao(p:Vector2,w:float,tom:Color)->void:
	# Chapa curta, rebitada e em perspectiva, sob a base aparente da máquina.
	sombra_piso(p+Vector2(0,5),w*1.08)
	var a:=w*.5
	c.draw_colored_polygon(PackedVector2Array([p+Vector2(-a+7,-4),p+Vector2(a-7,-4),p+Vector2(a+3,4),p+Vector2(a,9),p+Vector2(-a,9),p+Vector2(-a-3,4)]),Color("140f23"))
	c.draw_texture_rect_region(tex.usina,Rect2(p.x-a,p.y-.5,w,8.8),Rect2(430,364,394,32),tom)
	for lado in [-1.,1.]:
		var q:=p+Vector2((a-7.)*lado,3.7)
		disco(q,3.,BREU)
		disco(q,1.7,Color("92684d"))
		disco(q-Vector2(.6,.6),.8,Color("f6cc76"))
		linha(q-Vector2(5.*lado,-.7),q-Vector2(18.*lado,-.7),Color("d69056",.35),1.1)

func maquinaria(p:Vector2,modelo:int,tipo:int,pe:float)->void:
	var motor:=modelo%2==0
	var rec:=MOTOR if motor else RESERVATORIO
	var atlas:="usina" if motor else "forca"
	var h:float=[132.,157.,144.][tipo] if motor else 148.
	var w:float=h*rec.size.x/rec.size.y
	var cor:Color=[Color("716282"),Color("795a61"),Color("5c648a")][tipo]
	reflexo_molhado(atlas,rec,p+Vector2(0,7.),h,pe-p.y-8.,.43)
	fundacao(p,w+6.,cor)
	peca(atlas,rec,p,h,.0,false,cor,Vector2(.5,1.))
	if motor:
		var eixo:=contato_uv(MOTOR,p,h,Vector2(627,204))
		peca("relogio",RODA,eixo,h*.59,rel*.68+modelo,false,Color("9a7259"))
		estrela(eixo,14.,FRIO,.69)
	else:
		var meio:=contato_uv(RESERVATORIO,p,h,Vector2(929,963))
		luz(meio,60.,MUSGO,.26)
		for k in 10:
			var u:=fposmod(k*.098+rel*(.43+.037*(k%3)),1.)
			var q:=meio+Vector2(sin(k*5.9+u*5.)*16.,24.-u*48.)
			arco(q,1.+.74*(k%3),0.,TAU,Color(MUSGO,sin(PI*u)*.62),1.)

func tempo_externo(area:Rect2,d:float,pe:float,tipo:int)->void:
	if tipo==0:chuva(167,area,.19)
	else:
		for i in 62:
			var u:=fposmod(rel*.19+.173*i,1.)
			var q:=Vector2(area.position.x+fposmod(i*137.4-d*.27+17.*sin(7.*u),area.size.x),pe-u*428.)
			disco(q,1.+i%2,Color([AZUL,MEL,FRIO][tipo],.66*sin(PI*u)))


func vapor(p:Vector2,n:int,vel:float,raio:float,cor:Color)->void:
	for i in n:
		var u:=fposmod(rel*vel+i*1./n,1.)
		var q:=p+Vector2((sin(u*3.8+i)*.24+.67)*raio*u,-raio*u)
		luz(q,raio*(.18+u*.41),cor,.37*sin(PI*pow(u,.7)),.79)

const CRISTAS=Rect2(8,467,2042,136)
const CINTILACAO=Rect2(8,715,2042,39)

# As pontas e a base do recorte perdem opacidade. Assim a espuma encontra
# o casco sem desenhar uma faixa retangular, mesmo com a onda inclinada.
func espuma(p:Vector2,w:float,h:float,t:float,intensidade:float,inclinacao:=0.)->void:
	if intensidade<.006 or w<1.:return
	var tam:Vector2=tex.mareta.get_size()
	var origem:=CRISTAS.position+Vector2(568.+526.*sin(t*.63),0.)
	var tom:=Color("a9dfff",intensidade)
	var vazio:=Color(tom,0.)
	var a:=Vector2(-.5*w,-h*.74)
	var b:=Vector2(w,0)
	var d:=Vector2(0,h)
	for j in 3:
		var inicio:=float([0.,.24,.74][j])
		var fim:=float([.24,.74,1.][j])
		var f1:=0. if j==0 else 1.
		var f2:=0. if j==2 else 1.
		var m:=a+b*inicio
		var n:=a+b*fim
		m.y+=m.x*inclinacao+sin(t*2.1+j)*h*.078
		n.y+=n.x*inclinacao+sin(t*2.1+j+1.)*h*.078
		var u:=(origem+Vector2(inicio*904.,0.))/tam
		var v:=(origem+Vector2(fim*904.,0.))/tam
		var e:=Vector2(0.,CRISTAS.size.y)/tam
		var cm:=Color(tom,intensidade*f1)
		var cn:=Color(tom,intensidade*f2)
		c.draw_polygon(PackedVector2Array([p+m,p+n,p+n+d*.72,p+m+d*.72]),PackedColorArray([cm,cn,cn,cm]),PackedVector2Array([u,v,v+e*.72,u+e*.72]),tex.mareta)
		c.draw_polygon(PackedVector2Array([p+m+d*.72,p+n+d*.72,p+n+d,p+m+d]),PackedColorArray([cm,cn,vazio,vazio]),PackedVector2Array([u+e*.72,v+e*.72,v+e,u+e]),tex.mareta)

func cintilar(p:Vector2,w:float,h:float,t:float,cor:Color,op:float)->void:
	var uv:=Rect2(507.+468.*cos(t),CINTILACAO.position.y,1011.,CINTILACAO.size.y)
	c.draw_texture_rect_region(tex.mareta,Rect2(p-Vector2(.5*w,.5*h),Vector2(w,h)),uv,Color(cor,op))

func estela(p:Vector2,w:float,cor:Color)->void:
	var f:=clampf(w*.056,3.,9.)
	luz(p,w*.58,Color("578fca"),.24,.066)
	espuma(p,w*1.19,f,rel*1.67+w,.55)
	for i in 4:
		var u:=fposmod(rel*.65+i*.25,1.)
		var q:=p+Vector2((1.-2.*(i%2))*w*(.18+.34*u),f*(.1+.9*u))
		cintilar(q,w*(.18+.45*u),3.+2.*u,u+rel+i,cor,.48*sin(PI*u))



# Referência única do painel em coordenadas do atlas (vista de 800 x 400).
# A silhueta recorta o fundo entre os tubos e a ferragem. Os dois planos usam a mesma peça.
const PAINEL_ORIGEM=Vector2(400,394)
const CENTROS=[Vector2(335,231),Vector2(465,231)]
const MOLDURA=[Vector2(223,394),Vector2(223,373),Vector2(212,369),Vector2(212,136),
	Vector2(226,132),Vector2(226,92),Vector2(235,80),Vector2(235,66),Vector2(244,36),
	Vector2(257,68),Vector2(261,42),Vector2(266,5),Vector2(275,41),Vector2(275,69),
	Vector2(290,49),Vector2(324,38),Vector2(332,19),Vector2(342,29),Vector2(400,2),
	Vector2(460,29),Vector2(468,18),Vector2(476,37),Vector2(510,48),Vector2(524,66),
	Vector2(526,41),Vector2(534,4),Vector2(541,42),Vector2(545,67),Vector2(556,35),
	Vector2(569,71),Vector2(569,126),Vector2(585,135),Vector2(585,368),Vector2(577,372),
	Vector2(577,394),Vector2(539,394),Vector2(533,360),Vector2(428,360),Vector2(400,391),
	Vector2(373,360),Vector2(265,360),Vector2(258,394)]

func painel_montado(base:Vector2)->void:
	var escala:=.89
	var o:=base-PAINEL_ORIGEM*escala
	# Cotovelos e tubos de cobre vêm do mesmo painel da tomada em detalhe.
	# Cada curva segue o contorno gravado na chapa inferior. A borda aberta fica sob a base.
	var perfil:=[Vector2(231,309),Vector2(192,309),Vector2(190,318),Vector2(83,318),
		Vector2(68,321),Vector2(56,332),Vector2(48,351),Vector2(43,357),Vector2(43,393),
		Vector2(99,393),Vector2(100,376),Vector2(111,367),Vector2(179,367),Vector2(196,375),
		Vector2(231,375)]
	for lado in [-1.,1.]:
		var b:=PackedVector2Array()
		var u:=PackedVector2Array()
		for pt in perfil:
			b.append(base+Vector2(lado*(234.-(pt.x-43.)*.5),(pt.y-394.)*.84))
			u.append(Vector2(pt.x,pt.y+400.)/800.)
		c.draw_polygon(b,PackedColorArray([Color("d8b6a4")]),u,tex.circuito)
		# Os tubos verticais encaixam atrás da moldura.
		var bx:float=base.x+lado*179.
		c.draw_set_transform(Vector2(bx,base.y-75.),0.,Vector2(-lado,1.))
		for k in 3:
			c.draw_texture_rect_region(tex.forca,Rect2(-48,-35.-k*70.,44.,73.),Rect2(708,810,72,105),Color("aa8190"))
			c.draw_texture_rect_region(tex.forca,Rect2(-53,-56.-k*70.,54.,21.),Rect2(699,808,94,47),Color("cb9e9d"))
		c.draw_texture_rect_region(tex.forca,Rect2(-49,-226.,102.,71.),Rect2(696,707,222,122),Color("cf9fa7"))
		c.draw_set_transform(Vector2.ZERO)
		var p:=base+Vector2(lado*192.,-202.)
		estrela(p,9.,MEL,.42)
	# Base, fundo do nicho e grampos.
	c.draw_texture_rect_region(tex.usina,Rect2(base-Vector2(159,88),Vector2(318,91)),PONTE_FERRO,Color("6a4f58"))
	var pts:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for ponto in MOLDURA:
		pts.append(o+ponto*escala)
		uv.append(Vector2(ponto.x,ponto.y+400.)/800.)
	c.draw_polygon(pts,PackedColorArray([Color("e7d7d2")]),uv,tex.circuito)
	sapata(base+Vector2(0,6),485.)
	for centro in CENTROS:
		var led:=o+Vector2(centro.x,104.)*escala
		var pos:Vector2=o+centro*escala
		estrela(led,18.,MUSGO,.86+.14*cos(rel*8.))
		luz(pos,71.,AZUL,.21,1.46)
		for lado in [-1.,1.]:
			var alvo:=pos+Vector2(0,66.*lado)
			estrela(alvo,15.,AZUL,.63+.24*cos(rel*7.))
			linha(alvo-Vector2(11,0),alvo+Vector2(11,0),Color(MUSGO,.7),1.6)
	estrela(o+Vector2(400,74)*escala,14.,MEL)
	
const MARE_Y=[301.,617.,936.]
func onda_viva(p:Vector2,passou:float)->void:
	var frame:=posmod(floori(rel*12.),6)
	var indice:int=frame/2
	var caindo:=smoothstep(.09,.46,passou)
	var h:=169.-caindo*146.
	var op:=1.-smoothstep(.18,.52,passou)
	if op<.002:return
	# O topo da espuma nunca define o ponto de impacto. A crista coincide com o líder.
	var cor:=Color("b0ebff",op)
	var uv:=Rect2(15.+768.*(frame%2),MARE_Y[indice]-232.,741.,232.)
	var rect:=Rect2(p.x-89.,p.y-h+3.,369.,h)
	luz(p+Vector2(64,1),227.,AZUL,.53*op,.12)
	c.draw_texture_rect_region(tex.mare,rect,uv,cor)
	# A crista colapsa junto com o desenho, a espuma da base se espalha.
	for i in 32:
		var u:=fposmod(i*.618+rel*(1.08+(i%5)*.077),1.)
		var de:=p+Vector2(6.-(i%9)*5.,-h*(.45+.089*sin(i*1.73)))
		var q:=de+Vector2(-u*(44.+i%6*10.),h*(u*u*.39-u*(1.-u)*(.97+.123*(i%8))))
		var f:=Vector2(-1.5,4.*(u-.48))
		linha(q-f,q+f,Color(NEVE,.84*op*sin(PI*u)),.72+i%3*.42)
	for j in 3:
		var q:=p+Vector2(19.+103.*j-38.*caindo,1.)
		espuma(q,232.,19.+12.*caindo,rel*2.+j,.93*op)
		cintilar(q-Vector2(56.,0.),203.,11.,rel*2.+j,AZUL,.64*op)
