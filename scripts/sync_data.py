"""
Robô de Sincronização Automática - Vigilância Epidemiológica de Itatiaia (IBGE 330225)
Fontes exclusivas (zero dados sintéticos/inventados):
  1. API Web CGI do TabNet / SIVEP-Gripe / e-SUS Notifica / SINAN da SES-RJ (filtrado estritamente para Itatiaia - 330225)
  2. Planilha Google oficial do monitoramento SIVEP-DDA (GEA) publicada em CSV

Executado automaticamente pelo GitHub Actions para atualizar clean_itatiaia.json,
clean_itatiaia_detalhado.json e index.html, disparando o redeploy automático na Vercel.
"""

import csv
import io
import json
import re
import urllib.parse
import urllib.request
from datetime import datetime, timedelta

IBGE_ITATIAIA = "330225"
YEARS_ALL = [str(y) for y in range(2000, 2027)]
YEARS_DETAIL = [str(y) for y in range(2016, 2027)]
MESES_NOMES = [
    "Janeiro", "Fevereiro", "Março", "Abril", "Maio", "Junho",
    "Julho", "Agosto", "Setembro", "Outubro", "Novembro", "Dezembro"
]
SE_KEYS = [f"SE {i:02d}" for i in range(1, 54)]
GEA_NAME = "GEA (Doença Diarreica Aguda)"

SIVEP_DDA_CSV_URL = (
    "https://docs.google.com/spreadsheets/d/e/"
    "2PACX-1vSq-KY5nTwZeC9XXC_eOPyEBpdhy3RQDjMzG6JTlg2jKnFASSXH3biI22GbXP_OeA"
    "/pub?output=csv"
)

HEADERS = {
    "User-Agent": "Mozilla/5.0 (compatible; VigilanciaItatiaiaBot/2.0)",
    "Content-Type": "application/x-www-form-urlencoded",
}

# Endpoints macro (série anual completa 2000-2026) - exclusivamente Itatiaia
MACRO_ENDPOINTS = [
    {
        "name": "Dengue",
        "def": "sinan/tf_dengue.def",
        "linha": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano epidemiológico dos sintomas|SUBSTRING(A2.SEM_PRI,1,4)",
        "incremento": "Casos notificados|= Case when SUM(A2.Notificado) > 0 THEN SUM(A2.Notificado) ELSE 0 END|0|100",
    },
    {
        "name": "Chikungunya",
        "def": "sinan/tf_chikungunya.def",
        "linha": "Município RJ Residência|A2.id_mn_resi|1|territorio\\RJ_municip_dhx.cnv",
        "coluna": "Ano epidemiológico dos sintomas|SUBSTRING(A2.SEM_PRI,1,4)",
        "incremento": "Casos notificados|= Case when SUM(A2.Notificado)> 0 THEN SUM(A2.Notificado) ELSE 0 END|0|500",
    },
    {
        "name": "Zika",
        "def": "sinan/tf_zika.def",
        "linha": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano epidemiológico dos sintomas|SUBSTRING(A2.SEM_PRI,1,4)",
        "incremento": "Casos notificados|= Case when SUM(A2.Notificado)> 0 THEN SUM(A2.Notificado) ELSE 0 END|0|100",
    },
    {
        "name": "COVID-19 (Casos Confirmados)",
        "def": "covid19/esus_sivep.def",
        "linha": "Município de residência|dbo.td_municipio.no_municipio where dbo.td_municipio.co_municipio = fonte",
        "coluna": "Ano de inicio dos sintomas|substring(dt_sintoma,7,4)",
        "incremento": "Casos confirmados|=sum(case when classificacao = 'CONFIRMADO' then 1 else 0 end)",
    },
    {
        "name": "SRAG - Hospitalizações (SIVEP-Gripe)",
        "def": "sivep_gripe/sivep_gripe_bas.def",
        "linha": "Município de residência|td_municipio.no_municipio_rj where td_municipio.co_municipio = coalesce (co_mun_res, '000000')",
        "coluna": "Ano epidemiológico 1ºs sintomas|left(dt_semana_epid_prim_sint, 4)",
        "incremento": "Número de notificações|=count(*)",
    },
    {
        "name": "Violências (Interpessoal / Autoprovocada)",
        "def": "sinan/tf_violencia.def",
        "linha": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano notificação|SUBSTRING(A2.DT_NOTIFIC,1,4)",
        "incremento": "Número de Casos|=SUM(A2.CASOS)|0|100",
    },
    {
        "name": "Atendimento Antirrábico Humano",
        "def": "sinan/tf_antirrabico.def",
        "linha": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano notificação|SUBSTRING(A2.DT_NOTIFIC,1,4)|1|SINAN\\CNV\\dt_ano_sint_inv_2007.cnv",
        "incremento": "Casos Notificados|=SUM(1)|0|100",
    },
    {
        "name": "Tuberculose",
        "def": "sinan/tf_tuberculose.def",
        "linha": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi",
        "coluna": "Ano diagnóstico|SUBSTRING(A2.DT_DIAG,1,4)",
        "incremento": "Casos Totais|=SUM(A2.CASO_TOTAL)|0|200",
    },
]

