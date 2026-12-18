# ==============================================================================
# Sincronizador Automático dos Agravos Locais (c:\Users\Cliente\Desktop\CSV)
# Respeita estritamente a pasta de cada agravo:
#   - CSV\DENGUE      -> Dengue (DBF SINAN · ID_AGRAVO A90 · 2011-2027)
#   - CSV\CHIKUNGUNYA -> Chikungunya (DBF/CSV SINAN · ID_AGRAVO A92 · até 2027)
#   - CSV\Covid-19    -> Covid-19 (CSV e-SUS Notifica · Confirmados/Descartados/Sem Resultado · até 2027)
# Demais agravos permanecem atualizados pelo TabNet SES-RJ e Planilha Google SIVEP-DDA.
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
Add-Type -AssemblyName Microsoft.VisualBasic

$encLatin1 = [System.Text.Encoding]::GetEncoding("ISO-8859-1")
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$anosAll    = 2000..2027 | ForEach-Object { "$_" }
$anosValid  = 2011..2027 | ForEach-Object { "$_" }
$anosDet    = 2016..2027 | ForEach-Object { "$_" }
$consolidadoLabel = "Consolidado (2016-2027)"
$classifKeys = @("confirmado", "descartado", "sem_resultado")
$mesesNomes = @("Janeiro","Fevereiro","Março","Abril","Maio","Junho","Julho","Agosto","Setembro","Outubro","Novembro","Dezembro")
$seKeys     = 1..53 | ForEach-Object { "SE " + $_.ToString("00") }

function Remove-Accents([string]$text) {
    if (-not $text) { return "" }
    $norm = $text.Normalize([System.Text.NormalizationForm]::FormD)
    $sb = New-Object System.Text.StringBuilder
    foreach ($ch in $norm.ToCharArray()) {
        $cat = [System.Globalization.CharUnicodeInfo]::GetUnicodeCategory($ch)
        if ($cat -ne [System.Globalization.UnicodeCategory]::NonSpacingMark) {
            [void]$sb.Append($ch)
        }
    }
    return $sb.ToString().Normalize([System.Text.NormalizationForm]::FormC)
}

function Std-Sexo($s) {
    $u = ($s + "").Trim().ToUpper()
    if ($u -match '^F') { return "Feminino" }
    if ($u -match '^M') { return "Masculino" }
    return "Ignorado"
}

$bairroCache = @{}
function Std-Bairro($b) {
    $raw = ($b + "").Trim()
    if (-not $raw) { return $null }
    if ($script:bairroCache.ContainsKey($raw)) { return $script:bairroCache[$raw] }
    $u = $raw.ToUpper()
    $res = $null
    if ($u -match '^(IGNORADO|BRANCO|INDEFINIDO|N[AÃ]O INFORMADO|SEM INFORMACAO|TOTAL|S/N)$') { $res = $null }
    elseif ($u -match 'CAMPO ALEGRE') { $res = 'Campo Alegre' }
    elseif ($u -match 'JARDIM ITATIAIA|JD ITATIAIA') { $res = 'Jardim Itatiaia' }
    elseif ($u -match 'PENEDO') { $res = 'Penedo' }
    elseif ($u -match '^CENTRO') { $res = 'Centro' }
    elseif ($u -match 'VILA ODETE|VL ODETE') { $res = 'Vila Odete' }
    elseif ($u -match 'NOVA CONQUISTA|NOVQA|OCNQUISTA') { $res = 'Nova Conquista' }
    elseif ($u -match 'VILA ESPERAN') { $res = 'Vila Esperança' }
    elseif ($u -match 'VILA PINHEIRO|VL PINHEIRO|VINHA PINHEIRO') { $res = 'Vila Pinheiro' }
    elseif ($u -match 'VILA MAGN') { $res = 'Vila Magnólia' }
    elseif ($u -match 'VILA MAIA') { $res = 'Vila Maia' }
    elseif ($u -match 'VILA FL[OÓ]RIDA|VILA FLORIDA') { $res = 'Vila Flórida' }
    elseif ($u -match 'VILA MARTINS') { $res = 'Vila Martins' }
    elseif ($u -match 'VILA NITER') { $res = 'Vila Niterói' }
    elseif ($u -match 'VILA PARA') { $res = 'Vila Paraíso' }
    elseif ($u -match 'MARECHAL JARDIM') { $res = 'Marechal Jardim' }
    elseif ($u -match 'CASAL GARCIA') { $res = 'Casal Garcia' }
    elseif ($u -match 'PAINEIRAS|JD PAINEIRAS') { $res = 'Jardim Paineiras' }
    elseif ($u -match 'COUNTRY CLUB') { $res = 'Country Club' }
    elseif ($u -match 'MARING[AÁ]') { $res = 'Maringá' }
    elseif ($u -match 'MAROMBA') { $res = 'Maromba' }
    elseif ($u -match 'MAU[AÁ]') { $res = 'Visconde de Mauá' }
    elseif ($u -match 'FURNAS') { $res = 'Vila Residencial de Furnas' }
    elseif ($u -match 'PARQUE NACIONAL') { $res = 'Parque Nacional' }
    elseif ($u -match 'OUTROS MUNIC') { $res = 'Outros Municípios' }
    else { $res = (Get-Culture).TextInfo.ToTitleCase($u.ToLower()) }
    $script:bairroCache[$raw] = $res
    return $res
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

function Get-CovidFaixaEtaria($ageRaw) {
    $s = ($ageRaw + "").Trim()
    if ($s -notmatch '^\d+$') { return "Ignorado" }
    $a = [int]$s
    if ($a -lt 1) { return "Menor de 1 ano" }
    if ($a -le 4) { return "01 a 04 anos" }
    if ($a -le 9) { return "05 a 09 anos" }
    if ($a -le 19) { return "10 a 19 anos" }
    if ($a -le 29) { return "20 a 29 anos" }
    if ($a -le 39) { return "30 a 39 anos" }
    if ($a -le 49) { return "40 a 49 anos" }
    if ($a -le 59) { return "50 a 59 anos" }
    if ($a -le 69) { return "60 a 69 anos" }
    if ($a -le 79) { return "70 a 79 anos" }
    return "80 anos e mais"
}

function Calc-EpiWeek([datetime]$dt) {
    $jan1 = [datetime]::new($dt.Year, 1, 1)
    $dowJan1 = ([int]$jan1.DayOfWeek) # Domingo=0 .. Sábado=6
    if ($dowJan1 -le 3) {
        $startWeek1 = $jan1.AddDays(-$dowJan1)
    } else {
        $startWeek1 = $jan1.AddDays(7 - $dowJan1)
    }
    if ($dt -lt $startWeek1) {
        $prevJan1 = [datetime]::new($dt.Year - 1, 1, 1)
        $dowPrev = [int]$prevJan1.DayOfWeek
        $prevStart = if ($dowPrev -le 3) { $prevJan1.AddDays(-$dowPrev) } else { $prevJan1.AddDays(7 - $dowPrev) }
        return [int][Math]::Floor(($dt - $prevStart).TotalDays / 7) + 1
    }
    $se = [int][Math]::Floor(($dt - $startWeek1).TotalDays / 7) + 1
    return [Math]::Max(1, [Math]::Min(53, $se))
}

function Parse-FlexibleDate([string]$raw) {
    $s = ($raw + "").Trim()
    if ($s -match '^(\d{2})/(\d{2})/(\d{4})') {
        $d = [int]$matches[1]; $m = [int]$matches[2]; $y = [int]$matches[3]
    } elseif ($s -match '^(\d{4})-(\d{2})-(\d{2})') {
        $y = [int]$matches[1]; $m = [int]$matches[2]; $d = [int]$matches[3]
    } elseif ($s -match '^(\d{4})(\d{2})(\d{2})$') {
        $y = [int]$matches[1]; $m = [int]$matches[2]; $d = [int]$matches[3]
    } else {
        return $null
    }
    if ($m -lt 1 -or $m -gt 12 -or $d -lt 1 -or $d -gt 31 -or $y -lt 2000 -or $y -gt 2030) { return $null }
    try {
        return [datetime]::new($y, $m, $d)
    } catch {
        return $null
    }
}

function Add-BairroMesCount($bucket, [string]$bName, [string]$mName) {
    if (-not $bName -or -not $mName) { return }
    $bm = $bucket["bairros_mes"]
    if (-not $bm.Contains($bName)) { $bm[$bName] = [ordered]@{} }
    $bMonths = $bm[$bName]
    if (-not $bMonths.Contains($mName)) { $bMonths[$mName] = 0 }
    $bMonths[$mName]++
}

function New-SinanBucket {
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
        bairros_mes = [ordered]@{}
    }
}

