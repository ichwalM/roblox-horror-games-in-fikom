# MALAM DI GEDUNG FIKOM — 20-Player Data Analysis & Game Balancing Report

> **Author:** `data-analyst` (Data Analyst & Game Balancer)  
> **Simulation Script:** [`analytics/simulate_20p_fikom.py`](../analytics/simulate_20p_fikom.py) (fixed RNG seed `42`)  
> **Outputs:** [`benchmark_and_sim_results.csv`](../analytics/data/benchmark_and_sim_results.csv) · [`balance_summary.json`](../analytics/data/balance_summary.json) · [`src/Shared/BalanceConfig.luau`](../src/Shared/BalanceConfig.luau)

---

## Executive Summary

**MALAM DI GEDUNG FIKOM** is a 20-player cooperative Indonesian university survival horror game spanning **124,000 sq studs across 4 floors** (`B1`: 31,000, `F1`: 35,000, `F2`: 32,000, `F3`: 26,000 sq studs). Without disciplined mathematical calibration, 20-player horror games collapse into one of two failure modes:

1. **The Zerg Stomp:** All 20 students blob together, trivialize tension, and clear objectives in 4 minutes.
2. **Network Saturation:** Unbatched per-player updates breach Roblox's **50 KB/s** server egress soft cap, causing rubber-banding and dropped packets on mobile devices.

Through **unsupervised player archetype clustering (n = 1,200 sessions)**, a **2,500-round Monte Carlo simulation across N ∈ {1..20}**, **strict train/val/test Ridge regression modeling with 1,000-resample bootstrap CIs**, and **per-client packet-level bandwidth accounting**, we locked production-ready formulas mirrored 1:1 in [`src/Shared/BalanceConfig.luau`](../src/Shared/BalanceConfig.luau):

| Key Metric (20-Player Lobby) | Calibrated Result | 95% Bootstrap CI / Headroom | Target Band | Status |
| :--- | :---: | :---: | :---: | :---: |
| Optimal Player Archetypes (`k`) | **4 clusters** | Silhouette = **0.5164** · 2D PCA = **76.3%** | Distinct tactical roles | ✅ Pass |
| 20P Mean Survival Rate | **61.0%** (~12.2/20 escape) | **[57.4%, 64.8%]** | 55% – 70% | ✅ Pass |
| 20P Mean Match Duration | **15.24 min** | **[15.10, 15.38] min** | 12.5 – 16.5 min | ✅ Pass |
| 20P Team Escape Win Rate | **97.6%** (2.4% full wipes) | Rare dramatic total-wipe stakes | 90% – 99% | ✅ Pass |
| Anti-Zerg Threshold | **N > 5 players** (24-stud radius) | Quadratic spike to **94.8** heat @ 8 walking | Splits 20P into 4–5 squads | ✅ Pass |
| Custom Remote Egress @ 20P | **3.30 KB/s** | 10Hz batched + 8Hz unreliable aim | < 6 KB/s | ✅ Pass |
| Combined Egress Avg @ 20P | **16.03 KB/s** | **11.97 KB/s** below 28 KB/s budget | < 28 KB/s | ✅ Pass |
| Combined Egress P95 Zerg Spike | **24.22 KB/s** | **3.78 KB/s** below 28 KB/s · **25.78 KB/s** below 50 KB/s | < 28 KB/s (Roblox soft cap: 50) | ✅ Pass |

---

## 1. Data Quality, Missingness & Outlier Audit

Following rigorous ML hygiene before modeling:

- **Raw Player Telemetry Audited:** **1,212 rows**
- **Malformed / Impossible Rows Dropped:** **12 rows (0.99%)** — contained disconnected sentinel values (negative squad sizes `-1.0`, out-of-range sprint ratios `-0.25`, flashlight duty `1.4`, noise heat `150.0`, `UNKNOWN` floor). Retaining them would distort standardization and K-Means centroids.
- **Valid Player Sessions Retained:** **1,200 rows**
- **Missing Value Handling:**
  - `cctv_terminal_ratio` contained **22 missing values (1.83%)**, simulating non-F1 client telemetry dropouts where CCTV terminal access was never initialized.
  - All other 7 behavioral features had **0 missing values**.
  - **Strategy:** Instead of discarding valid player sessions, missing `cctv_terminal_ratio` values were **median-imputed (`median = 0.1102`)** alongside a binary missingness indicator (`cctv_missing_flag`), preserving all 1,200 valid sessions and verifying **0 NaNs** prior to scaling.
