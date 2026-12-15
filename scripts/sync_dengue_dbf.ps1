# ==============================================================================
# Sincronizador Exclusivo de Dengue via DBF SINAN (c:\Users\Cliente\Desktop\CSV)
# Critério: Opção A - Todos os casos notificados (confirmados, descartados e em branco)
# Anos 2000 a 2010: zerados | 2011 a 2026: extraídos exclusivamente dos DBFs locais
# ==============================================================================
param(
    [string]$CsvRoot = "c:\Users\Cliente\Desktop\CSV",
    [string]$Workspace = (Split-Path -Parent $PSScriptRoot),
    [switch]$SkipGitHubPush
)

$ErrorActionPreference = "Stop"
Set-Location $Workspace
[System.IO.Directory]::SetCurrentDirectory($Workspace)
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$encLatin1 = [System.Text.Encoding]::GetEncoding("ISO-8859-1")
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$anosAll    = 2000..2026 | ForEach-Object { "$_" }
$anosValid  = 2011..2026 | ForEach-Object { "$_" }
$anosDet    = 2016..2026 | ForEach-Object { "$_" }
$mesesNomes = @("Janeiro","Fevereiro","Março","Abril","Maio","Junho","Julho","Agosto","Setembro","Outubro","Novembro","Dezembro")
$seKeys     = 1..53 | ForEach-Object { "SE " + $_.ToString("00") }

function Std-Sexo($s) {
    $u = ($s + "").Trim().ToUpper()
    if ($u -eq "F") { return "Feminino" }
    if ($u -eq "M") { return "Masculino" }
    return "Ignorado"
}

function Std-Bairro($b) {
    $u = ($b + "").Trim().ToUpper()
    if (-not $u -or $u -match '^(IGNORADO|BRANCO|INDEFINIDO|N[AÃ]O INFORMADO|SEM INFORMACAO|TOTAL)$') { return $null }
    if ($u -match 'CAMPO ALEGRE') { return 'Campo Alegre' }
    if ($u -match 'JARDIM ITATIAIA|JD ITATIAIA') { return 'Jardim Itatiaia' }
    if ($u -match 'PENEDO') { return 'Penedo' }
    if ($u -match '^CENTRO') { return 'Centro' }
    if ($u -match 'VILA ODETE|VL ODETE') { return 'Vila Odete' }
    if ($u -match 'NOVA CONQUISTA|NOVQA|OCNQUISTA') { return 'Nova Conquista' }
    if ($u -match 'VILA ESPERAN') { return 'Vila Esperança' }
    if ($u -match 'VILA PINHEIRO|VL PINHEIRO|VINHA PINHEIRO') { return 'Vila Pinheiro' }
    if ($u -match 'VILA MAGN') { return 'Vila Magnólia' }
    if ($u -match 'VILA MAIA') { return 'Vila Maia' }
    if ($u -match 'VILA FL[OÓ]RIDA|VILA FLORIDA') { return 'Vila Flórida' }
    if ($u -match 'VILA MARTINS') { return 'Vila Martins' }
    if ($u -match 'VILA NITER') { return 'Vila Niterói' }
    if ($u -match 'VILA PARA') { return 'Vila Paraíso' }
    if ($u -match 'MARECHAL JARDIM') { return 'Marechal Jardim' }
    if ($u -match 'CASAL GARCIA') { return 'Casal Garcia' }
    if ($u -match 'PAINEIRAS|JD PAINEIRAS') { return 'Jardim Paineiras' }
    if ($u -match 'COUNTRY CLUB') { return 'Country Club' }
    if ($u -match 'MARING[AÁ]') { return 'Maringá' }
    if ($u -match 'MAROMBA') { return 'Maromba' }
    if ($u -match 'MAU[AÁ]') { return 'Visconde de Mauá' }
    if ($u -match 'FURNAS') { return 'Vila Residencial de Furnas' }
    if ($u -match 'PARQUE NACIONAL') { return 'Parque Nacional' }
    if ($u -match 'OUTROS MUNIC') { return 'Outros Municípios' }
    return (Get-Culture).TextInfo.ToTitleCase($u.ToLower())
}

