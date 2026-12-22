# Revisão da 0.11.62

O roteiro do portão continua a trilha do Vulto após a queda do Fundidor. O Esqueleto entra pela abertura e o Zumbi vê a passagem. Os aliados abrem as travas, os dois se reencontram e enfrentam o inimigo. A fala do sino conecta a origem do Vulto ao primeiro capítulo. A forma gigantesca só aparece depois das três fases terrestres. A vitória aérea encerra este arco.

Arquivos de destaque:

- scripts/portao_palco.gd e scripts/portao_final.gd: cenas e direção visual
- scripts/vulto.gd e scripts/sky.gd: combate, progressão, voo, queda e retomada
- scripts/story_campaign.gd: avanço da campanha e recompensa
- scripts/story_map.gd e scripts/reliquias_mapa.gd: mapa, referências e efeitos
- scripts/vigia_diaria.gd: tentativa diária, multiplicador e crédito dos diamantes
- scripts/story_view.gd e scripts/scene.gd: fonte de energia e encaixe dos postes

Testes realizados em 4.8 headless: 72 simulações do Vulto sem falhas, 36 com queda planejada; validação de pausa, derrota, saída, reprise, liberação da recompensa; validação de resgate diário, trava da Torre e prêmio 4 × 8 = 32. O comportamento em Android físico ainda precisa ser conferido.