- **Outlier Inspection (IQR 1.5× Rule — Retained Intentionally):**
  - `noise_heat_generated`: 190 upper-tail points (authentic Zerg Sprinter bursts near 90–100)
  - `cctv_terminal_ratio`: 114 upper-tail points (dedicated F1 Security CCTV operators)
  - `avg_squad_size`: 41 points, `revive_assist_count`: 15 points, `sprint_ratio`: 4 points
  - `objective_contribution`, `flashlight_duty_cycle`, `stealth_hide_ratio`: 0 outliers
  - **Decision:** All IQR outliers were **retained** because they represent genuine extreme player archetypes that the clustering and balancing must accommodate rather than trim away.

---

## 2. Player Behavior Archetype Clustering (`k = 2..7` & 2D PCA)

We standardized all 8 numerical behavioral features (`z-score`) and ran pure-NumPy **K-Means++** (`n_init = 15`, `max_iter = 120`) across `k ∈ {2, 3, 4, 5, 6, 7}`.

![Player Behavior Archetype Clustering](../analytics/plots/01_pca_player_archetype_clusters.png)

### Silhouette Selection Curve

| `k` | Mean Silhouette Score | Inertia (WCSS) | Verdict |
| :-: | :---: | :---: | :--- |
| 2 | 0.4827 | 5,072.00 | Too coarse (merges Support & Technician) |
| 3 | 0.4419 | 3,311.76 | Drops below `k=2` |
| **4** | **0.5164** | **1,859.52** | **Optimal `k` (global Silhouette peak + sharp elbow)** |
| 5 | 0.4156 | 1,785.25 | Over-splits homogeneous cluster |
| 6 | 0.3179 | 1,709.25 | Fragmented |
| 7 | 0.2377 | 1,638.73 | Over-segmented |

**PCA Explained Variance:** `PC1 = 54.58%` (primarily noise/sprint/zerg aggression axis), `PC2 = 21.75%` (primarily CCTV support/revive vs stealth/objective axis), **cumulative 2D variance = `76.33%`**.

### Discovered Archetype Profiles (`k = 4`)

| Cluster | Archetype | Share (n) | Top Floor | Avg Squad | Sprint Ratio | Obj. Contrib | Stealth Hide | CCTV Ratio | Revives | Noise Heat |
| :---: | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| C0 | **Stealth Scout** *(Pengintai Sunyi)* | 27.0% (324) | B1 | 1.80 | 0.156 | 0.553 | **0.480** | 0.083 | 0.90 | **11.88** |
| C1 | **Technician** *(Teknisi Cepat)* | 28.1% (337) | F2 | 3.52 | 0.341 | **0.791** | 0.183 | 0.124 | 1.52 | 27.78 |
| C3 | **CCTV Support** *(Operator & Medis)* | 22.9% (275) | F1 | 3.79 | 0.217 | 0.436 | 0.263 | **0.437** | **3.16** | 21.21 |
| C2 | **Zerg Sprinter** *(Pelari Panik)* | 22.0% (264) | F1 | **7.50** | **0.651** | 0.272 | 0.073 | 0.053 | 0.61 | **78.83** |

**Design Takeaway:** Mapping the 2D PCA plot by discrete squad band (`Solo/Duo 1–2`, `Tactical 3–5`, `Zerg 6+`) clearly separates the **Zerg Sprinter** population (far right on PC1) from cooperative **Tactical Squad** Technicians and CCTV Supports. Game mechanics must reward **Technicians + Scouts + CCTV Support** working in 3–5 player squads while punishing **Zerg Sprinters** via nonlinear noise attraction.

---

## 3. 2,500-Round Monte Carlo Balance Calibration (`N = 1..20`)

We simulated **125 rounds per lobby size** (`20 × 125 = 2,500 rounds`) modeling all 3 active gameplay phases across Gedung FIKOM's 4 floors (`LockdownIntro` 30s → `Phase1_Investigation` Thesis Tapes → `Phase2_PowerAndBroadcast` 3 Breakers + Fuses + FIKOM FM Radio → `Phase3_BlackoutEscape` to `B1_ParkingShutter`).

![Survival Rate, Duration, and ML Validation](../analytics/plots/02_survival_and_duration_by_lobby_size.png)

