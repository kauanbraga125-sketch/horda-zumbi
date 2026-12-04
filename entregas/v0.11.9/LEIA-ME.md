# Horda Zumbi 0.11.9

As relíquias giram em perspectiva e se abrem ao serem coletadas. O prêmio das relíquias na pista é sorteado no contato, dentre os poderes elegíveis. As cápsulas de poder espacial também usam a mesma casca.

Com o Horde Unleashed, segure para erguer a torre e solte perto da indicação de travessia para cruzar o abismo. Na descida, um toque rápido antecipa a pancada. Segurar de novo retoma a subida. A marca no chão indica o ponto previsto do impacto.

Os níveis I a V duram **8, 11, 14, 18 e 22 segundos**. Os movimentos, o alcance e os 30 reforços estão disponíveis desde o primeiro nível.

## Recuperar a versão

O arquivo mudancas-v0.11.9.patch registra as alterações no código desde a prévia anterior do Horde Unleashed.

Para restaurar o projeto completo, use as cópias do proprietário destes dois arquivos.

- Horda-Zumbi-v0.11.8-Backup-do-Projeto.zip
- Horda-Zumbi-v0.11.9-Atualizacao.zip

O script confere os arquivos de origem e todos os recursos do projeto antes de finalizar a recuperação.

~~~sh
python3 restaurar_projeto.py \
  Horda-Zumbi-v0.11.8-Backup-do-Projeto.zip \
  Horda-Zumbi-v0.11.9-Atualizacao.zip \
  Horda-Zumbi-v0.11.9
~~~

Abra projeto/project.godot dentro da pasta recuperada. Este projeto usa o Godot 4.

O APK ARM64 tem código de versão 202, usa o pacote com.kauan.noitedahorda.poderes e conserva o certificado da 0.11.8.
