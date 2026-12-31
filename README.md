# Hip Hip Hurra

[![CI](https://github.com/ElissonRodrigues/hip-hip-hurra/actions/workflows/ci.yml/badge.svg)](https://github.com/ElissonRodrigues/hip-hip-hurra/actions/workflows/ci.yml)

Jogo Android em Godot 4.8: diga ou escreva "hip hip" e o personagem grita "Hurra!".
Baixe o APK em [Releases](https://github.com/ElissonRodrigues/hip-hip-hurra/releases).

> Este projeto é só uma zoeira, feita para testar a criação de jogos.
> Também foi idealizado e feito por **Greiciele Messias**.

## Compilar

Precisa de Java 21 e do Android SDK com `platforms;android-36` e `build-tools;36.1.0`.

```bash
scripts/setup_godot.sh   # uma vez: baixa o Godot
scripts/build.sh         # testa e gera HipHipHurra.apk
scripts/build.sh test    # só testa
scripts/lint.sh          # confere estilo e formatação
scripts/lint.sh fix      # arruma sozinho o que der
```

## Publicar uma versão

1. Em `export_presets.cfg`, aumente `version/code` e `version/name`.
2. Escreva as novidades em `CHANGELOG.md`, com o título `## <versão>`.
3. Abra um pull request e junte na `main` quando os testes passarem. A `main` não aceita envio direto.

Ao juntar, o GitHub testa, compila e cria a release. Sem versão nova, ele só testa e compila.
Tudo que o CI baixa tem o SHA-256 conferido. Ao trocar a versão do Godot, refaça `scripts/gradle-verification.xml`:
em `android/build`, rode `GRADLE_USER_HOME=$(mktemp -d) ./gradlew --write-verification-metadata sha256 assembleStandardRelease` e copie `gradle/verification-metadata.xml`.
Com o cache antigo do Gradle a lista sai incompleta; por isso a pasta vazia.

A assinatura usa o segredo `ANDROID_KEYSTORE_BASE64` (Settings, Environments, `release`).
É a chave `~/.android/debug.keystore` em base64. Guarde uma cópia dela: sem a mesma chave, ninguém consegue atualizar o app.

## Pastas

Cada pasta reúne o código e os arquivos de uma parte do jogo, como recomenda a
[documentação do Godot](https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html).

| Pasta | O que tem |
|---|---|
| `main.gd`, `main.tscn` | Liga as partes. É o único lugar que conhece todas. |
| `character/` | Gestos, queda, olhar e aparência. |
| `character/male/`, `character/female/` | Corpo, `animations/`, `hairstyles/` e `outfits/` de cada um. |
| `adornments/` | Joias, acessórios, fantasias e maquiagens. |
| `wardrobe/` | Regras e lista de opções de estilo. Não conhece a tela nem o 3D. |
| `scenery/` | Fundos, luzes e câmera. |
| `race/` | Minijogo de corrida: pista, veículos e a pose de quem dirige. |
| `voice/` | "Hip hip" falado e digitado. |
| `ui/` | Painel de estilo, tema, fonte e ícones. |
| `audio/` | Sons. |
| `addons/hurra_voice/` | Parte Android: microfone, detector de "hip hip" e de batida. |
| `tests/` | Testes que o `build.sh` roda. |
| `tools/` | Geradores de imagens, animação e treino da voz. |
| `scripts/` | Comandos de terminal: instalar o Godot, testar, compilar e publicar. O Godot ignora esta pasta. |
| `.github/` | Testes e publicação automáticos, modelos de issue e de pull request, guia de contribuição, segurança e ajuda. |

## Regras

- As partes avisam por sinais; quem reage é o `main.gd`.
- Só `voice/voice.gd` fala com o plugin Android. O teste troca o plugin por um falso.
- Opção nova de estilo: uma linha em `wardrobe/catalog.gd` e os arquivos na pasta dela.
  Cabelo também precisa do brilho em `HAIR_BRIGHTNESS`; fundo novo fica em `scenery/scenery.gd`.
- Material vindo de `adornments/part_factory.gd` é dividido entre peças e dura o jogo todo: para mudar algo, use `variant()`.
- `wardrobe/legacy_preferences.gd` converte os estilos salvos até a versão 1.7. Pode sair quando ninguém mais usar essas versões.