function New-CovidExtrasObj {
    return [ordered]@{
        sintomas = [ordered]@{}
        vacina_status = [ordered]@{ "Vacinado (Sim)" = 0; "Não Vacinado" = 0; "Ignorado" = 0 }
        vacina_doses_resumo = [ordered]@{
            "1 Dose" = 0
            "Mais de 1 Dose (2+)" = 0
            "Vacinado (Dose N.I.)" = 0
            "Não Vacinado / Ignorado" = 0
        }
        vacina_doses_detalhe = [ordered]@{
            "1 Dose" = 0
            "2 Doses" = 0
            "3 Doses (c/ Reforço)" = 0
            "4+ Doses (c/ 2º Reforço)" = 0
            "Vacinado (Dose N.I.)" = 0
        }
        tipos_teste = [ordered]@{}
    }
}

function New-CovidBucket {
    $mes = [ordered]@{}; foreach ($m in $mesesNomes) { $mes[$m] = 0 }
    $se  = [ordered]@{}; foreach ($s in $seKeys) { $se[$s] = 0 }
    return [ordered]@{
        mes = $mes
        semana_epi = $se
        sexo = [ordered]@{ "Feminino" = 0; "Masculino" = 0; "Ignorado" = 0 }
        faixa_etaria = [ordered]@{
            "Menor de 1 ano" = 0; "01 a 04 anos" = 0; "05 a 09 anos" = 0; "10 a 19 anos" = 0;
            "20 a 29 anos" = 0; "30 a 39 anos" = 0; "40 a 49 anos" = 0; "50 a 59 anos" = 0;
            "60 a 69 anos" = 0; "70 a 79 anos" = 0; "80 anos e mais" = 0; "Ignorado" = 0
        }
        bairros = [ordered]@{}
        bairros_mes = [ordered]@{}
        covid_extras = New-CovidExtrasObj
    }
}

function New-MacroRow {
    $row = [ordered]@{}
    foreach ($y in $anosAll) { $row[$y] = 0 }
    $row["Ignorado"] = 0
    $row["Total"] = 0
    return $row
}

function New-ClassifMacroObj {
    $obj = [ordered]@{}
    foreach ($ck in $classifKeys) { $obj[$ck] = New-MacroRow }
    return $obj
}

function Decode-Sorotipo($raw) {
    $s = ($raw + "").Trim()
    if ($s -eq "1") { return "DENV-1" }
    if ($s -eq "2") { return "DENV-2" }
    if ($s -eq "3") { return "DENV-3" }
    if ($s -eq "4") { return "DENV-4" }
    return $null
}