# Endpoints dimensionais (2016-2026) filtrados estritamente para Itatiaia (330225)
DIMENSIONAL_SPECS = [
    {
        "name": "Dengue",
        "def": "sinan/tf_dengue.def",
        "coluna": "Ano epidemiológico dos sintomas|SUBSTRING(A2.SEM_PRI,1,4)",
        "incremento": "Casos notificados|= Case when SUM(A2.Notificado) > 0 THEN SUM(A2.Notificado) ELSE 0 END|0|100",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno epidemiológico dos sintomas",
        "dims": {
            "mes": "Mês epidemiológico dos sintomas|SUBSTRING(A2.DT_SIN_PRI,5,2)|1|SINAN\\CNV\\meses_dhx.cnv",
            "semana_epi": "Semana epidemiológica dos sintomas|SUBSTRING(A2.SEM_PRI,5,2)",
            "sexo": "Sexo|A2.CS_SEXO",
            "faixa_etaria": "Faixa Etária|A2.NU_IDADE_N|1|SINAN\\CNV\\fxetdengue_dhx.cnv",
            "bairros": "Bairro de Residência|A2.NM_BAIRRO",
        },
    },
    {
        "name": "COVID-19 (Casos Confirmados)",
        "def": "covid19/esus_sivep.def",
        "coluna": "Ano de inicio dos sintomas|substring(dt_sintoma,7,4)",
        "incremento": "Casos confirmados|=sum(case when classificacao = 'CONFIRMADO' then 1 else 0 end)",
        "mun_field": "SMunicípio de residência",
        "mun_val": "Itatiaia|330225|6",
        "periodo_field": None,
        "dims": {
            "mes": "Mês de inicio dos sintomas|substring(dt_sintoma,4,2)",
            "semana_epi": "Semana epidemiológica de inicio dos sintomas|dbo.td_semana_epi_iso.semana_epi where case when dt_sintoma IS NULL then 'NA' else  substring(dt_sintoma,7,4)+'-'+substring(dt_sintoma,4,2)+'-'+ substring(dt_sintoma,1,2) end = dbo.td_semana_epi_iso.data_iso",
            "sexo": "Sexo|sexo",
            "faixa_etaria": "Faixa etária|right('000'+idade,3)|1|covid19/fx_idade.cnv",
            "bairros": "Bairro|bairro",
        },
    },
    {
        "name": "SRAG - Hospitalizações (SIVEP-Gripe)",
        "def": "sivep_gripe/sivep_gripe_bas.def",
        "coluna": "Ano epidemiológico 1ºs sintomas|left(dt_semana_epid_prim_sint, 4)",
        "incremento": "Número de notificações|=count(*)",
        "mun_field": "SMunicípio de residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno epidemiológico 1ºs sintomas",
        "dims": {
            "mes": "Mês dos primeiros sintomas|right(left(dt_sin_pri, 7), 2)",
            "semana_epi": "Semana epidemiológica 1ºs sintomas|'Semana ' + right(dt_semana_epid_prim_sint, 2)",
            "sexo": "Sexo|coalesce(cs_sexo, 'I')|1|sivep_gripe/cs_sexo.cnv",
            "faixa_etaria": "Faixa etária|coalesce(cod_idade, '0000')|1|sivep_gripe/co_fx_etaria.cnv",
            "bairros": "Bairro de residência|bairro_completo",
        },
    },
    {
        "name": "Violências (Interpessoal / Autoprovocada)",
        "def": "sinan/tf_violencia.def",
        "coluna": "Ano notificação|SUBSTRING(A2.DT_NOTIFIC,1,4)",
        "incremento": "Número de Casos|=SUM(A2.CASOS)|0|100",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno notificação",
        "dims": {
            "mes": "Mês notificação|SUBSTRING(A2.DT_NOTIFIC,5,2)|1|SINAN\\CNV\\MESES_dhx.CNV",
            "semana_epi": "Semana epidemiológica da notificação|SUBSTRING(A2.SEM_NOT,5,2)|1|SINAN\\CNV\\semanaep_dhx.cnv",
            "sexo": "Sexo|A2.CS_SEXO_C",
            "faixa_etaria": "Faixa Etária violência|A2.NU_IDADE_N|1|SINAN\\CNV\\fxetviol2_dhx.cnv",
        },
    },
    {
        "name": "Atendimento Antirrábico Humano",
        "def": "sinan/tf_antirrabico.def",
        "coluna": "Ano notificação|SUBSTRING(A2.DT_NOTIFIC,1,4)|1|SINAN\\CNV\\dt_ano_sint_inv_2007.cnv",
        "incremento": "Casos Notificados|=SUM(1)|0|100",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno notificação",
        "dims": {
            "mes": "Mês notificação|SUBSTRING(A2.DT_NOTIFIC,5,2)|1|SINAN\\CNV\\MESES_dhx.CNV",
            "semana_epi": "Semana Epidemilógica de Notificação|RIGHT(A2.SEM_NOT,2)|1|SINAN\\CNV\\semanaep_dhx.cnv",
            "sexo": "Sexo|A2.CS_SEXO",
            "faixa_etaria": "Faixa Etária|A2.NU_IDADE_C",
        },
    },
    {
        "name": "Tuberculose",
        "def": "sinan/tf_tuberculose.def",
        "coluna": "Ano diagnóstico|SUBSTRING(A2.DT_DIAG,1,4)",
        "incremento": "Casos Totais|=SUM(A2.CASO_TOTAL)|0|200",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno diagnóstico",
        "dims": {
            "mes": "Mês diagnóstico|SUBSTRING(A2.DT_DIAG,5,2)",
            "sexo": "Sexo|A2.CS_SEXO|1|SINAN\\CNV\\sexo_dhx.cnv",
            "faixa_etaria": "Faixa etária Tuberculose|A2.NU_IDADE_N|1|SINAN\\CNV\\fxtubenet1_dhx.cnv",
        },
    },
    {
        "name": "Chikungunya",
        "def": "sinan/tf_chikungunya.def",
        "coluna": "Ano epidemiológico dos sintomas|SUBSTRING(A2.SEM_PRI,1,4)",
        "incremento": "Casos notificados|= Case when SUM(A2.Notificado)> 0 THEN SUM(A2.Notificado) ELSE 0 END|0|500",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno epidemiológico dos sintomas",
        "dims": {
            "mes": "Mês epidemiológico dos sintomas|SUBSTRING(A2.DT_SIN_PRI,5,2)|1|SINAN\\CNV\\meses_dhx.cnv",
            "semana_epi": "Semana epidemiológica dos sintomas|SUBSTRING(A2.SEM_PRI,5,2)",
            "sexo": "Sexo|A2.CS_SEXO|1|SINAN\\CNV\\sexo_dhx.cnv",
            "faixa_etaria": "Faixa Etária|A2.NU_IDADE_N|1|SINAN\\CNV\\fxetdengue_dhx.cnv",
        },
    },
    {
        "name": "Zika",
        "def": "sinan/tf_zika.def",
        "coluna": "Ano epidemiológico dos sintomas|SUBSTRING(A2.SEM_PRI,1,4)",
        "incremento": "Casos notificados|= Case when SUM(A2.Notificado)> 0 THEN SUM(A2.Notificado) ELSE 0 END|0|100",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno epidemiológico dos sintomas",
        "dims": {
            "mes": "Mês epidemiológico dos sintomas|SUBSTRING(A2.DT_SIN_PRI,5,2)|1|SINAN\\CNV\\meses_dhx.cnv",
            "semana_epi": "Semana epidemiológica dos sintomas|SUBSTRING(A2.SEM_PRI,5,2)",
            "sexo": "Sexo|A2.CS_SEXO|1|SINAN\\CNV\\sexo_dhx.cnv",
            "faixa_etaria": "Faixa Etária|A2.NU_IDADE_N|1|SINAN\\CNV\\fxetdengue_dhx.cnv",
        },
    },
]


