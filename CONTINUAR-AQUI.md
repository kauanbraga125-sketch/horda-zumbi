# Horda Zumbi · O Vulto

**0.11.62 · Mundo 1 · Projeto Godot · 22 de dezembro de 2026**

Esta é a versão completa do projeto 0.11.62. Preserve a branch de retomada e crie uma nova branch para alterações. A versão foi reconstruída a partir do backup 0.11.58 e das prévias preservadas.

Execute **python3 verificar.py** na raiz antes de abrir o editor. Importe **monster-game/project.godot**. Não é necessário aplicar o ZIP de atualização sobre a 0.11.58 se estiver usando esta branch ou o backup completo 0.11.62.

## Jogar

| Para experimentar | O que abrir no editor e executar com F6 |
| --- | --- |
| Portão, luta inteira e final | tests/jogar_portao.tscn |
| Somente as três cenas | tests/assistir_portao.tscn |
| Mapa, energia e Torre da Vigia | tests/visitar_mapa.tscn |

As três cenas de teste usam dados temporários e deixam seu perfil intacto. Para jogar a campanha com seu progresso normal, use F5. Se atualizar o cache da versão do editor e a auditoria indicar arquivos alterados, confira primeiro as mudanças locais. Depois execute **python3 -B tools/android/gerar.py --so-auditoria** dentro de monster-game para registrar o novo cache.

Na campanha, conclua a Indústria. Vá ao Portão do Chefe e termine os 340 m de aproximação com pelo menos três aliados recrutados. O Esqueleto passa atrás do Ferrugem. O Zumbi vê a travessia, reúne a horda nas travas e encontra o amigo. A pista volta à capela e a fala do Vulto retoma o sino da Lia.

- **Em terra**, toque, clique ou pressione Espaço. Solte cedo para o pulo curto e segure para o longo. Os ataques altos pedem que você fique no chão. As fintas podem trocar o padrão antes do sinal. Esquivar na hora certa devolve o golpe. São três acertos na capela, três na avenida e quatro na fundição.
- **No céu**, salte sobre a mola. Toque de novo para gastar uma brasa e alcançar as penas douradas. Elas rebatem o ataque e devolvem impulso. Evite os olhos vermelhos. Se cair, procure a próxima mola. Os golpes já acertados no Colosso continuam valendo. São cinco, seis ou sete acertos conforme a dificuldade.
- Use **Esc** ou o botão de pausa para interromper a luta. Ao perder todos os corações, repetir recomeça a etapa atual. Sair encerra a tentativa. Pular uma cena não substitui o combate.
- **Depois da vitória**, o mapa permite rever as cenas do portão. A reprise não paga a recompensa de novo. O encerramento do Mundo 1 deixa uma pista para a continuação.
- A **Torre da Vigia** abre após o Capítulo 1 e usa os cenários adquiridos no modo livre. A entrada é registrada ao começar, uma vez por dia local. O prêmio multiplica os diamantes por túneis completos, com mínimo de um. Quatro diamantes e oito túneis rendem 32.
- Para acessar a **Fonte de Energia**, abra o frasco no alto do mapa. O primeiro resgate diário dá três energias. Depois, uma recarga de três custa cinco diamantes. Os frascos voam até o contador assim que o saldo é salvo.

## Verificação e continuidade

A versão foi reconstruída a partir do backup 0.11.58 e das artes preservadas das prévias. A montagem inclui os roteiros, música, efeitos e sprites. Os arquivos principais do chefe ficam em scripts/portao_final.gd, scripts/portao_palco.gd e scripts/vulto.gd. A física de voo usa scripts/sky.gd. O piloto em tests/piloto_vulto.gd só atua nas simulações. O vídeo da prévia foi renderizado a partir dos comandos de desenho de uma partida com esse piloto. A captura não faz parte dos arquivos de execução do jogo.

Para repetir as verificações de lógica, execute dentro de monster-game com um perfil temporário.

    godot --headless --path . --script res://tests/validar_vulto.gd
    godot --headless --path . --script res://tests/validar_portao.gd
    godot --headless --path . --script res://tests/validar_mapa_62.gd

Os testes cobrem as três dificuldades, queda e retomada, pausa, derrota, reprise, pagamento único, bloqueio diário e falha ao salvar. A validação Android cobre os arquivos usados na montagem. Ainda falta testar desempenho, toque, áudio e enquadramento em aparelho físico. Este pacote contém o projeto editável, sem APK ou chave de assinatura.

## Próxima sessão

Informe ao assistente que a base atual é a branch projeto-godot-0.11.62-mundo-1 do repositório kauanbraga125-sketch/horda-zumbi. Os arquivos do mundo final, cenas anteriores e fase diária já estão nesta versão. Preserve a compatibilidade com o pacote Android com.kauan.noitedahorda.industria e assine novas versões com a mesma chave mantida na pasta privada do Drive. O vídeo 0.11.62 mostra a partida automatizada, com transformação aos 66 s e recuperação após a queda aos 93 s.
