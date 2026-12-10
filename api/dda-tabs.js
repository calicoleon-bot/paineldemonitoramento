// Vercel Serverless Function: descobre em tempo real todas as abas (SEMANA 1..N)
// da planilha Google SIVEP-DDA sem bloqueio de CORS no navegador.
module.exports = async (req, res) => {
  const baseUrl =
    "https://docs.google.com/spreadsheets/d/e/2PACX-1vSq-KY5nTwZeC9XXC_eOPyEBpdhy3RQDjMzG6JTlg2jKnFASSXH3biI22GbXP_OeA";
  try {
    const response = await fetch(`${baseUrl}/pubhtml?_cb=${Date.now()}`, {
      headers: { "User-Agent": "VigilanciaItatiaia/1.0" },
    });
    if (!response.ok) {
      return res.status(502).json({ error: `HTTP ${response.status}` });
    }
    const html = await response.text();
    const tabs = [];
    const re = /items\.push\(\{name:\s*"([^"]+)",\s*pageUrl:\s*"([^"]+)",\s*gid:\s*"([^"]+)"/g;
    let match;
    while ((match = re.exec(html)) !== null) {
      tabs.push({ name: match[1].trim(), gid: match[3].trim() });
    }
    res.setHeader("Cache-Control", "no-store, max-age=0");
    return res.status(200).json({ count: tabs.length, tabs });
  } catch (err) {
    return res.status(500).json({ error: String(err) });
  }
};