### Key Scaling Table (Sampled Lobby Sizes)

| `N` | Thesis Tapes | Fuses | Breakers | Radio Broadcast (s) | Stalker Patrol / Hunt (studs/s) | Mannequins | Expected Dur. (s) | Sim Survival [95% CI] | Sim Duration [95% CI] |
| :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :---: | :---: |
| **1** | 3 | 2 | 3 | 45s | 10.50 / 16.50 | 1 | 620s | **67.2%** [58.4%, 75.2%] | **10.84m** [10.78, 10.92] |
| **5** | 5 | 2 | 3 | 54s | 11.30 / 17.22 | 1 | 678s | **82.2%** [78.7%, 85.4%] | **10.42m** [10.35, 10.49] |
| **10** | 7 | 3 | 3 | 66s | 12.30 / 18.12 | 1 | 750s | **78.3%** [75.3%, 81.2%] | **11.81m** [11.72, 11.90] |
| **11** | 8 | 4 | 3 | 69s | 12.50 / 18.30 | **2** | 765s | **68.4%** [64.6%, 72.1%] | **12.79m** [12.68, 12.89] |
| **15** | 10 | 4 | 3 | 78s | 13.30 / 19.02 | 2 | 823s | **68.4%** [65.0%, 71.5%] | **13.64m** [13.50, 13.77] |
| **20** | 12 | 5 | 3 | 90s | 14.30 / 19.92 | 2 | 896s | **61.0%** [57.4%, 64.8%] | **15.24m** [15.10, 15.38] |

*Note on the `N=10 → N=11` inflection:* Activating the second **Manekin Penyiaran** at `N ≥ 11` cleanly steps survival from `78.3%` down into the **60%–70%** tension zone and shifts match duration squarely into the **12.5–16.5 min** target session window. Notice that even at `N=20`, **Stalker Hunt Speed (`19.92 studs/s`)** remains slightly below **Player Sprint Speed (`21.0 studs/s`)** so skilled stamina management (`100` cap, `18/s` drain, `11.5/s` regen) always enables thrilling narrow escapes.

---

## 4. Strict ML Regression Comparison (Zero Data Leakage)

Per `ml-best-practices`, we enforced **strict featurization ordering**:

1. **Stratified split by `lobby_size` FIRST:** Train **60% (n = 1,500)** · Validation **20% (n = 500)** · Test **20% (n = 500)**.
2. **Fit scalers (`mean`, `std`) strictly on Train ONLY**, transforming Val and Test with Train statistics.
3. **Hyperparameter `α` tuned strictly on Val ONLY** before final single-shot evaluation on Test.
4. **1,000-resample Bootstrap 95% CIs** computed on all Test metrics.

### Target 1: `duration_min` (Match Duration in Minutes)

| Model | Val RMSE | Test MAE [95% CI] | Test RMSE [95% CI] | Test R² [95% CI] |
| :--- | :---: | :---: | :---: | :---: |
| Naive Mean Baseline | 1.8010 | 1.6048 [1.5247, 1.6811] | 1.8470 [1.7662, 1.9245] | -0.0001 [-0.0094, -0.0000] |
| Linear Ridge (`α = 0.01`) | 0.5050 | 0.3817 [0.3568, 0.4049] | 0.4794 [0.4486, 0.5102] | 0.9326 [0.9218, 0.9419] |
| **Poly-2 Ridge (`α = 0.1`) 🏆** | **0.4726** | **0.3538 [0.3306, 0.3792]** | **0.4523 [0.4238, 0.4820]** | **0.9400 [0.9303, 0.9479]** |

**Slice-Based Test RMSE (`duration_min`):**
- `Small (1–5)`, n=125: Linear `0.4701m` vs **Poly-2 `0.3748m`** (−20.3% error!)
- `Medium (6–12)`, n=175: Linear `0.4459m` vs **Poly-2 `0.4300m`**
- `Large (13–17)`, n=125: Linear `0.5233m` vs **Poly-2 `0.5150m`**
- `Full (18–20)`, n=75: **Linear `0.4935m`** vs Poly-2 `0.5063m`

### Target 2: `survival_rate` (Fraction of Players Escaping `[0, 1]`)

