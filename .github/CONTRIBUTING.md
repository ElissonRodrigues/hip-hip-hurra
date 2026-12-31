# Como contribuir

1. Para mudança grande, abra antes uma issue contando a ideia.
2. Prepare o computador como o [README](../README.md#compilar) explica.
3. Crie um branch, faça a mudança e rode `scripts/lint.sh fix` e `scripts/build.sh test`.
4. Abra um pull request. O GitHub testa e compila sozinho; só entra o que passar.

As regras do código estão no [README](../README.md#regras).

- Defeito corrigido ou regra nova pede um teste em `tests/`.
- Imagem, som ou modelo 3D novo precisa de licença que permita o uso, com o crédito ao lado do arquivo.
- Nunca envie chaves, senhas nem gravações de voz de outra pessoa sem autorização.
- Action nova no CI: só as do GitHub, presa ao SHA completo do commit. Download novo: com o SHA-256 conferido.

Ao participar, você aceita o [código de conduta](CODE_OF_CONDUCT.md).
