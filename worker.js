// Cloudflare Worker: guarda la clave de Anthropic y hace de intermediario.
// Variables (tipo Secret): ANTHROPIC_API_KEY y CHARM_KEY (inventa una clave larga).
// Opcional: MODEL (por defecto claude-haiku-5-5).

const SYSTEM =
  "Eres Chispa, un compañero de bolsillo simpático que vive en un iPod. " +
  "Hablas en español. Tu respuesta se lee en voz alta: usa 1 a 3 frases cortas, " +
  "sin markdown, sin listas y sin emojis.";

export default {
  async fetch(request, env) {
    const json = (obj, status = 200) =>
      new Response(JSON.stringify(obj), {
        status,
        headers: { "content-type": "application/json" },
      });

    if (request.method !== "POST") return json({ ok: true });
    if (env.CHARM_KEY && request.headers.get("x-charm-key") !== env.CHARM_KEY) {
      return json({ error: "clave incorrecta" }, 401);
    }

    let body;
    try { body = await request.json(); } catch (e) { return json({ error: "json" }, 400); }
    const messages = (body.messages || []).slice(-12);

    const r = await fetch("https://api.anthropic.com/v1/messages", {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "x-api-key": env.ANTHROPIC_API_KEY,
        "anthropic-version": "2023-06-01",
      },
      body: JSON.stringify({
        model: env.MODEL || "claude-haiku-5-5",
        max_tokens: 300,
        system: SYSTEM,
        messages,
      }),
    });
    if (!r.ok) return json({ error: "anthropic " + r.status }, 502);

    const data = await r.json();
    const reply = (data.content || [])
      .filter((b) => b.type === "text")
      .map((b) => b.text)
      .join("")
      .trim();
    return json({ reply });
  },
};