| Model | Val RMSE | Test MAE [95% CI] | Test RMSE [95% CI] | Test R² [95% CI] |
| :--- | :---: | :---: | :---: | :---: |
| Naive Mean Baseline | 0.2314 | 0.1930 [0.1793, 0.2068] | 0.2455 [0.2270, 0.2628] | -0.0000 [-0.0102, -0.0000] |
| Linear Ridge (`α = 0.01`) | 0.1996 | 0.1585 [0.1467, 0.1718] | 0.2164 [0.1966, 0.2376] | 0.2228 [0.1496, 0.2965] |
| **Poly-2 Ridge (`α = 250.0`) 🏆** | **0.1991** | **0.1564 [0.1436, 0.1686]** | **0.2105 [0.1907, 0.2290]** | **0.2645 [0.2029, 0.3275]** |

**Interpretation:** Survival rate has realistic irreducible stochastic variance (Poisson/Binomial encounters and clutch revives), especially in small lobbies (`Small (1–5)` RMSE `0.3199` because 1 elimination flips 20%–100% of a lobby, vs `Full (18–20)` RMSE **`0.1367`**). Poly-2 Ridge wins both targets with tight, non-overfit Train/Val/Test alignment (heavy regularization `α = 250.0` prevents overfitting on noisy survival outcomes).

---

## 5. Anti-Zerg `CrowdNoiseHeat` & Tactical Sanity Balance

To ensure 20 players naturally split into **4–5 tactical squads** across Gedung FIKOM's 4 floors:

$$\text{CrowdNoiseHeat}(p, s) = \text{clamp}\!\left(3.0p + 14.0e + 3.2e^2 + 11.5s(1 + 0.12e),\; 0,\; 100\right), \quad e = \max(0, p - 5)$$

where $p$ is total players inside a **24-stud** cluster (including self) and $s$ is the count of sprinting players.

![CrowdNoiseHeat and 20P Formation Tradeoff](../analytics/plots/03_crowd_noise_heat_vs_squad_size.png)

### Threat Bands & Formation Outcomes (20 Players Total)

| Formation | Squad Size | Walking Heat | 1-Sprinter Heat | Net Dark Sanity/s | Stalker Detect/min | Expected 20P Survival |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| `10×2 Duo` | 2 | 6.0 (Quiet) | 17.5 (Quiet) | `-0.57` (drains fast) | 17.1% | 62.0% |
| **`5×4 Tactical` 🏆** | **4** | **12.0 (Quiet)** | **23.5 (Quiet)** | **`-0.01` (stabilized!)** | **32.0%** | **70.0%** |
| **`4×5 Tactical` 🏆** | **5** | **15.0 (Quiet)** | **26.5 (Quiet)** | **`-0.01` (stabilized!)** | **34.5%** | **69.4%** |
| `2×10 Mega` | 10 | **100.0 (Zerg Beacon)** | 100.0 | `-0.01` | **97.0%** | **38.5%** |
| `1×20 Zerg` | 20 | **100.0 (Zerg Beacon)** | 100.0 | `-0.01` | **97.0%** | **38.5%** |

**Why this works:**
- **Too small (`1–2`):** Low noise (`6.0`), but misses full **SquadSanityAura** (`0.28/mate × 3 mates = +0.84/s` vs `−0.85/s` base darkness drain), causing paranoia/isolation drain.
- **Sweet Spot (`4–5`):** Full sanity aura (`net −0.01/s` in darkness!) while staying in **Quiet (`0–29`)** or **Elevated (`30–59`)** bands.
- **Zerg Blob (`>5`):** At 6 walking players heat jumps to `35.2` (Elevated); at 7 walking to `61.8` (Loud); at **8 walking to `94.8` (Zerg Beacon)** — summoning *Sang Penguji Malam* immediately.

---

## 6. 20-Player Roblox Server Egress Bandwidth Proof

All network values use SI units (`1 KB = 1,000 bytes`) including RakNet/Roblox framing headers (`32B` reliable / `28B` unreliable).

![20-Player Roblox Server Egress Bandwidth Budget](../analytics/plots/04_network_bandwidth_20p_budget.png)

### Per-Client Egress Budget Breakdown (`N = 20` Players)

