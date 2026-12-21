# Horda Zumbi • 0.11.58

[Baixar o APK para Android ARM64](https://github.com/kauanbraga125-sketch/horda-zumbi/releases/download/v0.11.58/Horda-Zumbi-0.11.58-ARM64.apk) · [Resultados dos testes](TESTES-ANDROID.md)


**Capítulo 3 · Zona Industrial · 21/12/2026**  
Esta é a cópia editável do jogo completo, com os capítulos anteriores. A branch de retomada é [projeto-godot-0.11.58-capitulo-3](https://github.com/kauanbraga125-sketch/horda-zumbi/tree/projeto-godot-0.11.58-capitulo-3). A branch padrão contém uma versão anterior.

**Comece por [CONTINUAR-AQUI.md](CONTINUAR-AQUI.md)** para retomar em outro computador ou em outra conversa. Veja também a [revisão das três fases](REVISAO.md) e o [projeto Godot](monster-game/).

## Recuperar em um computador novo

Baixe [o ZIP da branch](https://github.com/kauanbraga125-sketch/horda-zumbi/archive/refs/heads/projeto-godot-0.11.58-capitulo-3.zip) e extraia a pasta completa. Se preferir trabalhar com Git, use os comandos abaixo.

```bash
git clone --depth 1 --single-branch --branch projeto-godot-0.11.58-capitulo-3 https://github.com/kauanbraga125-sketch/horda-zumbi.git Horda-058
cd Horda-058
python3 verificar.py
git switch -c trabalho/proxima-versao
```

Antes de abrir o editor, confira os **3.885 arquivos** com Python 3.10 ou superior. No Windows também funciona `py verificar.py`. Importe [monster-game/project.godot](monster-game/project.godot) no Godot 4.5.1. F5 inicia o jogo. Para ver a Indústria sem avançar na campanha, abra [menu_industria.tscn](monster-game/tests/menu_industria.tscn) e use F6.

## Android

O aplicativo **Horda Zumbi Indústria** usa ARM64 e Android 7 ou superior. A chave do APK anterior não acompanhava os arquivos. Esta edição tem identificador próprio e aparece ao lado do jogo antigo. Mantenha ambos até conferir a transferência. O progresso do celular é separado deste código.

1. No jogo antigo, abra **Configurações → Backup do progresso → Copiar backup**. Guarde o texto numa nota privada.
2. Instale a edição Indústria. Copie novamente o texto da nota.
3. No novo jogo, entre no mesmo menu e toque em **Ler backup copiado**. Confira o resumo e use **Confirmar restauração**. Compare suas moedas, aves e fases antes de descartar qualquer cópia.

Para obter o APK assinado a partir desta versão exata, em uma cópia sem edições, rode `python3 android/restaurar_apk.py` na raiz. O arquivo aparece em `dist/` após a conferência. A receita contém dados públicos do APK, incluindo a assinatura já emitida. Só reconstitui os bytes da 0.11.58. Funciona sem a chave e sem baixar outro APK. Em caso de divergência de compressão, use Python 3.13 com zlib 1.3.1 ou a cópia do APK guardada no Drive.

| Identificação | Valor |
|---|---|
| Pacote | `com.kauan.noitedahorda.industria` |
| Versão Android | 0.11.58 · código 251 · API mínima 24 · alvo 35 |
| Tamanho do APK | 648.386.692 bytes |
| SHA-256 do APK | `3787d4292dc62aabf625cbd3f341f7a0412f210d08ca8c7e9d5b8ebbbd8f4200` |
| Árvore Git de monster-game | `f1d98da0d117b11ed44254d71bc648a88df24327` |

Para compilar mudanças, use [as orientações de desenvolvimento e assinatura](CONTINUAR-AQUI.md). Os arquivos privados da assinatura ficam com o proprietário fora deste repositório.