function Decode-SinanFaixaEtaria($idadeRaw) {
    $s = ($idadeRaw + "").Trim()
    if ($s -notmatch '^\d{2,4}$') { return "Ignorado" }
    if ($s.Length -lt 4) { $s = $s.PadLeft(4, '0') }
    $tipo = [int]$s.Substring(0, 1)
    $val  = [int]$s.Substring(1, 3)

    if ($tipo -in @(1, 2, 3)) { return "<1 ano" }
    if ($tipo -ne 4) { return "Ignorado" }
    if ($val -lt 1) { return "<1 ano" }
    if ($val -le 4) { return "1-4" }
    if ($val -le 9) { return "5-9" }
    if ($val -le 14) { return "10-14" }
    if ($val -le 19) { return "15-19" }
    if ($val -le 39) { return "20-39" }
    if ($val -le 59) { return "40-59" }
    if ($val -le 64) { return "60-64" }
    if ($val -le 69) { return "65-69" }
    if ($val -le 79) { return "70-79" }
    return "80+"
}

function New-DengueBucket {
    $mes = [ordered]@{}; foreach ($m in $mesesNomes) { $mes[$m] = 0 }
    $se  = [ordered]@{}; foreach ($s in $seKeys) { $se[$s] = 0 }
    return [ordered]@{
        mes = $mes
        semana_epi = $se
        sexo = [ordered]@{ "Feminino" = 0; "Masculino" = 0; "Ignorado" = 0 }
        faixa_etaria = [ordered]@{
            "<1 ano" = 0; "1-4" = 0; "5-9" = 0; "10-14" = 0; "15-19" = 0;
            "20-39" = 0; "40-59" = 0; "60-64" = 0; "65-69" = 0; "70-79" = 0; "80+" = 0; "Ignorado" = 0
        }
        bairros = [ordered]@{}
    }
}

function Decode-Sorotipo($raw) {
    $s = ($raw + "").Trim()
    if ($s -eq "1") { return "DENV-1" }
    if ($s -eq "2") { return "DENV-2" }
    if ($s -eq "3") { return "DENV-3" }
    if ($s -eq "4") { return "DENV-4" }
    return $null
}

$cnesMapPath = Join-Path $Workspace "scripts\cnes_itatiaia_map.json"
$cnesLookup = @{}
if (Test-Path $cnesMapPath) {
    $cObj = [System.IO.File]::ReadAllText($cnesMapPath, $utf8NoBom) | ConvertFrom-Json
    foreach ($p in $cObj.PSObject.Properties) {
        $cnesLookup[$p.Name] = ($p.Value + "").Trim()
    }
}
$cnesDirty = $false

function Resolve-UnidadeNotificadora($rawCode) {
    $code = ($rawCode + "").Trim()
    if (-not $code) { return "Unidade Não Informada" }
    if (-not $cnesLookup.ContainsKey($code)) {
        $foundName = ""
        try {
            $resp = Invoke-RestMethod -Uri "https://apidadosabertos.saude.gov.br/cnes/estabelecimentos/$code" -TimeoutSec 3
            if ($resp.nome_fantasia) { $foundName = ($resp.nome_fantasia + "").Trim() }
            elseif ($resp.nome_razao_social) { $foundName = ($resp.nome_razao_social + "").Trim() }
        } catch {}
        $cnesLookup[$code] = $foundName
        $script:cnesDirty = $true
    }
    $rawName = $cnesLookup[$code]
    if (-not $rawName) { return "Unidade CNES $code" }
    $ti = (Get-Culture).TextInfo
    $pretty = $ti.ToTitleCase($rawName.ToLower())
    $pretty = [regex]::Replace($pretty, '\b(Upa|Usf|Ubsf|Spa|Rj|Ses|Sms|Hmdlj|Hmj|Cemaf|Cerest|Ss|Ltda|Dr|Dra|Hs)\b', {
        param($m)
        $w = $m.Value.ToUpper()
        if ($w -in @("DR","DRA")) { return $m.Value }
        return $w
    })
    return "$pretty ($code)"
}

function New-DengueExtrasSub {
    return [ordered]@{
        sorotipos = [ordered]@{ "DENV-1" = 0; "DENV-2" = 0; "DENV-3" = 0; "DENV-4" = 0 }
        unidades  = [ordered]@{}
    }
}