def post_tabnet_latin1(def_path, pairs):
    """Envia requisição POST ao TabNet SES-RJ codificando estritamente em ISO-8859-1."""
    url = f"http://sistemas.saude.rj.gov.br/tabnetbd/webtabx.exe?{def_path}"
    encoded_pairs = [
        f"{urllib.parse.quote_plus(k, encoding='latin-1')}={urllib.parse.quote_plus(v, encoding='latin-1')}"
        for k, v in pairs
    ]
    body = "&".join(encoded_pairs).encode("ascii")
    req = urllib.request.Request(url, data=body, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=45) as resp:
        return resp.read().decode("latin-1", errors="ignore")


def parse_tabnet_table(html):
    cols = [c.strip() for c in re.findall(r"data\.addColumn\('number','([^']+)'\)", html)]
    rows = {}
    for m in re.finditer(r'\[\{v:"([^"]*)",f:"([^"]*)"\}\s*,([\s\S]*?)\]', html):
        label = m.group(2).strip()
        cells = re.findall(r"\{v:\s*([0-9.]+)\s*,\s*f:\s*'([^']*)'\}", m.group(3))
        row_vals = {}
        for i, col in enumerate(cols):
            if i < len(cells):
                row_vals[col] = int(round(float(cells[i][0])))
        rows[label] = row_vals
    return rows


