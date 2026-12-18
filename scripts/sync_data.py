"""
Robô de Sincronização Automática Completa - Vigilância Epidemiológica de Itatiaia (IBGE 330225)
Cobertura total: TODOS os 28 agravos oficiais da SES-RJ + SIVEP-DDA (GEA)

Fontes exclusivas (zero dados sintéticos ou inventados):
  1. API Web CGI do TabNet / SIVEP-Gripe / e-SUS Notifica / SINAN da SES-RJ
     (filtrado estritamente para o município de residência Itatiaia - IBGE 330225)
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
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime, timedelta

IBGE_ITATIAIA = "330225"
YEARS_ALL = [str(y) for y in range(2000, 2028)]
YEARS_DETAIL = [str(y) for y in range(2016, 2028)]
CONSOLIDADO_LABEL = "Consolidado (2016-2027)"
MESES_NOMES = [
    "Janeiro", "Fevereiro", "Março", "Abril", "Maio", "Junho",
    "Julho", "Agosto", "Setembro", "Outubro", "Novembro", "Dezembro"
]
SE_KEYS = [f"SE {i:02d}" for i in range(1, 54)]
GEA_NAME = "GEA (Doença Diarreica Aguda)"
COVID_NAME = "Covid-19"

SIVEP_DDA_BASE_URL = (
    "https://docs.google.com/spreadsheets/d/e/"
    "2PACX-1vSNbT5ZklZnJ-mLoYOPRuPgjzOtaL7HWZ8BAEQeNesWY92noNUXXyOeFbHDNEWWDw"
)
SIVEP_DDA_CSV_URL = f"{SIVEP_DDA_BASE_URL}/pub?output=csv"

HEADERS = {
    "User-Agent": "Mozilla/5.0 (compatible; VigilanciaItatiaiaBot/3.0)",
    "Content-Type": "application/x-www-form-urlencoded",
}

# ==============================================================================
# AGRAVOS DA SES-RJ (GEA via Google Sheets; Dengue, Chikungunya e Covid-19 via pastas locais CSV/)
# ==============================================================================
ALL_SES_RJ_SPECS = [
    # --- 1. SIVEP-Gripe ---
    {
        "name": "SRAG - Hospitalizações (SIVEP-Gripe)",
        "def": "sivep_gripe/sivep_gripe_bas.def",
        "linha_mun": "Município de residência|td_municipio.no_municipio_rj where td_municipio.co_municipio = coalesce (co_mun_res, '000000')",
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
    # --- 3 e 4. SINAN Arboviroses (Dengue e Chikungunya excluídas: alimentadas exclusivamente pelas pastas locais CSV/DENGUE e CSV/CHIKUNGUNYA) ---
    {
        "name": "Zika",
        "def": "sinan/tf_zika.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano epidemiológico dos sintomas|SUBSTRING(A2.SEM_PRI,1,4)",
        "incremento": "Casos notificados|= Case when SUM(A2.Notificado)> 0 THEN SUM(A2.Notificado) ELSE 0 END|0|100",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno epidemiológico dos sintomas",
        "classif": {
            "arbovirose": True,
            "field": "SClassificação Final",
            "conf_vals": ["Confirmado|01|2"],
            "desc_vals": ["Descartado|05|2"],
        },
        "dims": {
            "mes": "Mês epidemiológico dos sintomas|SUBSTRING(A2.DT_SIN_PRI,5,2)|1|SINAN\\CNV\\meses_dhx.cnv",
            "semana_epi": "Semana epidemiológica dos sintomas|SUBSTRING(A2.SEM_PRI,5,2)",
            "sexo": "Sexo|A2.CS_SEXO|1|SINAN\\CNV\\sexo_dhx.cnv",
            "faixa_etaria": "Faixa Etária|A2.NU_IDADE_N|1|SINAN\\CNV\\fxetdengue_dhx.cnv",
        },
    },
    # --- 6 a 9. SINAN Violências e Acidentes ---
    {
        "name": "Violências (Interpessoal / Autoprovocada)",
        "def": "sinan/tf_violencia.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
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
        "name": "Intoxicação Exógena",
        "def": "Sinan/tf_intoxicacao_exogena.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano epidemiológico dos 1º sintomas|SUBSTRING(A2.DT_SIN_PRI,1,4)",
        "incremento": "Casos notificados|= SUM(A2.casos)|0|100",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": None,
        "classif": {
            "arbovirose": False,
            "field": "SClassificação Final",
            "conf_vals": ["Intoxicação confirmada|1|1"],
            "desc_vals": ["Só Exposição|2|1", "Reação Adversa|3|1", "Outro Diagnóstico|4|1", "Síndrome de abstinência|5|1"],
        },
        "dims": {
            "mes": "Mês 1º sintomas|SUBSTRING(A2.DT_SIN_PRI,5,2)|1|SINAN\\CNV\\meses_dhx.cnv",
            "semana_epi": "Semana epidemiológica dos 1º sintomas|SUBSTRING(A2.SEM_PRI,5,2)|1|SINAN\\CNV\\semanaep_dhx.cnv",
            "sexo": "Sexo|A2.CS_SEXO_C",
            "faixa_etaria": "Faixa Etária SINAN|A2.NU_IDADE_C",
        },
    },
    {
        "name": "Acidentes por Animais Peçonhentos",
        "def": "sinan/tf_animais_peconhentos.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and substring(A2.id_mn_resi,1,2) = '33'",
        "coluna": "Ano Notificação|SUBSTRING(A2.DT_NOTIFIC,1,4)|1|SINAN\\CNV\\dt_ano_sint_inv_2015.cnv",
        "incremento": "Número de Casos|=SUM(A2.notificado)|0|200",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno Notificação",
        "dims": {
            "mes": "Mês Notificação|SUBSTRING(A2.DT_NOTIFIC,5,2)|1|SINAN\\CNV\\meses_dhx.cnv",
            "semana_epi": "Semana Notificação|SUBSTRING(A2.SEM_NOT,5,2)|1|SINAN\\CNV\\semanaep_dhx.cnv",
            "sexo": "Sexo|A2.CS_SEXO_C",
            "faixa_etaria": "Faixa etária SINAN|A2.NU_IDADE_N|1|SINAN\\CNV\\fxidad13net_dhx.cnv",
        },
    },
    {
        "name": "Atendimento Antirrábico Humano",
        "def": "sinan/tf_antirrabico.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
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
    # --- 10 a 11. SINAN Saúde do Trabalhador ---
    {
        "name": "Acidente de Trabalho (DART)",
        "def": "Sinan/tf_acidente_trabalho.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and substring(A2.id_mn_resi,1,2) = '33'",
        "coluna": "Ano notificação|SUBSTRING(A2.DT_NOTIFIC,1,4)",
        "incremento": "Número de Casos|=SUM(A2.casos)|0|200",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": None,
        "dims": {
            "mes": "Mês notificação|SUBSTRING(A2.DT_NOTIFIC,5,2)|1|SINAN\\CNV\\MESES_dhx.CNV",
            "semana_epi": "Semana epidemiológica notificação|SUBSTRING(A2.SEM_NOT,5,2)|1|SINAN\\CNV\\semanaep_dhx.cnv",
            "sexo": "Sexo|A2.CS_SEXO|1|SINAN\\CNV\\sexo_dhx.cnv",
            "faixa_etaria": "Faixa etária SINAN|A2.NU_IDADE_C",
        },
    },
    {
        "name": "Acidente de Trabalho c/ Material Biológico",
        "def": "Sinan/tf_acidtrab_biologico.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and substring(A2.id_mn_resi,1,2) = '33'",
        "coluna": "Ano acidente|SUBSTRING(A2.DT_ACID,1,4)|1|SINAN\\CNV\\ANOS_dhx.CNV",
        "incremento": "Casos Notificados|=SUM(A2.CASOS)|0|1000",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": None,
        "dims": {
            "mes": "Mês acidente|SUBSTRING(A2.DT_ACID,5,2)|1|SINAN\\CNV\\MESES_dhx.CNV",
            "semana_epi": "Semana epidemiológica notificação|SUBSTRING(A2.SEM_NOT,5,2)|1|SINAN\\CNV\\semanaep_dhx.cnv",
            "sexo": "Sexo|A2.CS_SEXO|1|SINAN\\CNV\\sexo_dhx.cnv",
            "faixa_etaria": "Faixa etária SINAN|A2.NU_IDADE_C",
        },
    },
    # --- 12 a 22. SINAN Doenças Transmissíveis e Crônicas ---
    {
        "name": "Tuberculose",
        "def": "sinan/tf_tuberculose.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi",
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
        "name": "Hanseníase",
        "def": "sinan/tf_hanseniase.def",
        "linha_mun": "Município RJ Residência|CONCAT(td_municipio.co_municipio,CONCAT(' - ',td_municipio.no_municipio))  where td_municipio.co_municipio = A2.id_mn_resi",
        "coluna": "Ano diagnóstico|SUBSTRING(A2.dt_diag,1,4)|1|SINAN\\CNV\\ANOS_dhx.CNV",
        "incremento": "Número de Casos¹|=SUM(caso)|0",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": None,
        "dims": {
            "mes": "Mês diagnóstico|SUBSTRING(A2.dt_diag,6,2)|1|SINAN\\CNV\\MESES_dhx.CNV",
            "sexo": "Sexo|A2.CS_SEXO_C",
            "faixa_etaria": "Faixa Etária|A2.NU_IDADE_C",
        },
    },
    {
        "name": "Hepatites Virais",
        "def": "sinan/tf_hepatites.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano epidemiológico dos sintomas|SUBSTRING(A2.SEM_PRI,1,4)",
        "incremento": "Casos notificados|= Case when SUM(A2.casos) > 0 THEN SUM(A2.casos) ELSE 0 END|0|500",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": None,
        "classif": {
            "arbovirose": False,
            "field": "SClassificação final",
            "conf_vals": ["Confirmação laboratorial|1|1", "Confirmação clínico-epidemiológica|2|1"],
            "desc_vals": ["Descartado|3|1", "Cicatriz sorológica|4|1"],
        },
        "dims": {
            "mes": "Mês epidemiológico dos sintomas|SUBSTRING(A2.DT_SIN_PRI,5,2)|1|SINAN\\CNV\\meses_dhx.cnv",
            "semana_epi": "Semana epidemiológica dos sintomas|SUBSTRING(A2.SEM_PRI,5,2)",
            "sexo": "Sexo|A2.CS_SEXO_C",
            "faixa_etaria": "Faixa Etária SINAN|A2.NU_IDADE_C",
        },
    },
    {
        "name": "Leptospirose",
        "def": "sinan/tf_lepto.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano epidemiológico dos sintomas|SUBSTRING(A2.SEM_PRI,1,4)",
        "incremento": "Casos notificados|= Case when SUM(A2.Notificado) > 0 THEN SUM(A2.Notificado) ELSE 0 END|0|500",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno epidemiológico dos sintomas",
        "classif": {
            "arbovirose": False,
            "field": "SClassificação Final",
            "conf_vals": ["Confirmado|1|1"],
            "desc_vals": ["Descartado|2|1"],
        },
        "dims": {
            "mes": "Mês epidemiológico dos sintomas|SUBSTRING(A2.DT_SIN_PRI,5,2)|1|SINAN\\CNV\\meses_dhx.cnv",
            "semana_epi": "Semana epidemiológica dos sintomas|SUBSTRING(A2.SEM_PRI,5,2)",
            "sexo": "Sexo|A2.CS_SEXO|1|SINAN\\CNV\\sexo_dhx.cnv",
            "faixa_etaria": "Faixa Etária SINAN|A2.NU_IDADE_N|1|SINAN\\CNV\\fxripsanet_dhx.cnv",
            "bairros": "Bairro de Residência|A2.NM_BAIRRO",
        },
    },
    {
        "name": "Febre Maculosa / Rickettsioses",
        "def": "sinan/tf_fmaculosa.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano epidemiológico dos sintomas|SUBSTRING(A2.SEM_PRI,1,4)",
        "incremento": "Casos notificados|= Case when SUM(A2.Notificado) > 0 THEN SUM(A2.Notificado) ELSE 0 END|0|100",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno epidemiológico dos sintomas",
        "classif": {
            "arbovirose": False,
            "field": "SClassificação Final",
            "conf_vals": ["Confirmado|1|1"],
            "desc_vals": ["Descartado|2|1"],
        },
        "dims": {
            "mes": "Mês epidemiológico dos sintomas|SUBSTRING(A2.DT_SIN_PRI,5,2)|1|SINAN\\CNV\\meses_dhx.cnv",
            "semana_epi": "Semana epidemiológica dos sintomas|SUBSTRING(A2.SEM_PRI,5,2)",
            "sexo": "Sexo|A2.CS_SEXO_C",
            "faixa_etaria": "Faixa Etária SINAN|A2.NU_IDADE_N|1|SINAN\\CNV\\fxripsanet_dhx.cnv",
            "bairros": "Bairro de Residência|A2.NM_BAIRRO",
        },
    },
    {
        "name": "Esporotricose",
        "def": "sinan/tf_esporotricose.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano epidemiológico dos sintomas|SUBSTRING(A2.SEM_PRI,1,4)",
        "incremento": "Casos notificados|= Case when SUM(A2.Notificado) > 0 THEN SUM(A2.Notificado) ELSE 0 END|0|100",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno epidemiológico dos sintomas",
        "classif": {
            "arbovirose": False,
            "field": "SClassificação Final",
            "conf_vals": ["Confirmado|1|1"],
            "desc_vals": ["Descartado|2|1"],
        },
        "dims": {
            "mes": "Mês epidemiológico dos sintomas|SUBSTRING(A2.DT_SIN_PRI,5,2)|1|SINAN\\CNV\\meses_dhx.cnv",
            "semana_epi": "Semana epidemiológica dos sintomas|SUBSTRING(A2.SEM_PRI,5,2)",
            "sexo": "Sexo|A2.CS_SEXO|1|SINAN\\CNV\\sexo_dhx.cnv",
            "faixa_etaria": "Faixa Etária SINAN|A2.NU_IDADE_N|1|SINAN\\CNV\\fxripsanet_dhx.cnv",
            "bairros": "Bairro de Residência|A2.NM_BAIRRO",
        },
    },
    {
        "name": "Leishmaniose Tegumentar Americana",
        "def": "sinan/tf_lta.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano Diagnóstico|SUBSTRING(A2.DT_DIAG,1,4)",
        "incremento": "Casos confirmados|CASE WHEN A2.evolucao <> '6' THEN 1 ELSE 0 END|0",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno Diagnóstico",
        "dims": {
            "mes": "Mês Diagnóstico|SUBSTRING(A2.DT_DIAG,5,2)|1|SINAN\\CNV\\meses_dhx.cnv",
            "semana_epi": "Semana Diagnóstico|SUBSTRING(A2.SEM_DIAG,5,2)|1|SINAN\\CNV\\semanaep_dhx.cnv",
            "sexo": "Sexo|A2.CS_SEXO|1|SINAN\\CNV\\sexo_dhx.cnv",
            "faixa_etaria": "Faixa Etária SINAN|A2.NU_IDADE_N|1|SINAN\\CNV\\fxripsanet_dhx.cnv",
            "bairros": "Bairro do Local Provável|A2.NOBAIINF",
        },
    },
    {
        "name": "Leishmaniose Visceral",
        "def": "sinan/tf_leish.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano epidemiológico dos sintomas|SUBSTRING(A2.SEM_PRI,1,4)",
        "incremento": "Caso notificados|1",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno epidemiológico dos sintomas",
        "classif": {
            "arbovirose": False,
            "field": "SClassificação Final",
            "conf_vals": ["Confirmado|1|1"],
            "desc_vals": ["Descartado|2|1"],
        },
        "dims": {
            "mes": "Mês epidemiológico dos sintomas|SUBSTRING(A2.DT_SIN_PRI,5,2)|1|SINAN\\CNV\\meses_dhx.cnv",
            "semana_epi": "Semana epidemiológica dos sintomas|SUBSTRING(A2.SEM_PRI,5,2)",
            "sexo": "Sexo|A2.CS_SEXO|1|SINAN\\CNV\\sexo_dhx.cnv",
            "faixa_etaria": "Faixa Etária SINAN|A2.NU_IDADE_N|1|SINAN\\CNV\\fxripsanet_dhx.cnv",
            "bairros": "Bairro do Local Provável|A2.NOBAIINF",
        },
    },
    {
        "name": "Malária",
        "def": "sinan/tf_malaria.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano epidemiológico dos sintomas|SUBSTRING(A2.SEM_PRI,1,4)",
        "incremento": "Casos notificados|= Case when SUM(A2.Notificado) > 0 THEN SUM(A2.Notificado) ELSE 0 END|0|500",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno epidemiológico dos sintomas",
        "classif": {
            "arbovirose": False,
            "field": "SClassificação Final",
            "conf_vals": ["Confirmado|1|1"],
            "desc_vals": ["Descartado|2|1"],
        },
        "dims": {
            "mes": "Mês epidemiológico dos sintomas|SUBSTRING(A2.DT_SIN_PRI,5,2)|1|SINAN\\CNV\\meses_dhx.cnv",
            "semana_epi": "Semana epidemiológica dos sintomas|SUBSTRING(A2.SEM_PRI,5,2)",
            "sexo": "Sexo|A2.CS_SEXO_C",
            "faixa_etaria": "Faixa Etária SINAN|A2.NU_IDADE_N|1|SINAN\\CNV\\fxripsanet_dhx.cnv",
            "bairros": "Bairro da infecção|A2.nobaiinf",
        },
    },
    {
        "name": "Doença de Chagas",
        "def": "sinan/tf_chagas.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano epidemiológico dos sintomas|SUBSTRING(A2.SEM_PRI,1,4)",
        "incremento": "Casos notificados|= Case when SUM(CAST(A2.Notificado AS INTEGER)) > 0 THEN SUM(CAST(A2.Notificado AS INTEGER)) ELSE 0 END|0|100",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno epidemiológico dos sintomas",
        "classif": {
            "arbovirose": False,
            "field": "SClassificação Final",
            "conf_vals": [
                "Dengue Clássico|01|2", "Dengue com complicações|02|2",
                "Febre Hemorrágica do Dengue|03|2", "Síndrome do Choque do Dengue|04|2",
                "Dengue|10|2", "Dengue com sinais de alarme|11|2", "Dengue grave|12|2",
            ],
            "desc_vals": ["Descartado|05|2"],
        },
        "dims": {
            "mes": "Mês epidemiológico dos sintomas|SUBSTRING(A2.DT_SIN_PRI,5,2)|1|SINAN\\CNV\\meses_dhx.cnv",
            "semana_epi": "Semana epidemiológica dos sintomas|SUBSTRING(A2.SEM_PRI,5,2)",
            "sexo": "Sexo|A2.CS_SEXO_C",
            "faixa_etaria": "Faixa Etária SINAN|A2.NU_IDADE_N|1|SINAN\\CNV\\fxripsanet_dhx.cnv",
            "bairros": "Bairro de Residência|A2.NM_BAIRRO",
        },
    },
    {
        "name": "Esquistossomose",
        "def": "sinan/tf_esquissotomose.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano epidemiológico dos sintomas|SUBSTRING(A2.SEM_PRI,1,4)",
        "incremento": "Casos notificados|= Case when SUM(CAST(A2.Notificado AS INTEGER)) > 0 THEN SUM(CAST(A2.Notificado AS INTEGER)) ELSE 0 END|0|100",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno epidemiológico dos sintomas",
        "dims": {
            "mes": "Mês epidemiológico dos sintomas|SUBSTRING(A2.DT_SIN_PRI,5,2)|1|SINAN\\CNV\\meses_dhx.cnv",
            "semana_epi": "Semana epidemiológica dos sintomas|SUBSTRING(A2.SEM_PRI,5,2)",
            "sexo": "Sexo|A2.CS_SEXO_C",
            "faixa_etaria": "Faixa Etária SINAN|A2.NU_IDADE_N|1|SINAN\\CNV\\fxripsanet_dhx.cnv",
            "bairros": "Bairro de Residência|A2.NM_BAIRRO",
        },
    },
    # --- 23 a 28. SINAN ISTs / HIV-Aids ---
    {
        "name": "Sífilis em Gestante",
        "def": "sinan/tf_sifilisgestante.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano Diagnóstico|SUBSTRING(A2.DT_DIAG,1,4)",
        "incremento": "Casos Notificados|=SUM(A2.CASO_NOTIFICADO)|0|100",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno Diagnóstico",
        "classif": {
            "arbovirose": False,
            "field": "SClassificacao Final",
            "conf_vals": ["Confirmado|1|1"],
            "desc_vals": ["Descartado|2|1"],
        },
        "dims": {
            "mes": "Mês diagnóstico|SUBSTRING(A2.DT_DIAG,5,2)|1|SINAN\\CNV\\MESES_dhx.CNV",
            "sexo": "Sexo|A2.CS_SEXO",
            "faixa_etaria": "Faixa Etária|A2.NU_IDADE_C",
        },
    },
    {
        "name": "Sífilis Adquirida",
        "def": "sinan/tf_sifilis_adquirida.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano 1º sintomas|SUBSTRING(A2.DT_SIN_PRI,1,4)",
        "incremento": "Casos Notificados|=SUM(A2.notificado)|0|100",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno 1º sintomas",
        "classif": {
            "arbovirose": False,
            "field": "SClassificação Final",
            "conf_vals": ["Confirmado|1|1"],
            "desc_vals": ["Descartado|2|1"],
        },
        "dims": {
            "mes": "Mês 1º sintomas|SUBSTRING(A2.DT_SIN_PRI,5,2)|1|SINAN\\CNV\\MESES_dhx.CNV",
            "sexo": "Sexo|A2.CS_SEXO|1|SINAN\\CNV\\sexo_dhx.cnv",
            "faixa_etaria": "Faixa Etária|A2.NU_IDADE_N|1|SINAN\\CNV\\fxidad13net_dhx.CNV",
        },
    },
    {
        "name": "Sífilis Congênita",
        "def": "sinan/tf_sifilis.def",
        "linha_mun": "Município RJ Residência|dbo.td_municipio.co_municipio+' - '+dbo.td_municipio.no_municipio  where dbo.td_municipio.co_municipio = A2.id_mn_resi and SUBSTRING(id_mn_resi ,1,2) = '33'",
        "coluna": "Ano Diagnóstico|SUBSTRING(A2.DT_DIAG,1,4)",
        "incremento": "Casos Notificados|=SUM(A2.CASO_NOTIFICADO)|0|100",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": "PAno Diagnóstico",
        "classif": {
            "arbovirose": False,
            "field": "SDiagnóstico Final",
            "conf_vals": [
                "Sífilis Congênita Recente|1|1",
                "Sífilis Congênita Tardia|2|1",
                "Aborto|3|1",
                "Natimorto|4|1",
            ],
            "desc_vals": ["Descartado|5|1"],
        },
        "dims": {
            "mes": "Mês diagnóstico|SUBSTRING(A2.DT_DIAG,5,2)|1|SINAN\\CNV\\MESES_dhx.CNV",
            "sexo": "Sexo  - criança|A2.CS_SEXO|1|SINAN\\CNV\\sexo_dhx.cnv",
            "faixa_etaria": "Faixa Etária  - criança|A2.fx_crianca",
        },
    },
    {
        "name": "Aids em Adultos",
        "def": "Sinan/tf_aids_adulto.def",
        "linha_mun": "Município RJ Residência|CONCAT(td_municipio.co_municipio,CONCAT(' - ',td_municipio.no_municipio))  where td_municipio.co_municipio = A2.id_mn_resi",
        "coluna": "Ano notificação|SUBSTRING(A2.DT_NOTIFIC,1,4)|1|SINAN\\CNV\\dt_ano_sint_inv.cnv",
        "incremento": "Número de Casos HIV²|=SUM(A2.casosHIV)|0",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": None,
        "dims": {
            "mes": "Mês notificação|SUBSTRING(A2.DT_NOTIFIC,6,2)|1|SINAN\\CNV\\MESES_dhx.CNV",
            "sexo": "Sexo|A2.CS_SEXO_C",
            "faixa_etaria": "Faixa Etaria SINAN|A2.FX_SINAN",
        },
    },
    {
        "name": "Aids em Crianças",
        "def": "Sinan/tf_aids_crianca.def",
        "linha_mun": "Município RJ Residência|CONCAT(td_municipio.co_municipio,CONCAT(' - ',td_municipio.no_municipio))  where td_municipio.co_municipio = A2.id_mn_resi",
        "coluna": "Ano notificação|SUBSTRING(A2.DT_NOTIFIC,1,4)|1|SINAN\\CNV\\ANOS_dhx.CNV",
        "incremento": "Número de Casos HIV²|=SUM(A2.casosHIV)|0",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": None,
        "dims": {
            "mes": "Mês notificação|SUBSTRING(A2.DT_NOTIFIC,6,2)|1|SINAN\\CNV\\MESES_dhx.CNV",
            "sexo": "Sexo|A2.CS_SEXO_C",
            "faixa_etaria": "Faixa Etaria criança|A2.FX_5",
        },
    },
    {
        "name": "HIV em Gestante",
        "def": "Sinan/tf_hiv_gestante.def",
        "linha_mun": "Município RJ Residência|CONCAT(td_municipio.co_municipio,CONCAT(' - ',td_municipio.no_municipio))  where td_municipio.co_municipio = A2.id_mn_resi",
        "coluna": "Ano notificação|SUBSTRING(A2.DT_NOTIFIC,1,4)",
        "incremento": "Casos em gestantes HIV no período|=SUM(A2.casosHIV)|0",
        "mun_field": "SMunicípio RJ Residência",
        "mun_val": "330225 - Itatiaia|330225|6",
        "periodo_field": None,
        "dims": {
            "mes": "Mês notificação|SUBSTRING(A2.DT_NOTIFIC,6,2)|1|SINAN\\CNV\\MESES_dhx.CNV",
            "faixa_etaria": "Faixa etária da mãe (idade fértil)|A2.fx_SINAN",
        },
    },
]


def post_tabnet_latin1(def_path, pairs):
    """Envia requisição POST ao TabNet SES-RJ codificando estritamente em ISO-8859-1."""
    url = f"http://sistemas.saude.rj.gov.br/tabnetbd/webtabx.exe?{def_path}"
    encoded_pairs = [
        f"{urllib.parse.quote_plus(k, encoding='latin-1', errors='ignore')}="
        f"{urllib.parse.quote_plus(v, encoding='latin-1', errors='ignore')}"
        for k, v in pairs
    ]
    body = "&".join(encoded_pairs).encode("ascii")
    req = urllib.request.Request(url, data=body, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=35) as resp:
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
    dow_sun0 = (jan1.weekday() + 1) % 7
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
        "bairros_mes": {},
    }


def _query_tabnet_macro_and_dims(spec, extra_pairs=None):
    """Consulta TabNet SES-RJ (macro 2000-2026 + dimensões 2016-2026) com filtro opcional."""
    name = spec["name"]
    extra_pairs = extra_pairs or []

    macro_row = {y: 0 for y in YEARS_ALL}
    macro_row["Ignorado"] = 0
    macro_row["Total"] = 0
    macro_ok = False
    try:
        html = post_tabnet_latin1(
            spec["def"],
            [
                ("Linha", spec["linha_mun"]),
                ("Coluna", spec["coluna"]),
                ("Incremento", spec["incremento"]),
            ] + extra_pairs,
        )
        macro_ok = True
        table = parse_tabnet_table(html)
        itatiaia_row = next((v for k, v in table.items() if "itatiaia" in k.lower()), None)
        if itatiaia_row:
            for col, val in itatiaia_row.items():
                if col in macro_row or col == "Total":
                    macro_row[col] = val
    except Exception as e:
        print(f"Aviso macro ({name}): {e}")
        macro_row = None

    ag_buckets = {k: empty_bucket() for k in YEARS_DETAIL + [CONSOLIDADO_LABEL]}
    success_any = False
    dims_ok = True
    for dim_key, linha_expr in spec.get("dims", {}).items():
        pairs = [
            ("Linha", linha_expr),
            ("Coluna", spec["coluna"]),
            ("Incremento", spec["incremento"]),
            (spec["mun_field"], spec["mun_val"]),
        ]
        if spec.get("periodo_field"):
            for y in YEARS_DETAIL:
                pairs.append((spec["periodo_field"], f"{y}|{y}|4"))
        pairs.extend(extra_pairs)
        try:
            html = post_tabnet_latin1(spec["def"], pairs)
            table = parse_tabnet_table(html)
            success_any = True
            if not table:
                continue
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
                            ag_buckets[CONSOLIDADO_LABEL]["mes"][mk] += v
                    elif dim_key == "semana_epi":
                        sk = std_se(row_lbl)
                        if sk:
                            ag_buckets[y]["semana_epi"][sk] += v
                            ag_buckets[CONSOLIDADO_LABEL]["semana_epi"][sk] += v
                    elif dim_key == "sexo":
                        sx = std_sexo(row_lbl)
                        ag_buckets[y]["sexo"][sx] += v
                        ag_buckets[CONSOLIDADO_LABEL]["sexo"][sx] += v
                    elif dim_key == "faixa_etaria":
                        ag_buckets[y]["faixa_etaria"][row_lbl] = ag_buckets[y]["faixa_etaria"].get(row_lbl, 0) + v
                        ag_buckets[CONSOLIDADO_LABEL]["faixa_etaria"][row_lbl] = (
                            ag_buckets[CONSOLIDADO_LABEL]["faixa_etaria"].get(row_lbl, 0) + v
                        )
                    elif dim_key == "bairros":
                        bk = std_bairro(row_lbl)
                        if bk:
                            ag_buckets[y]["bairros"][bk] = ag_buckets[y]["bairros"].get(bk, 0) + v
                            ag_buckets[CONSOLIDADO_LABEL]["bairros"][bk] = (
                                ag_buckets[CONSOLIDADO_LABEL]["bairros"].get(bk, 0) + v
                            )
        except Exception as e:
            dims_ok = False
            print(f"Aviso dimensão ({name} / {dim_key}): {e}")

    # Cruzamento Bairro x Mês (somente para anos onde o agravo possui dados de bairro)
    dims_map = spec.get("dims", {})
    if "bairros" in dims_map and "mes" in dims_map and spec.get("periodo_field"):
        for y in YEARS_DETAIL:
            if not ag_buckets[y]["bairros"]:
                continue
            bm_pairs = [
                ("Linha", dims_map["bairros"]),
                ("Coluna", dims_map["mes"]),
                ("Incremento", spec["incremento"]),
                (spec["mun_field"], spec["mun_val"]),
                (spec["periodo_field"], f"{y}|{y}|4"),
            ] + extra_pairs
            try:
                html_bm = post_tabnet_latin1(spec["def"], bm_pairs)
                table_bm = parse_tabnet_table(html_bm)
                for row_lbl, cols in table_bm.items():
                    if row_lbl in ("Total", "0"):
                        continue
                    bk = std_bairro(row_lbl)
                    if not bk:
                        continue
                    for col_lbl, v in cols.items():
                        iv = int(v)
                        if iv <= 0 or col_lbl == "Total":
                            continue
                        mk = std_mes(col_lbl)
                        if not mk:
                            continue
                        b_dict_y = ag_buckets[y]["bairros_mes"].setdefault(bk, {})
                        b_dict_y[mk] = b_dict_y.get(mk, 0) + iv
                        b_dict_c = ag_buckets[CONSOLIDADO_LABEL]["bairros_mes"].setdefault(bk, {})
                        b_dict_c[mk] = b_dict_c.get(mk, 0) + iv
            except Exception as e:
                print(f"Aviso dimensão cruzada ({name} / bairros_mes / {y}): {e}")

    return macro_row if macro_ok else None, (ag_buckets if success_any else None), (macro_ok and dims_ok)


def _subtract_buckets(tot_b, conf_b, desc_b):
    """Calcula bucket Sem Resultado (max(0, total - confirmado - descartado)) sem inventar dados."""
    sem = empty_bucket()
    for m in MESES_NOMES:
        sem["mes"][m] = max(0, tot_b["mes"].get(m, 0) - conf_b["mes"].get(m, 0) - desc_b["mes"].get(m, 0))
    for s in SE_KEYS:
        sem["semana_epi"][s] = max(0, tot_b["semana_epi"].get(s, 0) - conf_b["semana_epi"].get(s, 0) - desc_b["semana_epi"].get(s, 0))
    for sx in ("Feminino", "Masculino", "Ignorado"):
        sem["sexo"][sx] = max(0, tot_b["sexo"].get(sx, 0) - conf_b["sexo"].get(sx, 0) - desc_b["sexo"].get(sx, 0))
    for dim in ("faixa_etaria", "bairros"):
        for k, v in tot_b.get(dim, {}).items():
            rem = max(0, v - conf_b.get(dim, {}).get(k, 0) - desc_b.get(dim, {}).get(k, 0))
            if rem > 0:
                sem[dim][k] = rem
    for bk, m_map in tot_b.get("bairros_mes", {}).items():
        c_map = conf_b.get("bairros_mes", {}).get(bk, {})
        d_map = desc_b.get("bairros_mes", {}).get(bk, {})
        for mk, mv in m_map.items():
            rem = max(0, mv - c_map.get(mk, 0) - d_map.get(mk, 0))
            if rem > 0:
                sem["bairros_mes"].setdefault(bk, {})[mk] = rem
    return sem


def _sum_buckets_into(dst, src):
    for m in MESES_NOMES:
        dst["mes"][m] += src["mes"].get(m, 0)
    for s in SE_KEYS:
        dst["semana_epi"][s] += src["semana_epi"].get(s, 0)
    for sx in ("Feminino", "Masculino", "Ignorado"):
        dst["sexo"][sx] += src["sexo"].get(sx, 0)
    for dim in ("faixa_etaria", "bairros"):
        for k, v in src.get(dim, {}).items():
            if v > 0:
                dst[dim][k] = dst[dim].get(k, 0) + v
    for bk, m_map in src.get("bairros_mes", {}).items():
        for mk, mv in m_map.items():
            if mv > 0:
                d_map = dst["bairros_mes"].setdefault(bk, {})
                d_map[mk] = d_map.get(mk, 0) + mv


def sync_single_disease(spec):
    """Sincroniza série macro (2000-2026) + todas as dimensões (2016-2026) + classificação quando disponível."""
    name = spec["name"]
    macro_row, det_buckets, _ = _query_tabnet_macro_and_dims(spec)
    classif_macro = None

    c_spec = spec.get("classif")
    if c_spec and macro_row is not None and det_buckets is not None:
        field = c_spec["field"]
        conf_pairs = [(field, v) for v in c_spec["conf_vals"]]
        desc_pairs = [(field, v) for v in c_spec["desc_vals"]]

        c_macro, c_det, c_ok = _query_tabnet_macro_and_dims(spec, conf_pairs)
        d_macro, d_det, d_ok = _query_tabnet_macro_and_dims(spec, desc_pairs)

        if c_ok and d_ok and c_macro is not None and d_macro is not None and c_det is not None and d_det is not None:
            s_macro = {y: max(0, macro_row.get(y, 0) - c_macro.get(y, 0) - d_macro.get(y, 0)) for y in YEARS_ALL}
            s_macro["Ignorado"] = max(0, macro_row.get("Ignorado", 0) - c_macro.get("Ignorado", 0) - d_macro.get("Ignorado", 0))
            s_macro["Total"] = max(0, macro_row.get("Total", 0) - c_macro.get("Total", 0) - d_macro.get("Total", 0))
            classif_macro = {
                "confirmado": c_macro,
                "descartado": d_macro,
                "sem_resultado": s_macro,
            }

            cons_sem = empty_bucket()
            for y in YEARS_DETAIL:
                sem_y = _subtract_buckets(det_buckets[y], c_det[y], d_det[y])
                _sum_buckets_into(cons_sem, sem_y)
                det_buckets[y]["por_classif"] = {
                    "confirmado": c_det[y],
                    "descartado": d_det[y],
                    "sem_resultado": sem_y,
                }
            det_buckets[CONSOLIDADO_LABEL]["por_classif"] = {
                "confirmado": c_det[CONSOLIDADO_LABEL],
                "descartado": d_det[CONSOLIDADO_LABEL],
                "sem_resultado": cons_sem,
            }

    tot_str = macro_row["Total"] if macro_row else "sem retorno macro"
    cls_str = ""
    if classif_macro:
        cls_str = f" [Conf:{classif_macro['confirmado']['Total']} Desc:{classif_macro['descartado']['Total']} S/R:{classif_macro['sem_resultado']['Total']}]"
    print(f" -> [SES-RJ] {name}: Total = {tot_str}{cls_str} | Dimensões OK = {det_buckets is not None}")
    return name, macro_row, det_buckets, classif_macro


def parse_dda_date(dt_str, default_year="2026"):
    """Interpreta datas dd/mm/yyyy (incluindo variantes como 18/042026 ou erro de digitação no ano)."""
    s = (dt_str or "").strip()
    m = re.match(r"^(\d{1,2})/(\d{1,2})/(\d{2,4})$", s)
    if not m:
        m = re.match(r"^(\d{1,2})/(\d{2})(\d{4})$", s)
    if not m:
        return None
    dd, mm = int(m.group(1)), int(m.group(2))
    yr_raw = m.group(3)
    yyyy = f"20{yr_raw}" if len(yr_raw) == 2 else yr_raw
    if not (1 <= mm <= 12 and 1 <= dd <= 31):
        return None
    if yyyy not in YEARS_DETAIL:
        yyyy = default_year
    return dd, mm, yyyy


def fetch_single_dda_tab(tab_info):
    """Baixa o CSV de uma única aba (SEMANA X) da planilha Google SIVEP-DDA."""
    gid = tab_info["gid"]
    url = f"{SIVEP_DDA_BASE_URL}/pub?gid={gid}&single=true&output=csv"
    req = urllib.request.Request(url, headers={"User-Agent": HEADERS["User-Agent"]})
    with urllib.request.urlopen(req, timeout=30) as resp:
        return tab_info, resp.read().decode("utf-8-sig", errors="replace")


def detect_dda_col_map(rows):
    """Mapeia dinamicamente os índices das colunas de cada aba SIVEP-DDA (com ou sem coluna NOME)."""
    row0 = [c.strip().upper() for c in rows[0]] if len(rows) > 0 else []
    row3 = [c.strip().upper() for c in rows[3]] if len(rows) > 3 else []

    def find_exact(arr, target, max_idx=19):
        for idx, val in enumerate(arr[:max_idx]):
            if val == target:
                return idx
        return None

    has_nome = "NOME" in row0[:6]
    shift = 1 if has_nome else 0

    return {
        "dt": find_exact(row0, "DATA DO ATENDIMENTO") if find_exact(row0, "DATA DO ATENDIMENTO") is not None else 1,
        "idade": find_exact(row0, "IDADE") if find_exact(row0, "IDADE") is not None else (2 + shift),
        "bairro": find_exact(row0, "BAIRRO") if find_exact(row0, "BAIRRO") is not None else (9 + shift),
        "m1": find_exact(row3, "< 1") if find_exact(row3, "< 1") is not None else (3 + shift),
        "f1_4": find_exact(row3, "1 A 4") if find_exact(row3, "1 A 4") is not None else (4 + shift),
        "f5_9": find_exact(row3, "5 A 9") if find_exact(row3, "5 A 9") is not None else (5 + shift),
        "f10p": find_exact(row3, "10 +") if find_exact(row3, "10 +") is not None else (6 + shift),
        "rural": find_exact(row3, "RURAL") if find_exact(row3, "RURAL") is not None else (11 + shift),
        "pa": find_exact(row3, "A") if find_exact(row3, "A") is not None else (13 + shift),
        "pb": find_exact(row3, "B") if find_exact(row3, "B") is not None else (14 + shift),
        "pc": find_exact(row3, "C") if find_exact(row3, "C") is not None else (15 + shift),
    }


def fetch_sivep_dda_google_sheet():
    """Descobre automaticamente TODAS as abas (SEMANA 1..N) da planilha Google SIVEP-DDA e consolida todos os registros."""
    print("Descobrindo todas as abas da planilha oficial SIVEP-DDA (/pubhtml)...")
    req = urllib.request.Request(f"{SIVEP_DDA_BASE_URL}/pubhtml", headers={"User-Agent": HEADERS["User-Agent"]})
    with urllib.request.urlopen(req, timeout=30) as resp:
        pub_html = resp.read().decode("utf-8", errors="replace")

    tabs = []
    for m in re.finditer(r'items\.push\(\{name:\s*"([^"]+)",\s*pageUrl:\s*"([^"]+)",\s*gid:\s*"([^"]+)"', pub_html):
        t_name = m.group(1).strip()
        if re.match(r"^SEMANA\s*\d{1,2}$", t_name, re.IGNORECASE):
            tabs.append({"name": t_name, "gid": m.group(3).strip()})

    if not tabs:
        # Fallback caso o formato HTML mude
        tabs = [{"name": "SEMANA 1", "gid": "1925110264"}]

    print(f" -> {len(tabs)} abas encontradas na planilha SIVEP-DDA. Baixando em paralelo...")

    gea_macro = {y: 0 for y in YEARS_ALL}
    gea_macro["Ignorado"] = 0
    gea_macro["Total"] = 0

    gea_det = {}
    for k in YEARS_DETAIL + [CONSOLIDADO_LABEL]:
        b = empty_bucket()
        b["sexo_nao_aplicavel"] = True
        b["plano_tratamento"] = {"Plano A": 0, "Plano B": 0, "Plano C": 0, "Ignorado": 0}
        b["zona"] = {"Urbana": 0, "Rural": 0}
        b["faixa_etaria"] = {"< 1 ano": 0, "1 a 4 anos": 0, "5 a 9 anos": 0, "10 anos e mais": 0, "Ignorado": 0}
        gea_det[k] = b

    tab_results = []
    with ThreadPoolExecutor(max_workers=6) as pool:
        futs = [pool.submit(fetch_single_dda_tab, t) for t in tabs]
        for fut in as_completed(futs):
            try:
                tab_results.append(fut.result())
            except Exception as e:
                print(f"Aviso ao baixar aba SIVEP-DDA: {e}")

    for tab_info, csv_text in tab_results:
        tab_name = tab_info["name"]
        m_tab_se = re.search(r"(\d{1,2})", tab_name)
        tab_se_num = int(m_tab_se.group(1)) if m_tab_se else 0

        reader = csv.reader(io.StringIO(csv_text))
        rows = list(reader)
        if len(rows) < 5:
            continue
        cmap = detect_dda_col_map(rows)

        # Detectar o ano predominante da aba (para corrigir eventuais erros de digitação como '1026')
        yr_votes = {}
        dt_idx = cmap["dt"]
        for r in rows[4:]:
            if len(r) > dt_idx:
                my = re.search(r"/(\d{4})$", r[dt_idx].strip())
                if my and my.group(1) in YEARS_DETAIL:
                    yr_votes[my.group(1)] = yr_votes.get(my.group(1), 0) + 1
        default_year = max(yr_votes, key=yr_votes.get) if yr_votes else str(max(2026, min(2027, datetime.now().year)))

        def cell(r, idx):
            return r[idx].strip() if idx < len(r) else ""

        for row in rows[4:]:
            if len(row) < 10:
                continue
            parsed_dt = parse_dda_date(cell(row, cmap["dt"]), default_year=default_year)
            if not parsed_dt:
                continue

            dd, mm, yyyy = parsed_dt
            if yyyy in gea_macro:
                gea_macro[yyyy] += 1
            gea_macro["Total"] += 1

            if yyyy in YEARS_DETAIL:
                m_name = MESES_NOMES[mm - 1]
                se_raw = cell(row, 0)
                if 1 <= tab_se_num <= 53:
                    se_num = tab_se_num
                elif re.match(r"^\d{1,2}$", se_raw):
                    se_num = int(se_raw)
                else:
                    se_num = calc_epi_week(datetime(int(yyyy), mm, dd))
                se_key = f"SE {max(1, min(53, se_num)):02d}"

                fx_key = "Ignorado"
                if cell(row, cmap["m1"]).lower() == "x":
                    fx_key = "< 1 ano"
                elif cell(row, cmap["f1_4"]).lower() == "x":
                    fx_key = "1 a 4 anos"
                elif cell(row, cmap["f5_9"]).lower() == "x":
                    fx_key = "5 a 9 anos"
                elif cell(row, cmap["f10p"]).lower() == "x":
                    fx_key = "10 anos e mais"
                else:
                    idade_raw = cell(row, cmap["idade"]).lower()
                    if "mes" in idade_raw or "dia" in idade_raw:
                        fx_key = "< 1 ano"
                    else:
                        m_age = re.match(r"^(\d+)", idade_raw)
                        if m_age:
                            age = int(m_age.group(1))
                            fx_key = "< 1 ano" if age < 1 else ("1 a 4 anos" if age <= 4 else ("5 a 9 anos" if age <= 9 else "10 anos e mais"))

                b_std = std_bairro(cell(row, cmap["bairro"]))
                z_key = "Rural" if cell(row, cmap["rural"]).lower() == "x" else "Urbana"
                p_key = "Ignorado"
                if cell(row, cmap["pa"]).lower() == "x":
                    p_key = "Plano A"
                elif cell(row, cmap["pb"]).lower() == "x":
                    p_key = "Plano B"
                elif cell(row, cmap["pc"]).lower() == "x":
                    p_key = "Plano C"

                for bk in (yyyy, CONSOLIDADO_LABEL):
                    gea_det[bk]["mes"][m_name] += 1
                    gea_det[bk]["semana_epi"][se_key] += 1
                    gea_det[bk]["faixa_etaria"][fx_key] += 1
                    gea_det[bk]["zona"][z_key] += 1
                    gea_det[bk]["plano_tratamento"][p_key] += 1
                    if b_std:
                        gea_det[bk]["bairros"][b_std] = gea_det[bk]["bairros"].get(b_std, 0) + 1
                        bm_map = gea_det[bk]["bairros_mes"].setdefault(b_std, {})
                        bm_map[m_name] = bm_map.get(m_name, 0) + 1

    print(f" -> [Google Sheets] SIVEP-DDA (GEA): {gea_macro['Total']} registros sincronizados de {len(tabs)} abas.")
    return gea_macro, gea_det, tabs


def age_to_covid_faixa(age_str):
    s = (age_str or "").strip()
    if not re.match(r"^\d+$", s):
        return "Ignorado"
    a = int(s)
    if a < 1:
        return "Menor de 1 ano"
    if a <= 4:
        return "01 a 04 anos"
    if a <= 9:
        return "05 a 09 anos"
    if a <= 19:
        return "10 a 19 anos"
    if a <= 29:
        return "20 a 29 anos"
    if a <= 39:
        return "30 a 39 anos"
    if a <= 49:
        return "40 a 49 anos"
    if a <= 59:
        return "50 a 59 anos"
    if a <= 69:
        return "60 a 69 anos"
    if a <= 79:
        return "70 a 79 anos"
    return "80 anos e mais"


def std_test_type(raw):
    u = (raw or "").strip().upper()
    if not u:
        return None
    if "ANTÍGENO" in u or "ANTIGENO" in u:
        return "Teste Rápido - Antígeno"
    if "RT-PCR" in u or "PCR" in u:
        return "RT-PCR"
    if "RT-LAMP" in u or "LAMP" in u:
        return "RT-LAMP"
    if "RÁPIDO" in u or "RAPIDO" in u:
        if "IGM" in u:
            return "Teste Rápido - Anticorpo IgM"
        if "IGG" in u:
            return "Teste Rápido - Anticorpo IgG"
        return "Teste Rápido - Anticorpo"
    if "SOROL" in u or "ELISA" in u or "ECLIA" in u or "CLIA" in u:
        return raw.strip().title()
    return raw.strip()


def empty_covid_bucket():
    b = empty_bucket()
    b["faixa_etaria"] = {
        "Menor de 1 ano": 0, "01 a 04 anos": 0, "05 a 09 anos": 0, "10 a 19 anos": 0,
        "20 a 29 anos": 0, "30 a 39 anos": 0, "40 a 49 anos": 0, "50 a 59 anos": 0,
        "60 a 69 anos": 0, "70 a 79 anos": 0, "80 anos e mais": 0, "Ignorado": 0,
    }
    b["covid_extras"] = {
        "sintomas": {},
        "vacina_status": {"Vacinado (Sim)": 0, "Não Vacinado": 0, "Ignorado": 0},
        "vacina_doses_resumo": {
            "1 Dose": 0,
            "Mais de 1 Dose (2+)": 0,
            "Vacinado (Dose N.I.)": 0,
            "Não Vacinado / Ignorado": 0,
        },
        "vacina_doses_detalhe": {
            "1 Dose": 0,
            "2 Doses": 0,
            "3 Doses (c/ Reforço)": 0,
            "4+ Doses (c/ 2º Reforço)": 0,
            "Vacinado (Dose N.I.)": 0,
        },
        "tipos_teste": {},
    }
    return b


def fetch_covid_google_sheet():
    """Baixa e consolida SOMENTE casos confirmados (Reagente/Detectável) da planilha oficial Google de COVID-19."""
    print("Baixando planilha oficial de COVID-19 (Google Sheets CSV - somente reagentes)...")
    req = urllib.request.Request(COVID_SHEET_CSV_URL, headers={"User-Agent": HEADERS["User-Agent"]})
    with urllib.request.urlopen(req, timeout=30) as resp:
        csv_text = resp.read().decode("utf-8-sig", errors="replace")

    covid_macro = {y: 0 for y in YEARS_ALL}
    covid_macro["Ignorado"] = 0
    covid_macro["Total"] = 0

    covid_det = {k: empty_covid_bucket() for k in YEARS_DETAIL + ["Consolidado (2016-2026)"]}

    result_cols = [
        "Resultado RT-PCR", "Resultado RT-LAMP", "Resultado Sorológico IgA",
        "Resultado Sorológico IgM", "Resultado Sorológico IgG",
        "Resultado Sorológico Anticorpos Totais", "Resultado Rápido anticorpo IgM",
        "Resultado Rápido anticorpo IgG", "Resultado Rápido antígeno",
        "Resultado Outros 1", "Resultado Outros 2", "Resultado Outros 3",
    ]
    dedicated_tests = [
        ("Resultado RT-PCR", "RT-PCR"),
        ("Resultado RT-LAMP", "RT-LAMP"),
        ("Resultado Sorológico IgA", "Sorológico IgA"),
        ("Resultado Sorológico IgM", "Sorológico IgM"),
        ("Resultado Sorológico IgG", "Sorológico IgG"),
        ("Resultado Sorológico Anticorpos Totais", "Sorológico Anticorpos Totais"),
        ("Resultado Rápido anticorpo IgM", "Teste Rápido - Anticorpo IgM"),
        ("Resultado Rápido anticorpo IgG", "Teste Rápido - Anticorpo IgG"),
        ("Resultado Rápido antígeno", "Teste Rápido - Antígeno"),
    ]

    reader = csv.DictReader(io.StringIO(csv_text))
    for row in reader:
        # Excluir registros marcados como Cancelado (ex.: duplicidades em Evolução Caso / Classificação Final)
        evol = (row.get("Evolução Caso") or "").strip().lower()
        classif = (row.get("Classificação Final") or "").strip().lower()
        if "cancelad" in evol or "cancelad" in classif:
            continue

        # Filtrar estritamente casos confirmados (Reagente / Detectável / Positivo)
        is_reagente = False
        for rc in result_cols:
            val = (row.get(rc) or "").strip()
            if re.match(r"^(Reagente|Detect[aá]vel|Positivo)$", val, re.IGNORECASE):
                is_reagente = True
                break
        if not is_reagente:
            continue

        # Data de referência: Data da Notificação (fallback: Data do início dos sintomas)
        dt_parsed = parse_dda_date(row.get("Data da Notificação"), default_year="2026")
        if not dt_parsed:
            dt_parsed = parse_dda_date(row.get("Data do início dos sintomas"), default_year="2026")
        if not dt_parsed:
            continue

        dd, mm, yyyy = dt_parsed
        if yyyy in covid_macro:
            covid_macro[yyyy] += 1
        covid_macro["Total"] += 1

        if yyyy not in YEARS_DETAIL:
            continue

        m_name = MESES_NOMES[mm - 1]
        se_num = calc_epi_week(datetime(int(yyyy), mm, dd))
        se_key = f"SE {max(1, min(53, se_num)):02d}"
        sexo_key = std_sexo(row.get("Sexo") or "")
        fx_key = age_to_covid_faixa(row.get("Idade"))

        mun_res = (row.get("Município de Residência") or "").strip().lower()
        if mun_res and "itatiaia" not in mun_res:
            b_std = "Outros Municípios"
        else:
            b_std = std_bairro(row.get("Bairro"))

        # Sintomas (separados por vírgula)
        sint_raw = (row.get("Sintomas") or "").strip()
        sint_list = [s.strip() for s in sint_raw.split(",") if s.strip()] if sint_raw else []

        # Vacinação e doses
        vac_raw = (row.get("Recebeu vacina Covid-19?") or "").strip().lower()
        doses_raw = (row.get("Doses") or "").strip()
        dose_tokens = [d.strip() for d in doses_raw.split(",") if d.strip()] if doses_raw else []
        n_doses = len(dose_tokens)

        if vac_raw == "sim" or n_doses > 0:
            vac_status = "Vacinado (Sim)"
            if n_doses == 0:
                resumo_key = "Vacinado (Dose N.I.)"
                det_key = "Vacinado (Dose N.I.)"
            elif n_doses == 1:
                resumo_key = "1 Dose"
                det_key = "1 Dose"
            elif n_doses == 2:
                resumo_key = "Mais de 1 Dose (2+)"
                det_key = "2 Doses"
            elif n_doses == 3:
                resumo_key = "Mais de 1 Dose (2+)"
                det_key = "3 Doses (c/ Reforço)"
            else:
                resumo_key = "Mais de 1 Dose (2+)"
                det_key = "4+ Doses (c/ 2º Reforço)"
        elif vac_raw in ("não", "nao"):
            vac_status = "Não Vacinado"
            resumo_key = "Não Vacinado / Ignorado"
            det_key = None
        else:
            vac_status = "Ignorado"
            resumo_key = "Não Vacinado / Ignorado"
            det_key = None

        # Tipos de testes realizados (sem duplicar Outros 1 quando já existe coluna dedicada)
        tests_done = []
        for col_res, lbl in dedicated_tests:
            if (row.get(col_res) or "").strip():
                tests_done.append(lbl)
        if not tests_done and (row.get("Resultado Outros 1") or "").strip():
            t1 = std_test_type(row.get("Tipo de Teste Outros 1"))
            if t1:
                tests_done.append(t1)
        for idx_o in ("2", "3"):
            if (row.get(f"Resultado Outros {idx_o}") or "").strip():
                to = std_test_type(row.get(f"Tipo de Teste Outros {idx_o}"))
                if to:
                    tests_done.append(to)

        for bk in (yyyy, "Consolidado (2016-2026)"):
            b = covid_det[bk]
            b["mes"][m_name] += 1
            b["semana_epi"][se_key] += 1
            b["sexo"][sexo_key] += 1
            b["faixa_etaria"][fx_key] = b["faixa_etaria"].get(fx_key, 0) + 1
            if b_std:
                b["bairros"][b_std] = b["bairros"].get(b_std, 0) + 1

            ex = b["covid_extras"]
            for s in sint_list:
                ex["sintomas"][s] = ex["sintomas"].get(s, 0) + 1
            ex["vacina_status"][vac_status] += 1
            ex["vacina_doses_resumo"][resumo_key] += 1
            if det_key:
                ex["vacina_doses_detalhe"][det_key] += 1
            for tt in tests_done:
                ex["tipos_teste"][tt] = ex["tipos_teste"].get(tt, 0) + 1

    print(f" -> [Google Sheets] COVID-19 (Reagentes): {covid_macro['Total']} casos confirmados sincronizados.")
    return covid_macro, covid_det


def main():
    print(f"[{datetime.now().isoformat()}] Iniciando sincronização COMPLETA (28 agravos SES-RJ Itatiaia + SIVEP-DDA)...")

    with open("clean_itatiaia_detalhado.json", "r", encoding="utf-8-sig") as f:
        full_data = json.load(f)

    macro = full_data.get("historico_macro", {})
    detalhado = full_data.get("detalhado", {})
    classif_macro = full_data.get("classif_macro", {})
    classificacao_meta = full_data.get("classificacao_meta", {})

    # 1. Sincronizar todos os 26 agravos SES-RJ (4 threads paralelas para rapidez e estabilidade)
    with ThreadPoolExecutor(max_workers=4) as pool:
        futures = [pool.submit(sync_single_disease, spec) for spec in ALL_SES_RJ_SPECS]
        for fut in as_completed(futures):
            name, macro_row, det_buckets, cls_macro = fut.result()
            if macro_row is not None:
                macro[name] = macro_row
            if det_buckets is not None:
                detalhado[name] = det_buckets
            if cls_macro is not None:
                classif_macro[name] = cls_macro

    for spec in ALL_SES_RJ_SPECS:
        if spec.get("classif"):
            classificacao_meta[spec["name"]] = {
                "arbovirose": bool(spec["classif"].get("arbovirose", False)),
                "fonte": "TabNet SES-RJ (Classificação/Diagnóstico Final)",
            }

    # 2. Garantir que Esporotricose/Chagas/etc. preservem 0 se não retornarem linha de Itatiaia (0 casos no estado)
    for spec in ALL_SES_RJ_SPECS:
        if spec["name"] not in macro:
            macro[spec["name"]] = {y: 0 for y in YEARS_ALL}
            macro[spec["name"]]["Ignorado"] = 0
            macro[spec["name"]]["Total"] = 0

    # 3. Atualizar SIVEP-DDA (GEA) a partir de TODAS as abas da Planilha Google
    try:
        gea_macro, gea_det, dda_tabs = fetch_sivep_dda_google_sheet()
        macro[GEA_NAME] = gea_macro
        detalhado[GEA_NAME] = gea_det
        full_data.setdefault("metadados", {})["sivep_dda_base_url"] = SIVEP_DDA_BASE_URL
        full_data["metadados"]["sivep_dda_tabs"] = dda_tabs
    except Exception as e:
        print(f"Aviso SIVEP-DDA Google Sheet: {e}")

    # 3b. COVID-19 é alimentada exclusivamente pela pasta local CSV/Covid-19 (preservada durante execuções TabNet/SIVEP-DDA)
    full_data.setdefault("metadados", {}).pop("covid_sheet_csv_url", None)
    if "COVID-19 (Casos Confirmados)" in macro and COVID_NAME not in macro:
        macro[COVID_NAME] = macro.pop("COVID-19 (Casos Confirmados)")
    else:
        macro.pop("COVID-19 (Casos Confirmados)", None)
    if "COVID-19 (Casos Confirmados)" in detalhado and COVID_NAME not in detalhado:
        detalhado[COVID_NAME] = detalhado.pop("COVID-19 (Casos Confirmados)")
    else:
        detalhado.pop("COVID-19 (Casos Confirmados)", None)

    # 3c. Garantir estrutura de todos os anos (2000-2027) e Consolidado (2016-2027) em todos os agravos
    for row_m in macro.values():
        if isinstance(row_m, dict):
            for y in YEARS_ALL:
                row_m.setdefault(y, 0)
    for cls_obj in classif_macro.values():
        if isinstance(cls_obj, dict):
            for row_c in cls_obj.values():
                if isinstance(row_c, dict):
                    for y in YEARS_ALL:
                        row_c.setdefault(y, 0)
    for ag_name, ag_obj in detalhado.items():
        if ag_name == "Todos os Agravos (Geral)" or not isinstance(ag_obj, dict):
            continue
        if "Consolidado (2016-2026)" in ag_obj and CONSOLIDADO_LABEL not in ag_obj:
            ag_obj[CONSOLIDADO_LABEL] = ag_obj.pop("Consolidado (2016-2026)")
        else:
            ag_obj.pop("Consolidado (2016-2026)", None)
        for y in YEARS_DETAIL:
            if y not in ag_obj:
                b_new = empty_bucket()
                if ag_name in classif_macro:
                    b_new["por_classif"] = {ck: empty_bucket() for ck in ("confirmado", "descartado", "sem_resultado")}
                ag_obj[y] = b_new

    # 4. Recalcular agregação "Todos os Agravos (Geral)"
    geral = {}
    for k in YEARS_DETAIL + [CONSOLIDADO_LABEL]:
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
            for bk, m_map in yd.get("bairros_mes", {}).items():
                for mk, mv in m_map.items():
                    if mv > 0:
                        dm = b["bairros_mes"].setdefault(bk, {})
                        dm[mk] = dm.get(mk, 0) + mv
            for fk, fv in yd.get("faixa_etaria", {}).items():
                b["faixa_etaria"][fk] = b["faixa_etaria"].get(fk, 0) + fv
        geral[k] = b
    detalhado["Todos os Agravos (Geral)"] = geral

    # 5. Garantir Esporotricose presente no grupo SINAN · Transmissíveis e Crônicas
    grupos = full_data.get("grupos_sistemas", {})
    grp_trans = grupos.get("SINAN · Transmissíveis e Crônicas")
    if isinstance(grp_trans, list) and "Esporotricose" not in grp_trans:
        grp_trans.append("Esporotricose")

    # 6. Salvar JSONs (sem BOM) e injetar no index.html
    full_data["historico_macro"] = macro
    full_data["detalhado"] = detalhado
    full_data["classif_macro"] = classif_macro
    full_data["classificacao_meta"] = classificacao_meta
    full_data.setdefault("metadados", {})["anos_disponiveis"] = YEARS_ALL
    full_data["metadados"]["anos_detalhados"] = YEARS_DETAIL + [CONSOLIDADO_LABEL]
    full_data["metadados"]["data_atualizacao"] = datetime.now().strftime("%Y-%m-%d %H:%M:%S")

    with open("clean_itatiaia.json", "w", encoding="utf-8") as f:
        json.dump(macro, f, indent=4, ensure_ascii=False)

    with open("clean_itatiaia_detalhado.json", "w", encoding="utf-8") as f:
        json.dump(full_data, f, ensure_ascii=False)

    with open("index.html", "r", encoding="utf-8-sig") as f:
        html_content = f.read()

    m_block = re.search(r"(const EPIDEMIO_DATA\s*=\s*)([\s\S]*?)(;\s*</script>)", html_content)
    if m_block:
        compact_json = json.dumps(full_data, ensure_ascii=False)
        new_html = html_content[: m_block.start(2)] + compact_json + html_content[m_block.end(2) :]
        with open("index.html", "w", encoding="utf-8") as f:
            f.write(new_html)
        print("index.html atualizado com sucesso (todos os 28 agravos SES-RJ + SIVEP-DDA)!")
    else:
        print("Aviso: marcador EPIDEMIO_DATA não encontrado no index.html.")

    print("Sincronização completa concluída com sucesso.")


if __name__ == "__main__":
    main()
