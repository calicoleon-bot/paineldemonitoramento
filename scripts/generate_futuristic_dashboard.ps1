# Gerador do Dashboard Futurista Executivo - Vigilância Epidemiológica de Itatiaia
$rawJson = [System.IO.File]::ReadAllText("clean_itatiaia_detalhado.json", [System.Text.Encoding]::UTF8)

$htmlHead = @'
<!DOCTYPE html>
<html lang="pt-BR">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <meta name="theme-color" content="#039147">
    <title>Painel de Monitoramento · Vigilância Epidemiológica de Itatiaia (SES-RJ)</title>

    <!-- Typography -->
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Outfit:wght@400;500;600;700;800&family=Plus+Jakarta+Sans:wght@400;500;600;700&family=JetBrains+Mono:wght@400;500;600;700&display=swap" rel="stylesheet">

    <!-- Chart.js + DataLabels Plugin -->
    <script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.1/dist/chart.umd.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/chartjs-plugin-datalabels@2.2.0/dist/chartjs-plugin-datalabels.min.js"></script>

    <style>
        :root {
            --font-display: 'Outfit', system-ui, sans-serif;
            --font-body: 'Plus Jakarta Sans', system-ui, sans-serif;
            --font-mono: 'JetBrains Mono', monospace;

            /* Futuristic Obsidian Chassis + Itatiaia Health Emerald/Cyan Identity */
            --bg-void: #03060b;
            --bg-chassis: #060b14;
            --bg-sidebar: #070d17;
            --bg-surface: rgba(11, 19, 31, 0.82);
            --bg-surface-solid: #0b131f;
            --bg-surface-elevated: #0f1a2b;
            --bg-header-solid: #0a121f;

            --border-hairline: rgba(255, 255, 255, 0.065);
            --border-bright: rgba(0, 255, 157, 0.28);
            --border-cyan: rgba(6, 182, 212, 0.28);

            /* Brand & Luminous Accents (Municipal Health Emerald predominant) */
            --emerald-deep: #026a35;
            --emerald-core: #039147;
            --emerald-mid: #10b981;
            --emerald-neon: #00ff9d;
            --cyan-luminous: #06b6d4;
            --cyan-bright: #38bdf8;
            --teal-soft: #2dd4bf;
            --amber-signal: #f59e0b;
            --rose-signal: #f43f5e;
            --cls-conf: #ef4444;
            --cls-desc: #10b981;
            --cls-sem: #f59e0b;
            --cls-prov: #38bdf8;

            --text-primary: #f1f5f9;
            --text-secondary: #94a3b8;
            --text-muted: #5b6d85;

            --radius-lg: 14px;
            --radius-md: 10px;
            --radius-sm: 6px;

            --shadow-card: 0 14px 36px -10px rgba(0, 0, 0, 0.72), inset 0 1px 0 rgba(255, 255, 255, 0.06);
            --glow-emerald: 0 0 22px rgba(0, 255, 157, 0.16);
            --glow-cyan: 0 0 22px rgba(6, 182, 212, 0.18);
        }

        * {
            box-sizing: border-box;
            margin: 0;
            padding: 0;
            scrollbar-width: thin;
            scrollbar-color: rgba(16, 185, 129, 0.45) var(--bg-void);
        }

        ::-webkit-scrollbar { width: 5px; height: 5px; }
        ::-webkit-scrollbar-track { background: var(--bg-void); }
        ::-webkit-scrollbar-thumb { background: rgba(16, 185, 129, 0.35); border-radius: 99px; }
        ::-webkit-scrollbar-thumb:hover { background: var(--emerald-neon); }

        body {
            font-family: var(--font-body);
            background-color: var(--bg-void);
            color: var(--text-primary);
            min-height: 100vh;
            display: flex;
            overflow-x: hidden;
            font-feature-settings: "tnum" 1, "lnum" 1;
            background-image:
                radial-gradient(ellipse 60% 45% at 22% 0%, rgba(3, 145, 71, 0.17) 0%, transparent 60%),
                radial-gradient(ellipse 50% 40% at 88% 100%, rgba(6, 182, 212, 0.14) 0%, transparent 58%),
                radial-gradient(ellipse 35% 30% at 65% 15%, rgba(0, 255, 157, 0.05) 0%, transparent 55%),
                linear-gradient(rgba(255, 255, 255, 0.014) 1px, transparent 1px),
                linear-gradient(90deg, rgba(255, 255, 255, 0.014) 1px, transparent 1px);
            background-size: 100% 100%, 100% 100%, 100% 100%, 42px 42px, 42px 42px;
            background-attachment: fixed;
        }

        /* Ambient Horizon Under-Glow (Signature Futuristic Chassis Effect) */
        body::after {
            content: '';
            position: fixed;
            bottom: 0;
            left: 292px;
            right: 0;
            height: 2px;
            background: linear-gradient(90deg, transparent 5%, var(--emerald-core) 28%, var(--emerald-neon) 50%, var(--cyan-luminous) 72%, transparent 95%);
            box-shadow: 0 0 28px 4px rgba(0, 255, 157, 0.35), 0 0 50px 6px rgba(6, 182, 212, 0.25);
            pointer-events: none;
            z-index: 100;
            opacity: 0.78;
        }

        /* =====================================================================
           COMPACT HIGH-DENSITY SIDEBAR
        ===================================================================== */
        aside.sidebar {
            width: 292px;
            flex-shrink: 0;
            background: linear-gradient(180deg, #070e19 0%, #050a12 100%);
            border-right: 1px solid var(--border-hairline);
            height: 100vh;
            position: sticky;
            top: 0;
            display: flex;
            flex-direction: column;
            z-index: 60;
            box-shadow: 8px 0 32px rgba(0, 0, 0, 0.55);
        }

        .brand-header {
            padding: 14px 16px 12px;
            border-bottom: 1px solid var(--border-hairline);
            display: flex;
            align-items: center;
            gap: 11px;
            background: linear-gradient(180deg, rgba(3, 145, 71, 0.14) 0%, transparent 100%);
            position: relative;
        }

        .brand-emblem {
            width: 34px;
            height: 34px;
            border-radius: 9px;
            background: linear-gradient(135deg, var(--emerald-core) 0%, var(--cyan-luminous) 100%);
            display: flex;
            align-items: center;
            justify-content: center;
            box-shadow: 0 0 18px rgba(0, 255, 157, 0.32);
            flex-shrink: 0;
            position: relative;
        }

        .brand-emblem::after {
            content: '';
            position: absolute;
            inset: 2px;
            border-radius: 7px;
            background: #071217;
        }

        .brand-emblem-mark {
            position: relative;
            z-index: 2;
            font-family: var(--font-display);
            font-weight: 800;
            font-size: 13px;
            letter-spacing: -0.5px;
            background: linear-gradient(135deg, var(--emerald-neon), var(--cyan-bright));
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
        }

        .brand-info h1 {
            font-family: var(--font-display);
            font-size: 13.5px;
            font-weight: 700;
            letter-spacing: 0.4px;
            color: #fff;
            line-height: 1.15;
            text-transform: uppercase;
        }

        .brand-meta {
            display: flex;
            align-items: center;
            gap: 6px;
            margin-top: 3px;
            font-family: var(--font-mono);
            font-size: 9.5px;
            color: var(--emerald-neon);
            letter-spacing: 0.6px;
        }

        .live-dot {
            width: 6px;
            height: 6px;
            border-radius: 50%;
            background: var(--emerald-neon);
            box-shadow: 0 0 8px var(--emerald-neon);
            animation: statusPulse 2.4s infinite ease-in-out;
        }

        @keyframes statusPulse {
            0%, 100% { opacity: 1; transform: scale(1); }
            50% { opacity: 0.45; transform: scale(1.3); }
        }

        .search-wrap {
            padding: 9px 12px 7px;
            border-bottom: 1px solid var(--border-hairline);
        }

        .search-field {
            position: relative;
            display: flex;
            align-items: center;
        }

        .search-field input {
            width: 100%;
            background: rgba(255, 255, 255, 0.035);
            border: 1px solid rgba(255, 255, 255, 0.08);
            border-radius: 7px;
            padding: 6px 10px 6px 28px;
            font-size: 11.5px;
            color: #fff;
            font-family: var(--font-body);
            outline: none;
            transition: border-color 0.2s, box-shadow 0.2s, background 0.2s;
        }

        .search-field input::placeholder { color: var(--text-muted); }

        .search-field input:focus {
            border-color: var(--emerald-neon);
            background: rgba(0, 255, 157, 0.04);
            box-shadow: 0 0 0 3px rgba(0, 255, 157, 0.09);
        }

        .search-field svg {
            position: absolute;
            left: 9px;
            width: 13px;
            height: 13px;
            color: var(--text-muted);
            pointer-events: none;
        }

        /* Compact Sidebar List */
        .sidebar-scroll {
            flex: 1;
            overflow-y: auto;
            padding: 6px 10px 16px;
            display: flex;
            flex-direction: column;
            gap: 2px;
        }

        .sidebar-period-hint {
            display: flex;
            align-items: center;
            justify-content: space-between;
            padding: 4px 8px 6px;
            font-family: var(--font-mono);
            font-size: 9.5px;
            color: var(--text-muted);
            text-transform: uppercase;
            letter-spacing: 0.5px;
        }

        .sidebar-period-hint strong {
            color: var(--cyan-bright);
            font-weight: 600;
        }

        .system-group {
            margin-top: 6px;
        }

        .system-group-header {
            display: flex;
            align-items: center;
            gap: 6px;
            padding: 3px 6px 2px;
            font-family: var(--font-mono);
            font-size: 9px;
            font-weight: 700;
            text-transform: uppercase;
            letter-spacing: 0.85px;
            color: var(--text-muted);
        }

        .group-accent-bar {
            width: 3px;
            height: 9px;
            border-radius: 2px;
            background: var(--emerald-mid);
            flex-shrink: 0;
        }

        .group-accent-bar.dda {
            background: var(--cyan-bright);
            box-shadow: 0 0 8px rgba(56, 189, 248, 0.65);
        }

        .nav-item {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 8px;
            padding: 5px 8px;
            border-radius: 6px;
            cursor: pointer;
            font-size: 11.5px;
            line-height: 1.25;
            color: var(--text-secondary);
            border: 1px solid transparent;
            transition: background 0.18s ease, color 0.18s ease, border-color 0.18s ease, transform 0.18s ease;
            user-select: none;
            position: relative;
        }

        .nav-item:hover {
            color: #fff;
            background: rgba(255, 255, 255, 0.045);
            transform: translateX(2px);
        }

        .nav-item.active {
            color: #ffffff;
            font-weight: 600;
            background: linear-gradient(90deg, rgba(3, 145, 71, 0.34) 0%, rgba(6, 182, 212, 0.14) 100%);
            border-color: rgba(0, 255, 157, 0.45);
            box-shadow: 0 0 16px rgba(0, 255, 157, 0.14), inset 2px 0 0 var(--emerald-neon);
        }

        .nav-item.zero-count {
            opacity: 0.48;
        }

        .nav-item.zero-count:hover,
        .nav-item.zero-count.active {
            opacity: 1;
        }

        .nav-item-label {
            display: flex;
            align-items: center;
            gap: 7px;
            min-width: 0;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .nav-marker {
            width: 5px;
            height: 5px;
            border-radius: 50%;
            background: rgba(148, 163, 184, 0.35);
            flex-shrink: 0;
            transition: background 0.2s, box-shadow 0.2s;
        }

        .nav-item.active .nav-marker {
            background: var(--emerald-neon);
            box-shadow: 0 0 8px var(--emerald-neon);
        }

        .nav-badge {
            font-family: var(--font-mono);
            font-size: 10px;
            font-weight: 600;
            padding: 1px 6px;
            border-radius: 4px;
            background: rgba(255, 255, 255, 0.045);
            color: var(--text-secondary);
            border: 1px solid rgba(255, 255, 255, 0.05);
            flex-shrink: 0;
            transition: all 0.25s ease;
        }

        .nav-item.active .nav-badge {
            background: rgba(0, 255, 157, 0.16);
            color: var(--emerald-neon);
            border-color: rgba(0, 255, 157, 0.45);
        }

        .nav-badge.badge-updated {
            animation: badgePulse 0.45s ease-out;
        }

        @keyframes badgePulse {
            0% { transform: scale(1.18); background: rgba(6, 182, 212, 0.38); color: #fff; }
            100% { transform: scale(1); }
        }

        .nav-item.general-item {
            margin-bottom: 4px;
            padding: 7px 9px;
            background: rgba(255, 255, 255, 0.03);
            border: 1px solid var(--border-hairline);
            font-weight: 600;
        }

        /* =====================================================================
           MAIN WORKSPACE & KINETIC TRANSITION BEAM
        ===================================================================== */
        main.workspace {
            flex: 1;
            min-width: 0;
            display: flex;
            flex-direction: column;
            position: relative;
        }

        /* Cybernetic Scan Beam triggered on disease/tab switch */
        .transition-beam {
            position: fixed;
            top: 0;
            left: 292px;
            right: 0;
            height: 2px;
            background: linear-gradient(90deg, transparent, var(--emerald-neon), var(--cyan-bright), transparent);
            box-shadow: 0 0 18px var(--emerald-neon), 0 0 30px var(--cyan-luminous);
            transform: translateX(-100%);
            opacity: 0;
            pointer-events: none;
            z-index: 120;
        }

        .transition-beam.sweep {
            animation: beamSweep 0.6s cubic-bezier(0.22, 1, 0.36, 1);
        }

        @keyframes beamSweep {
            0% { transform: translateX(-100%); opacity: 0.95; }
            70% { opacity: 1; }
            100% { transform: translateX(100%); opacity: 0; }
        }

        /* TOP HEADER */
        header.top-hud {
            padding: 14px 26px 12px;
            background: rgba(7, 13, 23, 0.9);
            border-bottom: 1px solid var(--border-hairline);
            backdrop-filter: blur(20px);
            position: sticky;
            top: 0;
            z-index: 50;
            display: flex;
            flex-direction: column;
            gap: 11px;
        }

        .hud-top-row {
            display: flex;
            align-items: center;
            justify-content: space-between;
            flex-wrap: wrap;
            gap: 12px;
        }

        .title-block {
            display: flex;
            flex-direction: column;
            gap: 2px;
        }

        .title-line {
            display: flex;
            align-items: center;
            gap: 10px;
            flex-wrap: wrap;
        }

        .title-line h2 {
            font-family: var(--font-display);
            font-size: 19px;
            font-weight: 700;
            color: #fff;
            letter-spacing: -0.3px;
        }

        .system-pill {
            font-family: var(--font-mono);
            font-size: 9.5px;
            font-weight: 600;
            text-transform: uppercase;
            letter-spacing: 0.6px;
            padding: 3px 9px;
            border-radius: 99px;
            background: linear-gradient(90deg, rgba(3, 145, 71, 0.28), rgba(6, 182, 212, 0.22));
            border: 1px solid rgba(0, 255, 157, 0.42);
            color: var(--emerald-neon);
        }

        .live-sheet-pill {
            font-family: var(--font-mono);
            font-size: 9.5px;
            font-weight: 600;
            padding: 3px 9px;
            border-radius: 99px;
            background: rgba(6, 182, 212, 0.14);
            border: 1px solid rgba(56, 189, 248, 0.45);
            color: var(--cyan-bright);
            display: none;
            align-items: center;
            gap: 5px;
        }

        .live-sheet-pill.visible { display: inline-flex; }

        .subtitle-line {
            font-size: 11.5px;
            color: var(--text-secondary);
        }

        .hud-actions {
            display: flex;
            align-items: center;
            gap: 8px;
        }

        .btn-exec {
            background: rgba(255, 255, 255, 0.04);
            border: 1px solid var(--border-hairline);
            border-radius: 7px;
            color: var(--text-secondary);
            padding: 6px 11px;
            font-size: 11.5px;
            font-weight: 600;
            font-family: var(--font-body);
            display: inline-flex;
            align-items: center;
            gap: 6px;
            cursor: pointer;
            transition: all 0.2s ease;
        }

        .btn-exec svg { width: 13px; height: 13px; }

        .btn-exec:hover {
            color: #fff;
            border-color: var(--emerald-neon);
            background: rgba(0, 255, 157, 0.08);
            box-shadow: 0 0 14px rgba(0, 255, 157, 0.14);
        }

        /* ASCENDING TEMPORAL SELECTOR BAR */
        .temporal-bar {
            display: flex;
            align-items: center;
            gap: 5px;
            overflow-x: auto;
            padding-bottom: 2px;
        }

        .temporal-label {
            font-family: var(--font-mono);
            font-size: 10px;
            font-weight: 700;
            color: var(--text-muted);
            text-transform: uppercase;
            letter-spacing: 0.7px;
            margin-right: 4px;
            white-space: nowrap;
        }

        .history-select {
            padding: 4px 10px;
            border-radius: 6px;
            font-size: 11px;
            font-weight: 600;
            font-family: var(--font-mono);
            background: rgba(255, 255, 255, 0.04);
            border: 1px solid var(--border-hairline);
            color: var(--text-secondary);
            outline: none;
            cursor: pointer;
            transition: all 0.2s;
        }

        .history-select option {
            background: #0a121f;
            color: #f1f5f9;
        }

        .history-select:hover, .history-select:focus, .history-select.active-hist {
            border-color: var(--emerald-neon);
            color: var(--emerald-neon);
            background: rgba(3, 145, 71, 0.18);
        }

        .year-pill {
            padding: 4px 10px;
            border-radius: 6px;
            font-size: 11px;
            font-weight: 600;
            font-family: var(--font-mono);
            background: rgba(255, 255, 255, 0.03);
            border: 1px solid var(--border-hairline);
            color: var(--text-secondary);
            cursor: pointer;
            white-space: nowrap;
            transition: all 0.2s cubic-bezier(0.22, 1, 0.36, 1);
            user-select: none;
        }

        .year-pill:hover {
            color: #fff;
            background: rgba(255, 255, 255, 0.08);
            border-color: rgba(255, 255, 255, 0.2);
        }

        .year-pill.active {
            background: linear-gradient(135deg, var(--emerald-core) 0%, var(--emerald-mid) 100%);
            border-color: var(--emerald-neon);
            color: #fff;
            box-shadow: 0 0 14px rgba(0, 255, 157, 0.34);
        }

        .year-pill.consolidado {
            border-color: rgba(6, 182, 212, 0.35);
            color: var(--cyan-bright);
            background: rgba(6, 182, 212, 0.08);
            margin-left: 4px;
        }

        .year-pill.consolidado.active {
            background: linear-gradient(135deg, var(--emerald-core) 0%, var(--cyan-luminous) 100%);
            border-color: var(--emerald-neon);
            color: #fff;
            font-weight: 700;
            box-shadow: 0 0 18px rgba(0, 255, 157, 0.38), 0 0 24px rgba(6, 182, 212, 0.25);
        }

        /* ANALYTICAL TABS BAR */
        nav.analytics-tabs {
            padding: 0 26px;
            background: rgba(6, 11, 20, 0.85);
            border-bottom: 1px solid var(--border-hairline);
            display: flex;
            align-items: center;
            gap: 6px;
            overflow-x: auto;
        }

        .tab-btn {
            position: relative;
            padding: 11px 14px;
            font-size: 12px;
            font-weight: 600;
            color: var(--text-muted);
            cursor: pointer;
            white-space: nowrap;
            transition: color 0.2s ease;
            user-select: none;
            display: flex;
            align-items: center;
            gap: 7px;
        }

        .tab-code {
            font-family: var(--font-mono);
            font-size: 9.5px;
            color: var(--text-muted);
            opacity: 0.7;
        }

        .tab-btn:hover { color: var(--text-primary); }

        .tab-btn.active {
            color: #fff;
        }

        .tab-btn.active .tab-code {
            color: var(--emerald-neon);
            opacity: 1;
        }

        .tab-btn::after {
            content: '';
            position: absolute;
            bottom: 0;
            left: 10px;
            right: 10px;
            height: 2px;
            border-radius: 2px 2px 0 0;
            background: linear-gradient(90deg, var(--emerald-neon), var(--cyan-bright));
            box-shadow: 0 0 12px var(--emerald-neon);
            transform: scaleX(0);
            transition: transform 0.28s cubic-bezier(0.22, 1, 0.36, 1);
        }

        .tab-btn.active::after { transform: scaleX(1); }

        .tab-btn.locked-tab {
            opacity: 0.42;
        }

        /* =====================================================================
           DASHBOARD BODY & KINETIC ANIMATIONS
        ===================================================================== */
        .dashboard-body {
            padding: 20px 26px 40px;
            display: flex;
            flex-direction: column;
            gap: 18px;
        }

        /* Kinetic Panel Reveal Animation */
        .kinetic-enter {
            animation: kineticReveal 0.48s cubic-bezier(0.22, 1, 0.36, 1) both;
        }

        @keyframes kineticReveal {
            0% {
                opacity: 0;
                transform: translateY(14px) scale(0.992);
                filter: blur(4px);
            }
            100% {
                opacity: 1;
                transform: translateY(0) scale(1);
                filter: blur(0);
            }
        }

        /* MULTI-CHOICE CLASSIFICATION FILTER HUD BAR */
        .classif-hud-bar {
            background: linear-gradient(155deg, rgba(11, 20, 34, 0.92) 0%, rgba(7, 13, 23, 0.95) 100%);
            border: 1px solid var(--border-hairline);
            border-radius: var(--radius-lg);
            padding: 12px 16px;
            display: flex;
            align-items: center;
            justify-content: space-between;
            flex-wrap: wrap;
            gap: 12px;
            box-shadow: var(--shadow-card);
        }

        .classif-left {
            display: flex;
            align-items: center;
            flex-wrap: wrap;
            gap: 10px;
        }

        .classif-title-block {
            display: flex;
            flex-direction: column;
            gap: 2px;
            margin-right: 6px;
        }

        .classif-title-main {
            font-family: var(--font-mono);
            font-size: 10px;
            font-weight: 700;
            text-transform: uppercase;
            letter-spacing: 0.75px;
            color: var(--text-primary);
            display: flex;
            align-items: center;
            gap: 7px;
        }

        .classif-title-sub {
            font-size: 10.5px;
            color: var(--text-muted);
        }

        .arbo-group-box {
            display: inline-flex;
            align-items: center;
            flex-wrap: wrap;
            gap: 6px;
            padding: 5px 8px;
            border-radius: 9px;
            background: rgba(56, 189, 248, 0.055);
            border: 1px solid rgba(56, 189, 248, 0.25);
        }

        .arbo-group-box.desc-box {
            background: rgba(16, 185, 129, 0.055);
            border-color: rgba(16, 185, 129, 0.25);
        }

        .arbo-group-btn {
            font-family: var(--font-mono);
            font-size: 10px;
            font-weight: 700;
            text-transform: uppercase;
            letter-spacing: 0.4px;
            padding: 4px 9px;
            border-radius: 6px;
            background: rgba(56, 189, 248, 0.12);
            border: 1px solid rgba(56, 189, 248, 0.35);
            color: var(--cyan-bright);
            cursor: pointer;
            transition: all 0.18s ease;
        }

        .arbo-group-btn:hover {
            background: rgba(56, 189, 248, 0.24);
            color: #fff;
        }

        .arbo-group-btn.active-prov {
            background: rgba(56, 189, 248, 0.25);
            border-color: #38bdf8;
            color: #fff;
            box-shadow: 0 0 12px rgba(56, 189, 248, 0.22);
        }

        .cls-check-pill {
            display: inline-flex;
            align-items: center;
            gap: 7px;
            padding: 5px 11px;
            border-radius: 7px;
            font-size: 11.5px;
            font-weight: 600;
            font-family: var(--font-body);
            background: rgba(255, 255, 255, 0.03);
            border: 1px solid rgba(255, 255, 255, 0.09);
            color: var(--text-muted);
            cursor: pointer;
            user-select: none;
            transition: all 0.18s ease;
        }

        .cls-check-pill:hover {
            color: #fff;
            background: rgba(255, 255, 255, 0.07);
        }

        .cls-box {
            width: 14px;
            height: 14px;
            border-radius: 4px;
            border: 1.5px solid rgba(148, 163, 184, 0.45);
            display: inline-flex;
            align-items: center;
            justify-content: center;
            transition: all 0.18s ease;
            flex-shrink: 0;
        }

        .cls-box svg {
            width: 10px;
            height: 10px;
            opacity: 0;
            transform: scale(0.7);
            transition: all 0.15s ease;
        }

        .cls-dot {
            width: 8px;
            height: 8px;
            border-radius: 50%;
            flex-shrink: 0;
        }

        .cls-count {
            font-family: var(--font-mono);
            font-size: 10.5px;
            font-weight: 700;
            padding: 1px 6px;
            border-radius: 4px;
            background: rgba(255, 255, 255, 0.06);
        }

        .cls-check-pill.checked { color: #fff; }
        .cls-check-pill.checked .cls-box svg { opacity: 1; transform: scale(1); }

        .cls-check-pill[data-cls="confirmado"].checked {
            background: rgba(239, 68, 68, 0.16);
            border-color: rgba(239, 68, 68, 0.6);
            box-shadow: 0 0 12px rgba(239, 68, 68, 0.16);
        }
        .cls-check-pill[data-cls="confirmado"].checked .cls-box {
            background: #ef4444; border-color: #ef4444; color: #fff;
        }
        .cls-check-pill[data-cls="confirmado"].checked .cls-count { color: #fca5a5; }

        .cls-check-pill[data-cls="descartado"].checked {
            background: rgba(16, 185, 129, 0.16);
            border-color: rgba(16, 185, 129, 0.6);
            box-shadow: 0 0 12px rgba(16, 185, 129, 0.16);
        }
        .cls-check-pill[data-cls="descartado"].checked .cls-box {
            background: #10b981; border-color: #10b981; color: #03060b;
        }
        .cls-check-pill[data-cls="descartado"].checked .cls-count { color: #6ee7b7; }

        .cls-check-pill[data-cls="sem_resultado"].checked {
            background: rgba(245, 158, 11, 0.16);
            border-color: rgba(245, 158, 11, 0.6);
            box-shadow: 0 0 12px rgba(245, 158, 11, 0.16);
        }
        .cls-check-pill[data-cls="sem_resultado"].checked .cls-box {
            background: #f59e0b; border-color: #f59e0b; color: #03060b;
        }
        .cls-check-pill[data-cls="sem_resultado"].checked .cls-count { color: #fcd34d; }

        .cls-preset-btn {
            font-family: var(--font-mono);
            font-size: 10px;
            font-weight: 600;
            padding: 5px 10px;
            border-radius: 6px;
            background: rgba(255, 255, 255, 0.04);
            border: 1px solid var(--border-hairline);
            color: var(--text-secondary);
            cursor: pointer;
            transition: all 0.18s;
        }
        .cls-preset-btn:hover { color: #fff; border-color: rgba(255,255,255,0.28); }
        .cls-preset-btn.active {
            background: rgba(255, 255, 255, 0.1);
            border-color: rgba(0, 255, 157, 0.45);
            color: #fff;
        }

        .pyramid-stack-track {
            height: 16px;
            background: rgba(255, 255, 255, 0.04);
            border-radius: 4px;
            overflow: hidden;
            display: flex;
        }

        /* KPI ROW (Inspired by Reference Glowing Accent Cards) */
        .kpi-grid {
            display: grid;
            grid-template-columns: repeat(4, minmax(0, 1fr));
            gap: 14px;
        }

        @media (max-width: 1180px) { .kpi-grid { grid-template-columns: repeat(2, 1fr); } }
        @media (max-width: 640px) { .kpi-grid { grid-template-columns: 1fr; } }

        .kpi-card {
            background: linear-gradient(155deg, rgba(14, 24, 39, 0.9) 0%, rgba(8, 14, 24, 0.92) 100%);
            border: 1px solid var(--border-hairline);
            border-radius: var(--radius-lg);
            padding: 16px 18px;
            position: relative;
            overflow: hidden;
            box-shadow: var(--shadow-card);
            transition: border-color 0.25s, transform 0.25s, box-shadow 0.25s;
        }

        .kpi-card:hover {
            border-color: var(--border-bright);
            transform: translateY(-2px);
            box-shadow: var(--shadow-card), var(--glow-emerald);
        }

        .kpi-card::before {
            content: '';
            position: absolute;
            top: 0; left: 16px; right: 16px;
            height: 1px;
            background: linear-gradient(90deg, transparent, rgba(0, 255, 157, 0.5), rgba(56, 189, 248, 0.4), transparent);
        }

        .kpi-label {
            font-family: var(--font-mono);
            font-size: 10px;
            font-weight: 600;
            text-transform: uppercase;
            letter-spacing: 0.75px;
            color: var(--text-muted);
            margin-bottom: 8px;
            display: flex;
            align-items: center;
            justify-content: space-between;
        }

        .kpi-value {
            font-family: var(--font-display);
            font-size: 27px;
            font-weight: 800;
            color: #ffffff;
            letter-spacing: -0.6px;
            line-height: 1.1;
            margin-bottom: 10px;
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
        }

        .kpi-value.compact-val { font-size: 21px; }

        /* Glowing Pill Accent Footer inside KPI (Signature Reference Style) */
        .kpi-pill-bar {
            display: inline-flex;
            align-items: center;
            gap: 6px;
            padding: 3px 10px;
            border-radius: 99px;
            font-family: var(--font-mono);
            font-size: 10.5px;
            font-weight: 600;
            background: linear-gradient(90deg, rgba(3, 145, 71, 0.28), rgba(0, 255, 157, 0.12));
            border: 1px solid rgba(0, 255, 157, 0.3);
            color: var(--emerald-neon);
            max-width: 100%;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .kpi-pill-bar.cyan {
            background: linear-gradient(90deg, rgba(6, 182, 212, 0.24), rgba(56, 189, 248, 0.1));
            border-color: rgba(56, 189, 248, 0.35);
            color: var(--cyan-bright);
        }

        /* ANALYTICAL GRID & HUD CARDS */
        .grid-main {
            display: grid;
            grid-template-columns: 1.75fr 1fr;
            gap: 16px;
        }

        .grid-equal {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 16px;
        }

        @media (max-width: 1120px) {
            .grid-main, .grid-equal { grid-template-columns: 1fr; }
        }

        .hud-card {
            background: linear-gradient(160deg, rgba(12, 21, 35, 0.88) 0%, rgba(7, 13, 23, 0.92) 100%);
            border: 1px solid var(--border-hairline);
            border-radius: var(--radius-lg);
            padding: 18px 20px;
            box-shadow: var(--shadow-card);
            display: flex;
            flex-direction: column;
            gap: 14px;
            position: relative;
            overflow: hidden;
            transition: border-color 0.25s ease;
        }

        .hud-card:hover {
            border-color: rgba(0, 255, 157, 0.22);
        }

        .hud-card-header {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 10px;
            padding-bottom: 10px;
            border-bottom: 1px solid var(--border-hairline);
        }

        .hud-card-title {
            display: flex;
            align-items: center;
            gap: 9px;
            font-family: var(--font-display);
            font-size: 14.5px;
            font-weight: 700;
            color: #fff;
            letter-spacing: -0.2px;
        }

        .title-accent-line {
            width: 3px;
            height: 15px;
            border-radius: 3px;
            background: linear-gradient(180deg, var(--emerald-neon), var(--cyan-luminous));
            box-shadow: 0 0 10px rgba(0, 255, 157, 0.55);
            flex-shrink: 0;
        }

        .hud-tag {
            font-family: var(--font-mono);
            font-size: 10px;
            font-weight: 600;
            padding: 3px 8px;
            border-radius: 5px;
            background: rgba(255, 255, 255, 0.04);
            border: 1px solid var(--border-hairline);
            color: var(--text-secondary);
            white-space: nowrap;
        }

        .hud-card-controls {
            display: flex;
            align-items: center;
            gap: 8px;
            flex-shrink: 0;
        }

        .btn-chart-dl {
            display: inline-flex;
            align-items: center;
            gap: 5px;
            padding: 4px 9px;
            border-radius: 6px;
            border: 1px solid rgba(56, 189, 248, 0.28);
            background: rgba(6, 182, 212, 0.08);
            color: var(--cyan-bright);
            font-family: var(--font-mono);
            font-size: 10px;
            font-weight: 600;
            cursor: pointer;
            white-space: nowrap;
            transition: background 0.18s ease, border-color 0.18s ease, color 0.18s ease, transform 0.18s ease;
        }
        .btn-chart-dl:hover {
            background: rgba(0, 255, 157, 0.14);
            border-color: var(--emerald-neon);
            color: var(--emerald-neon);
            transform: translateY(-1px);
        }
        .btn-chart-dl svg {
            width: 12px;
            height: 12px;
        }
        @media print {
            .btn-chart-dl { display: none !important; }
        }

        .chart-box {
            position: relative;
            flex: 1;
            min-height: 310px;
            width: 100%;
        }

        .chart-box.tall { min-height: 350px; }

        /* =====================================================================
           FIXED SCROLLABLE TABLES (ZERO BLEED / ZERO HEADER OVERLAP!)
        ===================================================================== */
        .table-wrap {
            position: relative;
            max-height: 350px;
            overflow-y: auto;
            overflow-x: auto;
            border-radius: var(--radius-md);
            border: 1px solid var(--border-hairline);
            background-color: #080f1b;
            isolation: isolate;
        }

        table.hud-table {
            width: 100%;
            border-collapse: separate;
            border-spacing: 0;
            font-size: 12px;
            text-align: left;
        }

        table.hud-table thead {
            position: sticky;
            top: 0;
            z-index: 30;
        }

        table.hud-table thead th {
            position: sticky;
            top: 0;
            z-index: 30;
            background-color: #0e192a; /* 100% OPAQUE SOLID HEADER */
            color: var(--text-secondary);
            font-family: var(--font-mono);
            font-size: 10px;
            font-weight: 700;
            text-transform: uppercase;
            letter-spacing: 0.6px;
            padding: 10px 13px;
            border-bottom: 1px solid rgba(0, 255, 157, 0.25);
            box-shadow: 0 2px 10px rgba(0, 0, 0, 0.55);
        }

        table.hud-table tbody td {
            padding: 9px 13px;
            border-bottom: 1px solid rgba(255, 255, 255, 0.035);
            color: var(--text-secondary);
            background-color: transparent;
        }

        table.hud-table tbody tr:hover td {
            background-color: rgba(0, 255, 157, 0.055);
            color: #fff;
        }

        .rank-col {
            font-family: var(--font-mono);
            font-weight: 700;
            color: var(--emerald-neon);
            width: 38px;
        }

        .progress-track {
            height: 6px;
            background: rgba(255, 255, 255, 0.06);
            border-radius: 99px;
            overflow: hidden;
            min-width: 70px;
        }

        .progress-fill {
            height: 100%;
            border-radius: 99px;
            background: linear-gradient(90deg, var(--emerald-core), var(--emerald-neon));
            box-shadow: 0 0 8px rgba(0, 255, 157, 0.45);
        }

        .progress-fill.cyan {
            background: linear-gradient(90deg, #0284c7, var(--cyan-bright));
            box-shadow: 0 0 8px rgba(56, 189, 248, 0.45);
        }

        /* PYRAMID BARS */
        .pyramid-list {
            display: flex;
            flex-direction: column;
            gap: 8px;
            max-height: 350px;
            overflow-y: auto;
            padding-right: 4px;
        }

        .pyramid-row {
            display: grid;
            grid-template-columns: 112px 1fr 64px;
            align-items: center;
            gap: 10px;
            font-size: 11.5px;
        }

        .pyramid-lbl {
            text-align: right;
            font-family: var(--font-mono);
            font-size: 10.5px;
            color: var(--text-secondary);
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
        }

        .pyramid-track {
            height: 16px;
            background: rgba(255, 255, 255, 0.04);
            border-radius: 4px;
            overflow: hidden;
        }

        .pyramid-bar {
            height: 100%;
            border-radius: 4px;
            background: linear-gradient(90deg, var(--emerald-core), var(--cyan-bright));
            box-shadow: 0 0 10px rgba(0, 255, 157, 0.25);
            transition: width 0.65s cubic-bezier(0.22, 1, 0.36, 1);
        }

        .pyramid-val {
            font-family: var(--font-mono);
            font-size: 11px;
            font-weight: 700;
            color: #fff;
            text-align: right;
        }

        /* NOTICE / INFO STATE BANNER */
        .state-banner {
            background: linear-gradient(145deg, rgba(11, 22, 36, 0.92), rgba(6, 15, 24, 0.95));
            border: 1px solid rgba(0, 255, 157, 0.28);
            border-radius: var(--radius-lg);
            padding: 34px 28px;
            text-align: center;
            display: flex;
            flex-direction: column;
            align-items: center;
            gap: 12px;
            box-shadow: var(--shadow-card), var(--glow-emerald);
        }

        .state-code {
            font-family: var(--font-mono);
            font-size: 10px;
            font-weight: 700;
            letter-spacing: 1.2px;
            text-transform: uppercase;
            color: var(--emerald-neon);
            padding: 4px 12px;
            border-radius: 99px;
            border: 1px solid rgba(0, 255, 157, 0.38);
            background: rgba(0, 255, 157, 0.08);
        }

        .state-banner h3 {
            font-family: var(--font-display);
            font-size: 17px;
            font-weight: 700;
            color: #fff;
        }

        .state-banner p {
            max-width: 580px;
            font-size: 12.5px;
            line-height: 1.55;
            color: var(--text-secondary);
        }

        .btn-primary-glow {
            margin-top: 4px;
            padding: 8px 18px;
            border-radius: 8px;
            border: 1px solid var(--emerald-neon);
            background: linear-gradient(135deg, var(--emerald-core), var(--cyan-luminous));
            color: #fff;
            font-family: var(--font-body);
            font-size: 12px;
            font-weight: 700;
            cursor: pointer;
            box-shadow: 0 0 18px rgba(0, 255, 157, 0.35);
            transition: transform 0.2s, box-shadow 0.2s;
        }

        .btn-primary-glow:hover {
            transform: translateY(-1px);
            box-shadow: 0 0 26px rgba(0, 255, 157, 0.55);
        }

        /* EXTRA SIVEP-DDA CLINICAL CARDS */
        .dda-clinical-strip {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(140px, 1fr));
            gap: 10px;
            margin-top: 8px;
        }

        .dda-mini-card {
            background: rgba(255, 255, 255, 0.03);
            border: 1px solid var(--border-hairline);
            border-radius: 9px;
            padding: 12px 14px;
            text-align: left;
        }

        .dda-mini-card .lbl {
            font-family: var(--font-mono);
            font-size: 10px;
            color: var(--text-muted);
            text-transform: uppercase;
        }

        .dda-mini-card .val {
            font-family: var(--font-display);
            font-size: 22px;
            font-weight: 800;
            color: var(--cyan-bright);
            margin-top: 3px;
        }

        .hud-select {
            background: rgba(8, 15, 27, 0.92);
            color: #f1f5f9;
            border: 1px solid rgba(56, 189, 248, 0.35);
            border-radius: 7px;
            padding: 6px 12px;
            font-family: var(--font-sans);
            font-size: 12px;
            font-weight: 600;
            outline: none;
            cursor: pointer;
            min-width: 210px;
            max-width: 320px;
            transition: border-color 0.2s, box-shadow 0.2s;
        }
        .hud-select:hover, .hud-select:focus {
            border-color: var(--emerald-neon);
            box-shadow: 0 0 0 2px rgba(0, 255, 157, 0.16);
        }
        .hud-table tbody tr.row-clickable {
            cursor: pointer;
            transition: background 0.16s ease;
        }
        .hud-table tbody tr.row-selected {
            background: rgba(0, 255, 157, 0.1) !important;
            box-shadow: inset 3px 0 0 var(--emerald-neon);
        }

        /* FOOTER */
        footer.hud-footer {
            margin-top: auto;
            padding: 12px 26px;
            border-top: 1px solid var(--border-hairline);
            background: rgba(6, 11, 20, 0.85);
            font-size: 11px;
            color: var(--text-muted);
            display: flex;
            align-items: center;
            justify-content: space-between;
            flex-wrap: wrap;
            gap: 10px;
        }

        footer.hud-footer a {
            color: var(--emerald-neon);
            text-decoration: none;
        }
        footer.hud-footer a:hover { text-decoration: underline; }

        .footer-status {
            font-family: var(--font-mono);
            font-size: 10px;
            color: var(--cyan-bright);
            letter-spacing: 0.4px;
        }

        @media (max-width: 860px) {
            body { flex-direction: column; }
            body::after { left: 0; }
            .transition-beam { left: 0; }
            aside.sidebar { width: 100%; height: auto; position: static; }
            .sidebar-scroll { max-height: 240px; }
            header.top-hud, nav.analytics-tabs, .dashboard-body, footer.hud-footer { padding-left: 16px; padding-right: 16px; }
        }
    </style>
</head>
<body>

    <!-- KINETIC SCAN BEAM -->
    <div class="transition-beam" id="transitionBeam"></div>

    <!-- SIDEBAR -->
    <aside class="sidebar">
        <div class="brand-header">
            <div class="brand-emblem">
                <span class="brand-emblem-mark">VE</span>
            </div>
            <div class="brand-info">
                <h1>Vigilância Itatiaia</h1>
                <div class="brand-meta">
                    <span class="live-dot"></span>
                    <span>SES-RJ · IBGE 330225</span>
                </div>
            </div>
        </div>

        <div class="search-wrap">
            <div class="search-field">
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3"/></svg>
                <input type="text" id="sidebarSearch" placeholder="Filtrar agravo ou sistema...">
            </div>
        </div>

        <div class="sidebar-period-hint">
            <span>Contagem exibida</span>
            <strong id="sidebarPeriodLabel">2016–2027</strong>
        </div>

        <div class="sidebar-scroll" id="sidebarList"></div>
    </aside>

    <!-- MAIN WORKSPACE -->
    <main class="workspace">
        <header class="top-hud">
            <div class="hud-top-row">
                <div class="title-block">
                    <div class="title-line">
                        <h2 id="activeDiseaseName">Todos os Agravos (Geral)</h2>
                        <span class="system-pill" id="activeSystemTag">Consolidado Municipal</span>
                        <span class="live-sheet-pill" id="liveSheetPill">
                            <span class="live-dot" style="background: var(--cyan-bright); box-shadow: 0 0 8px var(--cyan-bright);"></span>
                            <span id="liveSheetText">SIVEP-DDA · Sincronizado</span>
                        </span>
                    </div>
                    <div class="subtitle-line" id="activeSubtitle">
                        Secretaria Municipal de Saúde de Itatiaia · Dados oficiais SES-RJ (TabNet, SIVEP-Gripe, e-SUS Notifica, SINAN) e SIVEP-DDA
                    </div>
                </div>

                <div class="hud-actions">
                    <button class="btn-exec" onclick="syncAllLiveSheets(true)" title="Atualizar dados ao vivo da planilha SIVEP-DDA">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12a9 9 0 0 0-9-9 9.75 9.75 0 0 0-6.74 2.74L3 8"/><path d="M3 3v5h5"/><path d="M3 12a9 9 0 0 0 9 9 9.75 9.75 0 0 0 6.74-2.74L21 16"/><path d="M16 16h5v5"/></svg>
                        <span>Atualizar SIVEP-DDA</span>
                    </button>
                    <button class="btn-exec" onclick="exportDataCSV()">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" x2="12" y1="15" y2="3"/></svg>
                        <span>Exportar CSV</span>
                    </button>
                    <button class="btn-exec" onclick="downloadVisibleCharts()" title="Baixar todos os gráficos visíveis desta aba em PNG">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect width="18" height="18" x="3" y="3" rx="2" ry="2"/><circle cx="9" cy="9" r="2"/><path d="m21 15-3.086-3.086a2 2 0 0 0-2.828 0L6 21"/></svg>
                        <span>Baixar Gráficos</span>
                    </button>
                    <button class="btn-exec" onclick="window.print()">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="6 9 6 2 18 2 18 9"/><path d="M6 18H4a2 2 0 0 1-2-2v-5a2 2 0 0 1 2-2h16a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2h-2"/><rect width="12" height="8" x="6" y="14"/></svg>
                        <span>Imprimir</span>
                    </button>
                </div>
            </div>

            <!-- ASCENDING CHRONOLOGICAL PERIOD SELECTOR (SMALLEST YEAR FIRST) -->
            <div class="temporal-bar" id="temporalBar">
                <span class="temporal-label">Período</span>

                <select class="history-select" id="historySelect" onchange="if(this.value) setYear(this.value)">
                    <option value="">2000–2015</option>
                    <option value="2000">2000</option>
                    <option value="2001">2001</option>
                    <option value="2002">2002</option>
                    <option value="2003">2003</option>
                    <option value="2004">2004</option>
                    <option value="2005">2005</option>
                    <option value="2006">2006</option>
                    <option value="2007">2007</option>
                    <option value="2008">2008</option>
                    <option value="2009">2009</option>
                    <option value="2010">2010</option>
                    <option value="2011">2011</option>
                    <option value="2012">2012</option>
                    <option value="2013">2013</option>
                    <option value="2014">2014</option>
                    <option value="2015">2015</option>
                </select>

                <button class="year-pill" data-year="2016" onclick="setYear('2016')">2016</button>
                <button class="year-pill" data-year="2017" onclick="setYear('2017')">2017</button>
                <button class="year-pill" data-year="2018" onclick="setYear('2018')">2018</button>
                <button class="year-pill" data-year="2019" onclick="setYear('2019')">2019</button>
                <button class="year-pill" data-year="2020" onclick="setYear('2020')">2020</button>
                <button class="year-pill" data-year="2021" onclick="setYear('2021')">2021</button>
                <button class="year-pill" data-year="2022" onclick="setYear('2022')">2022</button>
                <button class="year-pill" data-year="2023" onclick="setYear('2023')">2023</button>
                <button class="year-pill" data-year="2024" onclick="setYear('2024')">2024</button>
                <button class="year-pill" data-year="2025" onclick="setYear('2025')">2025</button>
                <button class="year-pill" data-year="2026" onclick="setYear('2026')">2026</button>
                <button class="year-pill" data-year="2027" onclick="setYear('2027')">2027</button>

                <button class="year-pill consolidado active" data-year="Consolidado (2016-2027)" onclick="setYear('Consolidado (2016-2027)')">
                    Consolidado 2016–2027
                </button>
            </div>
        </header>

        <!-- ANALYTICAL NAVIGATION TABS -->
        <nav class="analytics-tabs">
            <div class="tab-btn active" id="tabBtnOverview" onclick="switchTab('overview')">
                <span class="tab-code">01</span>
                <span>Visão Geral</span>
            </div>
            <div class="tab-btn" id="tabBtnEpiweek" onclick="switchTab('epiweek')">
                <span class="tab-code">02</span>
                <span>Semana Epidemiológica</span>
            </div>
            <div class="tab-btn" id="tabBtnSeasonality" onclick="switchTab('seasonality')">
                <span class="tab-code">03</span>
                <span>Sazonalidade (Mês)</span>
            </div>
            <div class="tab-btn" id="tabBtnNeighborhood" onclick="switchTab('neighborhood')">
                <span class="tab-code">04</span>
                <span>Território (Bairros)</span>
            </div>
            <div class="tab-btn" id="tabBtnAge" onclick="switchTab('age')">
                <span class="tab-code">05</span>
                <span>Faixa Etária</span>
            </div>
            <div class="tab-btn" id="tabBtnSex" onclick="switchTab('sex')">
                <span class="tab-code">06</span>
                <span>Distribuição por Sexo</span>
            </div>
            <div class="tab-btn" id="tabBtnCovidClinical" onclick="switchTab('covidclinical')" style="display: none;">
                <span class="tab-code" style="color: var(--cyan-bright);">07</span>
                <span>Sintomas, Vacinas &amp; Testes</span>
            </div>
            <div class="tab-btn" id="tabBtnDengueExtras" onclick="switchTab('dengueextras')" style="display: none;">
                <span class="tab-code" style="color: var(--cyan-bright);">07</span>
                <span>Sorotipos &amp; Unidades</span>
            </div>
        </nav>

        <!-- MAIN BODY -->
        <div class="dashboard-body" id="dashboardBody">

            <!-- CLASSIFICATION MULTI-CHOICE HUD BAR (SHOWN WHEN DISEASE HAS CONFIRMED/DISCARDED SPLIT) -->
            <section class="classif-hud-bar" id="classifFilterSection" style="display: none;"></section>

            <!-- KPI METRICS ROW -->
            <section class="kpi-grid" id="kpiSection">
                <div class="kpi-card">
                    <div class="kpi-label">
                        <span>Notificações no Período</span>
                        <span style="color: var(--emerald-neon);">TOTAL</span>
                    </div>
                    <div class="kpi-value" id="kpiTotalPeriod">0</div>
                    <div class="kpi-pill-bar" id="kpiActivePeriodLabel">Consolidado 2016–2027</div>
                </div>

                <div class="kpi-card">
                    <div class="kpi-label">
                        <span>Pico Epidemiológico</span>
                        <span style="color: var(--cyan-bright);">SE / MÊS</span>
                    </div>
                    <div class="kpi-value compact-val" id="kpiPeakPeriod">--</div>
                    <div class="kpi-pill-bar cyan" id="kpiPeakSub">Aguardando seleção</div>
                </div>

                <div class="kpi-card">
                    <div class="kpi-label">
                        <span>Perfil Demográfico</span>
                        <span style="color: var(--emerald-neon);">SEXO / PLANO</span>
                    </div>
                    <div class="kpi-value compact-val" id="kpiDemographic">--</div>
                    <div class="kpi-pill-bar" id="kpiDemographicSub">Distribuição no período</div>
                </div>

                <div class="kpi-card">
                    <div class="kpi-label">
                        <span>Bairro de Maior Carga</span>
                        <span style="color: var(--cyan-bright);">TERRITÓRIO</span>
                    </div>
                    <div class="kpi-value compact-val" id="kpiTopBairro">--</div>
                    <div class="kpi-pill-bar cyan" id="kpiTopBairroSub">Área prioritária</div>
                </div>
            </section>

            <!-- TAB 1: VISÃO GERAL -->
            <div id="tabContentOverview" class="tab-pane">
                <div class="grid-main">
                    <div class="hud-card">
                        <div class="hud-card-header">
                            <div class="hud-card-title">
                                <span class="title-accent-line"></span>
                                <span>Evolução Histórica das Notificações (2000–2027)</span>
                            </div>
                            <span class="hud-tag" id="badgeMacroTimeline">SÉRIE ANUAL</span>
                        </div>
                        <div class="chart-box tall">
                            <canvas id="chartEvolution"></canvas>
                        </div>
                    </div>

                    <div class="hud-card">
                        <div class="hud-card-header">
                            <div class="hud-card-title">
                                <span class="title-accent-line"></span>
                                <span id="rankingCardTitle">Principais Agravos no Período</span>
                            </div>
                            <span class="hud-tag" id="rankingPeriodBadge">2016–2027</span>
                        </div>
                        <div class="chart-box tall">
                            <canvas id="chartRanking"></canvas>
                        </div>
                    </div>
                </div>
            </div>

            <!-- TAB 2: SEMANA EPIDEMIOLÓGICA -->
            <div id="tabContentEpiweek" class="tab-pane" style="display: none;">
                <div id="epiweekNotice"></div>
                <div id="epiweekContent" class="grid-main">
                    <div class="hud-card">
                        <div class="hud-card-header">
                            <div class="hud-card-title">
                                <span class="title-accent-line"></span>
                                <span>Curva por Semana Epidemiológica (SE 01 – SE 53)</span>
                            </div>
                            <span class="hud-tag" id="sePeakBadge">PICO SE</span>
                        </div>
                        <div class="chart-box tall">
                            <canvas id="chartEpiweek"></canvas>
                        </div>
                    </div>

                    <div class="hud-card">
                        <div class="hud-card-header">
                            <div class="hud-card-title">
                                <span class="title-accent-line"></span>
                                <span>Detalhamento Semanal</span>
                            </div>
                            <span class="hud-tag">SE 01–53</span>
                        </div>
                        <div class="table-wrap">
                            <table class="hud-table" id="tableEpiweek">
                                <thead id="theadEpiweek">
                                    <tr>
                                        <th>Semana</th>
                                        <th>Casos</th>
                                        <th>Concentração (%)</th>
                                    </tr>
                                </thead>
                                <tbody></tbody>
                            </table>
                        </div>
                    </div>
                </div>
            </div>

            <!-- TAB 3: SAZONALIDADE (MÊS) -->
            <div id="tabContentSeasonality" class="tab-pane" style="display: none;">
                <div id="seasonalityNotice"></div>
                <div id="seasonalityContent" class="grid-main">
                    <div class="hud-card">
                        <div class="hud-card-header">
                            <div class="hud-card-title">
                                <span class="title-accent-line"></span>
                                <span>Distribuição Sazonal Mensal (Janeiro a Dezembro)</span>
                            </div>
                            <span class="hud-tag">SAZONALIDADE</span>
                        </div>
                        <div class="chart-box tall">
                            <canvas id="chartSeasonality"></canvas>
                        </div>
                    </div>

                    <div class="hud-card">
                        <div class="hud-card-header">
                            <div class="hud-card-title">
                                <span class="title-accent-line"></span>
                                <span>Concentração Mensal</span>
                            </div>
                            <span class="hud-tag">12 MESES</span>
                        </div>
                        <div class="table-wrap">
                            <table class="hud-table" id="tableSeasonality">
                                <thead id="theadSeasonality">
                                    <tr>
                                        <th>Mês</th>
                                        <th>Notificações</th>
                                        <th>Participação (%)</th>
                                    </tr>
                                </thead>
                                <tbody></tbody>
                            </table>
                        </div>
                    </div>
                </div>
            </div>

            <!-- TAB 4: TERRITÓRIO (BAIRROS) -->
            <div id="tabContentNeighborhood" class="tab-pane" style="display: none;">
                <div id="neighborhoodNotice"></div>
                <div id="neighborhoodContent" class="grid-main">
                    <div class="hud-card">
                        <div class="hud-card-header">
                            <div class="hud-card-title">
                                <span class="title-accent-line"></span>
                                <span>Ranking Territorial por Bairro de Residência</span>
                            </div>
                            <span class="hud-tag">TOP 12 BAIRROS</span>
                        </div>
                        <div class="chart-box tall">
                            <canvas id="chartBairros"></canvas>
                        </div>
                    </div>

                    <div class="hud-card">
                        <div class="hud-card-header">
                            <div class="hud-card-title">
                                <span class="title-accent-line"></span>
                                <span>Distribuição por Bairro</span>
                            </div>
                            <span class="hud-tag" id="bairrosCountBadge">0 Bairros</span>
                        </div>
                        <div class="table-wrap">
                            <table class="hud-table" id="tableBairros">
                                <thead id="theadBairros">
                                    <tr>
                                        <th>#</th>
                                        <th>Bairro</th>
                                        <th>Casos</th>
                                        <th>Carga (%)</th>
                                    </tr>
                                </thead>
                                <tbody></tbody>
                            </table>
                        </div>
                    </div>

                    <div class="hud-card" id="neighborhoodMonthCard" style="grid-column: 1 / -1; display: none;">
                        <div class="hud-card-header" style="flex-wrap: wrap; gap: 10px;">
                            <div class="hud-card-title">
                                <span class="title-accent-line"></span>
                                <span>Bairro por Mês · Evolução Mensal (Janeiro a Dezembro)</span>
                            </div>
                            <div style="display: flex; align-items: center; gap: 10px; flex-wrap: wrap;">
                                <label for="neighborhoodMonthSelect" style="font-family: var(--font-mono); font-size: 10.5px; color: var(--text-muted); text-transform: uppercase;">Bairro:</label>
                                <select id="neighborhoodMonthSelect" class="hud-select" onchange="selectNeighborhood(this.value)"></select>
                                <span class="hud-tag" id="neighborhoodMonthBadge">--</span>
                            </div>
                        </div>
                        <div class="dda-clinical-strip" id="neighborhoodMonthStrip" style="display: none; margin-bottom: 12px;"></div>
                        <div class="chart-box" style="min-height: 300px;">
                            <canvas id="chartBairrosMes"></canvas>
                        </div>
                    </div>
                </div>
            </div>

            <!-- TAB 5: FAIXA ETÁRIA -->
            <div id="tabContentAge" class="tab-pane" style="display: none;">
                <div id="ageNotice"></div>
                <div id="ageContent" class="grid-main">
                    <div class="hud-card">
                        <div class="hud-card-header">
                            <div class="hud-card-title">
                                <span class="title-accent-line"></span>
                                <span>Distribuição por Faixa Etária</span>
                            </div>
                            <span class="hud-tag">ESTRUTURA ETÁRIA</span>
                        </div>
                        <div class="chart-box tall">
                            <canvas id="chartAge"></canvas>
                        </div>
                    </div>

                    <div class="hud-card">
                        <div class="hud-card-header">
                            <div class="hud-card-title">
                                <span class="title-accent-line"></span>
                                <span>Concentração por Grupo Etário</span>
                            </div>
                            <span class="hud-tag">COORTES</span>
                        </div>
                        <div class="pyramid-list" id="pyramidList"></div>
                    </div>
                </div>
            </div>

            <!-- TAB 6: DISTRIBUIÇÃO POR SEXO -->
            <div id="tabContentSex" class="tab-pane" style="display: none;">
                <div id="sexNotice"></div>
                <div id="sexContent" class="grid-equal">
                    <div class="hud-card">
                        <div class="hud-card-header">
                            <div class="hud-card-title">
                                <span class="title-accent-line"></span>
                                <span id="sexChartTitle">Proporção por Sexo Biológico</span>
                            </div>
                            <span class="hud-tag" id="sexChartTag">NOTIFICAÇÕES</span>
                        </div>
                        <div class="chart-box" style="display: flex; align-items: center; justify-content: center;">
                            <canvas id="chartSexDonut" style="max-height: 290px;"></canvas>
                        </div>
                    </div>

                    <div class="hud-card">
                        <div class="hud-card-header">
                            <div class="hud-card-title">
                                <span class="title-accent-line"></span>
                                <span id="sexTableTitle">Detalhamento por Sexo</span>
                            </div>
                            <span class="hud-tag">TOTAIS</span>
                        </div>
                        <div class="table-wrap">
                            <table class="hud-table" id="tableSex">
                                <thead id="theadSex">
                                    <tr>
                                        <th>Categoria</th>
                                        <th>Notificações</th>
                                        <th>Proporção (%)</th>
                                    </tr>
                                </thead>
                                <tbody></tbody>
                            </table>
                        </div>
                    </div>
                </div>
            </div>

            <!-- EXCLUSIVE COVID-19 CLINICAL, VACCINATION & TESTING PANEL (ONLY VISIBLE WHEN COVID-19 IS SELECTED) -->
            <div id="covidExtrasSection" class="tab-pane" style="display: none; flex-direction: column; gap: 16px;">
                <div id="covidExtrasNotice"></div>
                <div id="covidExtrasContent" style="display: flex; flex-direction: column; gap: 16px;">
                    <div style="display: flex; align-items: center; justify-content: space-between; flex-wrap: wrap; gap: 10px; padding: 10px 16px; border-radius: 10px; background: linear-gradient(90deg, rgba(6, 182, 212, 0.12), rgba(3, 145, 71, 0.1)); border: 1px solid rgba(56, 189, 248, 0.28);">
                        <div style="display: flex; align-items: center; gap: 10px;">
                            <span class="title-accent-line"></span>
                            <span style="font-family: var(--font-display); font-size: 13.5px; font-weight: 700; color: #fff; letter-spacing: 0.2px;">Monitoramento Clínico, Vacinação e Testagem · Covid-19</span>
                        </div>
                        <span class="hud-tag" style="color: var(--cyan-bright); border-color: rgba(56, 189, 248, 0.35);">E-SUS NOTIFICA LOCAL · EXCLUSIVO COVID-19</span>
                    </div>

                    <div class="grid-equal">
                        <!-- 1. Ranking de Sintomas -->
                        <div class="hud-card">
                            <div class="hud-card-header">
                                <div class="hud-card-title">
                                    <span class="title-accent-line"></span>
                                    <span>Sintomas Mais Comuns (Ranking)</span>
                                </div>
                                <span class="hud-tag" id="covidSymptomsTag">FREQUÊNCIA</span>
                            </div>
                            <div class="chart-box tall">
                                <canvas id="chartCovidSymptoms"></canvas>
                            </div>
                        </div>

                        <!-- 2. Tipos de Teste Realizados -->
                        <div class="hud-card">
                            <div class="hud-card-header">
                                <div class="hud-card-title">
                                    <span class="title-accent-line"></span>
                                    <span>Tipos de Teste Realizados</span>
                                </div>
                                <span class="hud-tag" id="covidTestsTag">TESTAGEM</span>
                            </div>
                            <div class="chart-box tall">
                                <canvas id="chartCovidTests"></canvas>
                            </div>
                        </div>
                    </div>

                    <div class="grid-equal">
                        <!-- 3. Status Vacinal (Tomaram Vacina vs Não Vacinados) -->
                        <div class="hud-card">
                            <div class="hud-card-header">
                                <div class="hud-card-title">
                                    <span class="title-accent-line"></span>
                                    <span>Cobertura Vacinal (Recebeu Vacina COVID-19)</span>
                                </div>
                                <span class="hud-tag" id="covidVacPctTag">VACINAÇÃO</span>
                            </div>
                            <div class="dda-clinical-strip" id="covidVacSummaryStrip"></div>
                            <div class="chart-box" style="min-height: 260px; display: flex; align-items: center; justify-content: center;">
                                <canvas id="chartCovidVacStatus" style="max-height: 250px;"></canvas>
                            </div>
                        </div>

                        <!-- 4. Quantitativo de Doses (1 Dose vs Mais de 1 Dose + Detalhamento) -->
                        <div class="hud-card">
                            <div class="hud-card-header">
                                <div class="hud-card-title">
                                    <span class="title-accent-line"></span>
                                    <span>Doses Aplicadas (1 Dose vs. Mais de 1 Dose)</span>
                                </div>
                                <span class="hud-tag">ESQUEMA VACINAL</span>
                            </div>
                            <div class="dda-clinical-strip" id="covidDosesSummaryStrip"></div>
                            <div class="chart-box" style="min-height: 260px;">
                                <canvas id="chartCovidDoses"></canvas>
                            </div>
                        </div>
                    </div>
                </div>
            </div>

            <!-- EXCLUSIVE DENGUE SEROTYPES (DENV-1..4) & REPORTING UNITS PANEL -->
            <div id="dengueExtrasSection" class="tab-pane" style="display: none; flex-direction: column; gap: 16px;">
                <div id="dengueExtrasNotice"></div>
                <div id="dengueExtrasContent" style="display: flex; flex-direction: column; gap: 16px;">
                    <div style="display: flex; align-items: center; justify-content: space-between; flex-wrap: wrap; gap: 10px; padding: 10px 16px; border-radius: 10px; background: linear-gradient(90deg, rgba(6, 182, 212, 0.12), rgba(3, 145, 71, 0.1)); border: 1px solid rgba(56, 189, 248, 0.28);">
                        <div style="display: flex; align-items: center; gap: 10px;">
                            <span class="title-accent-line"></span>
                            <span style="font-family: var(--font-display); font-size: 13.5px; font-weight: 700; color: #fff; letter-spacing: 0.2px;">Vigilância Virológica (DENV-1 a DENV-4) e Unidades Notificadoras · Dengue</span>
                        </div>
                        <span class="hud-tag" style="color: var(--cyan-bright); border-color: rgba(56, 189, 248, 0.35);">DBF SINAN LOCAL · CRITÉRIO POR NOTIFICAÇÃO</span>
                    </div>

                    <!-- 1. Sorotipos Virais (DENV-1, DENV-2, DENV-3, DENV-4) -->
                    <div class="hud-card">
                        <div class="hud-card-header">
                            <div class="hud-card-title">
                                <span class="title-accent-line"></span>
                                <span>Tipos de Vírus Identificados (Sorotipos DENV-1 a DENV-4)</span>
                            </div>
                            <span class="hud-tag" id="dengueSoroTag">SOROTIPOS</span>
                        </div>
                        <div class="dda-clinical-strip" id="dengueSoroStrip"></div>
                        <div id="dengueSoroChartWrap" class="chart-box" style="min-height: 250px;">
                            <canvas id="chartDengueSerotypes"></canvas>
                        </div>
                        <div id="dengueSoroEmptyNote" style="display: none; padding: 14px; border-radius: 8px; background: rgba(255,255,255,0.03); border: 1px solid var(--border-hairline); color: var(--text-secondary); font-size: 12px; text-align: center;"></div>
                    </div>

                    <!-- 2. Unidades Notificadoras (CNES) -->
                    <div class="grid-main">
                        <div class="hud-card">
                            <div class="hud-card-header">
                                <div class="hud-card-title">
                                    <span class="title-accent-line"></span>
                                    <span>Principais Unidades Notificadoras (Quem Notificou)</span>
                                </div>
                                <span class="hud-tag" id="dengueUnitsTag">TOP 12 CNES</span>
                            </div>
                            <div class="chart-box tall">
                                <canvas id="chartDengueUnits"></canvas>
                            </div>
                        </div>

                        <div class="hud-card">
                            <div class="hud-card-header">
                                <div class="hud-card-title">
                                    <span class="title-accent-line"></span>
                                    <span>Detalhamento por Unidade Notificadora</span>
                                </div>
                                <span class="hud-tag" id="dengueUnitsCountBadge">0 Unidades</span>
                            </div>
                            <div class="table-wrap">
                                <table class="hud-table" id="tableDengueUnits">
                                    <thead id="theadDengueUnits">
                                        <tr>
                                            <th>#</th>
                                            <th>Unidade Notificadora</th>
                                            <th>Prov.</th>
                                            <th>Conf.</th>
                                            <th>S/Res</th>
                                            <th>Desc.</th>
                                            <th>Total</th>
                                        </tr>
                                    </thead>
                                    <tbody></tbody>
                                </table>
                            </div>
                        </div>
                    </div>
                </div>
            </div>

        </div>

        <!-- FOOTER -->
        <footer class="hud-footer">
            <div>
                Vigilância Epidemiológica de Itatiaia · Fontes Oficiais:
                <a href="https://www.saude.rj.gov.br/informacao-sus/dados-sus/2020/09/doencas-e-agravos-de-notificacao-e-sus-notifica-sivep-gripe-e-sinan" target="_blank" rel="noopener">SES-RJ TabNet / SIVEP-Gripe / SINAN</a>
                &amp; Bases Municipais (DBF/CSV Local e SIVEP-DDA)
            </div>
            <div class="footer-status" id="footerUpdateInfo">BASE SINCRONIZADA</div>
        </footer>
    </main>

    <!-- EMBEDDED VERIFIED REAL DATASET -->
    <script>
        const EPIDEMIO_DATA = 
'@

$htmlFoot = @'
;
    </script>

    <!-- DASHBOARD CORE ENGINE -->
    <script>
        // Register DataLabels plugin globally
        Chart.register(ChartDataLabels);

        // State
        let currentDisease = "Todos os Agravos (Geral)";
        let currentYear = "Consolidado (2016-2027)";
        let currentTab = "overview";
        let prevKpiTotal = 0;

        // Multi-choice classification state & strict semantic colors
        const CLS_META = {
            confirmado:    { key: "confirmado",    label: "Confirmados",   short: "Conf.", color: "#ef4444", bg: "rgba(239, 68, 68, 0.78)",  fillTop: "rgba(239, 68, 68, 0.34)",  text: "#fca5a5" },
            sem_resultado: { key: "sem_resultado", label: "Sem Resultado", short: "S/Res", color: "#f59e0b", bg: "rgba(245, 158, 11, 0.78)", fillTop: "rgba(245, 158, 11, 0.34)", text: "#fcd34d" },
            descartado:    { key: "descartado",    label: "Descartados",   short: "Desc.", color: "#10b981", bg: "rgba(16, 185, 129, 0.78)", fillTop: "rgba(16, 185, 129, 0.34)", text: "#6ee7b7" }
        };
        let selectedClassifs = new Set(["confirmado", "sem_resultado", "descartado"]);

        // Chart instances
        const charts = {
            evolution: null,
            ranking: null,
            epiweek: null,
            seasonality: null,
            bairros: null,
            bairrosMes: null,
            age: null,
            sex: null,
            covidSymptoms: null,
            covidTests: null,
            covidVacStatus: null,
            covidDoses: null,
            dengueSerotypes: null,
            dengueUnits: null
        };

        const GEA_NAME = "GEA (Doença Diarreica Aguda)";
        const COVID_NAME = "Covid-19";
        const MESES_LIST = ["Janeiro","Fevereiro","Março","Abril","Maio","Junho","Julho","Agosto","Setembro","Outubro","Novembro","Dezembro"];
        const ANOS_DETALHADOS = ["2016","2017","2018","2019","2020","2021","2022","2023","2024","2025","2026","2027"];
        let liveStatusGEA = "";
        let liveStatusCOVID = "";
        let selectedNeighborhood = null;
        let lastNeighborhoodState = null;

        // Shared Chart Tooltip Config
        const HUD_TOOLTIP = {
            backgroundColor: 'rgba(8, 15, 27, 0.96)',
            titleColor: '#00ff9d',
            bodyColor: '#f1f5f9',
            borderColor: 'rgba(0, 255, 157, 0.45)',
            borderWidth: 1,
            padding: 11,
            cornerRadius: 8,
            titleFont: { family: "'JetBrains Mono', monospace", size: 11, weight: '700' },
            bodyFont: { family: "'Plus Jakarta Sans', sans-serif", size: 12 },
            displayColors: true
        };

        document.addEventListener("DOMContentLoaded", () => {
            initSidebar();
            initChartDownloadButtons();
            updateFooterTimestamp();
            renderDashboard(false);
            // Automatically fetch live SIVEP-DDA Google Sheets on page load
            syncAllLiveSheets(false);
        });

        function updateFooterTimestamp() {
            const dt = EPIDEMIO_DATA.metadados?.data_atualizacao || "";
            document.getElementById("footerUpdateInfo").textContent = `ATUALIZAÇÃO BASE: ${dt} · SES-RJ + BASES LOCAIS + SIVEP-DDA`;
        }

        // Trigger sleek cybernetic scan beam & panel reveal animation
        function triggerTransitionFX() {
            const beam = document.getElementById("transitionBeam");
            beam.classList.remove("sweep");
            void beam.offsetWidth;
            beam.classList.add("sweep");

            const activePane = document.querySelector(".tab-pane[style*='display: block'], #tabContentOverview");
            const panes = document.querySelectorAll(".tab-pane");
            panes.forEach(p => {
                if (p.style.display !== "none") {
                    p.classList.remove("kinetic-enter");
                    void p.offsetWidth;
                    p.classList.add("kinetic-enter");
                }
            });
        }

        // Smooth numeric counter roll-up
        function animateNumber(el, fromVal, toVal, duration = 420) {
            const start = performance.now();
            const diff = toVal - fromVal;
            if (diff === 0) {
                el.textContent = toVal.toLocaleString('pt-BR');
                return;
            }
            function step(now) {
                const progress = Math.min((now - start) / duration, 1);
                const eased = 1 - Math.pow(1 - progress, 3);
                const val = Math.round(fromVal + diff * eased);
                el.textContent = val.toLocaleString('pt-BR');
                if (progress < 1) requestAnimationFrame(step);
            }
            requestAnimationFrame(step);
        }

        function hasClassif(dName) {
            return Boolean(EPIDEMIO_DATA.classificacao_meta?.[dName] && EPIDEMIO_DATA.classif_macro?.[dName]);
        }

        function isArbovirose(dName) {
            return Boolean(EPIDEMIO_DATA.classificacao_meta?.[dName]?.arbovirose);
        }

        function getOrderedClassifKeys(dName) {
            return isArbovirose(dName)
                ? ["confirmado", "sem_resultado", "descartado"]
                : ["confirmado", "descartado", "sem_resultado"];
        }

        function getActiveClassifs(dName) {
            const ordered = getOrderedClassifKeys(dName);
            const active = ordered.filter(k => selectedClassifs.has(k));
            return active.length > 0 ? active : ordered;
        }

        function toggleClassif(key) {
            if (selectedClassifs.has(key)) {
                if (selectedClassifs.size <= 1) return; // Mantém ao menos 1 opção ativa nos gráficos
                selectedClassifs.delete(key);
            } else {
                selectedClassifs.add(key);
            }
            renderClassifBar();
            renderDashboard(false);
        }

        function selectClassifPreset(preset) {
            if (preset === "provaveis") {
                selectedClassifs = new Set(["confirmado", "sem_resultado"]);
            } else if (preset === "all") {
                selectedClassifs = new Set(["confirmado", "sem_resultado", "descartado"]);
            }
            renderClassifBar();
            renderDashboard(false);
        }

        function getClassifCountForPeriod(diseaseName, yearStr, clsKey) {
            const cObj = EPIDEMIO_DATA.classif_macro?.[diseaseName]?.[clsKey];
            if (!cObj) return 0;
            if (yearStr.includes("Consolidado")) {
                let sum = 0;
                for (const y of ANOS_DETALHADOS) sum += (Number(cObj[y]) || 0);
                return sum;
            }
            return Number(cObj[yearStr]) || 0;
        }

        function getFilteredCountForPeriod(diseaseName, yearStr) {
            if (!hasClassif(diseaseName)) return getCountForPeriod(diseaseName, yearStr);
            const active = getActiveClassifs(diseaseName);
            return active.reduce((acc, ck) => acc + getClassifCountForPeriod(diseaseName, yearStr, ck), 0);
        }

        function mergeClassifBuckets(byClassif, activeKeys) {
            const mes = {}; MESES_LIST.forEach(m => mes[m] = 0);
            const semana_epi = {}; for (let i = 1; i <= 53; i++) semana_epi["SE " + String(i).padStart(2, '0')] = 0;
            const sexo = { Feminino: 0, Masculino: 0, Ignorado: 0 };
            const faixa_etaria = {};
            const bairros = {};
            const bairros_mes = {};
            activeKeys.forEach(ck => {
                const cb = byClassif?.[ck];
                if (!cb) return;
                if (cb.mes) MESES_LIST.forEach(m => mes[m] += (cb.mes[m] || 0));
                if (cb.semana_epi) Object.entries(cb.semana_epi).forEach(([k, v]) => semana_epi[k] = (semana_epi[k] || 0) + v);
                if (cb.sexo) {
                    sexo.Feminino += (cb.sexo.Feminino || 0);
                    sexo.Masculino += (cb.sexo.Masculino || 0);
                    sexo.Ignorado += (cb.sexo.Ignorado || 0);
                }
                if (cb.faixa_etaria) Object.entries(cb.faixa_etaria).forEach(([k, v]) => {
                    if (k !== "Total" && k !== "0") faixa_etaria[k] = (faixa_etaria[k] || 0) + v;
                });
                if (cb.bairros) Object.entries(cb.bairros).forEach(([k, v]) => bairros[k] = (bairros[k] || 0) + v);
                if (cb.bairros_mes) Object.entries(cb.bairros_mes).forEach(([bName, mMap]) => {
                    if (!bairros_mes[bName]) bairros_mes[bName] = {};
                    Object.entries(mMap || {}).forEach(([mNm, mv]) => {
                        bairros_mes[bName][mNm] = (bairros_mes[bName][mNm] || 0) + (Number(mv) || 0);
                    });
                });
            });
            return { mes, semana_epi, sexo, faixa_etaria, bairros, bairros_mes };
        }

        function getFilteredYearData() {
            const yd = getCurrentDetailedYearObj();
            if (!yd) return null;
            if (!hasClassif(currentDisease) || !yd.por_classif) {
                return { bucket: yd, byClassif: null, activeKeys: [], arb: false };
            }
            const activeKeys = getActiveClassifs(currentDisease);
            return {
                bucket: mergeClassifBuckets(yd.por_classif, activeKeys),
                byClassif: yd.por_classif,
                activeKeys,
                arb: isArbovirose(currentDisease)
            };
        }

        function renderClassifPillHTML(clsKey, count, checked) {
            const meta = CLS_META[clsKey];
            return `
                <button type="button" class="cls-check-pill ${checked ? 'checked' : ''}" data-cls="${clsKey}" onclick="toggleClassif('${clsKey}')">
                    <span class="cls-box">
                        <svg viewBox="0 0 12 12" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polyline points="2.2 6.2 5 9 9.8 3.2"/></svg>
                    </span>
                    <span class="cls-dot" style="background: ${meta.color}; box-shadow: 0 0 8px ${meta.color};"></span>
                    <span>${meta.label}</span>
                    <span class="cls-count">${count.toLocaleString('pt-BR')}</span>
                </button>
            `;
        }

        function renderClassifBar() {
            const bar = document.getElementById("classifFilterSection");
            if (!bar) return;
            if (!hasClassif(currentDisease)) {
                bar.style.display = "none";
                bar.innerHTML = "";
                return;
            }

            bar.style.display = "flex";
            const arb = isArbovirose(currentDisease);
            const cCnt = getClassifCountForPeriod(currentDisease, currentYear, "confirmado");
            const sCnt = getClassifCountForPeriod(currentDisease, currentYear, "sem_resultado");
            const dCnt = getClassifCountForPeriod(currentDisease, currentYear, "descartado");
            const provCnt = cCnt + sCnt;
            const totCnt = provCnt + dCnt;

            const isAll = selectedClassifs.has("confirmado") && selectedClassifs.has("sem_resultado") && selectedClassifs.has("descartado");
            const isProvOnly = selectedClassifs.has("confirmado") && selectedClassifs.has("sem_resultado") && !selectedClassifs.has("descartado");

            if (arb) {
                bar.innerHTML = `
                    <div class="classif-left">
                        <div class="classif-title-block">
                            <div class="classif-title-main">
                                <span class="title-accent-line" style="height: 12px;"></span>
                                <span>Arbovirose · Múltipla Escolha</span>
                            </div>
                            <div class="classif-title-sub">Casos Prováveis = Confirmados + Sem Resultado</div>
                        </div>

                        <div class="arbo-group-box">
                            <button type="button" class="arbo-group-btn ${isProvOnly ? 'active-prov' : ''}" onclick="selectClassifPreset('provaveis')" title="Filtrar apenas Casos Prováveis (Confirmados + Sem Resultado)">
                                Prováveis: ${provCnt.toLocaleString('pt-BR')}
                            </button>
                            ${renderClassifPillHTML("confirmado", cCnt, selectedClassifs.has("confirmado"))}
                            ${renderClassifPillHTML("sem_resultado", sCnt, selectedClassifs.has("sem_resultado"))}
                        </div>

                        <div class="arbo-group-box desc-box">
                            ${renderClassifPillHTML("descartado", dCnt, selectedClassifs.has("descartado"))}
                        </div>
                    </div>

                    <button type="button" class="cls-preset-btn ${isAll ? 'active' : ''}" onclick="selectClassifPreset('all')">
                        Todos (${totCnt.toLocaleString('pt-BR')})
                    </button>
                `;
            } else {
                bar.innerHTML = `
                    <div class="classif-left">
                        <div class="classif-title-block">
                            <div class="classif-title-main">
                                <span class="title-accent-line" style="height: 12px;"></span>
                                <span>Classificação nos Gráficos · Múltipla Escolha</span>
                            </div>
                            <div class="classif-title-sub">Marque uma ou mais opções para comparar no tempo, mês e SE</div>
                        </div>
                        ${renderClassifPillHTML("confirmado", cCnt, selectedClassifs.has("confirmado"))}
                        ${renderClassifPillHTML("descartado", dCnt, selectedClassifs.has("descartado"))}
                        ${renderClassifPillHTML("sem_resultado", sCnt, selectedClassifs.has("sem_resultado"))}
                    </div>

                    <button type="button" class="cls-preset-btn ${isAll ? 'active' : ''}" onclick="selectClassifPreset('all')">
                        Todos (${totCnt.toLocaleString('pt-BR')})
                    </button>
                `;
            }
        }

        // Compute disease count for the currently selected year (or Consolidado 2016-2026)
        function getCountForPeriod(diseaseName, yearStr) {
            const isCons = yearStr.includes("Consolidado");
            if (diseaseName === "Todos os Agravos (Geral)") {
                let total = 0;
                for (const dObj of Object.values(EPIDEMIO_DATA.historico_macro)) {
                    if (isCons) {
                        for (const y of ANOS_DETALHADOS) total += (Number(dObj[y]) || 0);
                    } else {
                        total += (Number(dObj[yearStr]) || 0);
                    }
                }
                return total;
            }
            const dObj = EPIDEMIO_DATA.historico_macro[diseaseName];
            if (!dObj) return 0;
            if (isCons) {
                let sum = 0;
                for (const y of ANOS_DETALHADOS) sum += (Number(dObj[y]) || 0);
                return sum;
            }
            return Number(dObj[yearStr]) || 0;
        }

        function sanitizeId(str) {
            return "nav_" + str.replace(/[^a-zA-Z0-9]/g, '_');
        }

        // Initialize compact sidebar
        function initSidebar() {
            const container = document.getElementById("sidebarList");
            container.innerHTML = "";

            // General overview item
            const geralEl = document.createElement("div");
            geralEl.className = "nav-item general-item active";
            geralEl.id = "navItemGeral";
            geralEl.dataset.disease = "Todos os Agravos (Geral)";
            geralEl.onclick = () => selectDisease("Todos os Agravos (Geral)");
            geralEl.innerHTML = `
                <div class="nav-item-label">
                    <span class="nav-marker"></span>
                    <span>Todos os Agravos (Geral)</span>
                </div>
                <span class="nav-badge" id="badge_geral">0</span>
            `;
            container.appendChild(geralEl);

            // Grouped official systems
            for (const [groupName, diseases] of Object.entries(EPIDEMIO_DATA.grupos_sistemas)) {
                const groupWrap = document.createElement("div");
                groupWrap.className = "system-group";

                const isLiveSheet = groupName.includes("SIVEP-DDA") || groupName.includes("Covid-19");
                const hdr = document.createElement("div");
                hdr.className = "system-group-header";
                hdr.innerHTML = `<span class="group-accent-bar ${isLiveSheet ? 'dda' : ''}"></span><span>${groupName}</span>`;
                groupWrap.appendChild(hdr);

                diseases.forEach(dName => {
                    const item = document.createElement("div");
                    item.className = "nav-item";
                    item.id = sanitizeId(dName);
                    item.dataset.disease = dName;
                    item.onclick = () => selectDisease(dName);
                    item.innerHTML = `
                        <div class="nav-item-label" title="${dName}">
                            <span class="nav-marker"></span>
                            <span style="overflow:hidden;text-overflow:ellipsis;">${dName}</span>
                        </div>
                        <span class="nav-badge" id="badge_${sanitizeId(dName)}">0</span>
                    `;
                    groupWrap.appendChild(item);
                });
                container.appendChild(groupWrap);
            }

            // Search filter
            document.getElementById("sidebarSearch").addEventListener("input", (e) => {
                const q = e.target.value.toLowerCase().trim();
                container.querySelectorAll(".system-group").forEach(grp => {
                    let anyVisible = false;
                    const grpTitle = grp.querySelector(".system-group-header").textContent.toLowerCase();
                    grp.querySelectorAll(".nav-item").forEach(it => {
                        const match = !q || it.textContent.toLowerCase().includes(q) || grpTitle.includes(q);
                        it.style.display = match ? "flex" : "none";
                        if (match) anyVisible = true;
                    });
                    grp.style.display = anyVisible ? "block" : "none";
                });
            });

            updateSidebarBadges(false);
        }

        // Dynamically update ALL sidebar counts whenever year or live data changes
        function updateSidebarBadges(animate = true) {
            const periodShort = currentYear.includes("Consolidado") ? "2016–2027" : currentYear;
            document.getElementById("sidebarPeriodLabel").textContent = periodShort;

            const items = document.querySelectorAll("#sidebarList .nav-item");
            items.forEach(item => {
                const dName = item.dataset.disease;
                const badge = item.querySelector(".nav-badge");
                const val = getCountForPeriod(dName, currentYear);
                const formatted = val.toLocaleString('pt-BR');

                if (badge.textContent !== formatted) {
                    badge.textContent = formatted;
                    if (animate) {
                        badge.classList.remove("badge-updated");
                        void badge.offsetWidth;
                        badge.classList.add("badge-updated");
                    }
                }
                if (dName !== "Todos os Agravos (Geral)") {
                    item.classList.toggle("zero-count", val === 0);
                }
            });
        }

        function getSystemForDisease(name) {
            if (name === "Todos os Agravos (Geral)") return "Consolidado Municipal";
            for (const [group, diseases] of Object.entries(EPIDEMIO_DATA.grupos_sistemas)) {
                if (diseases.includes(name)) return group;
            }
            return "SINAN";
        }

        function updateLivePillForActiveDisease() {
            const pill = document.getElementById("liveSheetPill");
            const txt = document.getElementById("liveSheetText");
            if (currentDisease === GEA_NAME) {
                pill.classList.add("visible");
                txt.textContent = liveStatusGEA || "SIVEP-DDA · Planilha Google";
            } else if (currentDisease === COVID_NAME) {
                pill.classList.add("visible");
                txt.textContent = "Covid-19 · CSV Local (e-SUS Notifica)";
            } else if (currentDisease === "Dengue") {
                pill.classList.add("visible");
                txt.textContent = "Dengue · DBF Local (Ano/SE Notificação)";
            } else if (currentDisease === "Chikungunya") {
                pill.classList.add("visible");
                txt.textContent = "Chikungunya · DBF/CSV Local (Ano/SE Notificação)";
            } else {
                pill.classList.remove("visible");
            }
        }

        function selectDisease(name) {
            if (currentDisease === name) return;
            currentDisease = name;

            document.querySelectorAll("#sidebarList .nav-item").forEach(el => {
                el.classList.toggle("active", el.dataset.disease === name);
            });

            document.getElementById("activeDiseaseName").textContent = name;
            document.getElementById("activeSystemTag").textContent = getSystemForDisease(name);

            // Show Tab 07 ONLY when COVID-19 or Dengue is selected
            const isCovid = (name === COVID_NAME);
            const isDengue = (name === "Dengue");
            document.getElementById("tabBtnCovidClinical").style.display = isCovid ? "flex" : "none";
            document.getElementById("tabBtnDengueExtras").style.display = isDengue ? "flex" : "none";
            if (!isCovid && currentTab === "covidclinical") {
                currentTab = "overview";
            }
            if (!isDengue && currentTab === "dengueextras") {
                currentTab = "overview";
            }

            updateLivePillForActiveDisease();
            syncTabButtonsUI();
            renderDashboard(true);
        }

        function setYear(yr) {
            currentYear = yr;

            document.querySelectorAll(".year-pill").forEach(btn => {
                btn.classList.toggle("active", btn.dataset.year === yr);
            });

            const sel = document.getElementById("historySelect");
            const yrNum = parseInt(yr, 10);
            if (!isNaN(yrNum) && yrNum < 2016) {
                sel.value = yr;
                sel.classList.add("active-hist");
            } else {
                sel.value = "";
                sel.classList.remove("active-hist");
            }

            updateSidebarBadges(true);
            renderDashboard(true);
        }

        function syncTabButtonsUI() {
            const tabMap = {
                overview: ["tabBtnOverview", "tabContentOverview"],
                epiweek: ["tabBtnEpiweek", "tabContentEpiweek"],
                seasonality: ["tabBtnSeasonality", "tabContentSeasonality"],
                neighborhood: ["tabBtnNeighborhood", "tabContentNeighborhood"],
                age: ["tabBtnAge", "tabContentAge"],
                sex: ["tabBtnSex", "tabContentSex"]
            };
            for (const [k, [btnId, paneId]] of Object.entries(tabMap)) {
                document.getElementById(btnId).classList.toggle("active", k === currentTab);
                document.getElementById(paneId).style.display = (k === currentTab) ? "block" : "none";
            }
            document.getElementById("tabBtnCovidClinical").classList.toggle("active", currentTab === "covidclinical");
            document.getElementById("tabBtnDengueExtras").classList.toggle("active", currentTab === "dengueextras");
        }

        function switchTab(tab) {
            if (tab === "covidclinical" && currentDisease !== COVID_NAME) return;
            if (tab === "dengueextras" && currentDisease !== "Dengue") return;
            currentTab = tab;
            syncTabButtonsUI();
            triggerTransitionFX();
            renderActiveTab();
        }

        function isDetailedYear() {
            if (currentYear.includes("Consolidado")) return true;
            const y = parseInt(currentYear, 10);
            return y >= 2016 && y <= 2027;
        }

        function getCurrentDetailedYearObj() {
            const ag = EPIDEMIO_DATA.detalhado[currentDisease];
            if (!ag) return null;
            return ag[currentYear] || null;
        }

        function buildNoticeHTML(code, title, desc, showSwitchBtn = false) {
            return `
                <div class="state-banner">
                    <span class="state-code">${code}</span>
                    <h3>${title}</h3>
                    <p>${desc}</p>
                    ${showSwitchBtn ? `<button class="btn-primary-glow" onclick="setYear('Consolidado (2016-2027)')">Alternar para Consolidado 2016–2027</button>` : ''}
                </div>
            `;
        }

        function renderDashboard(animate = true) {
            const detailed = isDetailedYear();
            ["tabBtnEpiweek","tabBtnSeasonality","tabBtnNeighborhood","tabBtnAge","tabBtnSex","tabBtnCovidClinical"].forEach(id => {
                const el = document.getElementById(id);
                if (el) el.classList.toggle("locked-tab", !detailed);
            });
            const dTabEl = document.getElementById("tabBtnDengueExtras");
            if (dTabEl) {
                const yrN = parseInt(currentYear, 10);
                const dLocked = !currentYear.includes("Consolidado") && (isNaN(yrN) || yrN < 2011);
                dTabEl.classList.toggle("locked-tab", dLocked);
            }

            renderClassifBar();
            renderKPIs();
            if (animate) triggerTransitionFX();
            renderActiveTab();
        }

        function renderKPIs() {
            const clsActive = hasClassif(currentDisease);
            const total = clsActive ? getFilteredCountForPeriod(currentDisease, currentYear) : getCountForPeriod(currentDisease, currentYear);
            const totalEl = document.getElementById("kpiTotalPeriod");
            animateNumber(totalEl, prevKpiTotal, total);
            prevKpiTotal = total;

            if (clsActive) {
                const cCnt = getClassifCountForPeriod(currentDisease, currentYear, "confirmado");
                const dCnt = getClassifCountForPeriod(currentDisease, currentYear, "descartado");
                const sCnt = getClassifCountForPeriod(currentDisease, currentYear, "sem_resultado");
                if (isArbovirose(currentDisease)) {
                    document.getElementById("kpiActivePeriodLabel").textContent =
                        `Prováveis: ${(cCnt + sCnt).toLocaleString('pt-BR')} (${cCnt} Conf. + ${sCnt} S/Res) · Desc: ${dCnt.toLocaleString('pt-BR')}`;
                } else {
                    document.getElementById("kpiActivePeriodLabel").textContent =
                        `Conf: ${cCnt.toLocaleString('pt-BR')} · Desc: ${dCnt.toLocaleString('pt-BR')} · S/Res: ${sCnt.toLocaleString('pt-BR')}`;
                }
            } else {
                document.getElementById("kpiActivePeriodLabel").textContent = currentYear.includes("Consolidado")
                    ? "Consolidado 2016–2027"
                    : `Ano-base ${currentYear}`;
            }

            const fy = isDetailedYear() ? getFilteredYearData() : null;
            const yd = fy ? fy.bucket : null;

            // KPI 2: Peak SE / Month
            if (yd) {
                let peakSE = "--", peakSEVal = 0;
                if (yd.semana_epi) {
                    for (const [k, v] of Object.entries(yd.semana_epi)) {
                        if (v > peakSEVal) { peakSEVal = v; peakSE = k; }
                    }
                }
                let peakM = "--", peakMVal = 0;
                if (yd.mes) {
                    for (const [k, v] of Object.entries(yd.mes)) {
                        if (v > peakMVal) { peakMVal = v; peakM = k; }
                    }
                }
                if (peakSEVal > 0) {
                    document.getElementById("kpiPeakPeriod").textContent = `${peakSE} · ${peakM}`;
                    document.getElementById("kpiPeakSub").textContent = `${peakSEVal.toLocaleString('pt-BR')} casos na ${peakSE} (${peakMVal.toLocaleString('pt-BR')} no mês)`;
                } else if (peakMVal > 0) {
                    document.getElementById("kpiPeakPeriod").textContent = peakM;
                    document.getElementById("kpiPeakSub").textContent = `${peakMVal.toLocaleString('pt-BR')} notificações no pico`;
                } else {
                    document.getElementById("kpiPeakPeriod").textContent = "0 casos";
                    document.getElementById("kpiPeakSub").textContent = "Sem notificações no período";
                }
            } else {
                document.getElementById("kpiPeakPeriod").textContent = isDetailedYear() ? "Série Anual" : "Histórico";
                document.getElementById("kpiPeakSub").textContent = isDetailedYear() ? "Consulte Visão Geral" : "Detalhamento a partir de 2016";
            }

            // KPI 3: Sex or SIVEP-DDA Plano de Tratamento
            if (yd && yd.sexo_nao_aplicavel && yd.plano_tratamento) {
                const pA = yd.plano_tratamento["Plano A"] || 0;
                const pB = yd.plano_tratamento["Plano B"] || 0;
                const pC = yd.plano_tratamento["Plano C"] || 0;
                const totP = pA + pB + pC;
                if (totP > 0) {
                    document.getElementById("kpiDemographic").textContent = `A: ${pA} · B: ${pB} · C: ${pC}`;
                    document.getElementById("kpiDemographicSub").textContent = `Planos de Tratamento SIVEP-DDA`;
                } else {
                    document.getElementById("kpiDemographic").textContent = "0 casos";
                    document.getElementById("kpiDemographicSub").textContent = "Sem registros no ano";
                }
            } else if (yd && yd.sexo) {
                const f = yd.sexo.Feminino || 0;
                const m = yd.sexo.Masculino || 0;
                const t = f + m;
                if (t > 0) {
                    const pF = ((f / t) * 100).toFixed(1);
                    const pM = ((m / t) * 100).toFixed(1);
                    document.getElementById("kpiDemographic").textContent = `${pF}% F · ${pM}% M`;
                    document.getElementById("kpiDemographicSub").textContent = `${f.toLocaleString('pt-BR')} Fem / ${m.toLocaleString('pt-BR')} Masc`;
                } else {
                    document.getElementById("kpiDemographic").textContent = "Sem registros";
                    document.getElementById("kpiDemographicSub").textContent = "Nenhum caso notificado";
                }
            } else {
                document.getElementById("kpiDemographic").textContent = isDetailedYear() ? "N/D" : "Histórico";
                document.getElementById("kpiDemographicSub").textContent = isDetailedYear() ? "Apenas totais anuais" : "Disponível a partir de 2016";
            }

            // KPI 4: Top Bairro
            if (yd && yd.bairros && Object.keys(yd.bairros).length > 0) {
                let topB = "--", topV = 0;
                for (const [b, v] of Object.entries(yd.bairros)) {
                    if (v > topV) { topV = v; topB = b; }
                }
                document.getElementById("kpiTopBairro").textContent = topB;
                document.getElementById("kpiTopBairroSub").textContent = `${topV.toLocaleString('pt-BR')} notificações registradas`;
            } else {
                document.getElementById("kpiTopBairro").textContent = isDetailedYear() ? "N/D" : "Histórico";
                document.getElementById("kpiTopBairroSub").textContent = isDetailedYear() ? "Sem estratificação por bairro" : "Disponível a partir de 2016";
            }
        }

        function renderActiveTab() {
            const covidSection = document.getElementById("covidExtrasSection");
            const showCovidExtras = (currentDisease === COVID_NAME) && (currentTab === "overview" || currentTab === "covidclinical");
            covidSection.style.display = showCovidExtras ? "flex" : "none";

            const dengueSection = document.getElementById("dengueExtrasSection");
            const showDengueExtras = (currentDisease === "Dengue") && (currentTab === "overview" || currentTab === "dengueextras");
            dengueSection.style.display = showDengueExtras ? "flex" : "none";

            if (currentTab === "overview") renderOverviewTab();
            else if (currentTab === "epiweek") renderEpiweekTab();
            else if (currentTab === "seasonality") renderSeasonalityTab();
            else if (currentTab === "neighborhood") renderNeighborhoodTab();
            else if (currentTab === "age") renderAgeTab();
            else if (currentTab === "sex") renderSexTab();

            if (showCovidExtras) renderCovidExtrasSection();
            if (showDengueExtras) renderDengueExtrasSection();
        }

        // =====================================================================
        // EXCLUSIVE DENGUE PANEL: SOROTIPOS (DENV-1..4) & UNIDADES NOTIFICADORAS
        // =====================================================================
        function renderDengueExtrasSection() {
            const nEl = document.getElementById("dengueExtrasNotice");
            const cEl = document.getElementById("dengueExtrasContent");
            const dex = EPIDEMIO_DATA.dengue_extras?.[currentYear] || null;
            const totalYr = getFilteredCountForPeriod("Dengue", currentYear);

            if (!dex || totalYr === 0) {
                const isPre2011 = !currentYear.includes("Consolidado") && parseInt(currentYear, 10) < 2011;
                nEl.innerHTML = buildNoticeHTML(
                    isPre2011 ? "PERÍODO 2000–2010 ZERADO" : "SEM REGISTROS NO PERÍODO",
                    isPre2011 ? `Sem Monitoramento de Sorotipos e Unidades em ${currentYear}` : `Sem Notificações de Dengue em ${currentYear}`,
                    isPre2011
                        ? "Conforme configurado, os registros de Dengue de 2000 a 2010 permanecem zerados. Selecione um ano entre <strong>2011 e 2027</strong> ou o <strong>Consolidado 2016–2027</strong>."
                        : "Não há notificações registradas nos arquivos DBF para o filtro selecionado.",
                    true
                );
                nEl.style.display = "block";
                cEl.style.display = "none";
                return;
            }

            nEl.innerHTML = "";
            nEl.style.display = "none";
            cEl.style.display = "flex";

            const activeKeys = getActiveClassifs("Dengue");
            const pc = dex.por_classif || {};
            const serotypes = ["DENV-1", "DENV-2", "DENV-3", "DENV-4"];
            const soroColors = { "DENV-1": "#38bdf8", "DENV-2": "#ef4444", "DENV-3": "#f59e0b", "DENV-4": "#a855f7" };

            const soroTotals = {};
            let soroGrandTotal = 0;
            serotypes.forEach(s => {
                let sumS = 0;
                activeKeys.forEach(ck => { sumS += Number(pc[ck]?.sorotipos?.[s] || 0); });
                soroTotals[s] = sumS;
                soroGrandTotal += sumS;
            });

            document.getElementById("dengueSoroTag").textContent = soroGrandTotal > 0
                ? `${soroGrandTotal.toLocaleString('pt-BR')} AMOSTRAS C/ SOROTIPO`
                : "SEM SOROTIPO IDENTIFICADO";

            document.getElementById("dengueSoroStrip").innerHTML = serotypes.map(s => `
                <div class="dda-mini-card">
                    <div class="lbl">${s}</div>
                    <div class="val" style="color: ${soroTotals[s] > 0 ? soroColors[s] : 'var(--text-muted)'};">${soroTotals[s].toLocaleString('pt-BR')}</div>
                </div>
            `).join("") + `
                <div class="dda-mini-card">
                    <div class="lbl">Total Identificados</div>
                    <div class="val" style="color: var(--emerald-neon);">${soroGrandTotal.toLocaleString('pt-BR')}</div>
                </div>
            `;

            const chartWrap = document.getElementById("dengueSoroChartWrap");
            const emptyNote = document.getElementById("dengueSoroEmptyNote");
            if (charts.dengueSerotypes) charts.dengueSerotypes.destroy();

            if (soroGrandTotal === 0) {
                chartWrap.style.display = "none";
                emptyNote.style.display = "block";
                emptyNote.textContent = `Nenhum registro em ${currentYear} apresentou campo SOROTIPO (DENV-1 a DENV-4) preenchido para os filtros selecionados.`;
            } else {
                chartWrap.style.display = "block";
                emptyNote.style.display = "none";
                const ctxSoro = document.getElementById("chartDengueSerotypes").getContext("2d");
                const multiCls = activeKeys.length > 1;
                charts.dengueSerotypes = new Chart(ctxSoro, {
                    type: 'bar',
                    data: {
                        labels: serotypes,
                        datasets: activeKeys.map(ck => ({
                            label: CLS_META[ck].label,
                            data: serotypes.map(s => Number(pc[ck]?.sorotipos?.[s] || 0)),
                            backgroundColor: CLS_META[ck].bg,
                            borderColor: CLS_META[ck].color,
                            borderWidth: 1,
                            borderRadius: 6
                        }))
                    },
                    options: {
                        responsive: true,
                        maintainAspectRatio: false,
                        animation: { duration: 550, easing: 'easeOutQuart' },
                        layout: { padding: { top: 20 } },
                        interaction: { mode: 'index', intersect: false },
                        plugins: {
                            legend: { position: 'top', labels: { color: '#e2e8f0', boxWidth: 12, padding: 12, font: { family: "'Plus Jakarta Sans', sans-serif", size: 11 } } },
                            tooltip: HUD_TOOLTIP,
                            datalabels: {
                                color: '#f8fafc',
                                anchor: multiCls ? 'center' : 'end',
                                align: multiCls ? 'center' : 'top',
                                offset: multiCls ? 0 : 3,
                                display: (ctx) => ctx.dataset.data[ctx.dataIndex] > 0,
                                font: { family: "'JetBrains Mono', monospace", size: 10, weight: '700' },
                                formatter: (v) => v > 0 ? v.toLocaleString('pt-BR') : ''
                            }
                        },
                        scales: {
                            x: { stacked: multiCls, grid: { display: false }, ticks: { color: '#f1f5f9', font: { family: "'JetBrains Mono', monospace", size: 11.5, weight: '700' } } },
                            y: { stacked: multiCls, beginAtZero: true, grid: { color: 'rgba(255,255,255,0.04)' }, ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 10 }, precision: 0 } }
                        }
                    }
                });
            }

            // Unidades Notificadoras (CNES)
            const unitMerged = {};
            activeKeys.forEach(ck => {
                const uObj = pc[ck]?.unidades || {};
                for (const [uName, cnt] of Object.entries(uObj)) {
                    unitMerged[uName] = (unitMerged[uName] || 0) + Number(cnt || 0);
                }
            });
            const unitEntries = Object.entries(unitMerged).filter(e => e[1] > 0).sort((a, b) => b[1] - a[1]);
            const top12Units = unitEntries.slice(0, 12);
            document.getElementById("dengueUnitsCountBadge").textContent = `${unitEntries.length} Unidades`;

            const ctxUnits = document.getElementById("chartDengueUnits").getContext("2d");
            if (charts.dengueUnits) charts.dengueUnits.destroy();
            const multiClsUnits = activeKeys.length > 1;

            charts.dengueUnits = new Chart(ctxUnits, {
                type: 'bar',
                data: {
                    labels: top12Units.map(([nm]) => nm.length > 34 ? nm.substring(0, 32) + '…' : nm),
                    datasets: activeKeys.map(ck => ({
                        label: CLS_META[ck].label,
                        data: top12Units.map(([nm]) => Number(pc[ck]?.unidades?.[nm] || 0)),
                        backgroundColor: CLS_META[ck].bg,
                        borderColor: CLS_META[ck].color,
                        borderWidth: 1,
                        borderRadius: 4
                    }))
                },
                options: {
                    indexAxis: 'y',
                    responsive: true,
                    maintainAspectRatio: false,
                    animation: { duration: 550, easing: 'easeOutQuart' },
                    layout: { padding: { right: 48 } },
                    plugins: {
                        legend: { position: 'top', labels: { color: '#e2e8f0', boxWidth: 12, padding: 12, font: { family: "'Plus Jakarta Sans', sans-serif", size: 11 } } },
                        tooltip: {
                            ...HUD_TOOLTIP,
                            callbacks: {
                                title: (items) => top12Units[items[0].dataIndex]?.[0] || ''
                            }
                        },
                        datalabels: {
                            color: '#f8fafc',
                            anchor: multiClsUnits ? 'center' : 'end',
                            align: multiClsUnits ? 'center' : 'right',
                            offset: multiClsUnits ? 0 : 6,
                            display: (ctx) => ctx.dataset.data[ctx.dataIndex] > 0 && (multiClsUnits ? 'auto' : true),
                            font: { family: "'JetBrains Mono', monospace", size: 9.5, weight: '700' },
                            formatter: (v) => v > 0 ? v.toLocaleString('pt-BR') : ''
                        }
                    },
                    scales: {
                        x: { stacked: multiClsUnits, beginAtZero: true, grid: { color: 'rgba(255,255,255,0.04)' }, ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 10 } } },
                        y: { stacked: multiClsUnits, grid: { display: false }, ticks: { color: '#e2e8f0', font: { size: 10.5 } } }
                    }
                }
            });

            const tbodyU = document.querySelector("#tableDengueUnits tbody");
            tbodyU.innerHTML = "";
            unitEntries.forEach(([uName, uTot], idx) => {
                const c = Number(pc.confirmado?.unidades?.[uName] || 0);
                const s = Number(pc.sem_resultado?.unidades?.[uName] || 0);
                const d = Number(pc.descartado?.unidades?.[uName] || 0);
                const tr = document.createElement("tr");
                tr.innerHTML = `
                    <td class="rank-col">${String(idx + 1).padStart(2, '0')}</td>
                    <td style="font-weight:600;color:#fff;" title="${uName}">${uName}</td>
                    <td style="font-family:var(--font-mono);font-weight:700;color:#38bdf8;">${(c + s).toLocaleString('pt-BR')}</td>
                    <td style="font-family:var(--font-mono);color:#fca5a5;">${c.toLocaleString('pt-BR')}</td>
                    <td style="font-family:var(--font-mono);color:#fcd34d;">${s.toLocaleString('pt-BR')}</td>
                    <td style="font-family:var(--font-mono);color:#6ee7b7;">${d.toLocaleString('pt-BR')}</td>
                    <td style="font-family:var(--font-mono);font-weight:700;color:#fff;">${uTot.toLocaleString('pt-BR')}</td>
                `;
                tbodyU.appendChild(tr);
            });
        }

        // =====================================================================
        // EXCLUSIVE COVID-19 CHARTS: SINTOMAS, VACINAÇÃO, DOSES E TIPOS DE TESTE
        // =====================================================================
        function mergeCovidExtrasBuckets(yd, activeKeys) {
            if (!yd) return null;
            if (!yd.por_classif) return yd.covid_extras || null;
            const res = makeEmptyCovidBucketJS().covid_extras;
            let hasAny = false;
            activeKeys.forEach(ck => {
                const sub = yd.por_classif?.[ck]?.covid_extras;
                if (!sub) return;
                hasAny = true;
                Object.entries(sub.sintomas || {}).forEach(([k, v]) => res.sintomas[k] = (res.sintomas[k] || 0) + Number(v || 0));
                Object.entries(sub.tipos_teste || {}).forEach(([k, v]) => res.tipos_teste[k] = (res.tipos_teste[k] || 0) + Number(v || 0));
                Object.entries(sub.vacina_status || {}).forEach(([k, v]) => res.vacina_status[k] = (res.vacina_status[k] || 0) + Number(v || 0));
                Object.entries(sub.vacina_doses_resumo || {}).forEach(([k, v]) => res.vacina_doses_resumo[k] = (res.vacina_doses_resumo[k] || 0) + Number(v || 0));
                Object.entries(sub.vacina_doses_detalhe || {}).forEach(([k, v]) => res.vacina_doses_detalhe[k] = (res.vacina_doses_detalhe[k] || 0) + Number(v || 0));
            });
            return hasAny ? res : (yd.covid_extras || null);
        }

        function renderCovidExtrasSection() {
            const nEl = document.getElementById("covidExtrasNotice");
            const cEl = document.getElementById("covidExtrasContent");

            if (!isDetailedYear()) {
                nEl.innerHTML = buildNoticeHTML(
                    "RESTRIÇÃO TEMPORAL · 2000–2015",
                    "Monitoramento Clínico e Vacinal Covid-19 Disponível a partir de 2016",
                    `Selecione um ano entre <strong>2020 e 2027</strong> ou <strong>Consolidado 2016–2027</strong> para visualizar sintomas, vacinação, doses e tipos de teste da base e-SUS Notifica local.`,
                    true
                );
                nEl.style.display = "block";
                cEl.style.display = "none";
                return;
            }

            const yd = getCurrentDetailedYearObj();
            const clsActive = hasClassif(COVID_NAME);
            const activeKeys = clsActive ? getActiveClassifs(COVID_NAME) : ["confirmado", "descartado", "sem_resultado"];
            const ex = mergeCovidExtrasBuckets(yd, activeKeys);
            const totalFiltered = clsActive ? getFilteredCountForPeriod(COVID_NAME, currentYear) : getCountForPeriod(COVID_NAME, currentYear);

            if (!ex || totalFiltered === 0) {
                nEl.innerHTML = buildNoticeHTML(
                    "ZERO REGISTROS NO PERÍODO",
                    `Sem Registros de Covid-19 em ${currentYear} para o Filtro Selecionado`,
                    `Os arquivos locais de Covid-19 não possuem registros correspondentes em <strong>${currentYear}</strong> para a classificação selecionada.`,
                    true
                );
                nEl.style.display = "block";
                cEl.style.display = "none";
                return;
            }

            nEl.innerHTML = "";
            nEl.style.display = "none";
            cEl.style.display = "flex";

            // 1. RANKING DE SINTOMAS MAIS COMUNS
            const sintEntries = Object.entries(ex.sintomas || {}).filter(e => e[1] > 0).sort((a, b) => b[1] - a[1]);
            document.getElementById("covidSymptomsTag").textContent = `${sintEntries.length} SINTOMAS REGISTRADOS`;
            const ctxSint = document.getElementById("chartCovidSymptoms").getContext("2d");
            if (charts.covidSymptoms) charts.covidSymptoms.destroy();

            charts.covidSymptoms = new Chart(ctxSint, {
                type: 'bar',
                data: {
                    labels: sintEntries.map(e => e[0]),
                    datasets: [{
                        label: 'Ocorrências nos Casos Filtrados',
                        data: sintEntries.map(e => e[1]),
                        backgroundColor: sintEntries.map((_, i) => i < 3 ? 'rgba(0, 255, 157, 0.85)' : 'rgba(16, 185, 129, 0.62)'),
                        borderColor: sintEntries.map((_, i) => i < 3 ? '#00ff9d' : '#10b981'),
                        borderWidth: 1,
                        borderRadius: 6
                    }]
                },
                options: {
                    indexAxis: 'y',
                    responsive: true,
                    maintainAspectRatio: false,
                    animation: { duration: 600, easing: 'easeOutQuart' },
                    layout: { padding: { right: 84 } },
                    plugins: {
                        legend: { display: false },
                        tooltip: {
                            ...HUD_TOOLTIP,
                            callbacks: {
                                label: (item) => ` ${item.raw.toLocaleString('pt-BR')} casos (${((item.raw / totalFiltered) * 100).toFixed(1)}% do filtro)`
                            }
                        },
                        datalabels: {
                            color: '#f8fafc',
                            anchor: 'end',
                            align: 'right',
                            offset: 6,
                            font: { family: "'JetBrains Mono', monospace", size: 10, weight: '700' },
                            formatter: (v) => `${v.toLocaleString('pt-BR')} (${((v / totalFiltered) * 100).toFixed(0)}%)`
                        }
                    },
                    scales: {
                        x: { beginAtZero: true, grid: { color: 'rgba(255, 255, 255, 0.04)' }, ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 10 } } },
                        y: { grid: { display: false }, ticks: { color: '#f1f5f9', font: { size: 11.5 } } }
                    }
                }
            });

            // 2. TIPOS DE TESTE REALIZADOS
            const testEntries = Object.entries(ex.tipos_teste || {}).filter(e => e[1] > 0).sort((a, b) => b[1] - a[1]);
            const totTests = testEntries.reduce((a, b) => a + b[1], 0);
            document.getElementById("covidTestsTag").textContent = `${totTests.toLocaleString('pt-BR')} TESTES REALIZADOS`;
            const ctxTests = document.getElementById("chartCovidTests").getContext("2d");
            if (charts.covidTests) charts.covidTests.destroy();

            charts.covidTests = new Chart(ctxTests, {
                type: 'bar',
                data: {
                    labels: testEntries.map(e => e[0]),
                    datasets: [{
                        label: 'Testes Realizados',
                        data: testEntries.map(e => e[1]),
                        backgroundColor: testEntries.map((_, i) => i === 0 ? 'rgba(56, 189, 248, 0.85)' : 'rgba(0, 255, 157, 0.78)'),
                        borderColor: testEntries.map((_, i) => i === 0 ? '#38bdf8' : '#00ff9d'),
                        borderWidth: 1,
                        borderRadius: 6,
                        barThickness: 34
                    }]
                },
                options: {
                    indexAxis: 'y',
                    responsive: true,
                    maintainAspectRatio: false,
                    animation: { duration: 600, easing: 'easeOutQuart' },
                    layout: { padding: { right: 86 } },
                    plugins: {
                        legend: { display: false },
                        tooltip: {
                            ...HUD_TOOLTIP,
                            callbacks: {
                                label: (item) => ` ${item.raw.toLocaleString('pt-BR')} testes (${totTests > 0 ? ((item.raw / totTests) * 100).toFixed(1) : 0}%)`
                            }
                        },
                        datalabels: {
                            color: '#f8fafc',
                            anchor: 'end',
                            align: 'right',
                            offset: 6,
                            font: { family: "'JetBrains Mono', monospace", size: 10.5, weight: '700' },
                            formatter: (v) => `${v.toLocaleString('pt-BR')} (${totTests > 0 ? ((v / totTests) * 100).toFixed(1) : 0}%)`
                        }
                    },
                    scales: {
                        x: { beginAtZero: true, grid: { color: 'rgba(255, 255, 255, 0.04)' }, ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 10 } } },
                        y: { grid: { display: false }, ticks: { color: '#f1f5f9', font: { size: 11.5 } } }
                    }
                }
            });

            // 3. COBERTURA VACINAL (TOMARAM VACINA VS NÃO VACINADOS)
            const vSim = ex.vacina_status?.["Vacinado (Sim)"] || 0;
            const vNao = ex.vacina_status?.["Não Vacinado"] || 0;
            const vIgn = ex.vacina_status?.["Ignorado"] || 0;
            const vTot = vSim + vNao + vIgn;
            const vacPct = vTot > 0 ? ((vSim / vTot) * 100).toFixed(1) : "0.0";
            document.getElementById("covidVacPctTag").textContent = `${vacPct}% VACINADOS`;

            document.getElementById("covidVacSummaryStrip").innerHTML = `
                <div class="dda-mini-card">
                    <div class="lbl">Tomaram Vacina</div>
                    <div class="val" style="color: var(--emerald-neon);">${vSim.toLocaleString('pt-BR')}</div>
                </div>
                <div class="dda-mini-card">
                    <div class="lbl">Não Vacinados</div>
                    <div class="val" style="color: var(--rose-signal);">${vNao.toLocaleString('pt-BR')}</div>
                </div>
                <div class="dda-mini-card">
                    <div class="lbl">Ignorado / N.I.</div>
                    <div class="val" style="color: var(--text-secondary);">${vIgn.toLocaleString('pt-BR')}</div>
                </div>
            `;

            const ctxVac = document.getElementById("chartCovidVacStatus").getContext("2d");
            if (charts.covidVacStatus) charts.covidVacStatus.destroy();

            charts.covidVacStatus = new Chart(ctxVac, {
                type: 'doughnut',
                data: {
                    labels: ['Vacinado (Sim)', 'Não Vacinado', 'Ignorado / N.I.'],
                    datasets: [{
                        data: [vSim, vNao, vIgn],
                        backgroundColor: ['#00ff9d', '#f43f5e', '#64748b'],
                        borderColor: '#070d17',
                        borderWidth: 4,
                        hoverOffset: 8
                    }]
                },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    cutout: '64%',
                    animation: { duration: 650, easing: 'easeOutQuart' },
                    plugins: {
                        legend: { position: 'bottom', labels: { color: '#e2e8f0', padding: 14, font: { family: "'Plus Jakarta Sans', sans-serif", size: 11.5 } } },
                        tooltip: {
                            ...HUD_TOOLTIP,
                            callbacks: {
                                label: (item) => ` ${item.label}: ${item.raw.toLocaleString('pt-BR')} (${vTot > 0 ? ((item.raw / vTot) * 100).toFixed(1) : 0}%)`
                            }
                        },
                        datalabels: {
                            color: '#03060b',
                            font: { family: "'JetBrains Mono', monospace", size: 10.5, weight: '800' },
                            display: (ctx) => vTot > 0 && (ctx.dataset.data[ctx.dataIndex] / vTot) >= 0.04,
                            formatter: (v) => `${((v / vTot) * 100).toFixed(1)}%\n${v}`
                        }
                    }
                }
            });

            // 4. DOSES APLICADAS (1 DOSE VS MAIS DE 1 DOSE + DETALHAMENTO POR QUANTIDADE)
            const dResumo = ex.vacina_doses_resumo || {};
            const dDet = ex.vacina_doses_detalhe || {};
            const d1 = dResumo["1 Dose"] || 0;
            const d2Plus = dResumo["Mais de 1 Dose (2+)"] || 0;
            const dNI = dResumo["Vacinado (Dose N.I.)"] || 0;

            document.getElementById("covidDosesSummaryStrip").innerHTML = `
                <div class="dda-mini-card">
                    <div class="lbl">1 Dose</div>
                    <div class="val" style="color: var(--cyan-bright);">${d1.toLocaleString('pt-BR')}</div>
                </div>
                <div class="dda-mini-card">
                    <div class="lbl">Mais de 1 Dose (2+)</div>
                    <div class="val" style="color: var(--emerald-neon);">${d2Plus.toLocaleString('pt-BR')}</div>
                </div>
                <div class="dda-mini-card">
                    <div class="lbl">Vacinado (Dose N.I.)</div>
                    <div class="val" style="color: var(--amber-signal);">${dNI.toLocaleString('pt-BR')}</div>
                </div>
            `;

            const detLabels = ['1 Dose', '2 Doses', '3 Doses (c/ Reforço)', '4+ Doses (c/ 2º Reforço)', 'Vacinado (Dose N.I.)'];
            const detVals = detLabels.map(k => dDet[k] || 0);

            const ctxDoses = document.getElementById("chartCovidDoses").getContext("2d");
            if (charts.covidDoses) charts.covidDoses.destroy();

            charts.covidDoses = new Chart(ctxDoses, {
                type: 'bar',
                data: {
                    labels: ['1 Dose', '2 Doses', '3 Doses', '4+ Doses', 'Dose N.I.'],
                    datasets: [{
                        label: 'Pacientes Vacinados',
                        data: detVals,
                        backgroundColor: [
                            'rgba(56, 189, 248, 0.78)',
                            'rgba(16, 185, 129, 0.78)',
                            'rgba(0, 255, 157, 0.85)',
                            'rgba(45, 212, 191, 0.85)',
                            'rgba(245, 158, 11, 0.75)'
                        ],
                        borderColor: ['#38bdf8', '#10b981', '#00ff9d', '#2dd4bf', '#f59e0b'],
                        borderWidth: 1,
                        borderRadius: 6
                    }]
                },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    animation: { duration: 600, easing: 'easeOutQuart' },
                    layout: { padding: { top: 24 } },
                    plugins: {
                        legend: { display: false },
                        tooltip: {
                            ...HUD_TOOLTIP,
                            callbacks: {
                                title: (items) => detLabels[items[0].dataIndex],
                                label: (item) => ` ${item.raw.toLocaleString('pt-BR')} casos (${vSim > 0 ? ((item.raw / vSim) * 100).toFixed(1) : 0}% dos vacinados)`
                            }
                        },
                        datalabels: {
                            color: '#f8fafc',
                            anchor: 'end',
                            align: 'top',
                            offset: 3,
                            font: { family: "'JetBrains Mono', monospace", size: 10.5, weight: '700' },
                            formatter: (v) => v > 0 ? v.toLocaleString('pt-BR') : '0'
                        }
                    },
                    scales: {
                        x: { grid: { display: false }, ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 10 } } },
                        y: { beginAtZero: true, grid: { color: 'rgba(255, 255, 255, 0.04)' }, ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 10 } } }
                    }
                }
            });
        }

        function toggleTabAvailability(prefix, allowed, noticeHtml = "") {
            const nEl = document.getElementById(`${prefix}Notice`);
            const cEl = document.getElementById(`${prefix}Content`);
            if (!allowed) {
                nEl.innerHTML = noticeHtml;
                nEl.style.display = "block";
                cEl.style.display = "none";
                return false;
            }
            nEl.innerHTML = "";
            nEl.style.display = "none";
            cEl.style.display = "grid";
            return true;
        }

        // =====================================================================
        // TAB 1: OVERVIEW (EVOLUTION WAVE + RANKING)
        // =====================================================================
        function renderOverviewTab() {
            const years = EPIDEMIO_DATA.metadados.anos_disponiveis;
            const ctxEvol = document.getElementById("chartEvolution").getContext("2d");
            if (charts.evolution) charts.evolution.destroy();

            const clsActive = hasClassif(currentDisease);
            const arb = isArbovirose(currentDisease);
            let evolDatasets = [];

            if (clsActive) {
                const activeKeys = getActiveClassifs(currentDisease);
                evolDatasets = activeKeys.map(ck => {
                    const meta = CLS_META[ck];
                    const gFill = ctxEvol.createLinearGradient(0, 0, 0, 320);
                    gFill.addColorStop(0, meta.fillTop);
                    gFill.addColorStop(1, "rgba(0, 0, 0, 0)");
                    return {
                        label: meta.label,
                        data: years.map(y => getClassifCountForPeriod(currentDisease, y, ck)),
                        borderColor: meta.color,
                        borderWidth: 2.3,
                        backgroundColor: gFill,
                        fill: activeKeys.length <= 2,
                        tension: 0.36,
                        pointBackgroundColor: years.map(y => y === currentYear ? '#ffffff' : meta.color),
                        pointBorderColor: meta.color,
                        pointBorderWidth: 1.8,
                        pointRadius: years.map(y => y === currentYear ? 5.5 : 3),
                        pointHoverRadius: 6.5
                    };
                });

                if (arb && activeKeys.includes("confirmado") && activeKeys.includes("sem_resultado")) {
                    evolDatasets.unshift({
                        label: "Casos Prováveis (Conf. + S/Res)",
                        data: years.map(y =>
                            getClassifCountForPeriod(currentDisease, y, "confirmado") +
                            getClassifCountForPeriod(currentDisease, y, "sem_resultado")
                        ),
                        borderColor: "#38bdf8",
                        borderWidth: 2,
                        borderDash: [6, 4],
                        backgroundColor: "transparent",
                        fill: false,
                        tension: 0.36,
                        pointRadius: 2.5,
                        pointBackgroundColor: "#38bdf8",
                        pointHoverRadius: 6
                    });
                }
            } else {
                const evolValues = years.map(y => getCountForPeriod(currentDisease, y));
                const gradFill = ctxEvol.createLinearGradient(0, 0, 0, 340);
                gradFill.addColorStop(0, "rgba(0, 255, 157, 0.42)");
                gradFill.addColorStop(0.55, "rgba(6, 182, 212, 0.16)");
                gradFill.addColorStop(1, "rgba(6, 182, 212, 0.0)");

                const lineGrad = ctxEvol.createLinearGradient(0, 0, ctxEvol.canvas.width || 600, 0);
                lineGrad.addColorStop(0, "#10b981");
                lineGrad.addColorStop(0.5, "#00ff9d");
                lineGrad.addColorStop(1, "#38bdf8");

                evolDatasets = [{
                    label: currentDisease,
                    data: evolValues,
                    borderColor: lineGrad,
                    borderWidth: 2.5,
                    backgroundColor: gradFill,
                    fill: true,
                    tension: 0.38,
                    pointBackgroundColor: years.map(y => y === currentYear ? '#ffffff' : '#039147'),
                    pointBorderColor: '#00ff9d',
                    pointBorderWidth: 2,
                    pointRadius: years.map(y => y === currentYear ? 6 : 3.5),
                    pointHoverRadius: 7
                }];
            }

            charts.evolution = new Chart(ctxEvol, {
                type: 'line',
                data: { labels: years, datasets: evolDatasets },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    animation: { duration: 600, easing: 'easeOutQuart' },
                    layout: { padding: { top: clsActive ? 8 : 24, right: 14, left: 6 } },
                    interaction: { mode: 'index', intersect: false },
                    plugins: {
                        legend: {
                            display: clsActive,
                            position: 'top',
                            labels: { color: '#e2e8f0', boxWidth: 12, padding: 14, font: { family: "'Plus Jakarta Sans', sans-serif", size: 11 } }
                        },
                        tooltip: HUD_TOOLTIP,
                        datalabels: {
                            color: (ctx) => ctx.dataset.borderColor && typeof ctx.dataset.borderColor === 'string' ? ctx.dataset.borderColor : '#e2e8f0',
                            align: 'top',
                            anchor: 'end',
                            offset: 4,
                            clamp: true,
                            display: 'auto',
                            font: { family: "'JetBrains Mono', monospace", size: clsActive ? 8.5 : 9.5, weight: '600' },
                            formatter: (v, ctx) => {
                                if (clsActive && ctx.dataset.borderDash) return '';
                                return v > 0 ? v.toLocaleString('pt-BR') : '';
                            }
                        }
                    },
                    scales: {
                        x: {
                            grid: { color: 'rgba(255, 255, 255, 0.04)' },
                            ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 10 } }
                        },
                        y: {
                            beginAtZero: true,
                            grid: { color: 'rgba(255, 255, 255, 0.04)' },
                            ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 10 } }
                        }
                    }
                }
            });

            // Ranking Horizontal Bar Chart
            document.getElementById("rankingPeriodBadge").textContent = currentYear.includes("Consolidado") ? "2016–2027" : currentYear;

            const rankItems = [];
            for (const dName of Object.keys(EPIDEMIO_DATA.historico_macro)) {
                const cnt = getCountForPeriod(dName, currentYear);
                if (cnt > 0) rankItems.push({ name: dName, cnt });
            }
            rankItems.sort((a, b) => b.cnt - a.cnt);
            const top = rankItems.slice(0, 8);

            const ctxRank = document.getElementById("chartRanking").getContext("2d");
            if (charts.ranking) charts.ranking.destroy();

            charts.ranking = new Chart(ctxRank, {
                type: 'bar',
                data: {
                    labels: top.map(t => t.name.length > 22 ? t.name.substring(0, 20) + '…' : t.name),
                    datasets: [{
                        label: 'Notificações',
                        data: top.map(t => t.cnt),
                        backgroundColor: top.map((t, i) => t.name === currentDisease
                            ? 'rgba(0, 255, 157, 0.92)'
                            : (i % 2 === 0 ? 'rgba(16, 185, 129, 0.72)' : 'rgba(6, 182, 212, 0.72)')),
                        borderColor: top.map(t => t.name === currentDisease ? '#ffffff' : 'rgba(0, 255, 157, 0.35)'),
                        borderWidth: 1,
                        borderRadius: 6,
                        barThickness: 18
                    }]
                },
                options: {
                    indexAxis: 'y',
                    responsive: true,
                    maintainAspectRatio: false,
                    animation: { duration: 600, easing: 'easeOutQuart' },
                    layout: { padding: { right: 54 } },
                    plugins: {
                        legend: { display: false },
                        tooltip: HUD_TOOLTIP,
                        datalabels: {
                            color: '#f8fafc',
                            anchor: 'end',
                            align: 'right',
                            offset: 6,
                            font: { family: "'JetBrains Mono', monospace", size: 10.5, weight: '700' },
                            formatter: (v) => v.toLocaleString('pt-BR')
                        }
                    },
                    scales: {
                        x: {
                            beginAtZero: true,
                            grid: { color: 'rgba(255, 255, 255, 0.04)' },
                            ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 10 } }
                        },
                        y: {
                            grid: { display: false },
                            ticks: { color: '#e2e8f0', font: { family: "'Plus Jakarta Sans', sans-serif", size: 11 } }
                        }
                    }
                }
            });
        }

        // =====================================================================
        // TAB 2: SEMANA EPIDEMIOLÓGICA (SE 01 – SE 53)
        // =====================================================================
        function renderEpiweekTab() {
            if (!isDetailedYear()) {
                toggleTabAvailability("epiweek", false, buildNoticeHTML(
                    "RESTRIÇÃO TEMPORAL · 2000–2015",
                    "Curva por Semana Epidemiológica Disponível a partir de 2016",
                    `Os totais anuais de <strong>${currentYear}</strong> estão preservados na aba Visão Geral. A estratificação por Semana Epidemiológica (SE 01–53) está habilitada para os anos de 2016 a 2027 e Consolidado.`,
                    true
                ));
                return;
            }

            const fy = getFilteredYearData();
            const yd = fy ? fy.bucket : null;
            if (!yd || !yd.semana_epi) {
                toggleTabAvailability("epiweek", false, buildNoticeHTML(
                    "SEM DADOS SEMANAIS NO TABNET",
                    "Estratificação Semanal Não Disponibilizada para este Agravo",
                    `A base oficial do TabNet SES-RJ para <strong>${currentDisease}</strong> disponibiliza a série anual na aba Visão Geral.`,
                    false
                ));
                return;
            }

            const labels = Object.keys(yd.semana_epi);
            const values = Object.values(yd.semana_epi);
            const totalSE = values.reduce((a, b) => a + b, 0);

            if (totalSE === 0) {
                toggleTabAvailability("epiweek", false, buildNoticeHTML(
                    "ZERO NOTIFICAÇÕES",
                    `Sem Casos Registrados em ${currentYear}`,
                    `Não houve notificações de <strong>${currentDisease}</strong> para a seleção atual no período.`,
                    false
                ));
                return;
            }

            toggleTabAvailability("epiweek", true);

            const maxVal = Math.max(...values);
            const peakIdx = values.indexOf(maxVal);
            document.getElementById("sePeakBadge").textContent = `PICO: ${labels[peakIdx]} (${maxVal.toLocaleString('pt-BR')})`;

            const ctx = document.getElementById("chartEpiweek").getContext("2d");
            if (charts.epiweek) charts.epiweek.destroy();

            const hasCls = Boolean(fy.byClassif);
            let seDatasets = [];
            if (hasCls) {
                seDatasets = fy.activeKeys.map(ck => {
                    const meta = CLS_META[ck];
                    const arr = labels.map(se => fy.byClassif[ck]?.semana_epi?.[se] || 0);
                    const gFill = ctx.createLinearGradient(0, 0, 0, 320);
                    gFill.addColorStop(0, meta.fillTop);
                    gFill.addColorStop(1, "rgba(0,0,0,0)");
                    return {
                        label: meta.label,
                        data: arr,
                        borderColor: meta.color,
                        borderWidth: 2.1,
                        backgroundColor: gFill,
                        fill: fy.activeKeys.length <= 2,
                        tension: 0.34,
                        pointRadius: arr.map(v => v > 0 ? 2.5 : 0),
                        pointBackgroundColor: meta.color,
                        pointBorderColor: meta.color,
                        pointHoverRadius: 5.5
                    };
                });

                if (fy.arb && fy.activeKeys.includes("confirmado") && fy.activeKeys.includes("sem_resultado")) {
                    const provArr = labels.map(se =>
                        (fy.byClassif.confirmado?.semana_epi?.[se] || 0) +
                        (fy.byClassif.sem_resultado?.semana_epi?.[se] || 0)
                    );
                    seDatasets.unshift({
                        label: "Casos Prováveis (Conf. + S/Res)",
                        data: provArr,
                        borderColor: "#38bdf8",
                        borderWidth: 2,
                        borderDash: [5, 4],
                        backgroundColor: "transparent",
                        fill: false,
                        tension: 0.34,
                        pointRadius: 2,
                        pointBackgroundColor: "#38bdf8",
                        pointHoverRadius: 5.5
                    });
                }
            } else {
                const grad = ctx.createLinearGradient(0, 0, 0, 340);
                grad.addColorStop(0, "rgba(0, 255, 157, 0.45)");
                grad.addColorStop(0.5, "rgba(6, 182, 212, 0.22)");
                grad.addColorStop(1, "rgba(6, 182, 212, 0.0)");
                seDatasets = [{
                    label: `Casos por SE (${currentDisease})`,
                    data: values,
                    borderColor: '#00ff9d',
                    borderWidth: 2.2,
                    backgroundColor: grad,
                    fill: true,
                    tension: 0.35,
                    pointRadius: values.map(v => v === maxVal ? 5.5 : (v > 0 ? 2.5 : 0)),
                    pointBackgroundColor: values.map(v => v === maxVal ? '#ffffff' : '#06b6d4'),
                    pointBorderColor: '#00ff9d',
                    pointHoverRadius: 6
                }];
            }

            charts.epiweek = new Chart(ctx, {
                type: 'line',
                data: { labels: labels.map(l => l.replace("SE ", "S")), datasets: seDatasets },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    animation: { duration: 600, easing: 'easeOutQuart' },
                    layout: { padding: { top: hasCls ? 8 : 24, right: 12 } },
                    interaction: { mode: 'index', intersect: false },
                    plugins: {
                        legend: {
                            display: hasCls,
                            position: 'top',
                            labels: { color: '#e2e8f0', boxWidth: 12, padding: 14, font: { family: "'Plus Jakarta Sans', sans-serif", size: 11 } }
                        },
                        tooltip: {
                            ...HUD_TOOLTIP,
                            callbacks: {
                                title: (items) => `Semana Epidemiológica ${items[0].label.replace("S", "")}`,
                                label: (item) => ` ${item.dataset.label}: ${item.raw.toLocaleString('pt-BR')}`
                            }
                        },
                        datalabels: {
                            color: (ctx) => typeof ctx.dataset.borderColor === 'string' ? ctx.dataset.borderColor : '#e2e8f0',
                            align: 'top',
                            anchor: 'end',
                            offset: 3,
                            display: 'auto',
                            clamp: true,
                            font: { family: "'JetBrains Mono', monospace", size: hasCls ? 8.5 : 9, weight: '600' },
                            formatter: (v, ctx) => {
                                if (hasCls && ctx.dataset.borderDash) return '';
                                return v > 0 ? v.toLocaleString('pt-BR') : '';
                            }
                        }
                    },
                    scales: {
                        x: {
                            grid: { color: 'rgba(255, 255, 255, 0.035)' },
                            ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 9 }, maxRotation: 0, autoSkip: true, maxTicksLimit: 18 }
                        },
                        y: {
                            beginAtZero: true,
                            grid: { color: 'rgba(255, 255, 255, 0.04)' },
                            ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 10 } }
                        }
                    }
                }
            });

            const thead = document.getElementById("theadEpiweek");
            const tbody = document.querySelector("#tableEpiweek tbody");
            tbody.innerHTML = "";

            if (hasCls && fy.arb) {
                thead.innerHTML = `<tr><th>Semana</th><th style="color:#38bdf8;">Prováveis</th><th style="color:#fca5a5;">Conf.</th><th style="color:#fcd34d;">S/Res</th><th style="color:#6ee7b7;">Desc.</th><th>Total</th></tr>`;
                labels.forEach((seLbl, i) => {
                    const c = fy.byClassif.confirmado?.semana_epi?.[seLbl] || 0;
                    const s = fy.byClassif.sem_resultado?.semana_epi?.[seLbl] || 0;
                    const d = fy.byClassif.descartado?.semana_epi?.[seLbl] || 0;
                    const prov = c + s;
                    const totRow = values[i];
                    const tr = document.createElement("tr");
                    tr.innerHTML = `
                        <td style="font-family:var(--font-mono);font-weight:600;color:${totRow === maxVal ? 'var(--emerald-neon)' : '#fff'};">${seLbl}</td>
                        <td style="font-family:var(--font-mono);font-weight:700;color:${prov > 0 ? '#38bdf8' : 'var(--text-muted)'};">${prov.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);color:${c > 0 ? '#fca5a5' : 'var(--text-muted)'};">${c.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);color:${s > 0 ? '#fcd34d' : 'var(--text-muted)'};">${s.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);color:${d > 0 ? '#6ee7b7' : 'var(--text-muted)'};">${d.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);font-weight:700;color:#fff;">${totRow.toLocaleString('pt-BR')}</td>
                    `;
                    tbody.appendChild(tr);
                });
            } else if (hasCls) {
                thead.innerHTML = `<tr><th>Semana</th><th style="color:#fca5a5;">Conf.</th><th style="color:#6ee7b7;">Desc.</th><th style="color:#fcd34d;">S/Res</th><th>Total</th></tr>`;
                labels.forEach((seLbl, i) => {
                    const c = fy.byClassif.confirmado?.semana_epi?.[seLbl] || 0;
                    const d = fy.byClassif.descartado?.semana_epi?.[seLbl] || 0;
                    const s = fy.byClassif.sem_resultado?.semana_epi?.[seLbl] || 0;
                    const totRow = values[i];
                    const tr = document.createElement("tr");
                    tr.innerHTML = `
                        <td style="font-family:var(--font-mono);font-weight:600;color:${totRow === maxVal ? 'var(--emerald-neon)' : '#fff'};">${seLbl}</td>
                        <td style="font-family:var(--font-mono);color:${c > 0 ? '#fca5a5' : 'var(--text-muted)'};">${c.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);color:${d > 0 ? '#6ee7b7' : 'var(--text-muted)'};">${d.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);color:${s > 0 ? '#fcd34d' : 'var(--text-muted)'};">${s.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);font-weight:700;color:#fff;">${totRow.toLocaleString('pt-BR')}</td>
                    `;
                    tbody.appendChild(tr);
                });
            } else {
                thead.innerHTML = `<tr><th>Semana</th><th>Casos</th><th>Concentração (%)</th></tr>`;
                labels.forEach((seLbl, i) => {
                    const v = values[i];
                    const pct = ((v / totalSE) * 100).toFixed(1);
                    const tr = document.createElement("tr");
                    tr.innerHTML = `
                        <td style="font-family: var(--font-mono); font-weight: 600; color: ${v === maxVal ? 'var(--emerald-neon)' : '#fff'};">${seLbl}</td>
                        <td style="font-family: var(--font-mono); font-weight: ${v > 0 ? '600' : '400'}; color: ${v > 0 ? '#fff' : 'var(--text-muted)'};">${v.toLocaleString('pt-BR')}</td>
                        <td>
                            <div style="display:flex;align-items:center;gap:8px;">
                                <span style="font-family:var(--font-mono);width:42px;font-size:11px;">${pct}%</span>
                                <div class="progress-track" style="flex:1;">
                                    <div class="progress-fill cyan" style="width:${Math.min(100, (v / maxVal) * 100)}%;"></div>
                                </div>
                            </div>
                        </td>
                    `;
                    tbody.appendChild(tr);
                });
            }
        }

        // =====================================================================
        // TAB 3: SAZONALIDADE (MÊS A MÊS)
        // =====================================================================
        function renderSeasonalityTab() {
            if (!isDetailedYear()) {
                toggleTabAvailability("seasonality", false, buildNoticeHTML(
                    "RESTRIÇÃO TEMPORAL · 2000–2015",
                    "Sazonalidade Mensal Disponível a partir de 2016",
                    `Para o ano <strong>${currentYear}</strong>, os totais históricos estão preservados na Visão Geral. Selecione qualquer ano de 2016 a 2027 ou o Consolidado para explorar a sazonalidade mensal.`,
                    true
                ));
                return;
            }

            const fy = getFilteredYearData();
            const yd = fy ? fy.bucket : null;
            if (!yd || !yd.mes) {
                toggleTabAvailability("seasonality", false, buildNoticeHTML(
                    "DADO ANUAL",
                    "Detalhamento Mensal Não Disponível para este Agravo",
                    `Consulte a série histórica completa (2000–2027) de <strong>${currentDisease}</strong> na aba Visão Geral.`,
                    false
                ));
                return;
            }

            const months = Object.keys(yd.mes);
            const vals = Object.values(yd.mes);
            const totalM = vals.reduce((a, b) => a + b, 0);

            if (totalM === 0) {
                toggleTabAvailability("seasonality", false, buildNoticeHTML(
                    "ZERO NOTIFICAÇÕES",
                    `Sem Registros Mensais em ${currentYear}`,
                    `Não há casos para a seleção atual no período.`,
                    false
                ));
                return;
            }

            toggleTabAvailability("seasonality", true);
            const maxVal = Math.max(...vals);
            const hasCls = Boolean(fy.byClassif);

            const ctx = document.getElementById("chartSeasonality").getContext("2d");
            if (charts.seasonality) charts.seasonality.destroy();

            const mesDatasets = hasCls
                ? fy.activeKeys.map(ck => {
                    const meta = CLS_META[ck];
                    return {
                        label: meta.label,
                        data: months.map(m => fy.byClassif[ck]?.mes?.[m] || 0),
                        backgroundColor: meta.bg,
                        borderColor: meta.color,
                        borderWidth: 1,
                        borderRadius: 5
                    };
                })
                : [{
                    label: 'Notificações',
                    data: vals,
                    backgroundColor: vals.map(v => v === maxVal && v > 0 ? '#00ff9d' : 'rgba(16, 185, 129, 0.62)'),
                    borderColor: vals.map(v => v === maxVal && v > 0 ? '#ffffff' : '#00ff9d'),
                    borderWidth: 1,
                    borderRadius: 6
                }];

            charts.seasonality = new Chart(ctx, {
                type: 'bar',
                data: { labels: months.map(m => m.substring(0, 3)), datasets: mesDatasets },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    animation: { duration: 600, easing: 'easeOutQuart' },
                    layout: { padding: { top: hasCls ? 10 : 24 } },
                    interaction: { mode: 'index', intersect: false },
                    plugins: {
                        legend: {
                            display: hasCls,
                            position: 'top',
                            labels: { color: '#e2e8f0', boxWidth: 12, padding: 14, font: { family: "'Plus Jakarta Sans', sans-serif", size: 11 } }
                        },
                        tooltip: {
                            ...HUD_TOOLTIP,
                            callbacks: {
                                footer: (items) => {
                                    if (!hasCls || !fy.arb) return '';
                                    const mIdx = items[0].dataIndex;
                                    const mName = months[mIdx];
                                    const prov = (fy.byClassif.confirmado?.mes?.[mName] || 0) + (fy.byClassif.sem_resultado?.mes?.[mName] || 0);
                                    return `Casos Prováveis (Conf. + S/Res): ${prov.toLocaleString('pt-BR')}`;
                                }
                            }
                        },
                        datalabels: {
                            color: '#f8fafc',
                            anchor: 'end',
                            align: 'top',
                            offset: 2,
                            display: 'auto',
                            font: { family: "'JetBrains Mono', monospace", size: hasCls && fy.activeKeys.length > 1 ? 8.5 : 10, weight: '700' },
                            formatter: (v) => v > 0 ? v.toLocaleString('pt-BR') : ''
                        }
                    },
                    scales: {
                        x: { grid: { display: false }, ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 10.5 } } },
                        y: { beginAtZero: true, grid: { color: 'rgba(255, 255, 255, 0.04)' }, ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 10 } } }
                    }
                }
            });

            const thead = document.getElementById("theadSeasonality");
            const tbody = document.querySelector("#tableSeasonality tbody");
            tbody.innerHTML = "";

            if (hasCls && fy.arb) {
                thead.innerHTML = `<tr><th>Mês</th><th style="color:#38bdf8;">Prováveis</th><th style="color:#fca5a5;">Conf.</th><th style="color:#fcd34d;">S/Res</th><th style="color:#6ee7b7;">Desc.</th><th>Total</th></tr>`;
                months.forEach((m, idx) => {
                    const c = fy.byClassif.confirmado?.mes?.[m] || 0;
                    const s = fy.byClassif.sem_resultado?.mes?.[m] || 0;
                    const d = fy.byClassif.descartado?.mes?.[m] || 0;
                    const prov = c + s;
                    const count = vals[idx];
                    const tr = document.createElement("tr");
                    tr.innerHTML = `
                        <td style="font-weight:600;color:${count === maxVal && count > 0 ? 'var(--emerald-neon)' : '#fff'};">${m}</td>
                        <td style="font-family:var(--font-mono);font-weight:700;color:#38bdf8;">${prov.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);color:#fca5a5;">${c.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);color:#fcd34d;">${s.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);color:#6ee7b7;">${d.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);font-weight:700;color:#fff;">${count.toLocaleString('pt-BR')}</td>
                    `;
                    tbody.appendChild(tr);
                });
            } else if (hasCls) {
                thead.innerHTML = `<tr><th>Mês</th><th style="color:#fca5a5;">Conf.</th><th style="color:#6ee7b7;">Desc.</th><th style="color:#fcd34d;">S/Res</th><th>Total</th></tr>`;
                months.forEach((m, idx) => {
                    const c = fy.byClassif.confirmado?.mes?.[m] || 0;
                    const d = fy.byClassif.descartado?.mes?.[m] || 0;
                    const s = fy.byClassif.sem_resultado?.mes?.[m] || 0;
                    const count = vals[idx];
                    const tr = document.createElement("tr");
                    tr.innerHTML = `
                        <td style="font-weight:600;color:${count === maxVal && count > 0 ? 'var(--emerald-neon)' : '#fff'};">${m}</td>
                        <td style="font-family:var(--font-mono);color:#fca5a5;">${c.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);color:#6ee7b7;">${d.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);color:#fcd34d;">${s.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);font-weight:700;color:#fff;">${count.toLocaleString('pt-BR')}</td>
                    `;
                    tbody.appendChild(tr);
                });
            } else {
                thead.innerHTML = `<tr><th>Mês</th><th>Notificações</th><th>Participação (%)</th></tr>`;
                months.forEach((m, idx) => {
                    const count = vals[idx];
                    const pct = totalM > 0 ? ((count / totalM) * 100).toFixed(1) : "0.0";
                    const tr = document.createElement("tr");
                    tr.innerHTML = `
                        <td style="font-weight: 600; color: ${count === maxVal && count > 0 ? 'var(--emerald-neon)' : '#fff'};">${m}</td>
                        <td style="font-family: var(--font-mono); color: #fff;">${count.toLocaleString('pt-BR')}</td>
                        <td>
                            <div style="display:flex;align-items:center;gap:8px;">
                                <span style="font-family:var(--font-mono);width:42px;font-size:11px;">${pct}%</span>
                                <div class="progress-track" style="flex:1;">
                                    <div class="progress-fill" style="width:${pct}%;"></div>
                                </div>
                            </div>
                        </td>
                    `;
                    tbody.appendChild(tr);
                });
            }
        }

        // =====================================================================
        // TAB 4: TERRITÓRIO (BAIRROS)
        // =====================================================================
        function renderNeighborhoodTab() {
            if (!isDetailedYear()) {
                toggleTabAvailability("neighborhood", false, buildNoticeHTML(
                    "RESTRIÇÃO TEMPORAL · 2000–2015",
                    "Estratificação Territorial Disponível a partir de 2016",
                    `Selecione um ano entre 2016 e 2027 ou o Consolidado para visualizar o ranking de bairros de Itatiaia.`,
                    true
                ));
                return;
            }

            const fy = getFilteredYearData();
            const yd = fy ? fy.bucket : null;
            const entries = yd && yd.bairros ? Object.entries(yd.bairros).filter(e => e[1] > 0).sort((a, b) => b[1] - a[1]) : [];

            if (entries.length === 0) {
                toggleTabAvailability("neighborhood", false, buildNoticeHTML(
                    "TERRITÓRIO INDISPONÍVEL NA FONTE",
                    "Sem Estratificação por Bairro para este Agravo / Período",
                    `A base pública consultada para <strong>${currentDisease}</strong> em <strong>${currentYear}</strong> não disponibiliza registros discriminados por bairro de residência para a seleção atual.`,
                    false
                ));
                return;
            }

            toggleTabAvailability("neighborhood", true);
            const top12 = entries.slice(0, 12);
            const totalB = entries.reduce((acc, cur) => acc + cur[1], 0);
            document.getElementById("bairrosCountBadge").textContent = `${entries.length} Bairros`;

            const hasCls = Boolean(fy.byClassif);
            const multiCls = hasCls && fy.activeKeys.length > 1;
            const ctx = document.getElementById("chartBairros").getContext("2d");
            if (charts.bairros) charts.bairros.destroy();

            const bDatasets = hasCls
                ? fy.activeKeys.map(ck => {
                    const meta = CLS_META[ck];
                    return {
                        label: meta.label,
                        data: top12.map(([bName]) => fy.byClassif[ck]?.bairros?.[bName] || 0),
                        backgroundColor: meta.bg,
                        borderColor: meta.color,
                        borderWidth: 1,
                        borderRadius: 4
                    };
                })
                : [{
                    label: 'Notificações',
                    data: top12.map(b => b[1]),
                    backgroundColor: top12.map((_, i) => i < 3 ? 'rgba(0, 255, 157, 0.82)' : 'rgba(6, 182, 212, 0.72)'),
                    borderColor: top12.map((_, i) => i < 3 ? '#00ff9d' : '#38bdf8'),
                    borderWidth: 1,
                    borderRadius: 6
                }];

            charts.bairros = new Chart(ctx, {
                type: 'bar',
                data: { labels: top12.map(b => b[0]), datasets: bDatasets },
                options: {
                    indexAxis: 'y',
                    responsive: true,
                    maintainAspectRatio: false,
                    animation: { duration: 600, easing: 'easeOutQuart' },
                    layout: { padding: { right: 54 } },
                    onClick: (_, elements) => {
                        if (elements && elements.length > 0 && top12[elements[0].index]) {
                            selectNeighborhood(top12[elements[0].index][0]);
                        }
                    },
                    onHover: (event, elements) => {
                        if (event?.native?.target) {
                            event.native.target.style.cursor = elements.length > 0 ? 'pointer' : 'default';
                        }
                    },
                    plugins: {
                        legend: {
                            display: hasCls,
                            position: 'top',
                            labels: { color: '#e2e8f0', boxWidth: 12, padding: 12, font: { family: "'Plus Jakarta Sans', sans-serif", size: 11 } }
                        },
                        tooltip: HUD_TOOLTIP,
                        datalabels: {
                            color: '#f8fafc',
                            anchor: multiCls ? 'center' : 'end',
                            align: multiCls ? 'center' : 'right',
                            offset: multiCls ? 0 : 6,
                            display: multiCls ? (ctx) => ctx.dataset.data[ctx.dataIndex] > 0 && 'auto' : true,
                            font: { family: "'JetBrains Mono', monospace", size: multiCls ? 9.5 : 10.5, weight: '700' },
                            formatter: (v) => v > 0 ? v.toLocaleString('pt-BR') : ''
                        }
                    },
                    scales: {
                        x: { stacked: multiCls, beginAtZero: true, grid: { color: 'rgba(255, 255, 255, 0.04)' }, ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 10 } } },
                        y: { stacked: multiCls, grid: { display: false }, ticks: { color: '#e2e8f0', font: { size: 11 } } }
                    }
                }
            });

            lastNeighborhoodState = { fy, entries };
            renderNeighborhoodMonthChart(fy, entries);
            renderNeighborhoodTable(fy, entries, totalB);
        }

        function renderNeighborhoodTable(fy, entries, totalB) {
            const hasCls = Boolean(fy.byClassif);
            const thead = document.getElementById("theadBairros");
            const tbody = document.querySelector("#tableBairros tbody");
            tbody.innerHTML = "";

            const bindRowClick = (tr, bName) => {
                tr.classList.add("row-clickable");
                if (selectedNeighborhood === bName) tr.classList.add("row-selected");
                tr.title = `Clique para visualizar a evolução mensal de ${bName}`;
                tr.onclick = () => selectNeighborhood(bName);
            };

            if (hasCls && fy.arb) {
                thead.innerHTML = `<tr><th>#</th><th>Bairro</th><th style="color:#38bdf8;">Prov.</th><th style="color:#fca5a5;">Conf.</th><th style="color:#fcd34d;">S/Res</th><th style="color:#6ee7b7;">Desc.</th><th>Total</th></tr>`;
                entries.forEach(([bName, bCount], index) => {
                    const c = fy.byClassif.confirmado?.bairros?.[bName] || 0;
                    const s = fy.byClassif.sem_resultado?.bairros?.[bName] || 0;
                    const d = fy.byClassif.descartado?.bairros?.[bName] || 0;
                    const tr = document.createElement("tr");
                    tr.innerHTML = `
                        <td class="rank-col">${String(index + 1).padStart(2, '0')}</td>
                        <td style="font-weight:600;color:#fff;">${bName}</td>
                        <td style="font-family:var(--font-mono);font-weight:700;color:#38bdf8;">${(c + s).toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);color:#fca5a5;">${c.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);color:#fcd34d;">${s.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);color:#6ee7b7;">${d.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);font-weight:700;color:#fff;">${bCount.toLocaleString('pt-BR')}</td>
                    `;
                    bindRowClick(tr, bName);
                    tbody.appendChild(tr);
                });
            } else if (hasCls) {
                thead.innerHTML = `<tr><th>#</th><th>Bairro</th><th style="color:#fca5a5;">Conf.</th><th style="color:#6ee7b7;">Desc.</th><th style="color:#fcd34d;">S/Res</th><th>Total</th></tr>`;
                entries.forEach(([bName, bCount], index) => {
                    const c = fy.byClassif.confirmado?.bairros?.[bName] || 0;
                    const d = fy.byClassif.descartado?.bairros?.[bName] || 0;
                    const s = fy.byClassif.sem_resultado?.bairros?.[bName] || 0;
                    const tr = document.createElement("tr");
                    tr.innerHTML = `
                        <td class="rank-col">${String(index + 1).padStart(2, '0')}</td>
                        <td style="font-weight:600;color:#fff;">${bName}</td>
                        <td style="font-family:var(--font-mono);color:#fca5a5;">${c.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);color:#6ee7b7;">${d.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);color:#fcd34d;">${s.toLocaleString('pt-BR')}</td>
                        <td style="font-family:var(--font-mono);font-weight:700;color:#fff;">${bCount.toLocaleString('pt-BR')}</td>
                    `;
                    bindRowClick(tr, bName);
                    tbody.appendChild(tr);
                });
            } else {
                thead.innerHTML = `<tr><th>#</th><th>Bairro</th><th>Casos</th><th>Carga (%)</th></tr>`;
                entries.forEach(([bName, bCount], index) => {
                    const pct = ((bCount / totalB) * 100).toFixed(1);
                    const tr = document.createElement("tr");
                    tr.innerHTML = `
                        <td class="rank-col">${String(index + 1).padStart(2, '0')}</td>
                        <td style="font-weight:600;color:#fff;">${bName}</td>
                        <td style="font-family:var(--font-mono);color:#fff;">${bCount.toLocaleString('pt-BR')}</td>
                        <td>
                            <div style="display:flex;align-items:center;gap:8px;">
                                <span style="font-family:var(--font-mono);width:42px;font-size:11px;">${pct}%</span>
                                <div class="progress-track" style="flex:1;">
                                    <div class="progress-fill cyan" style="width:${pct}%;"></div>
                                </div>
                            </div>
                        </td>
                    `;
                    bindRowClick(tr, bName);
                    tbody.appendChild(tr);
                });
            }
        }

        function selectNeighborhood(bName) {
            if (!bName) return;
            selectedNeighborhood = bName;
            if (lastNeighborhoodState) {
                const totalB = lastNeighborhoodState.entries.reduce((acc, cur) => acc + cur[1], 0);
                renderNeighborhoodMonthChart(lastNeighborhoodState.fy, lastNeighborhoodState.entries);
                renderNeighborhoodTable(lastNeighborhoodState.fy, lastNeighborhoodState.entries, totalB);
            }
        }

        function getBairroMonthSeries(bucket, bName) {
            const mMap = bucket?.bairros_mes?.[bName] || {};
            return MESES_LIST.map(m => Number(mMap[m] || 0));
        }

        function hasBairroMesData(bucket, bName) {
            const mMap = bucket?.bairros_mes?.[bName];
            if (!mMap) return false;
            return Object.values(mMap).some(v => Number(v) > 0);
        }

        function renderNeighborhoodMonthChart(fy, entries) {
            const card = document.getElementById("neighborhoodMonthCard");
            const sel  = document.getElementById("neighborhoodMonthSelect");
            const badge = document.getElementById("neighborhoodMonthBadge");
            const strip = document.getElementById("neighborhoodMonthStrip");
            if (!card || !sel) return;

            const hasCls = Boolean(fy.byClassif);
            const validEntries = entries.filter(([bName]) => {
                if (hasBairroMesData(fy.bucket, bName)) return true;
                if (hasCls) {
                    return ["confirmado", "descartado", "sem_resultado"].some(ck => hasBairroMesData(fy.byClassif[ck], bName));
                }
                return false;
            });

            if (validEntries.length === 0) {
                card.style.display = "none";
                if (charts.bairrosMes) { charts.bairrosMes.destroy(); charts.bairrosMes = null; }
                return;
            }

            card.style.display = "block";
            if (!selectedNeighborhood || !validEntries.some(([b]) => b === selectedNeighborhood)) {
                selectedNeighborhood = validEntries[0][0];
            }

            sel.innerHTML = "";
            validEntries.forEach(([bName, bVal]) => {
                const opt = document.createElement("option");
                opt.value = bName;
                opt.textContent = `${bName} (${bVal.toLocaleString('pt-BR')})`;
                if (bName === selectedNeighborhood) opt.selected = true;
                sel.appendChild(opt);
            });

            const bSel = selectedNeighborhood;
            const totalFilteredB = getBairroMonthSeries(fy.bucket, bSel).reduce((a, c) => a + c, 0);

            if (hasCls) {
                const cArr = getBairroMonthSeries(fy.byClassif.confirmado, bSel);
                const sArr = getBairroMonthSeries(fy.byClassif.sem_resultado, bSel);
                const dArr = getBairroMonthSeries(fy.byClassif.descartado, bSel);
                const cSum = cArr.reduce((a, x) => a + x, 0);
                const sSum = sArr.reduce((a, x) => a + x, 0);
                const dSum = dArr.reduce((a, x) => a + x, 0);
                const totAll = cSum + sSum + dSum;

                badge.textContent = `${bSel.toUpperCase()} · ${totalFilteredB.toLocaleString('pt-BR')} CASOS`;
                strip.style.display = "grid";
                strip.innerHTML = (fy.arb ? `
                    <div class="dda-mini-card">
                        <div class="lbl">Casos Prováveis</div>
                        <div class="val" style="color: #38bdf8;">${(cSum + sSum).toLocaleString('pt-BR')}</div>
                    </div>` : "") + `
                    <div class="dda-mini-card">
                        <div class="lbl">Confirmados</div>
                        <div class="val" style="color: #fca5a5;">${cSum.toLocaleString('pt-BR')}</div>
                    </div>
                    <div class="dda-mini-card">
                        <div class="lbl">Descartados</div>
                        <div class="val" style="color: #6ee7b7;">${dSum.toLocaleString('pt-BR')}</div>
                    </div>
                    <div class="dda-mini-card">
                        <div class="lbl">Sem Resultado</div>
                        <div class="val" style="color: #fcd34d;">${sSum.toLocaleString('pt-BR')}</div>
                    </div>
                    <div class="dda-mini-card">
                        <div class="lbl">Total no Bairro</div>
                        <div class="val" style="color: #ffffff;">${totAll.toLocaleString('pt-BR')}</div>
                    </div>
                `;
            } else {
                badge.textContent = `${bSel.toUpperCase()} · ${totalFilteredB.toLocaleString('pt-BR')} CASOS`;
                strip.style.display = "none";
                strip.innerHTML = "";
            }

            const multiCls = hasCls && fy.activeKeys.length > 1;
            const ctxBM = document.getElementById("chartBairrosMes").getContext("2d");
            if (charts.bairrosMes) charts.bairrosMes.destroy();

            let datasets = [];
            if (hasCls) {
                if (fy.arb && fy.activeKeys.includes("confirmado") && fy.activeKeys.includes("sem_resultado")) {
                    const cArr = getBairroMonthSeries(fy.byClassif.confirmado, bSel);
                    const sArr = getBairroMonthSeries(fy.byClassif.sem_resultado, bSel);
                    datasets.push({
                        type: 'line',
                        label: 'Casos Prováveis (Conf. + S/Res)',
                        data: MESES_LIST.map((_, i) => cArr[i] + sArr[i]),
                        borderColor: '#38bdf8',
                        backgroundColor: 'rgba(56, 189, 248, 0.14)',
                        borderWidth: 2,
                        borderDash: [5, 4],
                        tension: 0.34,
                        pointRadius: 3.5,
                        pointBackgroundColor: '#38bdf8',
                        fill: false,
                        order: 0
                    });
                }
                fy.activeKeys.forEach(ck => {
                    const meta = CLS_META[ck];
                    datasets.push({
                        type: 'bar',
                        label: meta.label,
                        data: getBairroMonthSeries(fy.byClassif[ck], bSel),
                        backgroundColor: meta.bg,
                        borderColor: meta.color,
                        borderWidth: 1,
                        borderRadius: 4,
                        stack: 'bm',
                        order: 1
                    });
                });
            } else {
                const vals = getBairroMonthSeries(fy.bucket, bSel);
                const maxVal = Math.max(...vals, 1);
                datasets.push({
                    type: 'bar',
                    label: bSel,
                    data: vals,
                    backgroundColor: vals.map(v => v === maxVal && v > 0 ? 'rgba(0, 255, 157, 0.85)' : 'rgba(6, 182, 212, 0.72)'),
                    borderColor: vals.map(v => v === maxVal && v > 0 ? '#00ff9d' : '#38bdf8'),
                    borderWidth: 1,
                    borderRadius: 6
                });
            }

            charts.bairrosMes = new Chart(ctxBM, {
                type: 'bar',
                data: { labels: MESES_LIST.map(m => m.slice(0, 3).toUpperCase()), datasets },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    animation: { duration: 550, easing: 'easeOutQuart' },
                    layout: { padding: { top: 26 } },
                    plugins: {
                        legend: {
                            display: hasCls,
                            position: 'top',
                            labels: { color: '#e2e8f0', boxWidth: 12, padding: 14, font: { family: "'Plus Jakarta Sans', sans-serif", size: 11 } }
                        },
                        tooltip: HUD_TOOLTIP,
                        datalabels: {
                            color: '#f8fafc',
                            anchor: (ctx) => ctx.dataset.type === 'line' ? 'end' : (multiCls ? 'center' : 'end'),
                            align: (ctx) => ctx.dataset.type === 'line' ? 'top' : (multiCls ? 'center' : 'top'),
                            offset: (ctx) => (multiCls && ctx.dataset.type !== 'line') ? 0 : 4,
                            display: (ctx) => ctx.dataset.data[ctx.dataIndex] > 0 && (multiCls ? 'auto' : true),
                            font: { family: "'JetBrains Mono', monospace", size: multiCls ? 9.5 : 10.5, weight: '700' },
                            formatter: (v) => v > 0 ? v.toLocaleString('pt-BR') : ''
                        }
                    },
                    scales: {
                        x: { stacked: multiCls, grid: { display: false }, ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 10.5 } } },
                        y: { stacked: multiCls, beginAtZero: true, grid: { color: 'rgba(255, 255, 255, 0.04)' }, ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 10 } } }
                    }
                }
            });
        }

        // =====================================================================
        // TAB 5: FAIXA ETÁRIA
        // =====================================================================
        function renderAgeTab() {
            if (!isDetailedYear()) {
                toggleTabAvailability("age", false, buildNoticeHTML(
                    "RESTRIÇÃO TEMPORAL · 2000–2015",
                    "Perfil Etário Disponível a partir de 2016",
                    `Selecione um ano entre 2016 e 2027 ou o Consolidado para explorar a distribuição por faixa etária.`,
                    true
                ));
                return;
            }

            const fy = getFilteredYearData();
            const yd = fy ? fy.bucket : null;
            const ageEntries = yd && yd.faixa_etaria
                ? Object.entries(yd.faixa_etaria).filter(e => e[0] !== "Total" && e[0] !== "0")
                : [];
            const totAge = ageEntries.reduce((a, b) => a + b[1], 0);

            if (totAge === 0) {
                toggleTabAvailability("age", false, buildNoticeHTML(
                    "SEM REGISTROS ETÁRIOS",
                    "Faixa Etária Indisponível para esta Seleção",
                    `Não há registros por faixa etária para <strong>${currentDisease}</strong> em <strong>${currentYear}</strong> para a seleção atual.`,
                    false
                ));
                return;
            }

            toggleTabAvailability("age", true);
            const hasCls = Boolean(fy.byClassif);
            const multiCls = hasCls && fy.activeKeys.length > 1;
            const ctx = document.getElementById("chartAge").getContext("2d");
            if (charts.age) charts.age.destroy();

            const ageDatasets = hasCls
                ? fy.activeKeys.map(ck => {
                    const meta = CLS_META[ck];
                    return {
                        label: meta.label,
                        data: ageEntries.map(([lbl]) => fy.byClassif[ck]?.faixa_etaria?.[lbl] || 0),
                        backgroundColor: meta.bg,
                        borderColor: meta.color,
                        borderWidth: 1,
                        borderRadius: 4
                    };
                })
                : [{
                    label: 'Notificações',
                    data: ageEntries.map(e => e[1]),
                    backgroundColor: 'rgba(16, 185, 129, 0.72)',
                    borderColor: '#00ff9d',
                    borderWidth: 1,
                    borderRadius: 6
                }];

            charts.age = new Chart(ctx, {
                type: 'bar',
                data: { labels: ageEntries.map(e => e[0]), datasets: ageDatasets },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    animation: { duration: 600, easing: 'easeOutQuart' },
                    layout: { padding: { top: hasCls ? 10 : 24 } },
                    interaction: { mode: 'index', intersect: false },
                    plugins: {
                        legend: {
                            display: hasCls,
                            position: 'top',
                            labels: { color: '#e2e8f0', boxWidth: 12, padding: 12, font: { family: "'Plus Jakarta Sans', sans-serif", size: 11 } }
                        },
                        tooltip: HUD_TOOLTIP,
                        datalabels: {
                            color: '#f8fafc',
                            anchor: multiCls ? 'center' : 'end',
                            align: multiCls ? 'center' : 'top',
                            offset: multiCls ? 0 : 3,
                            display: multiCls ? 'auto' : true,
                            font: { family: "'JetBrains Mono', monospace", size: multiCls ? 8.5 : 9.5, weight: '700' },
                            formatter: (v) => v > 0 ? v.toLocaleString('pt-BR') : ''
                        }
                    },
                    scales: {
                        x: { stacked: multiCls, grid: { display: false }, ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 9.5 } } },
                        y: { stacked: multiCls, beginAtZero: true, grid: { color: 'rgba(255, 255, 255, 0.04)' }, ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 10 } } }
                    }
                }
            });

            const pyr = document.getElementById("pyramidList");
            pyr.innerHTML = "";
            const maxV = Math.max(...ageEntries.map(e => e[1]), 1);
            ageEntries.forEach(([lbl, cnt]) => {
                const row = document.createElement("div");
                row.className = "pyramid-row";
                if (hasCls) {
                    const segs = fy.activeKeys.map(ck => {
                        const v = fy.byClassif[ck]?.faixa_etaria?.[lbl] || 0;
                        const w = ((v / maxV) * 100).toFixed(2);
                        return `<div style="width:${w}%;height:100%;background:${CLS_META[ck].color};" title="${CLS_META[ck].label}: ${v.toLocaleString('pt-BR')}"></div>`;
                    }).join("");
                    row.innerHTML = `
                        <div class="pyramid-lbl" title="${lbl}">${lbl}</div>
                        <div class="pyramid-stack-track">${segs}</div>
                        <div class="pyramid-val">${cnt.toLocaleString('pt-BR')}</div>
                    `;
                } else {
                    const w = ((cnt / maxV) * 100).toFixed(1);
                    row.innerHTML = `
                        <div class="pyramid-lbl" title="${lbl}">${lbl}</div>
                        <div class="pyramid-track"><div class="pyramid-bar" style="width:${w}%;"></div></div>
                        <div class="pyramid-val">${cnt.toLocaleString('pt-BR')}</div>
                    `;
                }
                pyr.appendChild(row);
            });
        }

        // =====================================================================
        // TAB 6: DISTRIBUIÇÃO POR SEXO (OU PLANO DE TRATAMENTO NO SIVEP-DDA)
        // =====================================================================
        function renderSexTab() {
            if (!isDetailedYear()) {
                toggleTabAvailability("sex", false, buildNoticeHTML(
                    "RESTRIÇÃO TEMPORAL · 2000–2015",
                    "Distribuição por Sexo Disponível a partir de 2016",
                    `Selecione um ano entre 2016 e 2027 ou o Consolidado para visualizar a distribuição por sexo.`,
                    true
                ));
                return;
            }

            const fy = getFilteredYearData();
            const yd = fy ? fy.bucket : null;
            if (!yd) {
                toggleTabAvailability("sex", false, buildNoticeHTML(
                    "DADO ANUAL",
                    "Estratificação por Sexo Não Disponível para este Agravo",
                    `Consulte os totais anuais de <strong>${currentDisease}</strong> na aba Visão Geral.`,
                    false
                ));
                return;
            }

            // Special honest view for SIVEP-DDA (GEA): Sexo isn't collected in the Google Sheet -> display real Plano de Tratamento A/B/C!
            if (yd.sexo_nao_aplicavel && yd.plano_tratamento) {
                const pEntries = Object.entries(yd.plano_tratamento).filter(e => e[1] > 0);
                const totP = pEntries.reduce((a, b) => a + b[1], 0);
                if (totP === 0) {
                    toggleTabAvailability("sex", false, buildNoticeHTML(
                        "ZERO NOTIFICAÇÕES",
                        `Sem Registros de GEA em ${currentYear}`,
                        `Não há atendimentos registrados na planilha SIVEP-DDA para o ano selecionado.`,
                        false
                    ));
                    return;
                }

                const nEl = document.getElementById("sexNotice");
                nEl.innerHTML = `
                    <div class="state-banner" style="padding: 16px 20px; margin-bottom: 14px;">
                        <span class="state-code">SIVEP-DDA · CAMPO SEXO NÃO COLETADO</span>
                        <p style="margin:0;">O formulário SIVEP-DDA da planilha municipal não inclui a variável <strong>Sexo</strong>. Para não omitir a análise clínica real, exibimos abaixo os <strong>Planos de Tratamento (A, B e C)</strong> registrados oficialmente na planilha.</p>
                    </div>
                `;
                nEl.style.display = "block";
                document.getElementById("sexContent").style.display = "grid";

                document.getElementById("sexChartTitle").textContent = "Planos de Tratamento (SIVEP-DDA)";
                document.getElementById("sexChartTag").textContent = "PLANILHA GOOGLE";
                document.getElementById("sexTableTitle").textContent = "Classificação Clínica SIVEP-DDA";
                document.getElementById("theadSex").innerHTML = `<tr><th>Categoria</th><th>Notificações</th><th>Proporção (%)</th></tr>`;

                renderDonutAndTable(
                    pEntries.map(e => e[0]),
                    pEntries.map(e => e[1]),
                    ['#00ff9d', '#38bdf8', '#f59e0b', '#64748b']
                );
                return;
            }

            const f = yd.sexo?.Feminino || 0;
            const m = yd.sexo?.Masculino || 0;
            const ign = yd.sexo?.Ignorado || 0;
            const tot = f + m + ign;

            if (tot === 0) {
                toggleTabAvailability("sex", false, buildNoticeHTML(
                    "ZERO NOTIFICAÇÕES",
                    `Sem Registros por Sexo em ${currentYear}`,
                    `Não há casos notificados de <strong>${currentDisease}</strong> para a seleção atual no período.`,
                    false
                ));
                return;
            }

            toggleTabAvailability("sex", true);
            const hasCls = Boolean(fy.byClassif);
            const multiCls = hasCls && fy.activeKeys.length > 1;
            const sexCats = [
                { key: "Feminino", label: "Feminino", val: f },
                { key: "Masculino", label: "Masculino", val: m },
                { key: "Ignorado", label: "Ignorado / N.I.", val: ign }
            ];

            if (multiCls) {
                document.getElementById("sexChartTitle").textContent = "Sexo Biológico por Classificação";
                document.getElementById("sexChartTag").textContent = "MÚLTIPLA ESCOLHA";
                document.getElementById("sexTableTitle").textContent = "Detalhamento por Sexo e Classificação";

                const ctx = document.getElementById("chartSexDonut").getContext("2d");
                if (charts.sex) charts.sex.destroy();
                charts.sex = new Chart(ctx, {
                    type: 'bar',
                    data: {
                        labels: sexCats.map(s => s.label),
                        datasets: fy.activeKeys.map(ck => {
                            const meta = CLS_META[ck];
                            return {
                                label: meta.label,
                                data: sexCats.map(s => fy.byClassif[ck]?.sexo?.[s.key] || 0),
                                backgroundColor: meta.bg,
                                borderColor: meta.color,
                                borderWidth: 1,
                                borderRadius: 6
                            };
                        })
                    },
                    options: {
                        responsive: true,
                        maintainAspectRatio: false,
                        animation: { duration: 600, easing: 'easeOutQuart' },
                        layout: { padding: { top: 18 } },
                        interaction: { mode: 'index', intersect: false },
                        plugins: {
                            legend: { position: 'top', labels: { color: '#e2e8f0', boxWidth: 12, padding: 12, font: { family: "'Plus Jakarta Sans', sans-serif", size: 11 } } },
                            tooltip: HUD_TOOLTIP,
                            datalabels: {
                                color: '#f8fafc', anchor: 'end', align: 'top', offset: 2,
                                font: { family: "'JetBrains Mono', monospace", size: 9.5, weight: '700' },
                                formatter: (v) => v > 0 ? v.toLocaleString('pt-BR') : ''
                            }
                        },
                        scales: {
                            x: { grid: { display: false }, ticks: { color: '#e2e8f0', font: { size: 11 } } },
                            y: { beginAtZero: true, grid: { color: 'rgba(255,255,255,0.04)' }, ticks: { color: '#94a3b8', font: { family: "'JetBrains Mono', monospace", size: 10 } } }
                        }
                    }
                });

                const thead = document.getElementById("theadSex");
                const tbody = document.querySelector("#tableSex tbody");
                tbody.innerHTML = "";
                if (fy.arb) {
                    thead.innerHTML = `<tr><th>Sexo</th><th style="color:#38bdf8;">Prov.</th><th style="color:#fca5a5;">Conf.</th><th style="color:#fcd34d;">S/Res</th><th style="color:#6ee7b7;">Desc.</th><th>Total</th></tr>`;
                    sexCats.forEach(s => {
                        const c = fy.byClassif.confirmado?.sexo?.[s.key] || 0;
                        const sr = fy.byClassif.sem_resultado?.sexo?.[s.key] || 0;
                        const d = fy.byClassif.descartado?.sexo?.[s.key] || 0;
                        const tr = document.createElement("tr");
                        tr.innerHTML = `
                            <td style="font-weight:700;color:#fff;">${s.label}</td>
                            <td style="font-family:var(--font-mono);font-weight:700;color:#38bdf8;">${(c+sr).toLocaleString('pt-BR')}</td>
                            <td style="font-family:var(--font-mono);color:#fca5a5;">${c.toLocaleString('pt-BR')}</td>
                            <td style="font-family:var(--font-mono);color:#fcd34d;">${sr.toLocaleString('pt-BR')}</td>
                            <td style="font-family:var(--font-mono);color:#6ee7b7;">${d.toLocaleString('pt-BR')}</td>
                            <td style="font-family:var(--font-mono);font-weight:700;color:#fff;">${s.val.toLocaleString('pt-BR')}</td>
                        `;
                        tbody.appendChild(tr);
                    });
                } else {
                    thead.innerHTML = `<tr><th>Sexo</th><th style="color:#fca5a5;">Conf.</th><th style="color:#6ee7b7;">Desc.</th><th style="color:#fcd34d;">S/Res</th><th>Total</th></tr>`;
                    sexCats.forEach(s => {
                        const c = fy.byClassif.confirmado?.sexo?.[s.key] || 0;
                        const d = fy.byClassif.descartado?.sexo?.[s.key] || 0;
                        const sr = fy.byClassif.sem_resultado?.sexo?.[s.key] || 0;
                        const tr = document.createElement("tr");
                        tr.innerHTML = `
                            <td style="font-weight:700;color:#fff;">${s.label}</td>
                            <td style="font-family:var(--font-mono);color:#fca5a5;">${c.toLocaleString('pt-BR')}</td>
                            <td style="font-family:var(--font-mono);color:#6ee7b7;">${d.toLocaleString('pt-BR')}</td>
                            <td style="font-family:var(--font-mono);color:#fcd34d;">${sr.toLocaleString('pt-BR')}</td>
                            <td style="font-family:var(--font-mono);font-weight:700;color:#fff;">${s.val.toLocaleString('pt-BR')}</td>
                        `;
                        tbody.appendChild(tr);
                    });
                }
                return;
            }

            const singleMeta = hasCls ? CLS_META[fy.activeKeys[0]] : null;
            document.getElementById("sexChartTitle").textContent = singleMeta
                ? `Proporção por Sexo (${singleMeta.label})`
                : "Proporção por Sexo Biológico";
            document.getElementById("sexChartTag").textContent = singleMeta ? singleMeta.label.toUpperCase() : "SES-RJ";
            document.getElementById("sexTableTitle").textContent = "Detalhamento por Sexo";
            document.getElementById("theadSex").innerHTML = `<tr><th>Categoria</th><th>Notificações</th><th>Proporção (%)</th></tr>`;

            const donutColors = singleMeta
                ? [singleMeta.color, '#38bdf8', '#64748b']
                : ['#00ff9d', '#38bdf8', '#64748b'];
            renderDonutAndTable(
                ['Feminino', 'Masculino', 'Ignorado / N.I.'],
                [f, m, ign],
                donutColors
            );
        }

        function renderDonutAndTable(labels, values, colors) {
            const tot = values.reduce((a, b) => a + b, 0);
            const ctx = document.getElementById("chartSexDonut").getContext("2d");
            if (charts.sex) charts.sex.destroy();

            charts.sex = new Chart(ctx, {
                type: 'doughnut',
                data: {
                    labels: labels,
                    datasets: [{
                        data: values,
                        backgroundColor: colors,
                        borderColor: '#070d17',
                        borderWidth: 4,
                        hoverOffset: 8
                    }]
                },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    cutout: '66%',
                    animation: { duration: 650, easing: 'easeOutQuart' },
                    plugins: {
                        legend: {
                            position: 'bottom',
                            labels: { color: '#e2e8f0', padding: 16, font: { family: "'Plus Jakarta Sans', sans-serif", size: 12 } }
                        },
                        tooltip: {
                            ...HUD_TOOLTIP,
                            callbacks: {
                                label: (item) => ` ${item.label}: ${item.raw.toLocaleString('pt-BR')} (${((item.raw / tot) * 100).toFixed(1)}%)`
                            }
                        },
                        datalabels: {
                            color: '#03060b',
                            font: { family: "'JetBrains Mono', monospace", size: 11, weight: '800' },
                            display: (ctx) => {
                                const val = ctx.dataset.data[ctx.dataIndex];
                                return tot > 0 && (val / tot) >= 0.04;
                            },
                            formatter: (v) => `${((v / tot) * 100).toFixed(1)}%\n${v.toLocaleString('pt-BR')}`
                        }
                    }
                }
            });

            const tbody = document.querySelector("#tableSex tbody");
            tbody.innerHTML = "";
            labels.forEach((lbl, idx) => {
                const v = values[idx];
                const pct = tot > 0 ? ((v / tot) * 100).toFixed(1) : "0.0";
                const tr = document.createElement("tr");
                tr.innerHTML = `
                    <td style="font-weight:700;color:${colors[idx]};">${lbl}</td>
                    <td style="font-family:var(--font-mono);color:#fff;">${v.toLocaleString('pt-BR')}</td>
                    <td style="font-family:var(--font-mono);">${pct}%</td>
                `;
                tbody.appendChild(tr);
            });
            const trTot = document.createElement("tr");
            trTot.innerHTML = `
                <td style="font-weight:800;color:#fff;border-top:1px solid rgba(0,255,157,0.3);">TOTAL</td>
                <td style="font-family:var(--font-mono);font-weight:800;color:var(--emerald-neon);border-top:1px solid rgba(0,255,157,0.3);">${tot.toLocaleString('pt-BR')}</td>
                <td style="font-family:var(--font-mono);font-weight:800;color:var(--emerald-neon);border-top:1px solid rgba(0,255,157,0.3);">100.0%</td>
            `;
            tbody.appendChild(trTot);
        }

        // =====================================================================
        // LIVE AUTOMATIC GOOGLE SHEETS SYNC FOR SIVEP-DDA (GEA)
        // =====================================================================
        function standardizeBairroJS(raw) {
            const u = (raw || "").trim().toUpperCase();
            if (!u || /^(IGNORADO|BRANCO|INDEFINIDO|N[AÃ]O INFORMADO|TOTAL)$/.test(u)) return null;
            if (/CAMPO ALEGRE/.test(u)) return "Campo Alegre";
            if (/JARDIM ITATIAIA|JD ITATIAIA/.test(u)) return "Jardim Itatiaia";
            if (/PENEDO/.test(u)) return "Penedo";
            if (/^CENTRO/.test(u)) return "Centro";
            if (/VILA ODETE|VL ODETE/.test(u)) return "Vila Odete";
            if (/NOVA CONQUISTA|NOVQA|OCNQUISTA/.test(u)) return "Nova Conquista";
            if (/VILA ESPERAN/.test(u)) return "Vila Esperança";
            if (/VILA PINHEIRO|VL PINHEIRO/.test(u)) return "Vila Pinheiro";
            if (/VILA MAGN/.test(u)) return "Vila Magnólia";
            if (/VILA MAIA/.test(u)) return "Vila Maia";
            if (/VILA FL[OÓ]RIDA|VILA FLORIDA/.test(u)) return "Vila Flórida";
            if (/VILA MARTINS/.test(u)) return "Vila Martins";
            if (/VILA NITER/.test(u)) return "Vila Niterói";
            if (/VILA PARA/.test(u)) return "Vila Paraíso";
            if (/MARECHAL JARDIM/.test(u)) return "Marechal Jardim";
            if (/CASAL GARCIA/.test(u)) return "Casal Garcia";
            if (/PAINEIRAS/.test(u)) return "Jardim Paineiras";
            if (/PARQUE NACIONAL/.test(u)) return "Parque Nacional";
            if (/OUTROS MUNIC/.test(u)) return "Outros Municípios";
            return raw.trim().toLowerCase().replace(/(?:^|\s)\S/g, a => a.toUpperCase());
        }

        function calcEpiWeekJS(year, month, day) {
            const dt = new Date(Date.UTC(year, month - 1, day));
            const jan1 = new Date(Date.UTC(year, 0, 1));
            const dow = jan1.getUTCDay();
            const startW1 = new Date(jan1.getTime() + ((dow <= 3 ? -dow : 7 - dow) * 86400000));
            const diffDays = Math.floor((dt - startW1) / 86400000);
            if (diffDays < 0) return 52;
            return Math.min(53, Math.floor(diffDays / 7) + 1);
        }

        function makeEmptyGeaBucket() {
            const mes = {}; MESES_LIST.forEach(m => mes[m] = 0);
            const se = {}; for (let i = 1; i <= 53; i++) se["SE " + String(i).padStart(2, '0')] = 0;
            return {
                mes, semana_epi: se,
                sexo: { Feminino: 0, Masculino: 0, Ignorado: 0 },
                sexo_nao_aplicavel: true,
                plano_tratamento: { "Plano A": 0, "Plano B": 0, "Plano C": 0, "Ignorado": 0 },
                zona: { "Urbana": 0, "Rural": 0 },
                faixa_etaria: { "< 1 ano": 0, "1 a 4 anos": 0, "5 a 9 anos": 0, "10 anos e mais": 0, "Ignorado": 0 },
                bairros: {},
                bairros_mes: {}
            };
        }

        function parseDdaDateJS(dtStr, defaultYear = String(Math.max(2026, Math.min(2027, new Date().getFullYear())))) {
            const s = (dtStr || "").trim();
            let m = s.match(/^(\d{1,2})\/(\d{1,2})\/(\d{2,4})$/);
            if (!m) m = s.match(/^(\d{1,2})\/(\d{2})(\d{4})$/);
            if (!m) return null;
            const dd = parseInt(m[1], 10);
            const mm = parseInt(m[2], 10);
            const yrRaw = m[3];
            let yyyy = yrRaw.length === 2 ? ("20" + yrRaw) : yrRaw;
            if (mm < 1 || mm > 12 || dd < 1 || dd > 31) return null;
            if (!ANOS_DETALHADOS.includes(yyyy)) yyyy = defaultYear;
            return { dd, mm, yyyy };
        }

        async function syncLiveGoogleSheet(manualClick = false) {
            const meta = EPIDEMIO_DATA.metadados || {};
            const baseUrl = meta.sivep_dda_base_url || (meta.sivep_dda_csv_url ? meta.sivep_dda_csv_url.replace(/\/pub\?.*$/, "") : "");
            if (!baseUrl) return;

            const pill = document.getElementById("liveSheetPill");
            const txt = document.getElementById("liveSheetText");
            if (manualClick && currentDisease === GEA_NAME) {
                pill.classList.add("visible");
                txt.textContent = "Verificando abas na planilha SIVEP-DDA...";
            }

            // Descobre novas abas (ex.: SEMANA 48, 49...) em tempo real via Vercel Serverless Function /api/dda-tabs
            let tabs = Array.isArray(meta.sivep_dda_tabs) ? meta.sivep_dda_tabs : [];
            try {
                const tResp = await fetch(`/api/dda-tabs?_cb=${Date.now()}`, { cache: "no-store" });
                if (tResp.ok) {
                    const tJson = await tResp.json();
                    if (Array.isArray(tJson.tabs) && tJson.tabs.length > 0) {
                        tabs = tJson.tabs.filter(t => /^SEMANA\s*\d{1,2}$/i.test((t.name || "").trim()));
                        EPIDEMIO_DATA.metadados.sivep_dda_tabs = tabs;
                    }
                }
            } catch (_) {
                // Ambiente local file:// -> usa lista de abas embutida normalmente
            }
            if (!tabs || tabs.length === 0) return;

            if (manualClick && currentDisease === GEA_NAME) {
                txt.textContent = `Sincronizando ${tabs.length} semanas do Google Sheets...`;
            }

            try {
                const cb = Date.now();
                const tabPayloads = [];
                const BATCH = 8;
                for (let b = 0; b < tabs.length; b += BATCH) {
                    const slice = tabs.slice(b, b + BATCH);
                    const batchRes = await Promise.all(slice.map(async (tab) => {
                        const url = `${baseUrl}/pub?gid=${encodeURIComponent(tab.gid)}&single=true&output=csv&_cb=${cb}`;
                        const resp = await fetch(url, { cache: "no-store" });
                        if (!resp.ok) throw new Error("HTTP " + resp.status);
                        return { tab, csv: await resp.text() };
                    }));
                    tabPayloads.push(...batchRes);
                }

                const newMacro = {};
                EPIDEMIO_DATA.metadados.anos_disponiveis.forEach(y => newMacro[y] = 0);
                newMacro["Ignorado"] = 0;
                newMacro["Total"] = 0;

                const newDet = {};
                [...ANOS_DETALHADOS, "Consolidado (2016-2027)"].forEach(k => newDet[k] = makeEmptyGeaBucket());

                function detectDdaColMapJS(lines) {
                    const splitRow = (ln) => (ln || "").split(/,(?=(?:[^"]*"[^"]*")*[^"]*$)/).map(c => c.trim().replace(/^"|"$/g, '').toUpperCase());
                    const row0 = splitRow(lines[0]);
                    const row3 = splitRow(lines[3]);
                    const findExact = (arr, target) => {
                        const idx = arr.slice(0, 19).indexOf(target);
                        return idx >= 0 ? idx : null;
                    };
                    const shift = row0.slice(0, 6).includes("NOME") ? 1 : 0;
                    return {
                        dt: findExact(row0, "DATA DO ATENDIMENTO") ?? 1,
                        idade: findExact(row0, "IDADE") ?? (2 + shift),
                        bairro: findExact(row0, "BAIRRO") ?? (9 + shift),
                        m1: findExact(row3, "< 1") ?? (3 + shift),
                        f1_4: findExact(row3, "1 A 4") ?? (4 + shift),
                        f5_9: findExact(row3, "5 A 9") ?? (5 + shift),
                        f10p: findExact(row3, "10 +") ?? (6 + shift),
                        rural: findExact(row3, "RURAL") ?? (11 + shift),
                        pa: findExact(row3, "A") ?? (13 + shift),
                        pb: findExact(row3, "B") ?? (14 + shift),
                        pc: findExact(row3, "C") ?? (15 + shift)
                    };
                }

                let parsedCount = 0;
                for (const { tab, csv } of tabPayloads) {
                    const lines = csv.split(/\r?\n/);
                    if (lines.length < 5) continue;
                    const cmap = detectDdaColMapJS(lines);
                    const mTabSe = (tab.name || "").match(/(\d{1,2})/);
                    const tabSeNum = mTabSe ? parseInt(mTabSe[1], 10) : 0;

                    // Predominant year in tab
                    const yrVotes = {};
                    for (let i = 4; i < lines.length; i++) {
                        const cols = lines[i].split(/,(?=(?:[^"]*"[^"]*")*[^"]*$)/);
                        if (cols.length > cmap.dt) {
                            const my = (cols[cmap.dt] || "").trim().match(/\/(\d{4})$/);
                            if (my && ANOS_DETALHADOS.includes(my[1])) yrVotes[my[1]] = (yrVotes[my[1]] || 0) + 1;
                        }
                    }
                    const defaultYear = Object.keys(yrVotes).sort((a, b) => yrVotes[b] - yrVotes[a])[0] || String(Math.max(2026, Math.min(2027, new Date().getFullYear())));
                    const cell = (cols, idx) => (idx < cols.length ? (cols[idx] || "").trim() : "");

                    for (let i = 4; i < lines.length; i++) {
                        const line = lines[i];
                        if (!line || !line.trim()) continue;
                        const cols = line.split(/,(?=(?:[^"]*"[^"]*")*[^"]*$)/).map(c => c.trim().replace(/^"|"$/g, ''));
                        if (cols.length < 10) continue;

                        const parsed = parseDdaDateJS(cell(cols, cmap.dt), defaultYear);
                        if (!parsed) continue;
                        const { dd, mm, yyyy } = parsed;

                        parsedCount++;
                        if (newMacro[yyyy] !== undefined) newMacro[yyyy]++;
                        newMacro["Total"]++;

                        if (ANOS_DETALHADOS.includes(yyyy)) {
                            const mName = MESES_LIST[mm - 1];
                            let seNum = (tabSeNum >= 1 && tabSeNum <= 53)
                                ? tabSeNum
                                : (/^\d{1,2}$/.test(cols[0]) ? parseInt(cols[0], 10) : calcEpiWeekJS(parseInt(yyyy, 10), mm, dd));
                            seNum = Math.max(1, Math.min(53, seNum));
                            const seKey = "SE " + String(seNum).padStart(2, '0');

                            let fxKey = "Ignorado";
                            if (/^x$/i.test(cell(cols, cmap.m1))) fxKey = "< 1 ano";
                            else if (/^x$/i.test(cell(cols, cmap.f1_4))) fxKey = "1 a 4 anos";
                            else if (/^x$/i.test(cell(cols, cmap.f5_9))) fxKey = "5 a 9 anos";
                            else if (/^x$/i.test(cell(cols, cmap.f10p))) fxKey = "10 anos e mais";
                            else {
                                const idadeRaw = cell(cols, cmap.idade).toLowerCase();
                                if (idadeRaw.includes("mes") || idadeRaw.includes("dia")) {
                                    fxKey = "< 1 ano";
                                } else {
                                    const mAge = idadeRaw.match(/^(\d+)/);
                                    if (mAge) {
                                        const age = parseInt(mAge[1], 10);
                                        fxKey = age < 1 ? "< 1 ano" : (age <= 4 ? "1 a 4 anos" : (age <= 9 ? "5 a 9 anos" : "10 anos e mais"));
                                    }
                                }
                            }

                            const bStd = standardizeBairroJS(cell(cols, cmap.bairro));
                            const zKey = /^x$/i.test(cell(cols, cmap.rural)) ? "Rural" : "Urbana";
                            let pKey = "Ignorado";
                            if (/^x$/i.test(cell(cols, cmap.pa))) pKey = "Plano A";
                            else if (/^x$/i.test(cell(cols, cmap.pb))) pKey = "Plano B";
                            else if (/^x$/i.test(cell(cols, cmap.pc))) pKey = "Plano C";

                            [yyyy, "Consolidado (2016-2027)"].forEach(bk => {
                                newDet[bk].mes[mName]++;
                                newDet[bk].semana_epi[seKey]++;
                                newDet[bk].faixa_etaria[fxKey]++;
                                newDet[bk].zona[zKey]++;
                                newDet[bk].plano_tratamento[pKey]++;
                                if (bStd) {
                                    newDet[bk].bairros[bStd] = (newDet[bk].bairros[bStd] || 0) + 1;
                                    if (!newDet[bk].bairros_mes[bStd]) newDet[bk].bairros_mes[bStd] = {};
                                    newDet[bk].bairros_mes[bStd][mName] = (newDet[bk].bairros_mes[bStd][mName] || 0) + 1;
                                }
                            });
                        }
                    }
                }

                if (parsedCount > 0) {
                    EPIDEMIO_DATA.historico_macro[GEA_NAME] = newMacro;
                    EPIDEMIO_DATA.detalhado[GEA_NAME] = newDet;
                    rebuildGeralAggregation();

                    updateSidebarBadges(true);
                    renderDashboard(false);

                    const nowStr = new Date().toLocaleTimeString('pt-BR', { hour: '2-digit', minute: '2-digit' });
                    liveStatusGEA = `SIVEP-DDA · Ao vivo (${parsedCount.toLocaleString('pt-BR')} reg · ${tabs.length} sem · ${nowStr})`;
                    updateLivePillForActiveDisease();
                }
            } catch (err) {
                if (manualClick && currentDisease === GEA_NAME) {
                    txt.textContent = "SIVEP-DDA · Snapshot embutido ativo";
                }
            }
        }

        // Full RFC-4180 CSV parser (handles quoted commas & multi-line fields accurately)
        function parseCSVMatrix(text) {
            const rows = [];
            let row = [];
            let field = "";
            let inQuotes = false;
            for (let i = 0; i < text.length; i++) {
                const ch = text[i];
                if (inQuotes) {
                    if (ch === '"') {
                        if (text[i + 1] === '"') { field += '"'; i++; }
                        else { inQuotes = false; }
                    } else {
                        field += ch;
                    }
                } else {
                    if (ch === '"') { inQuotes = true; }
                    else if (ch === ',') { row.push(field.trim()); field = ""; }
                    else if (ch === '\r') { /* ignore */ }
                    else if (ch === '\n') { row.push(field.trim()); rows.push(row); row = []; field = ""; }
                    else { field += ch; }
                }
            }
            if (field.length > 0 || row.length > 0) {
                row.push(field.trim());
                rows.push(row);
            }
            return rows;
        }

        function ageToCovidFaixaJS(ageStr) {
            const s = (ageStr || "").trim();
            if (!/^\d+$/.test(s)) return "Ignorado";
            const a = parseInt(s, 10);
            if (a < 1) return "Menor de 1 ano";
            if (a <= 4) return "01 a 04 anos";
            if (a <= 9) return "05 a 09 anos";
            if (a <= 19) return "10 a 19 anos";
            if (a <= 29) return "20 a 29 anos";
            if (a <= 39) return "30 a 39 anos";
            if (a <= 49) return "40 a 49 anos";
            if (a <= 59) return "50 a 59 anos";
            if (a <= 69) return "60 a 69 anos";
            if (a <= 79) return "70 a 79 anos";
            return "80 anos e mais";
        }

        function stdTestTypeJS(raw) {
            const u = (raw || "").trim().toUpperCase();
            if (!u) return null;
            if (/ANT[IÍ]GENO/.test(u)) return "Teste Rápido - Antígeno";
            if (/RT-PCR|PCR/.test(u)) return "RT-PCR";
            if (/LAMP/.test(u)) return "RT-LAMP";
            if (/R[AÁ]PIDO/.test(u)) {
                if (/IGM/.test(u)) return "Teste Rápido - Anticorpo IgM";
                if (/IGG/.test(u)) return "Teste Rápido - Anticorpo IgG";
                return "Teste Rápido - Anticorpo";
            }
            return raw.trim();
        }

        function makeEmptyCovidBucketJS() {
            const mes = {}; MESES_LIST.forEach(m => mes[m] = 0);
            const se = {}; for (let i = 1; i <= 53; i++) se["SE " + String(i).padStart(2, '0')] = 0;
            return {
                mes, semana_epi: se,
                sexo: { Feminino: 0, Masculino: 0, Ignorado: 0 },
                faixa_etaria: {
                    "Menor de 1 ano": 0, "01 a 04 anos": 0, "05 a 09 anos": 0, "10 a 19 anos": 0,
                    "20 a 29 anos": 0, "30 a 39 anos": 0, "40 a 49 anos": 0, "50 a 59 anos": 0,
                    "60 a 69 anos": 0, "70 a 79 anos": 0, "80 anos e mais": 0, "Ignorado": 0
                },
                bairros: {},
                covid_extras: {
                    sintomas: {},
                    vacina_status: { "Vacinado (Sim)": 0, "Não Vacinado": 0, "Ignorado": 0 },
                    vacina_doses_resumo: {
                        "1 Dose": 0,
                        "Mais de 1 Dose (2+)": 0,
                        "Vacinado (Dose N.I.)": 0,
                        "Não Vacinado / Ignorado": 0
                    },
                    vacina_doses_detalhe: {
                        "1 Dose": 0,
                        "2 Doses": 0,
                        "3 Doses (c/ Reforço)": 0,
                        "4+ Doses (c/ 2º Reforço)": 0,
                        "Vacinado (Dose N.I.)": 0
                    },
                    tipos_teste: {}
                }
            };
        }

        async function syncLiveCovidSheet(manualClick = false) {
            const url = EPIDEMIO_DATA.metadados?.covid_sheet_csv_url;
            if (!url) return;
            const pill = document.getElementById("liveSheetPill");
            const txt = document.getElementById("liveSheetText");
            if (manualClick && currentDisease === COVID_NAME) {
                pill.classList.add("visible");
                txt.textContent = "Sincronizando planilha COVID-19...";
            }

            try {
                const resp = await fetch(url + "&_cb=" + Date.now(), { cache: "no-store" });
                if (!resp.ok) throw new Error("HTTP " + resp.status);
                const csvText = await resp.text();
                const matrix = parseCSVMatrix(csvText);
                if (matrix.length < 2) return;

                const headers = matrix[0];
                const colIdx = {};
                headers.forEach((h, i) => colIdx[h.replace(/^\uFEFF/, '').trim()] = i);
                const getVal = (r, colName) => {
                    const idx = colIdx[colName];
                    return (idx !== undefined && idx < r.length) ? (r[idx] || "").trim() : "";
                };

                const resultCols = [
                    "Resultado RT-PCR", "Resultado RT-LAMP", "Resultado Sorológico IgA", "Resultado Sorológico IgM",
                    "Resultado Sorológico IgG", "Resultado Sorológico Anticorpos Totais",
                    "Resultado Rápido anticorpo IgM", "Resultado Rápido anticorpo IgG",
                    "Resultado Rápido antígeno", "Resultado Outros 1", "Resultado Outros 2", "Resultado Outros 3"
                ];
                const dedicatedTests = [
                    ["Resultado RT-PCR", "RT-PCR"],
                    ["Resultado RT-LAMP", "RT-LAMP"],
                    ["Resultado Sorológico IgA", "Sorológico IgA"],
                    ["Resultado Sorológico IgM", "Sorológico IgM"],
                    ["Resultado Sorológico IgG", "Sorológico IgG"],
                    ["Resultado Sorológico Anticorpos Totais", "Sorológico Anticorpos Totais"],
                    ["Resultado Rápido anticorpo IgM", "Teste Rápido - Anticorpo IgM"],
                    ["Resultado Rápido anticorpo IgG", "Teste Rápido - Anticorpo IgG"],
                    ["Resultado Rápido antígeno", "Teste Rápido - Antígeno"]
                ];

                const newMacro = {};
                EPIDEMIO_DATA.metadados.anos_disponiveis.forEach(y => newMacro[y] = 0);
                newMacro["Ignorado"] = 0;
                newMacro["Total"] = 0;

                const newDet = {};
                [...ANOS_DETALHADOS, "Consolidado (2016-2027)"].forEach(k => newDet[k] = makeEmptyCovidBucketJS());

                let parsedCount = 0;
                for (let i = 1; i < matrix.length; i++) {
                    const row = matrix[i];
                    if (row.length < 10) continue;

                    // Excluir registros cancelados (Evolução Caso / Classificação Final)
                    const evol = getVal(row, "Evolução Caso").toLowerCase();
                    const classif = getVal(row, "Classificação Final").toLowerCase();
                    if (evol.includes("cancelad") || classif.includes("cancelad")) continue;

                    const isReag = resultCols.some(rc => /^(Reagente|Detect[aá]vel|Positivo)$/i.test(getVal(row, rc)));
                    if (!isReag) continue;

                    let dtParsed = parseDdaDateJS(getVal(row, "Data da Notificação"), "2026");
                    if (!dtParsed) dtParsed = parseDdaDateJS(getVal(row, "Data do início dos sintomas"), "2026");
                    if (!dtParsed) continue;

                    const { dd, mm, yyyy } = dtParsed;
                    parsedCount++;
                    if (newMacro[yyyy] !== undefined) newMacro[yyyy]++;
                    newMacro["Total"]++;

                    if (!ANOS_DETALHADOS.includes(yyyy)) continue;

                    const mName = MESES_LIST[mm - 1];
                    const seNum = Math.max(1, Math.min(53, calcEpiWeekJS(parseInt(yyyy, 10), mm, dd)));
                    const seKey = "SE " + String(seNum).padStart(2, '0');

                    const sxRaw = getVal(row, "Sexo");
                    const sexoKey = /^F/i.test(sxRaw) ? "Feminino" : (/^M/i.test(sxRaw) ? "Masculino" : "Ignorado");
                    const fxKey = ageToCovidFaixaJS(getVal(row, "Idade"));

                    const munRes = getVal(row, "Município de Residência").toLowerCase();
                    const bStd = (munRes && !munRes.includes("itatiaia")) ? "Outros Municípios" : standardizeBairroJS(getVal(row, "Bairro"));

                    const sintRaw = getVal(row, "Sintomas");
                    const sintList = sintRaw ? sintRaw.split(",").map(s => s.trim()).filter(Boolean) : [];

                    const vacRaw = getVal(row, "Recebeu vacina Covid-19?").toLowerCase();
                    const dosesRaw = getVal(row, "Doses");
                    const doseTokens = dosesRaw ? dosesRaw.split(",").map(d => d.trim()).filter(Boolean) : [];
                    const nDoses = doseTokens.length;

                    let vacStatus = "Ignorado", resumoKey = "Não Vacinado / Ignorado", detKey = null;
                    if (vacRaw === "sim" || nDoses > 0) {
                        vacStatus = "Vacinado (Sim)";
                        if (nDoses === 0) { resumoKey = "Vacinado (Dose N.I.)"; detKey = "Vacinado (Dose N.I.)"; }
                        else if (nDoses === 1) { resumoKey = "1 Dose"; detKey = "1 Dose"; }
                        else if (nDoses === 2) { resumoKey = "Mais de 1 Dose (2+)"; detKey = "2 Doses"; }
                        else if (nDoses === 3) { resumoKey = "Mais de 1 Dose (2+)"; detKey = "3 Doses (c/ Reforço)"; }
                        else { resumoKey = "Mais de 1 Dose (2+)"; detKey = "4+ Doses (c/ 2º Reforço)"; }
                    } else if (/^n[aã]o$/i.test(vacRaw)) {
                        vacStatus = "Não Vacinado";
                    }

                    const testsDone = [];
                    dedicatedTests.forEach(([colR, lblT]) => { if (getVal(row, colR)) testsDone.push(lblT); });
                    if (testsDone.length === 0 && getVal(row, "Resultado Outros 1")) {
                        const t1 = stdTestTypeJS(getVal(row, "Tipo de Teste Outros 1"));
                        if (t1) testsDone.push(t1);
                    }
                    ["2", "3"].forEach(idxO => {
                        if (getVal(row, "Resultado Outros " + idxO)) {
                            const to = stdTestTypeJS(getVal(row, "Tipo de Teste Outros " + idxO));
                            if (to) testsDone.push(to);
                        }
                    });

                    [yyyy, "Consolidado (2016-2027)"].forEach(bk => {
                        const b = newDet[bk];
                        b.mes[mName]++;
                        b.semana_epi[seKey]++;
                        b.sexo[sexoKey]++;
                        b.faixa_etaria[fxKey] = (b.faixa_etaria[fxKey] || 0) + 1;
                        if (bStd) b.bairros[bStd] = (b.bairros[bStd] || 0) + 1;

                        const ex = b.covid_extras;
                        sintList.forEach(s => ex.sintomas[s] = (ex.sintomas[s] || 0) + 1);
                        ex.vacina_status[vacStatus]++;
                        ex.vacina_doses_resumo[resumoKey]++;
                        if (detKey) ex.vacina_doses_detalhe[detKey]++;
                        testsDone.forEach(tt => ex.tipos_teste[tt] = (ex.tipos_teste[tt] || 0) + 1);
                    });
                }

                if (parsedCount > 0) {
                    EPIDEMIO_DATA.historico_macro[COVID_NAME] = newMacro;
                    EPIDEMIO_DATA.detalhado[COVID_NAME] = newDet;
                    rebuildGeralAggregation();

                    updateSidebarBadges(true);
                    renderDashboard(false);

                    const nowStr = new Date().toLocaleTimeString('pt-BR', { hour: '2-digit', minute: '2-digit' });
                    liveStatusCOVID = `COVID-19 · Ao vivo (${parsedCount.toLocaleString('pt-BR')} reagentes · ${nowStr})`;
                    updateLivePillForActiveDisease();
                }
            } catch (err) {
                if (manualClick && currentDisease === COVID_NAME) {
                    txt.textContent = "COVID-19 · Snapshot embutido ativo";
                }
            }
        }

        async function syncAllLiveSheets(manualClick = false) {
            await syncLiveGoogleSheet(manualClick);
        }

        function rebuildGeralAggregation() {
            const geral = {};
            const keys = [...ANOS_DETALHADOS, "Consolidado (2016-2027)"];
            keys.forEach(yr => {
                const mes = {}; MESES_LIST.forEach(m => mes[m] = 0);
                const se = {}; for (let i = 1; i <= 53; i++) se["SE " + String(i).padStart(2, '0')] = 0;
                const bucket = {
                    mes, semana_epi: se,
                    sexo: { Feminino: 0, Masculino: 0, Ignorado: 0 },
                    faixa_etaria: {}, bairros: {}, bairros_mes: {}
                };
                for (const [agName, agObj] of Object.entries(EPIDEMIO_DATA.detalhado)) {
                    if (agName === "Todos os Agravos (Geral)") continue;
                    const yd = agObj[yr];
                    if (!yd) continue;
                    if (yd.mes) MESES_LIST.forEach(m => bucket.mes[m] += (yd.mes[m] || 0));
                    if (yd.semana_epi) Object.entries(yd.semana_epi).forEach(([k, v]) => bucket.semana_epi[k] = (bucket.semana_epi[k] || 0) + v);
                    if (yd.sexo) {
                        bucket.sexo.Feminino += (yd.sexo.Feminino || 0);
                        bucket.sexo.Masculino += (yd.sexo.Masculino || 0);
                        bucket.sexo.Ignorado += (yd.sexo.Ignorado || 0);
                    }
                    if (yd.bairros) Object.entries(yd.bairros).forEach(([k, v]) => bucket.bairros[k] = (bucket.bairros[k] || 0) + v);
                    if (yd.bairros_mes) Object.entries(yd.bairros_mes).forEach(([bName, mMap]) => {
                        if (!bucket.bairros_mes[bName]) bucket.bairros_mes[bName] = {};
                        Object.entries(mMap || {}).forEach(([mNm, mv]) => {
                            bucket.bairros_mes[bName][mNm] = (bucket.bairros_mes[bName][mNm] || 0) + (Number(mv) || 0);
                        });
                    });
                    if (yd.faixa_etaria) Object.entries(yd.faixa_etaria).forEach(([k, v]) => bucket.faixa_etaria[k] = (bucket.faixa_etaria[k] || 0) + v);
                }
                geral[yr] = bucket;
            });
            EPIDEMIO_DATA.detalhado["Todos os Agravos (Geral)"] = geral;
        }

        // Export CSV
        function exportDataCSV() {
            let csv = "\uFEFFAgravo;Ano;Notificacoes\n";
            for (const [name, data] of Object.entries(EPIDEMIO_DATA.historico_macro)) {
                for (const y of EPIDEMIO_DATA.metadados.anos_disponiveis) {
                    csv += `"${name}";"${y}";${data[y] || 0}\n`;
                }
            }
            const blob = new Blob([csv], { type: "text/csv;charset=utf-8;" });
            const url = URL.createObjectURL(blob);
            const a = document.createElement("a");
            a.href = url;
            a.download = `vigilancia_itatiaia_${currentYear.replace(/[^a-zA-Z0-9]/g, '_')}.csv`;
            document.body.appendChild(a);
            a.click();
            document.body.removeChild(a);
            URL.revokeObjectURL(url);
        }

        // Inject crisp PNG download buttons onto every chart card header
        function initChartDownloadButtons() {
            const cards = document.querySelectorAll(".hud-card");
            cards.forEach(card => {
                const canvas = card.querySelector("canvas[id]");
                const hdr = card.querySelector(".hud-card-header");
                if (!canvas || !hdr || hdr.querySelector(".btn-chart-dl")) return;

                const btn = document.createElement("button");
                btn.type = "button";
                btn.className = "btn-chart-dl";
                btn.title = "Baixar este gráfico em PNG";
                btn.onclick = (e) => {
                    e.stopPropagation();
                    downloadChartPNG(canvas.id);
                };
                btn.innerHTML = `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" x2="12" y1="15" y2="3"/></svg><span>PNG</span>`;

                const rightChild = hdr.lastElementChild;
                if (rightChild && rightChild.tagName === "DIV" && !rightChild.classList.contains("hud-card-title")) {
                    rightChild.appendChild(btn);
                } else {
                    const wrap = document.createElement("div");
                    wrap.className = "hud-card-controls";
                    if (rightChild && !rightChild.classList.contains("hud-card-title")) {
                        hdr.insertBefore(wrap, rightChild);
                        wrap.appendChild(rightChild);
                    } else {
                        hdr.appendChild(wrap);
                    }
                    wrap.appendChild(btn);
                }
            });
        }

        function sanitizeFileSlug(str) {
            return (str || "")
                .normalize("NFD")
                .replace(/[\u0300-\u036f]/g, "")
                .toLowerCase()
                .replace(/[^a-z0-9]+/g, "_")
                .replace(/^_+|_+$/g, "");
        }

        function downloadChartPNG(canvasId) {
            const srcCanvas = document.getElementById(canvasId);
            if (!srcCanvas || srcCanvas.width === 0 || srcCanvas.height === 0) return;

            const card = srcCanvas.closest(".hud-card");
            const titleEl = card ? card.querySelector(".hud-card-title") : null;
            const chartTitle = titleEl ? titleEl.innerText.replace(/\s+/g, " ").trim() : canvasId;

            const dpr = Math.max(window.devicePixelRatio || 1, 1.5);
            const padX = Math.round(28 * dpr);
            const hdrH = Math.round(74 * dpr);
            const ftrH = Math.round(34 * dpr);
            const padBot = Math.round(14 * dpr);

            const drawW = Math.max(srcCanvas.width, Math.round(680 * dpr));
            const chartDrawW = srcCanvas.width;
            const chartDrawH = srcCanvas.height;
            const offsetX = Math.round((drawW - chartDrawW) / 2) + padX;
            const outW = drawW + padX * 2;
            const outH = hdrH + chartDrawH + padBot + ftrH;

            const out = document.createElement("canvas");
            out.width = outW;
            out.height = outH;
            const ctx = out.getContext("2d");

            // Dark HUD background & subtle gradient border
            const bgGrad = ctx.createLinearGradient(0, 0, 0, outH);
            bgGrad.addColorStop(0, "#081221");
            bgGrad.addColorStop(1, "#050b15");
            ctx.fillStyle = bgGrad;
            ctx.fillRect(0, 0, outW, outH);

            ctx.strokeStyle = "rgba(56, 189, 248, 0.35)";
            ctx.lineWidth = Math.max(1.5, 1.2 * dpr);
            ctx.strokeRect(1, 1, outW - 2, outH - 2);

            // Top accent bar
            const barGrad = ctx.createLinearGradient(padX, 0, padX, Math.round(26 * dpr));
            barGrad.addColorStop(0, "#00ff9d");
            barGrad.addColorStop(1, "#38bdf8");
            ctx.fillStyle = barGrad;
            ctx.fillRect(padX, Math.round(20 * dpr), Math.round(4 * dpr), Math.round(26 * dpr));

            // Title & context subtitle
            ctx.fillStyle = "#f8fafc";
            ctx.font = `700 ${Math.round(16 * dpr)}px "Plus Jakarta Sans", "Segoe UI", sans-serif`;
            ctx.fillText(chartTitle, padX + Math.round(14 * dpr), Math.round(35 * dpr));

            const clsActive = hasClassif(currentDisease);
            let subParts = [currentDisease, currentYear];
            if (clsActive) {
                const clsLabels = getActiveClassifs(currentDisease).map(k => CLS_META[k]?.label || k);
                subParts.push(clsLabels.join(" + "));
            }
            if (canvasId === "chartBairrosMes" && selectedNeighborhood) {
                subParts.push(`Bairro: ${selectedNeighborhood}`);
            }
            ctx.fillStyle = "#94a3b8";
            ctx.font = `500 ${Math.round(11.5 * dpr)}px "JetBrains Mono", Consolas, monospace`;
            ctx.fillText(subParts.join("  ·  "), padX + Math.round(14 * dpr), Math.round(55 * dpr));

            // Divider line under header
            ctx.strokeStyle = "rgba(255, 255, 255, 0.08)";
            ctx.lineWidth = Math.max(1, dpr * 0.8);
            ctx.beginPath();
            ctx.moveTo(padX, hdrH - Math.round(8 * dpr));
            ctx.lineTo(outW - padX, hdrH - Math.round(8 * dpr));
            ctx.stroke();

            // Draw actual rendered Chart.js canvas
            ctx.drawImage(srcCanvas, offsetX, hdrH, chartDrawW, chartDrawH);

            // Footer watermark
            ctx.fillStyle = "#64748b";
            ctx.font = `500 ${Math.round(10.5 * dpr)}px "JetBrains Mono", Consolas, monospace`;
            ctx.fillText("Vigilância Epidemiológica de Itatiaia-RJ · Painel Oficial", padX, outH - Math.round(14 * dpr));

            const dateStr = new Date().toLocaleString("pt-BR", { dateStyle: "short", timeStyle: "short" });
            const rightMetrics = ctx.measureText(dateStr);
            ctx.fillText(dateStr, outW - padX - rightMetrics.width, outH - Math.round(14 * dpr));

            const extraSlug = (canvasId === "chartBairrosMes" && selectedNeighborhood) ? "_" + sanitizeFileSlug(selectedNeighborhood) : "";
            const fileName = `${sanitizeFileSlug(currentDisease)}_${sanitizeFileSlug(currentYear)}_${sanitizeFileSlug(chartTitle)}${extraSlug}.png`;

            const link = document.createElement("a");
            link.download = fileName;
            link.href = out.toDataURL("image/png", 1.0);
            document.body.appendChild(link);
            link.click();
            document.body.removeChild(link);
        }

        function downloadVisibleCharts() {
            const visibleCanvases = Array.from(document.querySelectorAll(".hud-card canvas[id]"))
                .filter(c => c.offsetParent !== null && c.width > 0 && c.height > 0);
            visibleCanvases.forEach((c, idx) => {
                setTimeout(() => downloadChartPNG(c.id), idx * 280);
            });
        }
    </script>
</body>
</html>
'@

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$fullHtml = $htmlHead + $rawJson + $htmlFoot
[System.IO.File]::WriteAllText("index.html", $fullHtml, $utf8NoBom)
Write-Output "index.html gerado com sucesso! Tamanho: $((Get-Item 'index.html').Length) bytes"

$artifactPath = "C:\Users\Cliente\.gemini\antigravity\brain\c292e8c0-3f5e-42d3-9912-da6df1fd18a9\dashboard_itatiaia.html"
if (Test-Path (Split-Path -Parent $artifactPath)) {
    [System.IO.File]::WriteAllText($artifactPath, $fullHtml, $utf8NoBom)
    Write-Output "Artefato dashboard_itatiaia.html atualizado com sucesso!"
}