def std_mes(m):
    checks = [
        ("01|Jan", "Janeiro"), ("02|Fev", "Fevereiro"), ("03|Mar", "Março"),
        ("04|Abr", "Abril"), ("05|Mai", "Maio"), ("06|Jun", "Junho"),
        ("07|Jul", "Julho"), ("08|Ago", "Agosto"), ("09|Set", "Setembro"),
        ("10|Out", "Outubro"), ("11|Nov", "Novembro"), ("12|Dez", "Dezembro"),
    ]
    for pat, name in checks:
        if re.search(pat, m, re.IGNORECASE):
            return name
    return None


def std_se(lbl):
    if lbl == "Total" or re.search(r"Ignor|Branco|Aplica", lbl, re.IGNORECASE):
        return None
    m = re.search(r"/(\d{1,2})$", lbl) or re.search(r"(\d{1,2})\s*$", lbl)
    if m:
        n = int(m.group(1))
        if 1 <= n <= 53:
            return f"SE {n:02d}"
    return None


def std_sexo(s):
    if re.match(r"^F", s, re.IGNORECASE):
        return "Feminino"
    if re.match(r"^M", s, re.IGNORECASE):
        return "Masculino"
    return "Ignorado"


def std_bairro(b):
    u = (b or "").strip().upper()
    if not u or re.match(r"^(IGNORADO|BRANCO|INDEFINIDO|N[AÃ]O INFORMADO|SEM INFORMACAO|TOTAL)$", u):
        return None
    rules = [
        (r"CAMPO ALEGRE", "Campo Alegre"),
        (r"JARDIM ITATIAIA|JD ITATIAIA", "Jardim Itatiaia"),
        (r"PENEDO", "Penedo"),
        (r"^CENTRO", "Centro"),
        (r"VILA ODETE|VL ODETE", "Vila Odete"),
        (r"NOVA CONQUISTA|NOVQA|OCNQUISTA", "Nova Conquista"),
        (r"VILA ESPERAN|VILLA ESPERAN", "Vila Esperança"),
        (r"VILA PINHEIRO|VL PINHEIRO|VINHA PINHEIRO", "Vila Pinheiro"),
        (r"VILA MAGN|VL MAGNOLIA|VLA MAGNOLIA", "Vila Magnólia"),
        (r"VILA MAIA", "Vila Maia"),
        (r"VILA FL[OÓ]RIDA|VILA FLORIDA", "Vila Flórida"),
        (r"VILA MARTINS", "Vila Martins"),
        (r"VILA NITER", "Vila Niterói"),
        (r"VILA PARA|VL PARAISO", "Vila Paraíso"),
        (r"MARECHAL JARDIM", "Marechal Jardim"),
        (r"CASAL GARCIA", "Casal Garcia"),
        (r"PAINEIRAS|JD PAINEIRAS", "Jardim Paineiras"),
        (r"MARING[AÁ]", "Maringá"),
        (r"MAROMBA", "Maromba"),
        (r"MAU[AÁ]", "Visconde de Mauá"),
        (r"FURNAS", "Vila Residencial de Furnas"),
        (r"PARQUE NACIONAL", "Parque Nacional"),
        (r"OUTROS MUNIC", "Outros Municípios"),
    ]
    for pat, clean in rules:
        if re.search(pat, u):
            return clean
    return b.strip().title()