function New-DengueExtrasBucket {
    $sub = New-DengueExtrasSub
    $porCls = [ordered]@{}
    foreach ($ck in $classifKeys) { $porCls[$ck] = New-DengueExtrasSub }
    $sub["por_classif"] = $porCls
    return $sub
}

$dengueMacro = [ordered]@{}
foreach ($y in $anosAll) { $dengueMacro[$y] = 0 }
$dengueMacro["Ignorado"] = 0
$dengueMacro["Total"] = 0

$classifKeys = @("confirmado", "descartado", "sem_resultado")
$dengueClassifMacro = [ordered]@{}
foreach ($ck in $classifKeys) {
    $mRow = [ordered]@{}
    foreach ($y in $anosAll) { $mRow[$y] = 0 }
    $mRow["Ignorado"] = 0
    $mRow["Total"] = 0
    $dengueClassifMacro[$ck] = $mRow
}

$dengueDet = [ordered]@{}
foreach ($k in ($anosDet + @("Consolidado (2016-2026)"))) {
    $bTotal = New-DengueBucket
    $porCls = [ordered]@{}
    foreach ($ck in $classifKeys) { $porCls[$ck] = New-DengueBucket }
    $bTotal["por_classif"] = $porCls
    $dengueDet[$k] = $bTotal
}

$dengueExtras = [ordered]@{}
foreach ($k in ($anosValid + @("Consolidado (2016-2026)"))) {
    $dengueExtras[$k] = New-DengueExtrasBucket
}

$dbfs = Get-ChildItem -Path $CsvRoot -Recurse -Filter "*.dbf" -ErrorAction SilentlyContinue | Sort-Object Name
if (-not $dbfs -or $dbfs.Count -eq 0) {
    Write-Warning "Nenhum arquivo .dbf encontrado em $CsvRoot"
    exit 1
}

Write-Output "[$(Get-Date -Format 'HH:mm:ss')] Lendo $($dbfs.Count) arquivos DBF de Dengue em $CsvRoot..."

