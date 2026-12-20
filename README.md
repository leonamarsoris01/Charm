# Charm casero para iPod touch (iOS 12.5.8)

Avatar animado + hablar con la IA (mantén el botón, suelta, y responde en voz alta).

## 1. Compilar el .ipa (sin Mac)
1. Crea un repositorio en GitHub y sube TODO el contenido de esta carpeta (incluida `.github`).
2. Ve a **Actions → Build IPA → Run workflow**.
3. Cuando termine, baja el artefacto **Charm-ipa** (es un zip con `Charm.ipa`).
4. Si falla, copia el error y mándaselo a Claude.

## 2. Cerebro (intermediario gratis)
1. En Cloudflare crea un Worker y pega `worker/worker.js`.
2. En Settings → Variables agrega dos *Secrets*: `ANTHROPIC_API_KEY` (tu clave) y `CHARM_KEY` (inventa una clave larga).
3. Copia la dirección `https://….workers.dev`.

## 3. Instalar con 3uTools
1. Conecta el iPod y usa la opción de instalar/firmar IPA con tu Apple ID.
2. En el iPod: Ajustes → General → Perfiles y gestión de dispositivos → confiar en tu Apple ID.
3. Abre Charm, acepta micrófono y reconocimiento de voz.
4. Mantén pulsada la cara, pega la dirección del Worker y la clave `CHARM_KEY`.

Con Apple ID gratis la app caduca a los 7 días: hay que volver a firmarla.