function Std-CovidTestType($raw) {
    $u = ($raw + "").Trim().ToUpper()
    if (-not $u) { return $null }
    if ($u -match 'ANT[IÍ]GENO') { return "Teste Rápido - Antígeno" }
    if ($u -match 'RT-PCR|PCR') { return "RT-PCR" }
    if ($u -match 'RT-LAMP|LAMP') { return "RT-LAMP" }
    if ($u -match 'R[AÁ]PIDO') {
        if ($u -match 'IGM') { return "Teste Rápido - Anticorpo IgM" }
        if ($u -match 'IGG') { return "Teste Rápido - Anticorpo IgG" }
        return "Teste Rápido - Anticorpo"
    }
    if ($u -match 'SOROL|ELISA|ECLIA|CLIA') {
        return (Get-Culture).TextInfo.ToTitleCase(($raw + "").Trim().ToLower())
    }
    return ($raw + "").Trim()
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

$neededSinanCols = @("ID_MN_RESI","ID_AGRAVO","SEM_PRI","SEM_NOT","DT_SIN_PRI","DT_NOTIFIC","NU_ANO","CLASSI_FIN","SOROTIPO","ID_UNIDADE","CS_SEXO","NU_IDADE_N","NM_BAIRRO")

function Read-SinanFileRows($fileInfo) {
    $rows = New-Object System.Collections.Generic.List[hashtable]
    if ($fileInfo.Extension -ieq ".dbf") {
        $fs = [System.IO.File]::Open($fileInfo.FullName, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
        $br = New-Object System.IO.BinaryReader($fs)
        try {
            $hdr = $br.ReadBytes(32)
            if ($hdr.Length -lt 32) { return $rows }
            $numRecs = [BitConverter]::ToInt32($hdr, 4)
            $hdrLen  = [BitConverter]::ToInt16($hdr, 8)
            $recLen  = [BitConverter]::ToInt16($hdr, 10)

            $fm = @{}
            $pos = 1
            while ($fs.Position -lt ($hdrLen - 1)) {
                $b = $br.ReadByte()
                if ($b -eq 0x0D) { break }
                $rest = $br.ReadBytes(31)
                $fn = ([System.Text.Encoding]::ASCII.GetString((@($b) + $rest[0..9]))).Trim([char]0).Trim().ToUpper()
                $flen = [int]$rest[15]
                if ($neededSinanCols -contains $fn) {
                    $fm[$fn] = @{ Off = $pos; Len = $flen }
                }
                $pos += $flen
            }
            if (-not $fm.ContainsKey("ID_MN_RESI")) { return $rows }
            $mnOff = $fm["ID_MN_RESI"].Off; $mnLen = $fm["ID_MN_RESI"].Len

            $fs.Position = $hdrLen
            for ($i = 0; $i -lt $numRecs; $i++) {
                $rec = $br.ReadBytes($recLen)
                if ($rec.Length -lt $recLen -or $rec[0] -eq 0x2A) { continue }
                $munVal = $encLatin1.GetString($rec, $mnOff, $mnLen).Trim()
                if ($munVal -ne "330225") { continue }
                $obj = @{}
                foreach ($fn in $fm.Keys) {
                    $obj[$fn] = $encLatin1.GetString($rec, $fm[$fn].Off, $fm[$fn].Len).Trim()
                }
                $rows.Add($obj)
            }
        } finally {
            $br.Close()
            $fs.Close()
        }
    } elseif ($fileInfo.Extension -ieq ".csv") {
        $fs = [System.IO.File]::Open($fileInfo.FullName, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
        $sr = New-Object System.IO.StreamReader($fs, [System.Text.Encoding]::UTF8, $true)
        try {
            $firstLine = $sr.ReadLine()
            if (-not $firstLine) { return $rows }
            $delim = if (($firstLine -split ';').Count -ge ($firstLine -split ',').Count) { ';' } else { ',' }
            $fs.Position = 0
            $sr.DiscardBufferedData()
            $tfp = New-Object Microsoft.VisualBasic.FileIO.TextFieldParser($sr)
            $tfp.TextFieldType = [Microsoft.VisualBasic.FileIO.FieldType]::Delimited
            $tfp.SetDelimiters($delim)
            $tfp.HasFieldsEnclosedInQuotes = $true
            $hdr = $tfp.ReadFields()
            $normHdr = @()
            for ($i = 0; $i -lt $hdr.Length; $i++) {
                $normHdr += ($hdr[$i] -replace '^\uFEFF', '').Trim().ToUpper()
            }
            while (-not $tfp.EndOfData) {
                $fields = $tfp.ReadFields()
                if (-not $fields -or $fields.Length -lt 3) { continue }
                $obj = @{}
                for ($i = 0; $i -lt [Math]::Min($normHdr.Length, $fields.Length); $i++) {
                    $obj[$normHdr[$i]] = ($fields[$i] + "").Trim()
                }
                $rows.Add($obj)
            }
            $tfp.Close()
        } finally {
            $sr.Dispose()
            $fs.Dispose()
        }
    }
    return $rows
}

function Invoke-SinanDiseaseFolder {
    param(
        [string]$DiseaseName,
        [string]$FolderPath,
        [string]$AgravoRegex,
        [string[]]$ConfirmedCodes,
        [string[]]$AllowedExtensions,
        [bool]$CollectDengueExtras = $false
    )

    $macro = New-MacroRow
    $classifMacro = New-ClassifMacroObj
    $det = [ordered]@{}
    foreach ($k in ($anosDet + @($consolidadoLabel))) {
        $bTotal = New-SinanBucket
        $porCls = [ordered]@{}
        foreach ($ck in $classifKeys) { $porCls[$ck] = New-SinanBucket }
        $bTotal["por_classif"] = $porCls
        $det[$k] = $bTotal
    }

    $extras = $null
    if ($CollectDengueExtras) {
        $extras = [ordered]@{}
        foreach ($k in ($anosValid + @($consolidadoLabel))) {
            $extras[$k] = New-DengueExtrasBucket
        }
    }

    if (-not (Test-Path $FolderPath)) {
        Write-Warning "Pasta nao encontrada para ${DiseaseName}: $FolderPath"
        return @{ Macro = $macro; ClassifMacro = $classifMacro; Detalhado = $det; Extras = $extras; FileCount = 0 }
    }

    $files = Get-ChildItem -Path $FolderPath -File -ErrorAction SilentlyContinue |
        Where-Object { $AllowedExtensions -contains $_.Extension.ToLower() } |
        Sort-Object Name

    [Console]::WriteLine("[$(Get-Date -Format 'HH:mm:ss')] Lendo $($files.Count) arquivo(s) de $DiseaseName em $FolderPath...")

    foreach ($fi in $files) {
        $fileFallbackYear = if ($fi.BaseName -match '^(20\d{2})$') { $matches[1] } else { "" }
        $recs = Read-SinanFileRows $fi

        foreach ($r in $recs) {
            $munRes = ($r["ID_MN_RESI"] + "").Trim()
            if ($munRes -ne "330225" -and ((Remove-Accents $munRes).ToUpper() -ne "ITATIAIA")) { continue }

            $idAgravo = ($r["ID_AGRAVO"] + "").Trim().ToUpper()
            if ($idAgravo -and ($idAgravo -notmatch $AgravoRegex)) { continue }

            $semPri    = ($r["SEM_PRI"] + "").Trim()
            $semNot    = ($r["SEM_NOT"] + "").Trim()
            $dtSinPri  = ($r["DT_SIN_PRI"] + "").Trim()
            $dtNotific = ($r["DT_NOTIFIC"] + "").Trim()
            $nuAno     = ($r["NU_ANO"] + "").Trim()

            $dtObjNot = Parse-FlexibleDate $dtNotific
            $dtObjSin = Parse-FlexibleDate $dtSinPri

            $yr = ""
            if ($dtObjNot) {
                $candY = "$($dtObjNot.Year)"
                if ($anosValid -contains $candY) { $yr = $candY }
            }
            if (-not $yr) {
                if ($anosValid -contains $nuAno) { $yr = $nuAno }
                elseif ($semNot -match '^(20\d{2})\d{2}$' -and ($anosValid -contains $matches[1])) { $yr = $matches[1] }
                elseif ($anosValid -contains $fileFallbackYear) { $yr = $fileFallbackYear }
            }
            if (-not $yr -or ($anosValid -notcontains $yr)) { continue }

            $clsRaw = ($r["CLASSI_FIN"] + "").Trim()
            if ($ConfirmedCodes -contains $clsRaw) { $clsKey = "confirmado" }
            elseif ($clsRaw -eq "5") { $clsKey = "descartado" }
            else { $clsKey = "sem_resultado" }

            $macro[$yr]++
            $macro["Total"]++
            $classifMacro[$clsKey][$yr]++
            $classifMacro[$clsKey]["Total"]++

            if ($CollectDengueExtras) {
                $soroKey = Decode-Sorotipo $r["SOROTIPO"]
                $unidLbl = Resolve-UnidadeNotificadora $r["ID_UNIDADE"]
                $extrasTargets = @($yr)
                if ($anosDet -contains $yr) { $extrasTargets += $consolidadoLabel }
                foreach ($ek in $extrasTargets) {
                    $exB = $extras[$ek]
                    $exC = $exB["por_classif"][$clsKey]
                    foreach ($tEx in @($exB, $exC)) {
                        if ($soroKey) { $tEx["sorotipos"][$soroKey]++ }
                        if (-not $tEx["unidades"].Contains($unidLbl)) { $tEx["unidades"][$unidLbl] = 0 }
                        $tEx["unidades"][$unidLbl]++
                    }
                }
            }

            if ($anosDet -contains $yr) {
                $mm = if ($dtObjNot) { $dtObjNot.Month } elseif ($dtObjSin) { $dtObjSin.Month } else { 1 }
                $mName = $mesesNomes[$mm - 1]

                $seNum = 1
                if ($semNot -match '^20\d{2}(\d{2})$') {
                    $seNum = [Math]::Max(1, [Math]::Min(53, [int]$matches[1]))
                } elseif ($semPri -match '^20\d{2}(\d{2})$') {
                    $seNum = [Math]::Max(1, [Math]::Min(53, [int]$matches[1]))
                } elseif ($dtObjNot) {
                    $seNum = Calc-EpiWeek $dtObjNot
                }
                $seKey = "SE " + $seNum.ToString("00")

                $sexoKey = Std-Sexo $r["CS_SEXO"]
                $fxKey   = Decode-SinanFaixaEtaria $r["NU_IDADE_N"]
                $bStd    = Std-Bairro $r["NM_BAIRRO"]

                foreach ($bk in @($yr, $consolidadoLabel)) {
                    $b = $det[$bk]
                    $bc = $b["por_classif"][$clsKey]
                    foreach ($targetB in @($b, $bc)) {
                        $targetB["mes"][$mName]++
                        $targetB["semana_epi"][$seKey]++
                        $targetB["sexo"][$sexoKey]++
                        $targetB["faixa_etaria"][$fxKey]++
                        if ($bStd) {
                            if (-not $targetB["bairros"].Contains($bStd)) { $targetB["bairros"][$bStd] = 0 }
                            $targetB["bairros"][$bStd]++
                            Add-BairroMesCount $targetB $bStd $mName
                        }
                    }
                }
            }
        }
    }

    return @{ Macro = $macro; ClassifMacro = $classifMacro; Detalhado = $det; Extras = $extras; FileCount = $files.Count }
}

function Invoke-CovidLocalFolder {
    param([string]$FolderPath)

    $macro = New-MacroRow
    $classifMacro = New-ClassifMacroObj
    $det = [ordered]@{}
    foreach ($k in ($anosDet + @($consolidadoLabel))) {
        $bTotal = New-CovidBucket
        $porCls = [ordered]@{}
        foreach ($ck in $classifKeys) { $porCls[$ck] = New-CovidBucket }
        $bTotal["por_classif"] = $porCls
        $det[$k] = $bTotal
    }

    if (-not (Test-Path $FolderPath)) {
        Write-Warning "Pasta Covid-19 nao encontrada: $FolderPath"
        return @{ Macro = $macro; ClassifMacro = $classifMacro; Detalhado = $det; FileCount = 0 }
    }

    $files = Get-ChildItem -Path $FolderPath -Filter "*.csv" -File -ErrorAction SilentlyContinue | Sort-Object Name
    [Console]::WriteLine("[$(Get-Date -Format 'HH:mm:ss')] Lendo $($files.Count) arquivo(s) CSV de Covid-19 em $FolderPath...")

    $resultCols = @(
        "Resultado RT-PCR", "Resultado RT-LAMP", "Resultado Sorológico IgA",
        "Resultado Sorológico IgM", "Resultado Sorológico IgG",
        "Resultado Sorológico Anticorpos Totais", "Resultado Rápido anticorpo IgM",
        "Resultado Rápido anticorpo IgG", "Resultado Rápido antígeno",
        "Resultado Outros 1", "Resultado Outros 2", "Resultado Outros 3"
    )
    $dedicatedTests = @(
        @("Resultado RT-PCR", "RT-PCR"),
        @("Resultado RT-LAMP", "RT-LAMP"),
        @("Resultado Sorológico IgA", "Sorológico IgA"),
        @("Resultado Sorológico IgM", "Sorológico IgM"),
        @("Resultado Sorológico IgG", "Sorológico IgG"),
        @("Resultado Sorológico Anticorpos Totais", "Sorológico Anticorpos Totais"),
        @("Resultado Rápido anticorpo IgM", "Teste Rápido - Anticorpo IgM"),
        @("Resultado Rápido anticorpo IgG", "Teste Rápido - Anticorpo IgG"),
        @("Resultado Rápido antígeno", "Teste Rápido - Antígeno")
    )
    $epiWeekCache = @{}

    foreach ($fi in $files) {
        $fs = [System.IO.File]::Open($fi.FullName, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
        $sr = New-Object System.IO.StreamReader($fs, [System.Text.Encoding]::UTF8, $true)
        try {
            $firstLine = $sr.ReadLine()
            if (-not $firstLine) { continue }
            $delim = if (($firstLine -split ';').Count -ge ($firstLine -split ',').Count) { ';' } else { ',' }
            $fs.Position = 0
            $sr.DiscardBufferedData()

            $tfp = New-Object Microsoft.VisualBasic.FileIO.TextFieldParser($sr)
            $tfp.TextFieldType = [Microsoft.VisualBasic.FileIO.FieldType]::Delimited
            $tfp.SetDelimiters($delim)
            $tfp.HasFieldsEnclosedInQuotes = $true
            $hdr = $tfp.ReadFields()
            $colIdx = @{}
            for ($i = 0; $i -lt $hdr.Length; $i++) {
                $cleanHdr = (($hdr[$i] -replace '^\uFEFF', '') -replace '\s+', ' ').Trim()
                if (-not $colIdx.ContainsKey($cleanHdr)) { $colIdx[$cleanHdr] = $i }
                $normNoAcc = (Remove-Accents $cleanHdr).ToLower()
                if (-not $colIdx.ContainsKey("__norm__" + $normNoAcc)) { $colIdx["__norm__" + $normNoAcc] = $i }
            }

            $getColIdx = {
                param([string]$colName)
                if ($colIdx.ContainsKey($colName)) { return [int]$colIdx[$colName] }
                $nk = "__norm__" + (Remove-Accents (($colName -replace '\s+', ' ').Trim())).ToLower()
                if ($colIdx.ContainsKey($nk)) { return [int]$colIdx[$nk] }
                return -1
            }

            $iMunRes = & $getColIdx "Município de Residência"
            $iEvol   = & $getColIdx "Evolução Caso"
            $iCF     = & $getColIdx "Classificação Final"
            $iDtNot  = & $getColIdx "Data da Notificação"
            $iDtSin  = & $getColIdx "Data do início dos sintomas"
            $iSexo   = & $getColIdx "Sexo"
            $iIdade  = & $getColIdx "Idade"
            $iBairro = & $getColIdx "Bairro"
            $iSint   = & $getColIdx "Sintomas"
            $iVac    = & $getColIdx "Recebeu vacina Covid-19?"
            $iDoses  = & $getColIdx "Doses"
            $iResO1  = & $getColIdx "Resultado Outros 1"
            $iTypO1  = & $getColIdx "Tipo de Teste Outros 1"
            $iResO2  = & $getColIdx "Resultado Outros 2"
            $iTypO2  = & $getColIdx "Tipo de Teste Outros 2"
            $iResO3  = & $getColIdx "Resultado Outros 3"
            $iTypO3  = & $getColIdx "Tipo de Teste Outros 3"

            $resIndices = @()
            foreach ($rc in $resultCols) {
                $ri = & $getColIdx $rc
                if ($ri -ge 0) { $resIndices += $ri }
            }
            $dedPairsIdx = @()
            foreach ($dp in $dedicatedTests) {
                $ri = & $getColIdx $dp[0]
                if ($ri -ge 0) { $dedPairsIdx += ,@($ri, $dp[1]) }
            }

            while (-not $tfp.EndOfData) {
                $row = $tfp.ReadFields()
                if (-not $row -or $row.Length -lt 10) { continue }

                # Filtrar estritamente residentes em Itatiaia (IBGE 330225)
                $munRaw = if ($iMunRes -ge 0 -and $iMunRes -lt $row.Length) { $row[$iMunRes].Trim() } else { "" }
                if ($munRaw -ne "Itatiaia" -and $munRaw -ne "ITATIAIA" -and $munRaw -ne "330225") { continue }

                # Excluir registros cancelados
                $evol  = if ($iEvol -ge 0 -and $iEvol -lt $row.Length) { $row[$iEvol].Trim().ToLower() } else { "" }
                $cfLow = if ($iCF -ge 0 -and $iCF -lt $row.Length) { $row[$iCF].Trim().ToLower() } else { "" }
                if ($evol.Contains("cancelad") -or $cfLow.Contains("cancelad")) { continue }

                # Classificar em confirmado / descartado / sem_resultado
                $clsKey = $null
                if ($cfLow -match '^(confirmad|confirma[cç][aã]o)') {
                    $clsKey = "confirmado"
                } elseif ($cfLow -eq "descartado") {
                    $clsKey = "descartado"
                } else {
                    $hasPos = $false
                    $hasNeg = $false
                    foreach ($ri in $resIndices) {
                        if ($ri -ge $row.Length) { continue }
                        $rv = $row[$ri].Trim()
                        if (-not $rv) { continue }
                        if ($rv -match '^(Reagente|Detect[aá]vel|Positivo)$') { $hasPos = $true; break }
                        elseif ($rv -match '^(N[aã]o Reagente|N[aã]o Detect[aá]vel|Negativo|Nao Reagente|Nao Detectavel)$') { $hasNeg = $true }
                    }
                    if ($hasPos) { $clsKey = "confirmado" }
                    elseif ($hasNeg) { $clsKey = "descartado" }
                    else { $clsKey = "sem_resultado" }
                }

                $dtNotStr = if ($iDtNot -ge 0 -and $iDtNot -lt $row.Length) { $row[$iDtNot] } else { "" }
                $dtObj = Parse-FlexibleDate $dtNotStr
                if (-not $dtObj) {
                    $dtSinStr = if ($iDtSin -ge 0 -and $iDtSin -lt $row.Length) { $row[$iDtSin] } else { "" }
                    $dtObj = Parse-FlexibleDate $dtSinStr
                }
                if (-not $dtObj) { continue }

                $yyyy = "$($dtObj.Year)"
                if ($macro.Contains($yyyy)) { $macro[$yyyy]++ } else { $macro["Ignorado"]++ }
                $macro["Total"]++

                $classifMacro[$clsKey][$yyyy]++
                $classifMacro[$clsKey]["Total"]++

                if ($anosDet -notcontains $yyyy) { continue }

                $mName = $mesesNomes[$dtObj.Month - 1]
                $dtKey = $dtObj.ToString("yyyyMMdd")
                if ($epiWeekCache.ContainsKey($dtKey)) {
                    $seKey = $epiWeekCache[$dtKey]
                } else {
                    $seNum = Calc-EpiWeek $dtObj
                    $seKey = "SE " + $seNum.ToString("00")
                    $epiWeekCache[$dtKey] = $seKey
                }

                $sexoKey = if ($iSexo -ge 0 -and $iSexo -lt $row.Length) { Std-Sexo $row[$iSexo] } else { "Ignorado" }
                $fxKey   = if ($iIdade -ge 0 -and $iIdade -lt $row.Length) { Get-CovidFaixaEtaria $row[$iIdade] } else { "Ignorado" }
                $bStd    = if ($iBairro -ge 0 -and $iBairro -lt $row.Length) { Std-Bairro $row[$iBairro] } else { $null }

                # Sintomas
                $sintRaw = if ($iSint -ge 0 -and $iSint -lt $row.Length) { $row[$iSint].Trim() } else { "" }
                $sintList = if ($sintRaw) { $sintRaw.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ } } else { @() }

                # Vacinação e doses
                $vacRaw = if ($iVac -ge 0 -and $iVac -lt $row.Length) { $row[$iVac].Trim().ToLower() } else { "" }
                $dosesRaw = if ($iDoses -ge 0 -and $iDoses -lt $row.Length) { $row[$iDoses].Trim() } else { "" }
                $nDoses = 0
                if ($dosesRaw) {
                    foreach ($dtk in $dosesRaw.Split(',')) { if ($dtk.Trim()) { $nDoses++ } }
                }

                $vacStatus = "Ignorado"
                $resumoKey = "Não Vacinado / Ignorado"
                $detKey    = $null
                if ($vacRaw -eq "sim" -or $nDoses -gt 0) {
                    $vacStatus = "Vacinado (Sim)"
                    if ($nDoses -eq 0) { $resumoKey = "Vacinado (Dose N.I.)"; $detKey = "Vacinado (Dose N.I.)" }
                    elseif ($nDoses -eq 1) { $resumoKey = "1 Dose"; $detKey = "1 Dose" }
                    elseif ($nDoses -eq 2) { $resumoKey = "Mais de 1 Dose (2+)"; $detKey = "2 Doses" }
                    elseif ($nDoses -eq 3) { $resumoKey = "Mais de 1 Dose (2+)"; $detKey = "3 Doses (c/ Reforço)" }
                    else { $resumoKey = "Mais de 1 Dose (2+)"; $detKey = "4+ Doses (c/ 2º Reforço)" }
                } elseif ($vacRaw -eq "não" -or $vacRaw -eq "nao") {
                    $vacStatus = "Não Vacinado"
                }

                # Tipos de testes realizados (somente quando há resultado preenchido)
                $testsDone = New-Object System.Collections.Generic.List[string]
                foreach ($dp in $dedPairsIdx) {
                    $ri = $dp[0]
                    if ($ri -lt $row.Length -and $row[$ri].Trim()) { $testsDone.Add($dp[1]) }
                }
                if ($testsDone.Count -eq 0 -and $iResO1 -ge 0 -and $iResO1 -lt $row.Length -and $row[$iResO1].Trim()) {
                    $t1 = if ($iTypO1 -ge 0 -and $iTypO1 -lt $row.Length) { Std-CovidTestType $row[$iTypO1] } else { $null }
                    if ($t1) { $testsDone.Add($t1) }
                }
                if ($iResO2 -ge 0 -and $iResO2 -lt $row.Length -and $row[$iResO2].Trim()) {
                    $t2 = if ($iTypO2 -ge 0 -and $iTypO2 -lt $row.Length) { Std-CovidTestType $row[$iTypO2] } else { $null }
                    if ($t2) { $testsDone.Add($t2) }
                }
                if ($iResO3 -ge 0 -and $iResO3 -lt $row.Length -and $row[$iResO3].Trim()) {
                    $t3 = if ($iTypO3 -ge 0 -and $iTypO3 -lt $row.Length) { Std-CovidTestType $row[$iTypO3] } else { $null }
                    if ($t3) { $testsDone.Add($t3) }
                }

                foreach ($bk in @($yyyy, $consolidadoLabel)) {
                    $b = $det[$bk]
                    $bc = $b["por_classif"][$clsKey]
                    foreach ($tb in @($b, $bc)) {
                        $tb["mes"][$mName]++
                        $tb["semana_epi"][$seKey]++
                        $tb["sexo"][$sexoKey]++
                        $tb["faixa_etaria"][$fxKey]++
                        if ($bStd) {
                            if (-not $tb["bairros"].Contains($bStd)) { $tb["bairros"][$bStd] = 0 }
                            $tb["bairros"][$bStd]++
                            Add-BairroMesCount $tb $bStd $mName
                        }
                        $ex = $tb["covid_extras"]
                        foreach ($sn in $sintList) {
                            if (-not $ex["sintomas"].Contains($sn)) { $ex["sintomas"][$sn] = 0 }
                            $ex["sintomas"][$sn]++
                        }
                        $ex["vacina_status"][$vacStatus]++
                        $ex["vacina_doses_resumo"][$resumoKey]++
                        if ($detKey) { $ex["vacina_doses_detalhe"][$detKey]++ }
                        foreach ($tt in $testsDone) {
                            if (-not $ex["tipos_teste"].Contains($tt)) { $ex["tipos_teste"][$tt] = 0 }
                            $ex["tipos_teste"][$tt]++
                        }
                    }
                }
            }
            $tfp.Close()
        } finally {
            $sr.Dispose()
            $fs.Dispose()
        }
    }

    return @{ Macro = $macro; ClassifMacro = $classifMacro; Detalhado = $det; FileCount = $files.Count }
}

# ==============================================================================
# EXECUTAR SINCRONIZAÇÃO DAS 3 PASTAS LOCAIS (DENGUE, CHIKUNGUNYA E COVID-19)
# ==============================================================================
$dengueRes = Invoke-SinanDiseaseFolder `
    -DiseaseName "Dengue" `
    -FolderPath (Join-Path $CsvRoot "DENGUE") `
    -AgravoRegex '^A90' `
    -ConfirmedCodes @("1", "2", "3", "4", "10", "11", "12") `
    -AllowedExtensions @(".dbf") `
    -CollectDengueExtras $true

$chikRes = Invoke-SinanDiseaseFolder `
    -DiseaseName "Chikungunya" `
    -FolderPath (Join-Path $CsvRoot "CHIKUNGUNYA") `
    -AgravoRegex '^A92' `
    -ConfirmedCodes @("1", "2", "3", "4", "10", "11", "12", "13") `
    -AllowedExtensions @(".dbf", ".csv") `
    -CollectDengueExtras $false

$covidRes = Invoke-CovidLocalFolder -FolderPath (Join-Path $CsvRoot "Covid-19")

$pathDet   = Join-Path $Workspace "clean_itatiaia_detalhado.json"
$pathMacro = Join-Path $Workspace "clean_itatiaia.json"
$pathHtml  = Join-Path $Workspace "index.html"

$full = [System.IO.File]::ReadAllText($pathDet, $utf8NoBom) | ConvertFrom-Json

# Garantir propriedades base
foreach ($reqProp in @("classif_macro", "classificacao_meta")) {
    if (-not ($full.PSObject.Properties.Name -contains $reqProp) -or -not $full.$reqProp) {
        $full | Add-Member -MemberType NoteProperty -Name $reqProp -Value (New-Object PSObject) -Force
    }
}

# Remover chave antiga "COVID-19 (Casos Confirmados)" e renomear grupo lateral para "Covid-19"
$oldCovidKey = "COVID-19 (Casos Confirmados)"
foreach ($container in @($full.historico_macro, $full.detalhado, $full.classif_macro, $full.classificacao_meta)) {
    if ($container -and ($container.PSObject.Properties.Name -contains $oldCovidKey)) {
        $container.PSObject.Properties.Remove($oldCovidKey)
    }
}

$newGrupos = [ordered]@{}
$newGrupos["Covid-19 · e-SUS Notifica (Local)"] = @("Covid-19")
foreach ($gp in $full.grupos_sistemas.PSObject.Properties) {
    if ($gp.Name -match '^Covid-19') { continue }
    $newGrupos[$gp.Name] = $gp.Value
}
$full | Add-Member -MemberType NoteProperty -Name "grupos_sistemas" -Value $newGrupos -Force

# Salvar CNES lookup se novos códigos foram descobertos
if ($cnesDirty) {
    $sortedCnes = [ordered]@{}
    foreach ($k in ($cnesLookup.Keys | Sort-Object)) { $sortedCnes[$k] = $cnesLookup[$k] }
    [System.IO.File]::WriteAllText($cnesMapPath, ($sortedCnes | ConvertTo-Json -Depth 2), $utf8NoBom)
}

# Aplicar Dengue
$full.historico_macro | Add-Member -MemberType NoteProperty -Name "Dengue" -Value $dengueRes.Macro -Force
$full.detalhado       | Add-Member -MemberType NoteProperty -Name "Dengue" -Value $dengueRes.Detalhado -Force
$full.classif_macro   | Add-Member -MemberType NoteProperty -Name "Dengue" -Value $dengueRes.ClassifMacro -Force
$full.classificacao_meta | Add-Member -MemberType NoteProperty -Name "Dengue" -Value ([ordered]@{
    arbovirose = $true
    fonte      = "Arquivos DBF SINAN locais · Pasta DENGUE (CLASSI_FIN · Notificação)"
}) -Force
$full | Add-Member -MemberType NoteProperty -Name "dengue_extras" -Value $dengueRes.Extras -Force

# Aplicar Chikungunya
$full.historico_macro | Add-Member -MemberType NoteProperty -Name "Chikungunya" -Value $chikRes.Macro -Force
$full.detalhado       | Add-Member -MemberType NoteProperty -Name "Chikungunya" -Value $chikRes.Detalhado -Force
$full.classif_macro   | Add-Member -MemberType NoteProperty -Name "Chikungunya" -Value $chikRes.ClassifMacro -Force
$full.classificacao_meta | Add-Member -MemberType NoteProperty -Name "Chikungunya" -Value ([ordered]@{
    arbovirose = $true
    fonte      = "Arquivos DBF/CSV SINAN locais · Pasta CHIKUNGUNYA (CLASSI_FIN · Notificação)"
}) -Force

# Aplicar Covid-19
$full.historico_macro | Add-Member -MemberType NoteProperty -Name "Covid-19" -Value $covidRes.Macro -Force
$full.detalhado       | Add-Member -MemberType NoteProperty -Name "Covid-19" -Value $covidRes.Detalhado -Force
$full.classif_macro   | Add-Member -MemberType NoteProperty -Name "Covid-19" -Value $covidRes.ClassifMacro -Force
$full.classificacao_meta | Add-Member -MemberType NoteProperty -Name "Covid-19" -Value ([ordered]@{
    arbovirose = $false
    fonte      = "Arquivos CSV e-SUS Notifica locais · Pasta Covid-19"
}) -Force

# Atualizar Metadados (removendo URL antiga de planilha Google COVID-19)
if ($full.metadados.PSObject.Properties.Name -contains "covid_sheet_csv_url") {
    $full.metadados.PSObject.Properties.Remove("covid_sheet_csv_url")
}
$full.metadados | Add-Member -MemberType NoteProperty -Name "dengue_fonte" -Value "Arquivos DBF SINAN locais · Pasta DENGUE (2011-2027)" -Force
$full.metadados | Add-Member -MemberType NoteProperty -Name "chikungunya_fonte" -Value "Arquivos DBF/CSV SINAN locais · Pasta CHIKUNGUNYA" -Force
$full.metadados | Add-Member -MemberType NoteProperty -Name "covid_fonte" -Value "Arquivos CSV e-SUS Notifica locais · Pasta Covid-19" -Force
$full.metadados | Add-Member -MemberType NoteProperty -Name "anos_disponiveis" -Value $anosAll -Force
$full.metadados | Add-Member -MemberType NoteProperty -Name "anos_detalhados" -Value ($anosDet + @($consolidadoLabel)) -Force
$full.metadados.data_atualizacao = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")

# Garantir todos os anos (incluindo 2027 zerado) e Consolidado (2016-2027) em TODOS os agravos do painel
function New-EmptyDetBucketLike($templateBucket) {
    $mes = [ordered]@{}; foreach ($m in $mesesNomes) { $mes[$m] = 0 }
    $se  = [ordered]@{}; foreach ($s in $seKeys) { $se[$s] = 0 }
    $nb = [ordered]@{
        mes = $mes
        semana_epi = $se
        sexo = [ordered]@{ "Feminino" = 0; "Masculino" = 0; "Ignorado" = 0 }
        faixa_etaria = [ordered]@{}
        bairros = [ordered]@{}
        bairros_mes = [ordered]@{}
    }
    if ($templateBucket) {
        if ($templateBucket.PSObject.Properties.Name -contains "sexo_nao_aplicavel" -and $templateBucket.sexo_nao_aplicavel) {
            $nb["sexo_nao_aplicavel"] = $true
        }
        foreach ($extraDim in @("plano_tratamento", "zona")) {
            if ($templateBucket.PSObject.Properties.Name -contains $extraDim -and $templateBucket.$extraDim) {
                $dOrd = [ordered]@{}
                foreach ($ep in $templateBucket.$extraDim.PSObject.Properties) { $dOrd[$ep.Name] = 0 }
                $nb[$extraDim] = $dOrd
            }
        }
        if ($templateBucket.PSObject.Properties.Name -contains "faixa_etaria" -and $templateBucket.faixa_etaria) {
            foreach ($fp in $templateBucket.faixa_etaria.PSObject.Properties) { $nb["faixa_etaria"][$fp.Name] = 0 }
        }
    }
    return $nb
}

foreach ($hmProp in $full.historico_macro.PSObject.Properties) {
    $hmRow = $hmProp.Value
    if ($hmRow -and ($hmRow -is [PSCustomObject])) {
        foreach ($y in $anosAll) {
            if (-not ($hmRow.PSObject.Properties.Name -contains $y)) {
                $hmRow | Add-Member -MemberType NoteProperty -Name $y -Value 0 -Force
            }
        }
    }
}
foreach ($cmProp in $full.classif_macro.PSObject.Properties) {
    $cmObj = $cmProp.Value
    if ($cmObj -and ($cmObj -is [PSCustomObject])) {
        foreach ($ckProp in $cmObj.PSObject.Properties) {
            $cRow = $ckProp.Value
            if ($cRow -and ($cRow -is [PSCustomObject])) {
                foreach ($y in $anosAll) {
                    if (-not ($cRow.PSObject.Properties.Name -contains $y)) {
                        $cRow | Add-Member -MemberType NoteProperty -Name $y -Value 0 -Force
                    }
                }
            }
        }
    }
}
foreach ($agProp in $full.detalhado.PSObject.Properties) {
    if ($agProp.Name -eq "Todos os Agravos (Geral)") { continue }
    $agObj = $agProp.Value
    if (-not $agObj -or -not ($agObj -is [PSCustomObject])) { continue }
    $oldConsKey = "Consolidado (2016-2026)"
    if ($agObj.PSObject.Properties.Name -contains $oldConsKey) {
        if (-not ($agObj.PSObject.Properties.Name -contains $consolidadoLabel)) {
            $agObj | Add-Member -MemberType NoteProperty -Name $consolidadoLabel -Value $agObj.$oldConsKey -Force
        }
        $agObj.PSObject.Properties.Remove($oldConsKey)
    }
    $tmpl = $agObj.'2026'
    if (-not $tmpl) { $tmpl = $agObj.$consolidadoLabel }
    foreach ($y in $anosDet) {
        if (-not ($agObj.PSObject.Properties.Name -contains $y)) {
            $nb = New-EmptyDetBucketLike $tmpl
            if ($tmpl -and ($tmpl.PSObject.Properties.Name -contains "por_classif") -and $tmpl.por_classif) {
                $pCls = [ordered]@{}
                foreach ($ck in $classifKeys) {
                    $subTmpl = $tmpl.por_classif.$ck
                    $pCls[$ck] = New-EmptyDetBucketLike $subTmpl
                }
                $nb["por_classif"] = $pCls
            }
            $agObj | Add-Member -MemberType NoteProperty -Name $y -Value $nb -Force
        }
    }
}

# Recalcular "Todos os Agravos (Geral)"
$geral = [ordered]@{}
foreach ($k in ($anosDet + @($consolidadoLabel))) {
    $mes = [ordered]@{}; foreach ($m in $mesesNomes) { $mes[$m] = 0 }
    $se  = [ordered]@{}; foreach ($s in $seKeys) { $se[$s] = 0 }
    $gb = [ordered]@{ mes = $mes; semana_epi = $se; sexo = [ordered]@{ "Feminino" = 0; "Masculino" = 0; "Ignorado" = 0 }; faixa_etaria = [ordered]@{}; bairros = [ordered]@{}; bairros_mes = [ordered]@{} }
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
        if ($yd.bairros_mes) {
            $bmEntries = if ($yd.bairros_mes -is [System.Collections.IDictionary]) { $yd.bairros_mes.GetEnumerator() } else { $yd.bairros_mes.PSObject.Properties }
            foreach ($bEntry in $bmEntries) {
                $bName = if ($bEntry.Key) { $bEntry.Key } else { $bEntry.Name }
                $mObj = $bEntry.Value
                if (-not $bName -or -not $mObj) { continue }
                if (-not $gb["bairros_mes"].Contains($bName)) { $gb["bairros_mes"][$bName] = [ordered]@{} }
                $mEntries = if ($mObj -is [System.Collections.IDictionary]) { $mObj.GetEnumerator() } else { $mObj.PSObject.Properties }
                foreach ($mEntry in $mEntries) {
                    $mNm = if ($mEntry.Key) { $mEntry.Key } else { $mEntry.Name }
                    $mv = [int]$mEntry.Value
                    if ($mv -le 0) { continue }
                    if (-not $gb["bairros_mes"][$bName].Contains($mNm)) { $gb["bairros_mes"][$bName][$mNm] = 0 }
                    $gb["bairros_mes"][$bName][$mNm] += $mv
                }
            }
        }
        if ($yd.faixa_etaria) {
            if ($yd.faixa_etaria -is [System.Collections.IDictionary]) { foreach ($fk in $yd.faixa_etaria.Keys) { if (-not $gb["faixa_etaria"].Contains($fk)) { $gb["faixa_etaria"][$fk] = 0 }; $gb["faixa_etaria"][$fk] += [int]$yd.faixa_etaria[$fk] } }
            else { foreach ($fp in $yd.faixa_etaria.PSObject.Properties) { if (-not $gb["faixa_etaria"].Contains($fp.Name)) { $gb["faixa_etaria"][$fp.Name] = 0 }; $gb["faixa_etaria"][$fp.Name] += [int]$fp.Value } }
        }
    }
    $geral[$k] = $gb
}
$full.detalhado | Add-Member -MemberType NoteProperty -Name "Todos os Agravos (Geral)" -Value $geral -Force

$jsonDetStr   = $full | ConvertTo-Json -Depth 12 -Compress
$jsonMacroStr = $full.historico_macro | ConvertTo-Json -Depth 5
[System.IO.File]::WriteAllText($pathDet, $jsonDetStr, $utf8NoBom)
[System.IO.File]::WriteAllText($pathMacro, $jsonMacroStr, $utf8NoBom)

# Gerar index.html e artefato usando o template atualizado (fallback para injeção direta se necessário)
$genScript = Join-Path $Workspace "scripts\generate_futuristic_dashboard.ps1"
if (Test-Path $genScript) {
    & $genScript | Out-Null
} else {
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
}

Write-Output "Dengue (pasta DENGUE): Total=$($dengueRes.Macro['Total']) | Conf=$($dengueRes.ClassifMacro['confirmado']['Total']) | Desc=$($dengueRes.ClassifMacro['descartado']['Total']) | S/Res=$($dengueRes.ClassifMacro['sem_resultado']['Total']) | 2026=$($dengueRes.Macro['2026']) | 2027=$($dengueRes.Macro['2027'])"
Write-Output "Chikungunya (pasta CHIKUNGUNYA): Total=$($chikRes.Macro['Total']) | Conf=$($chikRes.ClassifMacro['confirmado']['Total']) | Desc=$($chikRes.ClassifMacro['descartado']['Total']) | S/Res=$($chikRes.ClassifMacro['sem_resultado']['Total']) | 2026=$($chikRes.Macro['2026']) | 2027=$($chikRes.Macro['2027'])"
Write-Output "Covid-19 (pasta Covid-19): Total=$($covidRes.Macro['Total']) | Conf=$($covidRes.ClassifMacro['confirmado']['Total']) | Desc=$($covidRes.ClassifMacro['descartado']['Total']) | S/Res=$($covidRes.ClassifMacro['sem_resultado']['Total']) | 2026=$($covidRes.Macro['2026']) | 2027=$($covidRes.Macro['2027'])"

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
            foreach ($fileRel in @("clean_itatiaia.json", "clean_itatiaia_detalhado.json", "index.html", "scripts/sync_data.py", "scripts/sync_dengue_dbf.ps1", "scripts/generate_futuristic_dashboard.ps1")) {
                $fullRelPath = Join-Path $Workspace $fileRel
                if (-not (Test-Path $fullRelPath)) { continue }
                $b64 = [Convert]::ToBase64String([System.IO.File]::ReadAllBytes($fullRelPath))
                $blobBody = (@{ content = $b64; encoding = "base64" } | ConvertTo-Json -Compress)
                $blobResp = Invoke-RestMethod -Uri "$apiBase/git/blobs" -Headers $hdrs -Method Post -Body $blobBody -ContentType "application/json"
                $treeItems += @{ path = $fileRel; mode = "100644"; type = "blob"; sha = $blobResp.sha }
            }

            $treeBody = (@{ base_tree = $baseTreeSha; tree = $treeItems } | ConvertTo-Json -Depth 4 -Compress)
            $treeResp = Invoke-RestMethod -Uri "$apiBase/git/trees" -Headers $hdrs -Method Post -Body $treeBody -ContentType "application/json"

            $msg = "chore(local-bases): atualizacao automatica Dengue, Chikungunya e Covid-19 ($(Get-Date -Format 'dd/MM/yyyy HH:mm'))"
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
