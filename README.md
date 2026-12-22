# Horda Zumbi 0.11.62 — O Vulto

**Mundo 1 concluído · 22/12/2026**

Esta branch preserva o projeto Godot editável completo da versão 0.11.62, com os capítulos anteriores e a batalha do Portão do Chefe. Comece por [CONTINUAR-AQUI.md](CONTINUAR-AQUI.md).

## Recuperar e editar

```bash
git clone --depth 1 --single-branch --branch projeto-godot-0.11.62-mundo-1 https://github.com/kauanbraga125-sketch/horda-zumbi.git Horda-062
cd Horda-062
python3 verificar.py
```

O verificador confere 3.913 arquivos. Importe monster-game/project.godot no Godot. O projeto tem base Godot 4.5.1 e os testes de lógica foram executados no Godot 4.8 headless. A cena tests/jogar_portao.tscn permite testar o chefe diretamente com F6 e dados temporários.

## Android

Pacote com.kauan.noitedahorda.industria, versão 0.11.62 (código 255), ARM64, Android 7 ou superior. A compilação automatizada usa o modelo ARM64 presente no projeto. A assinatura original permanece privada no Drive. O APK assinado de distribuição fica no [release v0.11.62](https://github.com/kauanbraga125-sketch/horda-zumbi/releases/tag/v0.11.62) e no backup do Drive. A [compilação do GitHub Actions](https://github.com/kauanbraga125-sketch/horda-zumbi/actions) gera os bytes sem a chave privada.

Não inclua arquivos PEM, credenciais, perfis pessoais ou a pasta privada de assinatura em commits.

## Novidades

- Abertura do portão, roteiro com reencontro, três fases terrestres e revelação do Colosso.
- Combate Sky Whale com trampolins de recuperação e preservação dos acertos.
- Fim do Mundo 1 com espaço para continuação.
- Mapa animado, paródias, Torre da Vigia diária e recompensas multiplicadas por túneis.
- Resgate animado de energia, cristais e correção dos postes.

A versão anterior está preservada na branch projeto-godot-0.11.58-capitulo-3. A receita de restauração Android 0.11.58 da pasta android é histórica e só se aplica ao backup daquela versão.

Confira [a compilação e a restauração do APK](COMPILACAO.md).