def calc_epi_week(dt):
    jan1 = datetime(dt.year, 1, 1)
    dow_sun0 = (jan1.weekday() + 1) % 7  # Sun=0..Sat=6
    start_w1 = jan1 - timedelta(days=dow_sun0) if dow_sun0 <= 3 else jan1 + timedelta(days=7 - dow_sun0)
    diff = (dt - start_w1).days
    if diff < 0:
        return 52
    return min(53, (diff // 7) + 1)


def empty_bucket():
    return {
        "mes": {m: 0 for m in MESES_NOMES},
        "semana_epi": {s: 0 for s in SE_KEYS},
        "sexo": {"Feminino": 0, "Masculino": 0, "Ignorado": 0},
        "faixa_etaria": {},
        "bairros": {},
    }


def fetch_sivep_dda_google_sheet():
    """Baixa e consolida os dados reais da planilha Google SIVEP-DDA (GEA)."""
    print("Baixando planilha oficial SIVEP-DDA (Google Sheets CSV)...")
    req = urllib.request.Request(SIVEP_DDA_CSV_URL, headers={"User-Agent": HEADERS["User-Agent"]})
    with urllib.request.urlopen(req, timeout=30) as resp:
        csv_text = resp.read().decode("utf-8-sig", errors="replace")

    gea_macro = {y: 0 for y in YEARS_ALL}
    gea_macro["Ignorado"] = 0
    gea_macro["Total"] = 0

    gea_det = {}
    for k in YEARS_DETAIL + ["Consolidado (2016-2026)"]:
        b = empty_bucket()
        b["sexo_nao_aplicavel"] = True
        b["plano_tratamento"] = {"Plano A": 0, "Plano B": 0, "Plano C": 0, "Ignorado": 0}
        b["zona"] = {"Urbana": 0, "Rural": 0}
        b["faixa_etaria"] = {"< 1 ano": 0, "1 a 4 anos": 0, "5 a 9 anos": 0, "10 anos e mais": 0, "Ignorado": 0}
        gea_det[k] = b

    reader = csv.reader(io.StringIO(csv_text))
    rows = list(reader)
    for row in rows[4:]:
        if len(row) < 10:
            continue
        dt_str = row[1].strip()
        m_dt = re.match(r"^(\d{2})/(\d{2})/(\d{4})$", dt_str)
        if not m_dt:
            continue

        dd, mm, yyyy = int(m_dt.group(1)), int(m_dt.group(2)), m_dt.group(3)
        if yyyy in gea_macro:
            gea_macro[yyyy] += 1
        gea_macro["Total"] += 1

        if yyyy in YEARS_DETAIL:
            m_name = MESES_NOMES[mm - 1]
            se_raw = row[0].strip()
            se_num = int(se_raw) if re.match(r"^\d{1,2}$", se_raw) else calc_epi_week(datetime(int(yyyy), mm, dd))
            se_key = f"SE {max(1, min(53, se_num)):02d}"

            fx_key = "Ignorado"
            if row[3].strip().lower() == "x":
                fx_key = "< 1 ano"
            elif row[4].strip().lower() == "x":
                fx_key = "1 a 4 anos"
            elif row[5].strip().lower() == "x":
                fx_key = "5 a 9 anos"
            elif row[6].strip().lower() == "x":
                fx_key = "10 anos e mais"
            elif re.match(r"^\d+$", row[2].strip()):
                age = int(row[2].strip())
                fx_key = "< 1 ano" if age < 1 else ("1 a 4 anos" if age <= 4 else ("5 a 9 anos" if age <= 9 else "10 anos e mais"))

            b_std = std_bairro(row[9])
            z_key = "Rural" if (len(row) > 11 and row[11].strip().lower() == "x") else "Urbana"
            p_key = "Ignorado"
            if len(row) > 13 and row[13].strip().lower() == "x":
                p_key = "Plano A"
            elif len(row) > 14 and row[14].strip().lower() == "x":
                p_key = "Plano B"
            elif len(row) > 15 and row[15].strip().lower() == "x":
                p_key = "Plano C"

            for bk in (yyyy, "Consolidado (2016-2026)"):
                gea_det[bk]["mes"][m_name] += 1
                gea_det[bk]["semana_epi"][se_key] += 1
                gea_det[bk]["faixa_etaria"][fx_key] += 1
                gea_det[bk]["zona"][z_key] += 1
                gea_det[bk]["plano_tratamento"][p_key] += 1
                if b_std:
                    gea_det[bk]["bairros"][b_std] = gea_det[bk]["bairros"].get(b_std, 0) + 1

    print(f" -> SIVEP-DDA (GEA): {gea_macro['Total']} registros sincronizados da planilha Google.")
    return gea_macro, gea_det


def main():
    print(f"[{datetime.now().isoformat()}] Iniciando sincronização SES-RJ (Itatiaia 330225) + SIVEP-DDA...")

    with open("clean_itatiaia_detalhado.json", "r", encoding="utf-8") as f:
        full_data = json.load(f)

    macro = full_data.get("historico_macro", {})
    detalhado = full_data.get("detalhado", {})

    # 1. Atualizar Série Histórica Macro (SES-RJ TabNet)
    for ep in MACRO_ENDPOINTS:
        name = ep["name"]
        try:
            html = post_tabnet_latin1(
                ep["def"],
                [("Linha", ep["linha"]), ("Coluna", ep["coluna"]), ("Incremento", ep["incremento"])],
            )
            table = parse_tabnet_table(html)
            itatiaia_row = next((v for k, v in table.items() if "itatiaia" in k.lower()), None)
            if itatiaia_row:
                if name not in macro:
                    macro[name] = {y: 0 for y in YEARS_ALL}
                    macro[name]["Ignorado"] = 0
                    macro[name]["Total"] = 0
                for col, val in itatiaia_row.items():
                    if col in macro[name] or col == "Total":
                        macro[name][col] = val
                print(f" -> [Macro] {name}: Total = {macro[name].get('Total')}")
        except Exception as e:
            print(f"Aviso macro ({name}): {e}")

    # 2. Atualizar Dimensões 2016-2026 (SE, Mês, Bairros, Faixa Etária, Sexo) exclusivamente Itatiaia
    for spec in DIMENSIONAL_SPECS:
        name = spec["name"]
        print(f"Sincronizando dimensões de {name} (2016-2026)...")
        ag_buckets = {k: empty_bucket() for k in YEARS_DETAIL + ["Consolidado (2016-2026)"]}
        success_any = False

        for dim_key, linha_expr in spec["dims"].items():
            pairs = [
                ("Linha", linha_expr),
                ("Coluna", spec["coluna"]),
                ("Incremento", spec["incremento"]),
                (spec["mun_field"], spec["mun_val"]),
            ]
            if spec["periodo_field"]:
                for y in YEARS_DETAIL:
                    pairs.append((spec["periodo_field"], f"{y}|{y}|4"))
            try:
                html = post_tabnet_latin1(spec["def"], pairs)
                table = parse_tabnet_table(html)
                if not table:
                    continue
                success_any = True
                for row_lbl, cols in table.items():
                    if row_lbl in ("Total", "0"):
                        continue
                    for y in YEARS_DETAIL:
                        v = int(cols.get(y, 0))
                        if v <= 0:
                            continue
                        if dim_key == "mes":
                            mk = std_mes(row_lbl)
                            if mk:
                                ag_buckets[y]["mes"][mk] += v
                                ag_buckets["Consolidado (2016-2026)"]["mes"][mk] += v
                        elif dim_key == "semana_epi":
                            sk = std_se(row_lbl)
                            if sk:
                                ag_buckets[y]["semana_epi"][sk] += v
                                ag_buckets["Consolidado (2016-2026)"]["semana_epi"][sk] += v
                        elif dim_key == "sexo":
                            sx = std_sexo(row_lbl)
                            ag_buckets[y]["sexo"][sx] += v
                            ag_buckets["Consolidado (2016-2026)"]["sexo"][sx] += v
                        elif dim_key == "faixa_etaria":
                            ag_buckets[y]["faixa_etaria"][row_lbl] = ag_buckets[y]["faixa_etaria"].get(row_lbl, 0) + v
                            ag_buckets["Consolidado (2016-2026)"]["faixa_etaria"][row_lbl] = (
                                ag_buckets["Consolidado (2016-2026)"]["faixa_etaria"].get(row_lbl, 0) + v
                            )
                        elif dim_key == "bairros":
                            bk = std_bairro(row_lbl)
                            if bk:
                                ag_buckets[y]["bairros"][bk] = ag_buckets[y]["bairros"].get(bk, 0) + v
                                ag_buckets["Consolidado (2016-2026)"]["bairros"][bk] = (
                                    ag_buckets["Consolidado (2016-2026)"]["bairros"].get(bk, 0) + v
                                )
            except Exception as e:
                print(f"Aviso dimensão ({name} / {dim_key}): {e}")

        if success_any:
            detalhado[name] = ag_buckets

    # 3. Atualizar SIVEP-DDA (GEA) a partir da Planilha Google
    try:
        gea_macro, gea_det = fetch_sivep_dda_google_sheet()
        macro[GEA_NAME] = gea_macro
        detalhado[GEA_NAME] = gea_det
    except Exception as e:
        print(f"Aviso SIVEP-DDA Google Sheet: {e}")

    # 4. Recalcular agregação "Todos os Agravos (Geral)"
    geral = {}
    for k in YEARS_DETAIL + ["Consolidado (2016-2026)"]:
        b = empty_bucket()
        for ag_name, ag_obj in detalhado.items():
            if ag_name == "Todos os Agravos (Geral)":
                continue
            yd = ag_obj.get(k)
            if not yd:
                continue
            for m in MESES_NOMES:
                b["mes"][m] += yd.get("mes", {}).get(m, 0)
            for s in SE_KEYS:
                b["semana_epi"][s] += yd.get("semana_epi", {}).get(s, 0)
            for sx in ("Feminino", "Masculino", "Ignorado"):
                b["sexo"][sx] += yd.get("sexo", {}).get(sx, 0)
            for bk, bv in yd.get("bairros", {}).items():
                b["bairros"][bk] = b["bairros"].get(bk, 0) + bv
            for fk, fv in yd.get("faixa_etaria", {}).items():
                b["faixa_etaria"][fk] = b["faixa_etaria"].get(fk, 0) + fv
        geral[k] = b
    detalhado["Todos os Agravos (Geral)"] = geral

    # 5. Salvar JSONs e injetar no index.html
    full_data["historico_macro"] = macro
    full_data["detalhado"] = detalhado
    full_data["metadados"]["data_atualizacao"] = datetime.now().strftime("%Y-%m-%d %H:%M:%S")

    with open("clean_itatiaia.json", "w", encoding="utf-8") as f:
        json.dump(macro, f, indent=4, ensure_ascii=False)

    with open("clean_itatiaia_detalhado.json", "w", encoding="utf-8") as f:
        json.dump(full_data, f, ensure_ascii=False)

    with open("index.html", "r", encoding="utf-8") as f:
        html_content = f.read()

    marker_start = "const EPIDEMIO_DATA = "
    marker_end = ";\n    </script>"
    idx_start = html_content.find(marker_start)
    idx_end = html_content.find(marker_end, idx_start)
    if idx_start != -1 and idx_end != -1:
        compact_json = json.dumps(full_data, ensure_ascii=False)
        new_html = html_content[: idx_start + len(marker_start)] + compact_json + html_content[idx_end:]
        with open("index.html", "w", encoding="utf-8") as f:
            f.write(new_html)
        print("index.html atualizado com a nova base sincronizada!")
    else:
        print("Aviso: marcador EPIDEMIO_DATA não encontrado no index.html.")

    print("Sincronização concluída com sucesso.")


if __name__ == "__main__":
    main()
