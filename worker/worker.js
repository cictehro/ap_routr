export default {
  async fetch(request, env) {
    const reply = (status, text) => new Response(text, { status });
    if (request.method !== "POST" || new URL(request.url).pathname !== "/logs") return reply(404, "Not found");
    if (Number(request.headers.get("content-length")) > 900000) return reply(413, "Too large");
    const text = await request.text();
    if (!text.startsWith("ap-routr debugging report") || text.length > 250000) return reply(400, "Not a report");

    const now = new Date().toISOString();
    const folder = `https://api.github.com/repos/${env.REPO}/contents/logs/${now.slice(0, 10)}`;
    const headers = {
      Authorization: `Bearer ${env.GITHUB_TOKEN}`,
      Accept: "application/vnd.github+json",
      "User-Agent": "ap-routr",
    };

    const list = await fetch(folder, { headers });
    if (!list.ok && list.status !== 404) return reply(502, "Storage unavailable");
    if (list.ok && (await list.json()).length >= 25) return reply(429, "Daily limit reached, try tomorrow");

    let binary = "";
    for (const byte of new TextEncoder().encode(text)) binary += String.fromCharCode(byte);
    const name = `${now.slice(11, 19).replaceAll(":", "-")}-${crypto.randomUUID().slice(0, 6)}.txt`;
    const saved = await fetch(`${folder}/${name}`, {
      method: "PUT",
      headers,
      body: JSON.stringify({ message: "Add files via upload", content: btoa(binary) }),
    });
    return saved.ok ? reply(200, "Sent") : reply(502, "Could not save");
  },
};