| Traffic Component | Cadence / Packing | 20P Avg (KB/s) | Share of Total |
| :--- | :--- | :---: | :---: |
| `PlayerVitalsSync` (batched HUD snapshot) | **10 Hz**, `32B hdr + 16B meta + 20×8B` = 208B | **2.08 KB/s** | 13.0% |
| `FlashlightAimUnreliable` (`UnreliableRemoteEvent`) | **8 Hz**, culled nearby (~11 visible × 7B + 28B hdr) | **0.84 KB/s** | 5.2% |
| Event Deltas (`ObjectiveSync`, `RoundStateSync`, `DirectorCue`, doors) | Avg ~2.55 events/s × 112B | **0.29 KB/s** | 1.8% |
| `CCTVPingRequest` / Broadcast | 6s cooldown, avg ~1.3 pings/s × 76B | **0.10 KB/s** | 0.6% |
| **Subtotal: Custom RemoteEvents** | — | **3.30 KB/s** | **20.6%** |
| Roblox Engine Character + 2 Entities + World Replication | `StreamingEnabled` across 4 floors (~11 visible) | **12.73 KB/s** | 79.4% |
| **Combined Total (Average Tactical 20P)** | — | **16.03 KB/s** | **100.0%** |
| **Combined Total (P95 Zerg-Room Spike: 18/20 visible)** | Worst-case 1-room crowding + 1.45× events | **24.22 KB/s** | **< 28 KB/s** |

### Architecture Comparison @ 20 Players

| Architecture | Per-Client Egress | vs 28 KB/s Budget | vs 50 KB/s Roblox Soft Cap |
| :--- | :---: | :---: | :---: |
| **Optimized 10Hz Batched (Avg)** | **16.03 KB/s** | **−11.97 KB/s** ✅ | **−33.97 KB/s** ✅ |
| **Optimized 10Hz Batched (P95 Zerg)** | **24.22 KB/s** | **−3.78 KB/s** ✅ | **−25.78 KB/s** ✅ |
| Unoptimized 20Hz Batched (no culling) | 39.17 KB/s | +11.17 KB/s ❌ | −10.83 KB/s ⚠️ |
| Naive 60Hz Unbatched per-player Remotes | **121.16 KB/s** | **+93.16 KB/s** ❌ | **+71.16 KB/s** ❌ |

**Verdict:** Switching from naive 60Hz unbatched remotes to **10Hz compact batched vitals + 8Hz unreliable quantized aim + 4-floor spatial culling** cuts server egress by **86.8%** (121.16 → 16.03 KB/s avg), preserving ample headroom for mobile cellular connections even during a worst-case 18-player zerg spike (`24.22 KB/s`).

---

## 7. Production Recommendations & Core Constants (`BalanceConfig.luau`)

All parameters below are implemented and strictly typed in [`src/Shared/BalanceConfig.luau`](../src/Shared/BalanceConfig.luau):

- `NETWORK_HZ = 10` · `FLASHLIGHT_AIM_HZ = 8` · `MAX_EGRESS_KBPS_PER_CLIENT = 28`
- `BREAKERS_REQUIRED = 3` (fixed across B1, F1, F2); `thesisTapesRequired` scales `3..12`; `fusesRequired` scales `2..5`; `radioBroadcastSeconds` scales `45..90s`.
- `PLAYER_WALK_SPEED = 12` · `PLAYER_CROUCH_SPEED = 7` · `PLAYER_SPRINT_SPEED = 21` studs/s.
- `MAX_STAMINA = 100` (`18/s` drain, `11.5/s` regen) · `FLASHLIGHT_BATTERY_SEC = 180s`.
- `DOWNED_BLEEDOUT_SEC = 45s` · `REVIVE_DURATION_SEC = 3.5s` · `CCTV_PING_COOLDOWN_SEC = 6s`.
- `SANITY_BASE_DARK_DRAIN = 0.85/s`, `ENTITY_NEAR = 0.90/s`, `DOWNED = 0.45/s`, `SQUAD_AURA = +0.28/s` (capped at 3 mates = `+0.84/s`), `LIGHT_RECOVERY = +0.60/s`.
- **Anti-Zerg Enforcement:** Trigger *Sang Penguji Malam* audio warning/flicker at `CrowdNoiseHeat ≥ 60` (`Loud`) and immediate Hunt Lock-On at `Heat ≥ 80` (`ZergBeacon`).
- **Next-Step Live Telemetry Calibration (Post-Launch):** Instrument real Roblox match logs against the same schema (`benchmark_and_sim_results.csv`) to replace synthetic session priors and re-verify the `N=11` second-mannequin difficulty step.