foreach ($dbf in $dbfs) {
    # Ler bytes com FileShare.ReadWrite para evitar bloqueio se outro programa estiver escrevendo
    $fs = [System.IO.File]::Open($dbf.FullName, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
    $br = New-Object System.IO.BinaryReader($fs)
    try {
        $hdr = $br.ReadBytes(32)
        if ($hdr.Length -lt 32) { continue }
        $numRecs = [BitConverter]::ToInt32($hdr, 4)
        $hdrLen  = [BitConverter]::ToInt16($hdr, 8)
        $recLen  = [BitConverter]::ToInt16($hdr, 10)

        $fm = @{}
        $pos = 1
        while ($fs.Position -lt ($hdrLen - 1)) {
            $b = $br.ReadByte()
            if ($b -eq 0x0D) { break }
            $rest = $br.ReadBytes(31)
            $fn = ([System.Text.Encoding]::ASCII.GetString((@($b) + $rest[0..9]))).Trim([char]0).Trim()
            $fm[$fn] = @{ Off = $pos; Len = [int]$rest[15] }
            $pos += [int]$rest[15]
        }

        if (-not $fm.ContainsKey("ID_MN_RESI")) { continue }

        $fs.Position = $hdrLen
        $fileFallbackYear = if ($dbf.BaseName -match '^(20\d{2})$') { $matches[1] } else { "" }

        for ($i = 0; $i -lt $numRecs; $i++) {
            $rec = $br.ReadBytes($recLen)
            if ($rec.Length -lt $recLen -or $rec[0] -eq 0x2A) { continue }

            $munRes = $encLatin1.GetString($rec, $fm["ID_MN_RESI"].Off, $fm["ID_MN_RESI"].Len).Trim()
            if ($munRes -ne "330225") { continue }

            $semPri    = if ($fm.ContainsKey("SEM_PRI"))    { $encLatin1.GetString($rec, $fm["SEM_PRI"].Off, $fm["SEM_PRI"].Len).Trim() } else { "" }
            $semNot    = if ($fm.ContainsKey("SEM_NOT"))    { $encLatin1.GetString($rec, $fm["SEM_NOT"].Off, $fm["SEM_NOT"].Len).Trim() } else { "" }
            $dtSinPri  = if ($fm.ContainsKey("DT_SIN_PRI")) { $encLatin1.GetString($rec, $fm["DT_SIN_PRI"].Off, $fm["DT_SIN_PRI"].Len).Trim() } else { "" }
            $dtNotific = if ($fm.ContainsKey("DT_NOTIFIC")) { $encLatin1.GetString($rec, $fm["DT_NOTIFIC"].Off, $fm["DT_NOTIFIC"].Len).Trim() } else { "" }
            $nuAno     = if ($fm.ContainsKey("NU_ANO"))     { $encLatin1.GetString($rec, $fm["NU_ANO"].Off, $fm["NU_ANO"].Len).Trim() } else { "" }

            # Critério itadengue-vigiepidemio: Ano pela Data/Ano de Notificação (DT_NOTIFIC / NU_ANO) e Semana Epidemiológica por SEM_NOT
            $yr = ""
            if ($dtNotific -match '^(20\d{2})\d{4}$') {
                $candY = $matches[1]
                if ($anosValid -contains $candY) { $yr = $candY }
            }
            if (-not $yr) {
                if ($anosValid -contains $nuAno) { $yr = $nuAno }
                elseif ($semNot -match '^(20\d{2})\d{2}$' -and ($anosValid -contains $matches[1])) { $yr = $matches[1] }
                elseif ($anosValid -contains $fileFallbackYear) { $yr = $fileFallbackYear }
            }
            if (-not $yr) { continue }

            # Ignorar 2000-2010 conforme solicitado
            if ($anosValid -notcontains $yr) { continue }

            $clsRaw = if ($fm.ContainsKey("CLASSI_FIN")) { $encLatin1.GetString($rec, $fm["CLASSI_FIN"].Off, $fm["CLASSI_FIN"].Len).Trim() } else { "" }
            $clsKey = switch ($clsRaw) {
                { $_ -in @("1", "2", "3", "4", "10", "11", "12") } { "confirmado"; break }
                "5" { "descartado"; break }
                default { "sem_resultado" }
            }

            $dengueMacro[$yr]++
            $dengueMacro["Total"]++
            $dengueClassifMacro[$clsKey][$yr]++
            $dengueClassifMacro[$clsKey]["Total"]++

            # Extrair Sorotipo (DENV-1..DENV-4) e Unidade Notificadora (ID_UNIDADE CNES) para 2011-2026
            $soroKey = if ($fm.ContainsKey("SOROTIPO")) { Decode-Sorotipo ($encLatin1.GetString($rec, $fm["SOROTIPO"].Off, $fm["SOROTIPO"].Len)) } else { $null }
            $unidRaw = if ($fm.ContainsKey("ID_UNIDADE")) { $encLatin1.GetString($rec, $fm["ID_UNIDADE"].Off, $fm["ID_UNIDADE"].Len).Trim() } else { "" }
            $unidLbl = Resolve-UnidadeNotificadora $unidRaw

            $extrasTargets = @($yr)
            if ($anosDet -contains $yr) { $extrasTargets += "Consolidado (2016-2026)" }
            foreach ($ek in $extrasTargets) {
                $exB = $dengueExtras[$ek]
                $exC = $exB["por_classif"][$clsKey]
                foreach ($tEx in @($exB, $exC)) {
                    if ($soroKey) { $tEx["sorotipos"][$soroKey]++ }
                    if (-not $tEx["unidades"].Contains($unidLbl)) { $tEx["unidades"][$unidLbl] = 0 }
                    $tEx["unidades"][$unidLbl]++
                }
            }

            if ($anosDet -contains $yr) {
                # Mês da notificação (fallback mês dos primeiros sintomas)
                $mm = 0
                if ($dtNotific -match '^\d{4}(\d{2})\d{2}$') {
                    $mCand = [int]$matches[1]
                    if ($mCand -ge 1 -and $mCand -le 12) { $mm = $mCand }
                }
                if ($mm -eq 0 -and $dtSinPri -match '^\d{4}(\d{2})\d{2}$') {
                    $mCand = [int]$matches[1]
                    if ($mCand -ge 1 -and $mCand -le 12) { $mm = $mCand }
                }
                if ($mm -eq 0) { $mm = 1 }
                $mName = $mesesNomes[$mm - 1]

                # Semana epidemiológica de notificação (SEM_NOT, fallback SEM_PRI)
                $seNum = 1
                if ($semNot -match '^20\d{2}(\d{2})$') {
                    $seNum = [Math]::Max(1, [Math]::Min(53, [int]$matches[1]))
                } elseif ($semPri -match '^20\d{2}(\d{2})$') {
                    $seNum = [Math]::Max(1, [Math]::Min(53, [int]$matches[1]))
                }
                $seKey = "SE " + $seNum.ToString("00")

                $sexoKey = if ($fm.ContainsKey("CS_SEXO"))    { Std-Sexo ($encLatin1.GetString($rec, $fm["CS_SEXO"].Off, $fm["CS_SEXO"].Len)) } else { "Ignorado" }
                $fxKey   = if ($fm.ContainsKey("NU_IDADE_N")) { Decode-SinanFaixaEtaria ($encLatin1.GetString($rec, $fm["NU_IDADE_N"].Off, $fm["NU_IDADE_N"].Len)) } else { "Ignorado" }
                $bStd    = if ($fm.ContainsKey("NM_BAIRRO"))  { Std-Bairro ($encLatin1.GetString($rec, $fm["NM_BAIRRO"].Off, $fm["NM_BAIRRO"].Len)) } else { $null }

                foreach ($bk in @($yr, "Consolidado (2016-2026)")) {
                    $b = $dengueDet[$bk]
                    $bc = $b["por_classif"][$clsKey]
                    foreach ($targetB in @($b, $bc)) {
                        $targetB["mes"][$mName]++
                        $targetB["semana_epi"][$seKey]++
                        $targetB["sexo"][$sexoKey]++
                        $targetB["faixa_etaria"][$fxKey]++
                        if ($bStd) {
                            if (-not $targetB["bairros"].Contains($bStd)) { $targetB["bairros"][$bStd] = 0 }
                            $targetB["bairros"][$bStd]++
                        }
                    }
                }
            }
        }
    } finally {
        $br.Close()
        $fs.Close()
    }
}

$pathDet   = Join-Path $Workspace "clean_itatiaia_detalhado.json"
$pathMacro = Join-Path $Workspace "clean_itatiaia.json"
$pathHtml  = Join-Path $Workspace "index.html"

# Atualizar clean_itatiaia_detalhado.json e clean_itatiaia.json
$full = [System.IO.File]::ReadAllText($pathDet, $utf8NoBom) | ConvertFrom-Json
$full.historico_macro | Add-Member -MemberType NoteProperty -Name "Dengue" -Value $dengueMacro -Force
$full.detalhado | Add-Member -MemberType NoteProperty -Name "Dengue" -Value $dengueDet -Force
if (-not ($full.PSObject.Properties.Name -contains "classif_macro") -or -not $full.classif_macro) {
    $full | Add-Member -MemberType NoteProperty -Name "classif_macro" -Value (New-Object PSObject) -Force
}
if (-not ($full.PSObject.Properties.Name -contains "classificacao_meta") -or -not $full.classificacao_meta) {
    $full | Add-Member -MemberType NoteProperty -Name "classificacao_meta" -Value (New-Object PSObject) -Force
}
if ($cnesDirty) {
    $sortedCnes = [ordered]@{}
    foreach ($k in ($cnesLookup.Keys | Sort-Object)) { $sortedCnes[$k] = $cnesLookup[$k] }
    [System.IO.File]::WriteAllText($cnesMapPath, ($sortedCnes | ConvertTo-Json -Depth 2), $utf8NoBom)
}

$full.classif_macro | Add-Member -MemberType NoteProperty -Name "Dengue" -Value $dengueClassifMacro -Force
$full.classificacao_meta | Add-Member -MemberType NoteProperty -Name "Dengue" -Value ([ordered]@{
    arbovirose = $true
    fonte      = "Arquivos DBF SINAN locais (CLASSI_FIN · Notificação)"
}) -Force
$full | Add-Member -MemberType NoteProperty -Name "dengue_extras" -Value $dengueExtras -Force
$full.metadados | Add-Member -MemberType NoteProperty -Name "dengue_fonte" -Value "Arquivos DBF SINAN locais (2011-2026 · Ano/Mês/SE por Notificação)" -Force
$full.metadados.data_atualizacao = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")

# Recalcular Todos os Agravos (Geral)
$geral = [ordered]@{}
foreach ($k in ($anosDet + @("Consolidado (2016-2026)"))) {
    $mes = [ordered]@{}; foreach ($m in $mesesNomes) { $mes[$m] = 0 }
    $se  = [ordered]@{}; foreach ($s in $seKeys) { $se[$s] = 0 }
    $gb = [ordered]@{ mes = $mes; semana_epi = $se; sexo = [ordered]@{ "Feminino" = 0; "Masculino" = 0; "Ignorado" = 0 }; faixa_etaria = [ordered]@{}; bairros = [ordered]@{} }
    foreach ($agProp in $full.detalhado.PSObject.Properties) {
        if ($agProp.Name -eq "Todos os Agravos (Geral)") { continue }
        $yd = $agProp.Value.$k; if (-not $yd) { continue }
        if ($yd.mes) { foreach ($m in $mesesNomes) { $gb["mes"][$m] += [int]($yd.mes.$m) } }
        if ($yd.semana_epi) { foreach ($s in $seKeys) { $gb["semana_epi"][$s] += [int]($yd.semana_epi.$s) } }
        if ($yd.sexo) { $gb["sexo"]["Feminino"] += [int]($yd.sexo.Feminino); $gb["sexo"]["Masculino"] += [int]($yd.sexo.Masculino); $gb["sexo"]["Ignorado"] += [int]($yd.sexo.Ignorado) }
        if ($yd.bairros) {
            if ($yd.bairros -is [System.Collections.IDictionary]) { foreach ($bk in $yd.bairros.Keys) { if (-not $gb["bairros"].Contains($bk)) { $gb["bairros"][$bk] = 0 }; $gb["bairros"][$bk] += [int]$yd.bairros[$bk] } }
            else { foreach ($bp in $yd.bairros.PSObject.Properties) { if (-not $gb["bairros"].Contains($bp.Name)) { $gb["bairros"][$bp.Name] = 0 }; $gb["bairros"][$bp.Name] += [int]$bp.Value } }
        }
        if ($yd.faixa_etaria) {
            if ($yd.faixa_etaria -is [System.Collections.IDictionary]) { foreach ($fk in $yd.faixa_etaria.Keys) { if (-not $gb["faixa_etaria"].Contains($fk)) { $gb["faixa_etaria"][$fk] = 0 }; $gb["faixa_etaria"][$fk] += [int]$yd.faixa_etaria[$fk] } }
            else { foreach ($fp in $yd.faixa_etaria.PSObject.Properties) { if (-not $gb["faixa_etaria"].Contains($fp.Name)) { $gb["faixa_etaria"][$fp.Name] = 0 }; $gb["faixa_etaria"][$fp.Name] += [int]$fp.Value } }
        }
    }
    $geral[$k] = $gb
}
$full.detalhado | Add-Member -MemberType NoteProperty -Name "Todos os Agravos (Geral)" -Value $geral -Force

$jsonDetStr   = $full | ConvertTo-Json -Depth 10 -Compress
$jsonMacroStr = $full.historico_macro | ConvertTo-Json -Depth 5
[System.IO.File]::WriteAllText($pathDet, $jsonDetStr, $utf8NoBom)
[System.IO.File]::WriteAllText($pathMacro, $jsonMacroStr, $utf8NoBom)

# Atualizar index.html preservando todo o template
$htmlContent = [System.IO.File]::ReadAllText($pathHtml, $utf8NoBom)
$mBlock = [regex]::Match($htmlContent, '(?s)(const EPIDEMIO_DATA\s*=\s*)([\s\S]*?)(;\s*</script>)')
if ($mBlock.Success) {
    $newHtml = $htmlContent.Substring(0, $mBlock.Groups[2].Index) + $jsonDetStr + $htmlContent.Substring($mBlock.Groups[2].Index + $mBlock.Groups[2].Length)
    [System.IO.File]::WriteAllText($pathHtml, $newHtml, $utf8NoBom)
    $artPath = "C:\Users\Cliente\.gemini\antigravity\brain\c292e8c0-3f5e-42d3-9912-da6df1fd18a9\dashboard_itatiaia.html"
    if (Test-Path (Split-Path -Parent $artPath)) {
        [System.IO.File]::WriteAllText($artPath, $newHtml, $utf8NoBom)
    }
}

Write-Output "Dengue DBF sincronizada! Total (2011-2026): $($dengueMacro['Total']) | Conf: $($dengueClassifMacro['confirmado']['Total']) | Desc: $($dengueClassifMacro['descartado']['Total']) | S/Res: $($dengueClassifMacro['sem_resultado']['Total']) | 2026: $($dengueMacro['2026'])"

# Enviar atomicamente para o GitHub (se configurado em %LOCALAPPDATA%\VigilanciaItatiaia\github_config.json)
$cfgPath = Join-Path $env:LOCALAPPDATA "VigilanciaItatiaia\github_config.json"
if (-not $SkipGitHubPush -and (Test-Path $cfgPath)) {
    try {
        $cfg = Get-Content $cfgPath -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($cfg.token -and $cfg.owner -and $cfg.repo) {
            $branch = if ($cfg.branch) { $cfg.branch } else { "main" }
            $apiBase = "https://api.github.com/repos/$($cfg.owner)/$($cfg.repo)"
            $hdrs = @{
                "Authorization" = "Bearer $($cfg.token)"
                "Accept"        = "application/vnd.github+json"
                "User-Agent"    = "VigilanciaItatiaiaMonitor/1.0"
                "X-GitHub-Api-Version" = "2022-11-28"
            }

            Write-Output "Enviando atualizacao atomica para GitHub ($($cfg.owner)/$($cfg.repo) @ $branch)..."
            $refResp = Invoke-RestMethod -Uri "$apiBase/git/ref/heads/$branch" -Headers $hdrs -Method Get
            $headSha = $refResp.object.sha
            $commitResp = Invoke-RestMethod -Uri "$apiBase/git/commits/$headSha" -Headers $hdrs -Method Get
            $baseTreeSha = $commitResp.tree.sha

            $treeItems = @()
            foreach ($fileRel in @("clean_itatiaia.json", "clean_itatiaia_detalhado.json", "index.html")) {
                $b64 = [Convert]::ToBase64String([System.IO.File]::ReadAllBytes((Join-Path $Workspace $fileRel)))
                $blobBody = (@{ content = $b64; encoding = "base64" } | ConvertTo-Json -Compress)
                $blobResp = Invoke-RestMethod -Uri "$apiBase/git/blobs" -Headers $hdrs -Method Post -Body $blobBody -ContentType "application/json"
                $treeItems += @{ path = $fileRel; mode = "100644"; type = "blob"; sha = $blobResp.sha }
            }

            $treeBody = (@{ base_tree = $baseTreeSha; tree = $treeItems } | ConvertTo-Json -Depth 4 -Compress)
            $treeResp = Invoke-RestMethod -Uri "$apiBase/git/trees" -Headers $hdrs -Method Post -Body $treeBody -ContentType "application/json"

            $msg = "chore(dengue-dbf): atualizacao automatica via DBF local ($(Get-Date -Format 'dd/MM/yyyy HH:mm'))"
            $newCommitBody = (@{ message = $msg; tree = $treeResp.sha; parents = @($headSha) } | ConvertTo-Json -Compress)
            $newCommit = Invoke-RestMethod -Uri "$apiBase/git/commits" -Headers $hdrs -Method Post -Body $newCommitBody -ContentType "application/json"

            $patchBody = (@{ sha = $newCommit.sha } | ConvertTo-Json -Compress)
            Invoke-RestMethod -Uri "$apiBase/git/refs/heads/$branch" -Headers $hdrs -Method Patch -Body $patchBody -ContentType "application/json" | Out-Null

            Write-Output "Publicado no GitHub com sucesso! Commit: $($newCommit.sha.Substring(0,7)) -> Vercel atualizara em ~20s."
        }
    } catch {
        Write-Warning "Falha ao enviar para o GitHub: $_"
        exit 2
    }
}
