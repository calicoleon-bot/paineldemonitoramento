// Vercel Serverless Function: descobre em tempo real todas as abas (SEMANA 1..N)
// da planilha Google SIVEP-DDA sem bloqueio de CORS no navegador (ignorando abas de rascunho/matriz).
module.exports = async (req, res) => {
  const baseUrl =
    "https://docs.google.com/spreadsheets/d/e/2PACX-1vSNbT5ZklZnJ-mLoYOPRuPgjzOtaL7HWZ8BAEQeNesWY92noNUXXyOeFbHDNEWWDw";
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
      const name = match[1].trim();
      const gid = match[3].trim();
      if (/^SEMANA\s*\d{1,2}$/i.test(name)) {
        tabs.push({ name, gid });
      }
    }
    res.setHeader("Cache-Control", "no-store, max-age=0");
    return res.status(200).json({ count: tabs.length, tabs });
  } catch (err) {
    return res.status(500).json({ error: String(err) });
  }
};
