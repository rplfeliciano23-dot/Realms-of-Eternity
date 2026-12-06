# Captura visual automatizada

## Objetivo

O workflow `Art visual preview` executa a cena isolada de composição com o renderer GL Compatibility real, usando Xvfb e Mesa em software, e publica uma captura PNG como artefato do GitHub Actions.

Isso permite revisar a composição pelo navegador ou aplicativo do GitHub, sem instalar Godot no celular.

## Como obter a captura

1. Abra a aba **Actions** do repositório.
2. Selecione **Capture art composition preview**.
3. Toque em **Run workflow** e confirme a execução na branch desejada (normalmente `main`).
4. Quando terminar, abra a execução e baixe o artefato `realms-art-composition-preview`.
5. Extraia o ZIP e abra `art-composition.png`.

O workflow também roda automaticamente em pull requests que alterem a arte, a cena experimental, o script de composição, o capturador ou o próprio workflow.

## Limites

- A captura é do laboratório isolado, não dos mapas jogáveis.
- O renderer usa Mesa em software no runner; diferenças pequenas de renderização podem ocorrer em relação a um dispositivo físico.
- A captura comprova que a cena foi desenhada e salva, mas a decisão de escala, composição, repetição do terreno e integração ainda exige revisão visual.
- Nenhum arquivo de gameplay ou mapa jogável é alterado por esse processo.
