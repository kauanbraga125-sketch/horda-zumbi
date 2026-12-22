# Compilação oficial do Android 0.11.62

A primeira compilação no GitHub Actions terminou com sucesso no [run 51114970524](https://github.com/kauanbraga125-sketch/horda-zumbi/actions/runs/51114970524), na revisão e7e98becda9eba75faebba63404206ef86f4e318.

- APK sem assinatura conferido: 670.577.067 bytes e SHA-256 2b7ca468a2b382ca659244b08fec568baca0ad56e826ac0a4a5316dbbe1f6405.
- APK assinado conferido: 670.578.586 bytes e SHA-256 5a0fe43418524f6846f4fbb559d1925a8154b671b7fd81647e25cdd3b3852ec2.
- Confirmado o mesmo certificado da edição Indústria 0.11.58.
- Pacote com.kauan.noitedahorda.industria, código 255, ARM64, API mínima 24.
- Os arquivos de assinatura privada continuam no Drive privado.

O script android/restaurar_apk_062.py usa exclusivamente o bloco público da assinatura do APK exato e verifica os hashes e a assinatura. Ele não permite assinar alterações. A publicação é gerada pelo workflow publicar-062.yml.

Ainda não foi feito um teste de instalação e partida em aparelho físico.
