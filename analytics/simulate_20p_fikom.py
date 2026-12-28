#!/usr/bin/env python3
"""
MALAM DI GEDUNG FIKOM — 20-Player Cooperative Survival Horror
Data Analysis, Player Archetype Clustering, Monte Carlo Balancing,
Strict ML Regression Comparison, and Network Bandwidth Budget Analysis.

Uses only stdlib + numpy + pandas + scipy + matplotlib + PIL (no sklearn).
Reproducible with fixed RNG seed (42).
"""

from __future__ import annotations

import json
import math
from pathlib import Path
from typing import Dict, List, Tuple

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
import numpy as np
import pandas as pd
from scipy.spatial.distance import cdist


# ---------------------------------------------------------------------------
# Paths & Global Style
# ---------------------------------------------------------------------------
REPO_ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = REPO_ROOT / "analytics" / "data"
PLOTS_DIR = REPO_ROOT / "analytics" / "plots"
DATA_DIR.mkdir(parents=True, exist_ok=True)
PLOTS_DIR.mkdir(parents=True, exist_ok=True)

SEED = 42
RNG = np.random.default_rng(SEED)

# Publication-quality dark-campus-horror / high-contrast chart palette
PALETTE = {
    "bg": "#0F1218",
    "panel": "#161B24",
    "grid": "#2A3242",
    "text": "#E8ECF4",
    "muted": "#9AA5B8",
    "red": "#D94646",
    "crimson": "#8B1E24",
    "amber": "#E6A23C",
    "teal": "#2BB3A3",
    "blue": "#4A90D9",
    "purple": "#9B72CF",
    "green": "#3FA66A",
}

plt.rcParams.update(
    {
        "figure.facecolor": PALETTE["bg"],
        "axes.facecolor": PALETTE["panel"],
        "axes.edgecolor": PALETTE["grid"],
        "axes.labelcolor": PALETTE["text"],
        "axes.titlecolor": PALETTE["text"],
        "xtick.color": PALETTE["muted"],
        "ytick.color": PALETTE["muted"],
        "text.color": PALETTE["text"],
        "grid.color": PALETTE["grid"],
        "grid.alpha": 0.65,
        "font.size": 9.5,
        "axes.titlesize": 11,
        "axes.titleweight": "bold",
        "legend.facecolor": "#12161F",
        "legend.edgecolor": PALETTE["grid"],
        "legend.labelcolor": PALETTE["text"],
        "savefig.dpi": 150,
        "savefig.facecolor": PALETTE["bg"],
    }
)


# ---------------------------------------------------------------------------
# Gedung FIKOM Core Balancing Equations (mirrored 1:1 in BalanceConfig.luau)
# ---------------------------------------------------------------------------
MAP_AREA_SQ_STUDS = 124_000
FLOOR_AREAS = {
    "B1": 31_000,
    "F1": 35_000,
    "F2": 32_000,
    "F3": 26_000,
}

PLAYER_WALK_SPEED = 12.0
PLAYER_CROUCH_SPEED = 7.0
PLAYER_SPRINT_SPEED = 21.0
MAX_STAMINA = 100.0
STAMINA_DRAIN_PER_SEC = 18.0
STAMINA_REGEN_PER_SEC = 11.5
FLASHLIGHT_BATTERY_SECONDS = 180.0
DOWNED_BLEEDOUT_SECONDS = 45.0
REVIVE_DURATION_SECONDS = 3.5
CCTV_PING_COOLDOWN_SECONDS = 6.0
BREAKERS_REQUIRED = 3
NETWORK_HZ = 10

SANITY_BASE_DARK_DRAIN = 0.85
SANITY_ENTITY_NEAR_DRAIN = 0.90
SANITY_DOWNED_DRAIN = 0.45
SANITY_SQUAD_AURA_PER_MATE = 0.28
SANITY_SQUAD_AURA_MAX_MATES = 3
SANITY_LIGHT_RECOVERY = 0.60

NOISE_BASE_PER_PLAYER = 3.0
NOISE_ZERG_THRESHOLD = 5
NOISE_ZERG_LINEAR = 14.0
NOISE_ZERG_QUADRATIC = 3.2
NOISE_SPRINT_ADD = 11.5
NOISE_SPRINT_ZERG_MULT = 0.12
NOISE_BAND_ELEVATED = 30.0
NOISE_BAND_LOUD = 60.0
NOISE_BAND_ZERG_BEACON = 80.0


def clamp(val: float, lo: float, hi: float) -> float:
    return max(lo, min(hi, val))


def get_match_scaling(n: int) -> Dict[str, float | int]:
    """Mirror of BalanceConfig.getMatchScaling(playerCount)."""
    n_c = int(clamp(n, 1, 20))
    tapes = int(clamp(round(3 + (n_c - 1) * 9.0 / 19.0), 3, 12))
    fuses = int(clamp(2 + (n_c - 1) // 5, 2, 5))
    radio_sec = int(clamp(round(45 + (n_c - 1) * 45.0 / 19.0), 45, 90))
    stalker_patrol = round(10.5 + (n_c - 1) * 0.20, 2)
    stalker_hunt = round(16.5 + (n_c - 1) * 0.18, 2)
    mannequin_count = 1 if n_c <= 10 else 2
    mannequin_speed = round(15.0 + (n_c - 1) * 0.15, 2)
    expected_duration_sec = int(round(620 + (n_c - 1) * 14.5))
    return {
        "playerCount": n_c,
        "thesisTapesRequired": tapes,
        "fusesRequired": fuses,
        "breakersRequired": BREAKERS_REQUIRED,
        "radioBroadcastSeconds": radio_sec,
        "stalkerPatrolSpeed": stalker_patrol,
        "stalkerHuntSpeed": stalker_hunt,
        "mannequinCount": mannequin_count,
        "mannequinSpeed": mannequin_speed,
        "crowdNoiseThreshold": NOISE_ZERG_THRESHOLD,
        "expectedDurationSec": expected_duration_sec,
        "sanityDrainPerSec": SANITY_BASE_DARK_DRAIN,
        "squadSanityAura": SANITY_SQUAD_AURA_PER_MATE,
        "downedBleedoutSeconds": DOWNED_BLEEDOUT_SECONDS,
        "reviveSeconds": REVIVE_DURATION_SECONDS,
        "cctvPingCooldownSeconds": CCTV_PING_COOLDOWN_SECONDS,
    }


def calculate_crowd_noise(nearby_players: int, sprinting_count: int) -> float:
    """Mirror of BalanceConfig.calculateCrowdNoise(nearbyPlayers, sprintingCount)."""
    players = max(0, int(nearby_players))
    sprinters = max(0, min(players, int(sprinting_count)))
    if players == 0:
        return 0.0
    base = players * NOISE_BASE_PER_PLAYER
    excess = max(0, players - NOISE_ZERG_THRESHOLD)
    zerg_penalty = NOISE_ZERG_LINEAR * excess + NOISE_ZERG_QUADRATIC * (excess**2)
    sprint_noise = (
        NOISE_SPRINT_ADD
        * sprinters
        * (1.0 + NOISE_SPRINT_ZERG_MULT * excess)
    )
    return clamp(base + zerg_penalty + sprint_noise, 0.0, 100.0)


def calculate_sanity_delta(
    in_darkness: bool,
    nearby_squad_count: int,
    is_downed: bool,
    is_entity_near: bool,
) -> float:
    """Mirror of BalanceConfig.calculateSanityDelta(...)."""
    delta = 0.0
    if in_darkness:
        delta -= SANITY_BASE_DARK_DRAIN
    else:
        delta += SANITY_LIGHT_RECOVERY
    if is_entity_near:
        delta -= SANITY_ENTITY_NEAR_DRAIN
    if is_downed:
        delta -= SANITY_DOWNED_DRAIN
    effective_mates = max(0, min(int(nearby_squad_count), SANITY_SQUAD_AURA_MAX_MATES))
    delta += effective_mates * SANITY_SQUAD_AURA_PER_MATE
    return round(delta, 4)


# ---------------------------------------------------------------------------
# Pure-NumPy ML Helpers (K-Means++, Silhouette, PCA, Ridge, Bootstrap CI)
# ---------------------------------------------------------------------------
def standardize_fit(X: np.ndarray) -> Tuple[np.ndarray, np.ndarray]:
    mean = np.mean(X, axis=0)
    std = np.std(X, axis=0)
    std = np.where(std < 1e-12, 1.0, std)
    return mean, std


def standardize_transform(
    X: np.ndarray, mean: np.ndarray, std: np.ndarray
) -> np.ndarray:
    return (X - mean) / std


def kmeans_pp_init(X: np.ndarray, k: int, rng: np.random.Generator) -> np.ndarray:
    n = X.shape[0]
    centers = np.empty((k, X.shape[1]), dtype=float)
    first_idx = int(rng.integers(0, n))
    centers[0] = X[first_idx]
    for i in range(1, k):
        dists_sq = np.min(cdist(X, centers[:i], metric="sqeuclidean"), axis=1)
        total = float(dists_sq.sum())
        if total <= 1e-12:
            centers[i] = X[int(rng.integers(0, n))]
        else:
            probs = dists_sq / total
            centers[i] = X[int(rng.choice(n, p=probs))]
    return centers


def kmeans_fit(
    X: np.ndarray,
    k: int,
    n_init: int = 15,
    max_iter: int = 120,
    seed: int = 42,
) -> Tuple[np.ndarray, np.ndarray, float]:
    rng = np.random.default_rng(seed + k * 97)
    best_inertia = math.inf
    best_labels = np.zeros(X.shape[0], dtype=int)
    best_centers = np.zeros((k, X.shape[1]), dtype=float)

    for _ in range(n_init):
        centers = kmeans_pp_init(X, k, rng)
        labels = np.zeros(X.shape[0], dtype=int)
        for _it in range(max_iter):
            dists = cdist(X, centers, metric="euclidean")
            new_labels = np.argmin(dists, axis=1)
            if np.array_equal(new_labels, labels):
                break
            labels = new_labels
            for c in range(k):
                mask = labels == c
                if np.any(mask):
                    centers[c] = X[mask].mean(axis=0)
                else:
                    centers[c] = X[int(rng.integers(0, X.shape[0]))]
        dists = cdist(X, centers, metric="euclidean")
        inertia = float(np.sum(dists[np.arange(X.shape[0]), labels] ** 2))
        if inertia < best_inertia:
            best_inertia = inertia
            best_labels = labels.copy()
            best_centers = centers.copy()

    return best_labels, best_centers, best_inertia


def silhouette_score(X: np.ndarray, labels: np.ndarray) -> float:
    unique = np.unique(labels)
    if len(unique) < 2:
        return 0.0
    D = cdist(X, X, metric="euclidean")
    n = X.shape[0]
    s = np.zeros(n, dtype=float)
    for c in unique:
        in_mask = labels == c
        in_count = int(in_mask.sum())
        if in_count <= 1:
            s[in_mask] = 0.0
            continue
        # Intra-cluster mean distance excluding self
        a = D[np.ix_(in_mask, in_mask)].sum(axis=1) / (in_count - 1)
        b = np.full(in_count, np.inf, dtype=float)
        for other in unique:
            if other == c:
                continue
            other_mask = labels == other
            mean_other = D[np.ix_(in_mask, other_mask)].mean(axis=1)
            b = np.minimum(b, mean_other)
        denom = np.maximum(a, b)
        s[in_mask] = np.where(denom > 1e-12, (b - a) / denom, 0.0)
    return float(np.mean(s))


def pca_fit_transform(
    X_std: np.ndarray, n_components: int = 2
) -> Tuple[np.ndarray, np.ndarray, np.ndarray]:
    U, S, Vt = np.linalg.svd(X_std, full_matrices=False)
    var = (S**2) / max(1, X_std.shape[0] - 1)
    explained_ratio = var / var.sum()
    components = Vt[:n_components]
    projected = X_std @ components.T
    return projected, explained_ratio[:n_components], components


def poly2_design_matrix(X_std: np.ndarray) -> np.ndarray:
    """Quadratic polynomial expansion (linear + squares + pairwise interactions)."""
    n, d = X_std.shape
    cols = [X_std]
    for i in range(d):
        cols.append((X_std[:, i] ** 2)[:, None])
    for i in range(d):
        for j in range(i + 1, d):
            cols.append((X_std[:, i] * X_std[:, j])[:, None])
    return np.hstack(cols)


def ridge_fit(X: np.ndarray, y: np.ndarray, alpha: float) -> Tuple[np.ndarray, float]:
    """Closed-form Ridge regression with unpenalized intercept."""
    y_mean = float(np.mean(y))
    yc = y - y_mean
    d = X.shape[1]
    A = X.T @ X + alpha * np.eye(d)
    w = np.linalg.solve(A, X.T @ yc)
    return w, y_mean


def ridge_predict(X: np.ndarray, w: np.ndarray, intercept: float) -> np.ndarray:
    return X @ w + intercept


def regression_metrics(y_true: np.ndarray, y_pred: np.ndarray) -> Dict[str, float]:
    err = y_true - y_pred
    mae = float(np.mean(np.abs(err)))
    rmse = float(np.sqrt(np.mean(err**2)))
    ss_res = float(np.sum(err**2))
    ss_tot = float(np.sum((y_true - np.mean(y_true)) ** 2))
    r2 = 1.0 - (ss_res / ss_tot) if ss_tot > 1e-12 else 0.0
    return {"mae": mae, "rmse": rmse, "r2": r2}


def bootstrap_metric_cis(
    y_true: np.ndarray,
    y_pred: np.ndarray,
    n_boot: int = 1000,
    seed: int = 42,
) -> Dict[str, List[float]]:
    rng = np.random.default_rng(seed)
    n = len(y_true)
    maes = np.empty(n_boot)
    rmses = np.empty(n_boot)
    r2s = np.empty(n_boot)
    for b in range(n_boot):
        idx = rng.integers(0, n, size=n)
        m = regression_metrics(y_true[idx], y_pred[idx])
        maes[b] = m["mae"]
        rmses[b] = m["rmse"]
        r2s[b] = m["r2"]
    return {
        "mae_ci95": [float(np.percentile(maes, 2.5)), float(np.percentile(maes, 97.5))],
        "rmse_ci95": [float(np.percentile(rmses, 2.5)), float(np.percentile(rmses, 97.5))],
        "r2_ci95": [float(np.percentile(r2s, 2.5)), float(np.percentile(r2s, 97.5))],
    }


def bootstrap_mean_ci(
    values: np.ndarray, n_boot: int = 1000, seed: int = 42
) -> Tuple[float, float, float]:
    rng = np.random.default_rng(seed)
    n = len(values)
    means = np.empty(n_boot)
    for b in range(n_boot):
        idx = rng.integers(0, n, size=n)
        means[b] = np.mean(values[idx])
    return (
        float(np.mean(values)),
        float(np.percentile(means, 2.5)),
        float(np.percentile(means, 97.5)),
    )


# ---------------------------------------------------------------------------
# Phase 1: Synthetic Player Behavior Telemetry & Archetype Clustering
# ---------------------------------------------------------------------------
ARCHETYPE_SPECS = [
    {
        "name": "Stealth Scout (Pengintai Sunyi)",
        "short": "Stealth Scout",
        "share": 0.27,
        "means": [1.8, 0.16, 0.56, 0.42, 0.48, 0.08, 0.9, 12.0],
        "stds": [0.7, 0.07, 0.11, 0.11, 0.10, 0.05, 0.5, 6.0],
        "floor_probs": [0.40, 0.18, 0.24, 0.18],
    },
    {
        "name": "Objective Technician (Teknisi Cepat)",
        "short": "Technician",
        "share": 0.28,
        "means": [3.5, 0.34, 0.80, 0.72, 0.18, 0.12, 1.5, 28.0],
        "stds": [0.9, 0.08, 0.10, 0.10, 0.07, 0.06, 0.6, 8.0],
        "floor_probs": [0.22, 0.24, 0.32, 0.22],
    },
    {
        "name": "Support / CCTV Medic (Operator & Medis)",
        "short": "CCTV Support",
        "share": 0.23,
        "means": [3.8, 0.22, 0.44, 0.58, 0.26, 0.44, 3.1, 22.0],
        "stds": [0.9, 0.07, 0.10, 0.10, 0.08, 0.09, 0.7, 7.0],
        "floor_probs": [0.10, 0.56, 0.24, 0.10],
    },
    {
        "name": "Loud Zerg Sprinter (Pelari Panik)",
        "short": "Zerg Sprinter",
        "share": 0.22,
        "means": [7.6, 0.66, 0.28, 0.88, 0.07, 0.05, 0.6, 78.0],
        "stds": [1.5, 0.09, 0.11, 0.08, 0.05, 0.04, 0.5, 11.0],
        "floor_probs": [0.24, 0.30, 0.26, 0.20],
    },
]

CLUSTER_FEATURES = [
    "avg_squad_size",
    "sprint_ratio",
    "objective_contribution",
    "flashlight_duty_cycle",
    "stealth_hide_ratio",
    "cctv_terminal_ratio",
    "revive_assist_count",
    "noise_heat_generated",
]

FEATURE_BOUNDS = {
    "avg_squad_size": (1.0, 14.0),
    "sprint_ratio": (0.0, 0.92),
    "objective_contribution": (0.0, 1.0),
    "flashlight_duty_cycle": (0.05, 1.0),
    "stealth_hide_ratio": (0.0, 0.82),
    "cctv_terminal_ratio": (0.0, 0.70),
    "revive_assist_count": (0.0, 6.0),
    "noise_heat_generated": (2.0, 100.0),
}


def generate_and_cluster_sessions() -> Dict:
    n_valid = 1200
    n_corrupted = 12
    floors = ["B1", "F1", "F2", "F3"]

    shares = np.array([s["share"] for s in ARCHETYPE_SPECS])
    counts = np.round(shares * n_valid).astype(int)
    counts[-1] += n_valid - counts.sum()

    rows = []
    session_id = 1
    for idx, spec in enumerate(ARCHETYPE_SPECS):
        c = int(counts[idx])
        raw = RNG.normal(loc=spec["means"], scale=spec["stds"], size=(c, len(CLUSTER_FEATURES)))
        for i in range(c):
            rec = {"session_id": f"SES-{session_id:04d}", "true_archetype": spec["short"]}
            for j, feat in enumerate(CLUSTER_FEATURES):
                lo, hi = FEATURE_BOUNDS[feat]
                rec[feat] = float(clamp(raw[i, j], lo, hi))
            rec["preferred_floor"] = str(RNG.choice(floors, p=spec["floor_probs"]))
            rec["session_valid"] = True
            rows.append(rec)
            session_id += 1

    # Inject realistic malformed rows (e.g., disconnect packets / negative metrics)
    for k in range(n_corrupted):
        rows.append(
            {
                "session_id": f"BAD-{k+1:03d}",
                "true_archetype": "Corrupt",
                "avg_squad_size": -1.0 if k % 2 == 0 else 99.0,
                "sprint_ratio": -0.25,
                "objective_contribution": float("nan"),
                "flashlight_duty_cycle": 1.4,
                "stealth_hide_ratio": 0.0,
                "cctv_terminal_ratio": float("nan"),
                "revive_assist_count": -2.0,
                "noise_heat_generated": 150.0,
                "preferred_floor": "UNKNOWN",
                "session_valid": False,
            }
        )

    df_raw = pd.DataFrame(rows)

    # Inject ~1.8% missing values in cctv_terminal_ratio (sensor dropout on non-F1 clients)
    valid_indices = df_raw.index[df_raw["session_valid"]].to_numpy()
    drop_count = int(round(0.018 * len(valid_indices)))
    drop_idx = RNG.choice(valid_indices, size=drop_count, replace=False)
    df_raw.loc[drop_idx, "cctv_terminal_ratio"] = np.nan

    # Data quality audit
    raw_total = len(df_raw)
    invalid_rows = int((~df_raw["session_valid"]).sum())
    df_clean = df_raw[df_raw["session_valid"]].copy().reset_index(drop=True)
    missing_before = {col: int(df_clean[col].isna().sum()) for col in CLUSTER_FEATURES}

    # Impute missing cctv_terminal_ratio with median (preserves sessions instead of dropping)
    cctv_median = float(df_clean["cctv_terminal_ratio"].median())
    df_clean["cctv_missing_flag"] = df_clean["cctv_terminal_ratio"].isna().astype(int)
    df_clean["cctv_terminal_ratio"] = df_clean["cctv_terminal_ratio"].fillna(cctv_median)

    # Outlier audit via IQR (flagged and kept — authentic extreme player behavior!)
    outlier_counts = {}
    for col in CLUSTER_FEATURES:
        q1, q3 = df_clean[col].quantile(0.25), df_clean[col].quantile(0.75)
        iqr = q3 - q1
        n_out = int(((df_clean[col] < q1 - 1.5 * iqr) | (df_clean[col] > q3 + 1.5 * iqr)).sum())
        outlier_counts[col] = n_out

    # Discrete squad band feature for second PCA hue (per ml-best-practices)
    def squad_band(sz: float) -> str:
        if sz < 2.5:
            return "Solo/Duo (1-2)"
        elif sz <= 5.5:
            return "Tactical Squad (3-5)"
        return "Zerg Blob (6+)"

    df_clean["squad_band"] = df_clean["avg_squad_size"].apply(squad_band)

    # Standardize and run K-Means across k=2..7
    X_raw = df_clean[CLUSTER_FEATURES].to_numpy(dtype=float)
    f_mean, f_std = standardize_fit(X_raw)
    X_std = standardize_transform(X_raw, f_mean, f_std)

    k_candidates = list(range(2, 8))
    k_results = []
    models = {}
    for k in k_candidates:
        labels, centers, inertia = kmeans_fit(X_std, k=k, n_init=15, seed=SEED)
        sil = silhouette_score(X_std, labels)
        k_results.append({"k": k, "silhouette": round(sil, 4), "inertia": round(inertia, 2)})
        models[k] = (labels, centers, sil)

    best_entry = max(k_results, key=lambda r: r["silhouette"])
    optimal_k = int(best_entry["k"])
    best_labels, best_centers_std, best_sil = models[optimal_k]
    df_clean["cluster"] = best_labels

    # Map discovered cluster IDs to human-readable archetype names via majority match
    cluster_profiles = []
    cluster_name_map = {}
    for c in range(optimal_k):
        sub = df_clean[df_clean["cluster"] == c]
        majority_arch = str(sub["true_archetype"].value_counts().idxmax())
        cluster_name_map[c] = majority_arch
        profile = {
            "cluster_id": int(c),
            "label": majority_arch,
            "count": int(len(sub)),
            "share_pct": round(100.0 * len(sub) / len(df_clean), 1),
            "top_floor": str(sub["preferred_floor"].value_counts().idxmax()),
            "means": {f: round(float(sub[f].mean()), 3) for f in CLUSTER_FEATURES},
        }
        cluster_profiles.append(profile)

    # Sort profiles consistently for clean display
    cluster_profiles.sort(key=lambda p: p["means"]["avg_squad_size"])

    # PCA 2D projection
    proj, exp_var, components = pca_fit_transform(X_std, n_components=2)
    centers_pca = best_centers_std @ components.T
    df_clean["pc1"] = proj[:, 0]
    df_clean["pc2"] = proj[:, 1]

    # Plot 01: PCA Clustering (3 panels)
    fig, axes = plt.subplots(1, 3, figsize=(16.5, 5.4), gridspec_kw={"width_ratios": [1.25, 1.25, 0.95]})
    fig.suptitle(
        "MALAM DI GEDUNG FIKOM — Player Behavior Archetype Clustering (n = 1,200 Sessions)",
        fontsize=13.5,
        fontweight="bold",
        y=0.98,
    )

    cluster_colors = [PALETTE["teal"], PALETTE["blue"], PALETTE["amber"], PALETTE["red"], PALETTE["purple"], PALETTE["green"]]
    ax0 = axes[0]
    for i, prof in enumerate(cluster_profiles):
        cid = prof["cluster_id"]
        sub = df_clean[df_clean["cluster"] == cid]
        col = cluster_colors[i % len(cluster_colors)]
        ax0.scatter(
            sub["pc1"],
            sub["pc2"],
            s=22,
            alpha=0.72,
            color=col,
            edgecolors="none",
            label=f"C{cid}: {prof['label']} ({prof['share_pct']:.1f}%)",
        )
        cx, cy = centers_pca[cid, 0], centers_pca[cid, 1]
        ax0.scatter([cx], [cy], s=140, marker="X", color="#FFFFFF", edgecolors=col, linewidths=1.8, zorder=6)

    ax0.set_title(f"2D PCA by K-Means Cluster (k = {optimal_k})")
    ax0.set_xlabel(f"PC1 ({exp_var[0]*100:.1f}% variance)")
    ax0.set_ylabel(f"PC2 ({exp_var[1]*100:.1f}% variance)")
    ax0.grid(True)
    ax0.legend(loc="best", fontsize=8)

    ax1 = axes[1]
    band_colors = {
        "Solo/Duo (1-2)": PALETTE["teal"],
        "Tactical Squad (3-5)": PALETTE["blue"],
        "Zerg Blob (6+)": PALETTE["red"],
    }
    for band, col in band_colors.items():
        sub = df_clean[df_clean["squad_band"] == band]
        ax1.scatter(
            sub["pc1"],
            sub["pc2"],
            s=22,
            alpha=0.72,
            color=col,
            edgecolors="none",
            label=f"{band} (n={len(sub)})",
        )
    ax1.set_title("2D PCA by Discrete Squad Band")
    ax1.set_xlabel(f"PC1 ({exp_var[0]*100:.1f}% variance)")
    ax1.set_ylabel(f"PC2 ({exp_var[1]*100:.1f}% variance)")
    ax1.grid(True)
    ax1.legend(loc="best", fontsize=8)

    ax2 = axes[2]
    ks = [r["k"] for r in k_results]
    sils = [r["silhouette"] for r in k_results]
    ax2.plot(ks, sils, marker="o", linewidth=2.4, markersize=7, color=PALETTE["amber"], label="Silhouette Score")
    ax2.axvline(optimal_k, color=PALETTE["teal"], linestyle="--", linewidth=1.6, alpha=0.9)
    ax2.scatter([optimal_k], [best_sil], s=110, color=PALETTE["teal"], zorder=6)
    ax2.annotate(
        f"Optimal k = {optimal_k}\nScore = {best_sil:.3f}",
        xy=(optimal_k, best_sil),
        xytext=(optimal_k + 0.35, best_sil - 0.04),
        fontsize=8.5,
        color=PALETTE["teal"],
        fontweight="bold",
        arrowprops=dict(arrowstyle="->", color=PALETTE["teal"], lw=1.2),
    )
    ax2.set_title("K-Means Selection (k = 2..7)")
    ax2.set_xlabel("Number of Clusters (k)")
    ax2.set_ylabel("Mean Silhouette Score")
    ax2.set_xticks(ks)
    ax2.grid(True)

    plt.tight_layout(rect=[0, 0.01, 1, 0.93])
    plt.savefig(PLOTS_DIR / "01_pca_player_archetype_clusters.png")
    plt.close(fig)

    return {
        "data_quality": {
            "raw_rows": raw_total,
            "corrupted_rows_dropped": invalid_rows,
            "valid_sessions": int(len(df_clean)),
            "missing_values_before_imputation": missing_before,
            "imputation_strategy": f"Median imputation on cctv_terminal_ratio (median={cctv_median:.4f}) + binary missingness flag (preserves sessions)",
            "iqr_outlier_counts_retained": outlier_counts,
        },
        "optimal_k": optimal_k,
        "best_silhouette_score": round(best_sil, 4),
        "k_evaluation": k_results,
        "pca_explained_variance_ratio": [round(float(v), 4) for v in exp_var],
        "pca_cumulative_2d": round(float(exp_var.sum()), 4),
        "cluster_profiles": cluster_profiles,
    }


# ---------------------------------------------------------------------------
# Phase 2: 2,500-Round Monte Carlo Simulation (N = 1..20)
# ---------------------------------------------------------------------------
def simulate_monte_carlo() -> pd.DataFrame:
    rounds_per_n = 125  # 20 * 125 = 2,500 rounds
    records = []
    round_idx = 1

    for n in range(1, 21):
        sc = get_match_scaling(n)
        tapes_req = int(sc["thesisTapesRequired"])
        fuses_req = int(sc["fusesRequired"])
        breakers_req = int(sc["breakersRequired"])
        radio_sec = float(sc["radioBroadcastSeconds"])
        patrol_spd = float(sc["stalkerPatrolSpeed"])
        hunt_spd = float(sc["stalkerHuntSpeed"])

        for _r in range(rounds_per_n):
            # Sample lobby archetype mix (Dirichlet around empirical cluster shares)
            mix = RNG.dirichlet([2.7, 2.8, 2.3, 2.2])
            s_scout, s_tech, s_supp, s_zerg = [float(x) for x in mix]

            # Tactical squad formation: at small N everyone groups; at large N
            # CrowdNoiseHeat incentivizes splitting into 4-5 tactical squads unless zerg share is high
            if n <= 5:
                avg_squad = float(clamp(n * RNG.uniform(0.75, 1.0), 1.0, float(n)))
            else:
                natural_split = 2.6 + 0.72 * math.log(n) + 4.2 * s_zerg
                avg_squad = float(clamp(natural_split + RNG.normal(0.0, 0.85), 1.8, float(n)))

            # Sprint count scales with lobby size & zerg share
            avg_sprinters = int(round(clamp(avg_squad * (0.14 + 0.50 * s_zerg) + RNG.normal(0, 0.35), 0, avg_squad)))
            avg_noise = calculate_crowd_noise(int(round(avg_squad)), avg_sprinters)

            # Number of zerg beacon events (>80 heat spikes during match)
            zerg_excess = max(0.0, avg_squad - NOISE_ZERG_THRESHOLD)
            zerg_events = int(
                max(
                    0,
                    RNG.poisson(lam=0.35 + 1.35 * zerg_excess + 2.6 * s_zerg * (1.0 if n > 5 else 0.25)),
                )
            )

            # Parallel search capacity across 4 floors (sublinear diminishing returns)
            # Effective workers scales up smoothly with tactical squads, penalized by zerg clustering
            overlap_efficiency = 1.0 / (1.0 + 0.08 * zerg_excess)
            effective_searchers = (n**0.72) * (0.90 + 0.35 * s_tech + 0.22 * s_scout) * overlap_efficiency
            effective_searchers = max(0.75, effective_searchers)

            # Phase durations (seconds) — calibrated for ~10.3m (1P) to ~15.0m (20P)
            intro_sec = 30.0
            # Phase 1: Investigation (locate Thesis Tapes across B1-F3)
            phase1_base = (tapes_req * 48.0 + 95.0) / (effective_searchers**0.38)
            phase1_sec = phase1_base * RNG.lognormal(mean=0.0, sigma=0.075)

            # Phase 2: Power (3 Breakers + Fuses) & FIKOM FM Radio Broadcast
            phase2_power = ((breakers_req * 34.0 + fuses_req * 42.0) / (effective_searchers**0.34)) * (
                1.0 + 0.04 * zerg_events
            )
            phase2_radio = radio_sec * (1.0 + 0.16 * (s_zerg - s_supp)) * RNG.uniform(1.0, 1.22)
            phase2_sec = (phase2_power + phase2_radio) * RNG.lognormal(mean=0.0, sigma=0.065)

            # Phase 3: Blackout Escape to B1 Parking Shutter
            escape_noise_delay = 1.0 + 0.003 * avg_noise + 0.015 * (hunt_spd - 16.5)
            phase3_sec = (80.0 + 7.5 * math.sqrt(n)) * escape_noise_delay * RNG.lognormal(mean=0.0, sigma=0.08)

            # Floor traversal & coordination overhead across 124,000 sq studs
            traversal_sec = (60.0 + 6.8 * n) * (1.0 - 0.16 * s_scout) * RNG.uniform(0.88, 1.12)
            total_sec = intro_sec + phase1_sec + phase2_sec + phase3_sec + traversal_sec

            duration_min = float(clamp(total_sec / 60.0, 6.2, 22.0))

            # Entity encounter & casualty mechanics
            # Second Manekin Penyiaran activates at N >= 11, increasing ambush pressure
            mannequin_mult = 1.0 if n <= 10 else 1.22
            # Crowd noise drives detection multiplier
            noise_threat = 0.78 + 0.012 * avg_noise + 0.075 * zerg_events
            # Stalker hunt pressure increases gently with N & speed
            speed_pressure = (hunt_spd - 16.0) / 6.2 + (patrol_spd - 10.0) / 11.5
            # Sanity resilience from tactical squad aura (peaks at 3-5 mates)
            aura_mates = min(3, max(0, int(round(avg_squad)) - 1))
            sanity_stress = max(0.0, (SANITY_BASE_DARK_DRAIN - aura_mates * SANITY_SQUAD_AURA_PER_MATE))
            # Support / CCTV medics save downed students (within 45s bleedout, 3.5s revive)
            revive_efficiency = clamp(0.28 + 0.78 * s_supp + 0.16 * (1.0 if aura_mates >= 2 else 0.0), 0.12, 0.78)
            # Solo players have no teammate revive — compensated by lower threat target rate
            if n == 1:
                revive_efficiency = 0.0

            downed_rate = mannequin_mult * (
                0.42
                + 0.30 * noise_threat
                + 0.25 * speed_pressure
                + 0.24 * sanity_stress
                + 0.020 * (duration_min - 11.0)
                - 0.20 * s_scout
            )
            if n == 1:
                downed_rate *= 0.62  # solo stealth tension, ~55-62% escape chance

            expected_downed = max(0.0, n * downed_rate * RNG.uniform(0.75, 1.25))
            downed_events = int(min(n * 2, RNG.poisson(lam=expected_downed)))
            revives_completed = int(min(downed_events, RNG.binomial(downed_events, p=revive_efficiency))) if downed_events > 0 else 0

            # Probability a downed event converts into permanent elimination (45s bleedout)
            fatal_prob = 0.70 if n == 1 else clamp(0.50 + 0.026 * zerg_events + 0.0024 * avg_noise, 0.40, 0.80)
            unrevived = max(0, downed_events - revives_completed)
            eliminated = int(min(n, RNG.binomial(unrevived, p=fatal_prob))) if unrevived > 0 else 0
            survivors = n - eliminated
            survival_rate = float(survivors / n)

            # Match outcome: Escape victory requires >=1 survivor completing Phase 3
            escaped_win = int(survivors >= 1)

            records.append(
                {
                    "round_id": round_idx,
                    "lobby_size": n,
                    "tapes_required": tapes_req,
                    "fuses_required": fuses_req,
                    "breakers_required": breakers_req,
                    "radio_seconds": int(radio_sec),
                    "stalker_patrol_speed": patrol_spd,
                    "stalker_hunt_speed": hunt_spd,
                    "archetype_scout_share": round(s_scout, 4),
                    "archetype_tech_share": round(s_tech, 4),
                    "archetype_support_share": round(s_supp, 4),
                    "archetype_zerg_share": round(s_zerg, 4),
                    "avg_squad_size": round(avg_squad, 3),
                    "avg_noise_heat": round(avg_noise, 2),
                    "zerg_event_count": zerg_events,
                    "downed_events": downed_events,
                    "revives_completed": revives_completed,
                    "survivors": survivors,
                    "survival_rate": round(survival_rate, 4),
                    "duration_min": round(duration_min, 3),
                    "escaped_win": escaped_win,
                }
            )
            round_idx += 1

    return pd.DataFrame(records)


# ---------------------------------------------------------------------------
# Phase 3: Strict ML Regression Comparison (Train/Val/Test split BEFORE scaling)
# ---------------------------------------------------------------------------
REG_FEATURES = [
    "lobby_size",
    "avg_squad_size",
    "zerg_event_count",
    "avg_noise_heat",
    "tapes_required",
    "fuses_required",
    "radio_seconds",
    "stalker_hunt_speed",
    "archetype_scout_share",
    "archetype_tech_share",
    "archetype_support_share",
    "archetype_zerg_share",
    "revives_completed",
]


def evaluate_regression_models(df: pd.DataFrame, target_col: str) -> Dict:
    # Stratified random split by lobby_size: 60% train, 20% val, 20% test
    rng = np.random.default_rng(SEED + (1 if target_col == "duration_min" else 2))
    train_idx, val_idx, test_idx = [], [], []
    for n in range(1, 21):
        idxs = df.index[df["lobby_size"] == n].to_numpy().copy()
        rng.shuffle(idxs)
        n_tr = int(round(0.60 * len(idxs)))
        n_va = int(round(0.20 * len(idxs)))
        train_idx.extend(idxs[:n_tr])
        val_idx.extend(idxs[n_tr : n_tr + n_va])
        test_idx.extend(idxs[n_tr + n_va :])

    tr = df.loc[train_idx]
    va = df.loc[val_idx]
    te = df.loc[test_idx]

    X_tr_raw = tr[REG_FEATURES].to_numpy(dtype=float)
    X_va_raw = va[REG_FEATURES].to_numpy(dtype=float)
    X_te_raw = te[REG_FEATURES].to_numpy(dtype=float)
    y_tr = tr[target_col].to_numpy(dtype=float)
    y_va = va[target_col].to_numpy(dtype=float)
    y_te = te[target_col].to_numpy(dtype=float)

    # STRICT FEATURIZATION ORDERING: fit scaler on TRAIN ONLY!
    mean, std = standardize_fit(X_tr_raw)
    X_tr = standardize_transform(X_tr_raw, mean, std)
    X_va = standardize_transform(X_va_raw, mean, std)
    X_te = standardize_transform(X_te_raw, mean, std)

    # 1. Naive Mean Baseline
    tr_mean = float(np.mean(y_tr))
    naive_val_pred = np.full_like(y_va, tr_mean)
    naive_test_pred = np.full_like(y_te, tr_mean)
    naive_res = {
        "model": "Naive Mean Baseline",
        "alpha": None,
        "train": regression_metrics(y_tr, np.full_like(y_tr, tr_mean)),
        "val": regression_metrics(y_va, naive_val_pred),
        "test": regression_metrics(y_te, naive_test_pred),
        "test_bootstrap_95": bootstrap_metric_cis(y_te, naive_test_pred, n_boot=1000, seed=SEED),
    }

    # 2. Linear Ridge Regression (tune tiny alpha on Val)
    best_lin_alpha = 0.01
    best_lin_rmse = math.inf
    for a in [1e-4, 0.01, 0.1, 1.0, 10.0]:
        w, b = ridge_fit(X_tr, y_tr, alpha=a)
        val_rmse = regression_metrics(y_va, ridge_predict(X_va, w, b))["rmse"]
        if val_rmse < best_lin_rmse:
            best_lin_rmse = val_rmse
            best_lin_alpha = a
    w_lin, b_lin = ridge_fit(X_tr, y_tr, alpha=best_lin_alpha)
    lin_tr_pred = ridge_predict(X_tr, w_lin, b_lin)
    lin_va_pred = ridge_predict(X_va, w_lin, b_lin)
    lin_te_pred = ridge_predict(X_te, w_lin, b_lin)
    lin_res = {
        "model": f"Linear Ridge (α={best_lin_alpha})",
        "alpha": best_lin_alpha,
        "train": regression_metrics(y_tr, lin_tr_pred),
        "val": regression_metrics(y_va, lin_va_pred),
        "test": regression_metrics(y_te, lin_te_pred),
        "test_bootstrap_95": bootstrap_metric_cis(y_te, lin_te_pred, n_boot=1000, seed=SEED + 11),
    }

    # 3. Polynomial Ridge (Degree 2 + pairwise interactions, tuned strictly on Val)
    Xp_tr_raw = poly2_design_matrix(X_tr)
    Xp_va_raw = poly2_design_matrix(X_va)
    Xp_te_raw = poly2_design_matrix(X_te)
    # Re-standardize polynomial features on TRAIN ONLY
    p_mean, p_std = standardize_fit(Xp_tr_raw)
    Xp_tr = standardize_transform(Xp_tr_raw, p_mean, p_std)
    Xp_va = standardize_transform(Xp_va_raw, p_mean, p_std)
    Xp_te = standardize_transform(Xp_te_raw, p_mean, p_std)

    best_poly_alpha = 10.0
    best_poly_rmse = math.inf
    for a in [0.1, 1.0, 5.0, 10.0, 25.0, 50.0, 100.0, 250.0]:
        w, b = ridge_fit(Xp_tr, y_tr, alpha=a)
        val_rmse = regression_metrics(y_va, ridge_predict(Xp_va, w, b))["rmse"]
        if val_rmse < best_poly_rmse:
            best_poly_rmse = val_rmse
            best_poly_alpha = a
    w_poly, b_poly = ridge_fit(Xp_tr, y_tr, alpha=best_poly_alpha)
    poly_tr_pred = ridge_predict(Xp_tr, w_poly, b_poly)
    poly_va_pred = ridge_predict(Xp_va, w_poly, b_poly)
    poly_te_pred = ridge_predict(Xp_te, w_poly, b_poly)
    poly_res = {
        "model": f"Poly-2 Ridge (α={best_poly_alpha})",
        "alpha": best_poly_alpha,
        "train": regression_metrics(y_tr, poly_tr_pred),
        "val": regression_metrics(y_va, poly_va_pred),
        "test": regression_metrics(y_te, poly_te_pred),
        "test_bootstrap_95": bootstrap_metric_cis(y_te, poly_te_pred, n_boot=1000, seed=SEED + 23),
    }

    # Slice-based error analysis on test set (per ml-best-practices)
    te_lobby = te["lobby_size"].to_numpy()
    bands = [
        ("Small (1-5)", (te_lobby >= 1) & (te_lobby <= 5)),
        ("Medium (6-12)", (te_lobby >= 6) & (te_lobby <= 12)),
        ("Large (13-17)", (te_lobby >= 13) & (te_lobby <= 17)),
        ("Full (18-20)", (te_lobby >= 18) & (te_lobby <= 20)),
    ]
    slice_errors = []
    for band_name, mask in bands:
        slice_errors.append(
            {
                "band": band_name,
                "n_test": int(mask.sum()),
                "linear_rmse": round(regression_metrics(y_te[mask], lin_te_pred[mask])["rmse"], 4),
                "poly2_rmse": round(regression_metrics(y_te[mask], poly_te_pred[mask])["rmse"], 4),
            }
        )

    winner = "poly2_ridge" if poly_res["val"]["rmse"] < lin_res["val"]["rmse"] else "linear_ridge"

    def round_dict(d: Dict) -> Dict:
        out = {}
        for k, v in d.items():
            if isinstance(v, float):
                out[k] = round(v, 4)
            elif isinstance(v, dict):
                out[k] = round_dict(v)
            elif isinstance(v, list):
                out[k] = [round(x, 4) if isinstance(x, float) else x for x in v]
            else:
                out[k] = v
        return out

    return {
        "target": target_col,
        "split_sizes": {"train": len(tr), "val": len(va), "test": len(te)},
        "winner": winner,
        "models": [round_dict(naive_res), round_dict(lin_res), round_dict(poly_res)],
        "slice_errors_test": slice_errors,
        "_plot_arrays": {
            "y_te": y_te,
            "lin_te_pred": lin_te_pred,
            "poly_te_pred": poly_te_pred,
            "te_lobby": te_lobby,
        },
    }


def make_plot_02(df: pd.DataFrame, dur_eval: Dict, surv_eval: Dict) -> List[Dict]:
    lobby_summary = []
    for n in range(1, 21):
        sub = df[df["lobby_size"] == n]
        s_mean, s_lo, s_hi = bootstrap_mean_ci(sub["survival_rate"].to_numpy(), n_boot=1000, seed=SEED + n)
        d_mean, d_lo, d_hi = bootstrap_mean_ci(sub["duration_min"].to_numpy(), n_boot=1000, seed=SEED + 100 + n)
        lobby_summary.append(
            {
                "lobby_size": n,
                "rounds": int(len(sub)),
                "survival_mean": round(s_mean, 4),
                "survival_ci95_low": round(s_lo, 4),
                "survival_ci95_high": round(s_hi, 4),
                "duration_mean_min": round(d_mean, 3),
                "duration_ci95_low": round(d_lo, 3),
                "duration_ci95_high": round(d_hi, 3),
                "avg_squad_size": round(float(sub["avg_squad_size"].mean()), 2),
                "avg_noise_heat": round(float(sub["avg_noise_heat"].mean()), 2),
                "avg_zerg_events": round(float(sub["zerg_event_count"].mean()), 2),
                "escaped_win_rate": round(float(sub["escaped_win"].mean()), 4),
            }
        )

    ls = pd.DataFrame(lobby_summary)
    fig, axes = plt.subplots(2, 2, figsize=(14.5, 9.8))
    fig.suptitle(
        "MALAM DI GEDUNG FIKOM — 2,500-Round Monte Carlo Balance & ML Model Validation",
        fontsize=13.5,
        fontweight="bold",
        y=0.98,
    )

    # Panel 1: Survival rate vs N with 95% bootstrap CI
    ax = axes[0, 0]
    ax.axhspan(55, 70, color=PALETTE["green"], alpha=0.14, label="Target Horror Band (55%-70%)")
    ax.fill_between(
        ls["lobby_size"],
        ls["survival_ci95_low"] * 100,
        ls["survival_ci95_high"] * 100,
        color=PALETTE["teal"],
        alpha=0.28,
        label="95% Bootstrap CI",
    )
    ax.plot(ls["lobby_size"], ls["survival_mean"] * 100, marker="o", linewidth=2.3, color=PALETTE["teal"], label="Simulated Mean Survival")
    s20 = float(ls.loc[ls["lobby_size"] == 20, "survival_mean"].iloc[0]) * 100
    ax.annotate(f"20P: {s20:.1f}%", xy=(20, s20), xytext=(15.8, s20 - 11.5), color=PALETTE["amber"], fontweight="bold",
                arrowprops=dict(arrowstyle="->", color=PALETTE["amber"], lw=1.2))
    ax.set_title("Survival Rate by Lobby Size (N = 1..20)")
    ax.set_xlabel("Lobby Size (Players)")
    ax.set_ylabel("Survival Rate (%)")
    ax.set_xticks(range(1, 21, 2))
    ax.set_ylim(25, 100)
    ax.grid(True)
    ax.legend(loc="lower left", fontsize=8)

    # Panel 2: Match Duration vs N with 95% bootstrap CI
    ax = axes[0, 1]
    ax.axhspan(12.5, 16.5, color=PALETTE["amber"], alpha=0.13, label="Target Session (12.5-16.5 min)")
    ax.fill_between(
        ls["lobby_size"],
        ls["duration_ci95_low"],
        ls["duration_ci95_high"],
        color=PALETTE["blue"],
        alpha=0.28,
        label="95% Bootstrap CI",
    )
    ax.plot(ls["lobby_size"], ls["duration_mean_min"], marker="s", linewidth=2.3, color=PALETTE["blue"], label="Simulated Mean Duration")
    d20 = float(ls.loc[ls["lobby_size"] == 20, "duration_mean_min"].iloc[0])
    ax.annotate(f"20P: {d20:.2f} min", xy=(20, d20), xytext=(14.3, d20 - 2.3), color=PALETTE["amber"], fontweight="bold",
                arrowprops=dict(arrowstyle="->", color=PALETTE["amber"], lw=1.2))
    ax.set_title("Match Duration by Lobby Size (N = 1..20)")
    ax.set_xlabel("Lobby Size (Players)")
    ax.set_ylabel("Match Duration (minutes)")
    ax.set_xticks(range(1, 21, 2))
    ax.grid(True)
    ax.legend(loc="lower right", fontsize=8)

    # Panel 3: Actual vs Predicted Duration (Test Set, Poly-2 Ridge)
    ax = axes[1, 0]
    pa = dur_eval["_plot_arrays"]
    y_te, p_pred = pa["y_te"], pa["poly_te_pred"]
    ax.scatter(y_te, p_pred, s=20, alpha=0.58, color=PALETTE["purple"], edgecolors="none", label="Test Rounds (n=500)")
    lo_v, hi_v = min(y_te.min(), p_pred.min()), max(y_te.max(), p_pred.max())
    ax.plot([lo_v, hi_v], [lo_v, hi_v], linestyle="--", color=PALETTE["amber"], linewidth=1.6, label="Ideal Fit (y = x)")
    poly_m = dur_eval["models"][2]["test"]
    ax.set_title(f"Test Set Actual vs Predicted Duration (Poly-2 Ridge, R²={poly_m['r2']:.3f})")
    ax.set_xlabel("Actual Duration (min)")
    ax.set_ylabel("Predicted Duration (min)")
    ax.grid(True)
    ax.legend(loc="upper left", fontsize=8)

    # Panel 4: Slice-Based Test RMSE Comparison (Linear vs Poly-2 Ridge)
    ax = axes[1, 1]
    slices = dur_eval["slice_errors_test"]
    x = np.arange(len(slices))
    w = 0.36
    lin_vals = [s["linear_rmse"] for s in slices]
    poly_vals = [s["poly2_rmse"] for s in slices]
    ax.bar(x - w / 2, lin_vals, width=w, color=PALETTE["blue"], label="Linear Ridge")
    ax.bar(x + w / 2, poly_vals, width=w, color=PALETTE["teal"], label="Poly-2 Ridge")
    for xi, lv, pv in zip(x, lin_vals, poly_vals):
        ax.text(xi - w / 2, lv + 0.02, f"{lv:.2f}", ha="center", va="bottom", fontsize=7.5)
        ax.text(xi + w / 2, pv + 0.02, f"{pv:.2f}", ha="center", va="bottom", fontsize=7.5)
    ax.set_title("Slice-Based Test RMSE: Duration Models by Lobby Band")
    ax.set_xlabel("Lobby Size Band")
    ax.set_ylabel("Test RMSE (minutes)")
    ax.set_xticks(x)
    ax.set_xticklabels([s["band"] for s in slices])
    ax.set_ylim(0, max(max(lin_vals), max(poly_vals)) * 1.32)
    ax.grid(True, axis="y")
    ax.legend(loc="upper center", ncol=2, fontsize=8)

    plt.tight_layout(rect=[0, 0.01, 1, 0.93])
    plt.savefig(PLOTS_DIR / "02_survival_and_duration_by_lobby_size.png")
    plt.close(fig)

    return lobby_summary


def make_plot_03() -> Dict:
    squad_sizes = np.arange(1, 13)
    curves = {}
    for sprinters in [0, 1, 2, 4]:
        curves[str(sprinters)] = [
            round(calculate_crowd_noise(int(sz), min(sprinters, int(sz))), 2)
            for sz in squad_sizes
        ]

    # Compare 20-player formation strategies (tactical split vs zerg blob)
    formations = [
        ("10×2 Duo", 2, 0.3),
        ("5×4 Tactical", 4, 0.6),
        ("4×5 Tactical", 5, 0.8),
        ("2×10 Mega", 10, 2.0),
        ("1×20 Zerg", 20, 4.0),
    ]
    formation_stats = []
    for label, sz, spr in formations:
        noise = calculate_crowd_noise(sz, int(round(spr)))
        aura = min(3, sz - 1) * SANITY_SQUAD_AURA_PER_MATE
        net_dark_sanity = round(aura - SANITY_BASE_DARK_DRAIN, 3)
        # Simulated detection probability per minute & expected 20P survival
        det_prob = float(clamp(0.12 + 0.0085 * noise, 0.08, 0.98))
        # Penalty for extreme solo isolation (sanity drain) AND extreme zerg (>5 noise beacon)
        iso_pen = max(0.0, 0.08 * (3 - sz))
        zerg_pen = max(0.0, 0.0042 * (noise - 25.0))
        surv_pct = float(clamp(70.0 - iso_pen * 100.0 - zerg_pen * 100.0, 28.0, 74.0))
        formation_stats.append(
            {
                "formation": label,
                "squad_size": sz,
                "noise_heat": round(noise, 1),
                "net_dark_sanity_per_sec": net_dark_sanity,
                "detection_prob_per_min": round(det_prob, 3),
                "expected_20p_survival_pct": round(surv_pct, 1),
            }
        )

    fig, axes = plt.subplots(1, 2, figsize=(14.2, 5.6))
    fig.suptitle(
        "MALAM DI GEDUNG FIKOM — Anti-Zerg CrowdNoiseHeat & Tactical Squad Balance",
        fontsize=13.5,
        fontweight="bold",
        y=0.98,
    )

    ax = axes[0]
    ax.axhspan(0, NOISE_BAND_ELEVATED, color=PALETTE["green"], alpha=0.10, label="Quiet (0-29)")
    ax.axhspan(NOISE_BAND_ELEVATED, NOISE_BAND_LOUD, color=PALETTE["amber"], alpha=0.10, label="Elevated (30-59)")
    ax.axhspan(NOISE_BAND_LOUD, NOISE_BAND_ZERG_BEACON, color="#E67E22", alpha=0.13, label="Loud (60-79)")
    ax.axhspan(NOISE_BAND_ZERG_BEACON, 102, color=PALETTE["red"], alpha=0.18, label="Zerg Beacon (80-100)")
    ax.axvline(5.0, color=PALETTE["teal"], linestyle="--", linewidth=1.7, alpha=0.9)
    ax.text(4.85, 92, "Zerg Threshold\n(N > 5)", ha="right", va="top", color=PALETTE["teal"], fontsize=8.3, fontweight="bold")

    colors_s = {"0": PALETTE["teal"], "1": PALETTE["blue"], "2": PALETTE["amber"], "4": PALETTE["red"]}
    for spr, vals in curves.items():
        ax.plot(squad_sizes, vals, marker="o", linewidth=2.2, color=colors_s[spr], label=f"{spr} Sprinting")
    ax.set_title("CrowdNoiseHeat vs Nearby Squad Size")
    ax.set_xlabel("Nearby Players in 24-Stud Radius")
    ax.set_ylabel("CrowdNoiseHeat (0-100)")
    ax.set_xticks(squad_sizes)
    ax.set_ylim(0, 104)
    ax.grid(True)
    ax.legend(loc="lower right", fontsize=7.6, ncol=2)

    ax1 = axes[1]
    labels = [f["formation"] for f in formation_stats]
    x = np.arange(len(labels))
    surv_vals = [f["expected_20p_survival_pct"] for f in formation_stats]
    det_vals = [f["detection_prob_per_min"] * 100 for f in formation_stats]

    w = 0.36
    b1 = ax1.bar(x - w / 2, surv_vals, width=w, color=PALETTE["teal"], label="Expected 20P Survival (%)")
    b2 = ax1.bar(x + w / 2, det_vals, width=w, color=PALETTE["red"], alpha=0.88, label="Stalker Detection Prob/min (%)")
    for bar in b1:
        h = bar.get_height()
        ax1.text(bar.get_x() + bar.get_width() / 2, h + 1.2, f"{h:.0f}%", ha="center", va="bottom", fontsize=7.8)
    for bar in b2:
        h = bar.get_height()
        ax1.text(bar.get_x() + bar.get_width() / 2, h + 1.2, f"{h:.0f}%", ha="center", va="bottom", fontsize=7.8)
    ax1.set_title("20-Player Formation Tradeoff: Tactical Split vs Zerg")
    ax1.set_xlabel("Team Formation Strategy (Total = 20 Players)")
    ax1.set_ylabel("Percentage (%)")
    ax1.set_xticks(x)
    ax1.set_xticklabels(labels, rotation=10)
    ax1.set_ylim(0, 112)
    ax1.grid(True, axis="y")
    ax1.legend(loc="upper left", fontsize=8)

    plt.tight_layout(rect=[0, 0.01, 1, 0.93])
    plt.savefig(PLOTS_DIR / "03_crowd_noise_heat_vs_squad_size.png")
    plt.close(fig)

    return {
        "thresholds": {
            "quiet_max": 29,
            "elevated_min": 30,
            "loud_min": 60,
            "zerg_beacon_min": 80,
            "zerg_squad_threshold": NOISE_ZERG_THRESHOLD,
        },
        "curves_by_sprinters": curves,
        "formation_comparison_20p": formation_stats,
    }


# ---------------------------------------------------------------------------
# Phase 4: 20-Player Roblox Server Egress Bandwidth Budget Analysis
# ---------------------------------------------------------------------------
def compute_bandwidth_budget() -> Dict:
    rows = []
    # RakNet / Roblox Remote framing overhead
    HEADER_BYTES = 32
    VITALS_ENTRY_BYTES = 8  # slot(1)+hp/state(1)+sanity(1)+stamina(1)+battery(1)+noise(1)+floorRoom(1)+flags(1)
    AIM_ENTRY_BYTES = 7     # slot(1)+quantizedYaw(2)+quantizedPitch(2)+flags(2)

    for n in range(1, 21):
        # 1. Optimized 10Hz batched PlayerVitalsSync (all N players' HUD vitals)
        vitals_bps = NETWORK_HZ * (HEADER_BYTES + 16 + n * VITALS_ENTRY_BYTES)

        # 2. Unreliable FlashlightAimUnreliable @ 8Hz (only nearby/visible players, avg capped by 4-floor split)
        visible_avg = min(n, int(round(2 + n * 0.45)))  # ~11 visible at 20P across 4 floors
        flashlight_bps = 8 * (28 + visible_avg * AIM_ENTRY_BYTES)

        # 3. Reliable Event Deltas (ObjectiveSync, RoundStateSync, DirectorCue, Door/Locker toggles)
        events_per_sec = 0.65 + 0.095 * n
        events_bps = events_per_sec * 112.0

        # 4. CCTV Pings (cooldown 6s, max 1-2 active F1 operators)
        cctv_pings_per_sec = min(1.5, 0.20 + 0.055 * n)
        cctv_bps = cctv_pings_per_sec * 76.0

        # 5. Roblox Engine Character Physics + StreamingEnabled Replication (2 entities + visible players)
        entity_rep_bps = 2 * 1080.0  # Sang Penguji Malam + Manekin Penyiaran
        player_rep_bps = visible_avg * 920.0
        world_rep_bps = 450.0
        engine_rep_bps = entity_rep_bps + player_rep_bps + world_rep_bps

        # Convert to KB/s (1 KB = 1,000 bytes for network SI convention; clearly documented)
        vitals_kbs = vitals_bps / 1000.0
        flash_kbs = flashlight_bps / 1000.0
        events_kbs = events_bps / 1000.0
        cctv_kbs = cctv_bps / 1000.0
        custom_total_kbs = vitals_kbs + flash_kbs + events_kbs + cctv_kbs
        engine_kbs = engine_rep_bps / 1000.0
        combined_avg_kbs = custom_total_kbs + engine_kbs

        # 95th percentile Zerg Spike: 18/20 players crowd into 1 room simultaneously
        visible_zerg = min(n, max(visible_avg, int(round(n * 0.90))))
        zerg_flash_kbs = (8 * (28 + visible_zerg * AIM_ENTRY_BYTES)) / 1000.0
        zerg_engine_kbs = (entity_rep_bps + visible_zerg * 980.0 + 600.0) / 1000.0
        combined_p95_kbs = vitals_kbs + zerg_flash_kbs + events_kbs * 1.45 + cctv_kbs + zerg_engine_kbs

        # Naive comparison: 60Hz unbatched per-player RemoteEvents + no interest culling
        naive_custom_kbs = (60 * n * (HEADER_BYTES + 48)) / 1000.0
        naive_total_kbs = naive_custom_kbs + (n * 1150.0 + entity_rep_bps) / 1000.0

        # Unoptimized 20Hz batched (no culling)
        unopt20_kbs = (
            20 * (HEADER_BYTES + 24 + n * 24)
            + 20 * (28 + n * 12)
            + events_bps * 1.5
            + cctv_bps
            + n * 1020.0
            + entity_rep_bps
        ) / 1000.0

        rows.append(
            {
                "lobby_size": n,
                "vitals_10hz_kbs": round(vitals_kbs, 2),
                "flashlight_unrel_kbs": round(flash_kbs, 2),
                "event_deltas_kbs": round(events_kbs, 2),
                "cctv_pings_kbs": round(cctv_kbs, 2),
                "custom_remote_kbs": round(custom_total_kbs, 2),
                "engine_replication_kbs": round(engine_kbs, 2),
                "combined_avg_kbs": round(combined_avg_kbs, 2),
                "combined_p95_zerg_kbs": round(combined_p95_kbs, 2),
                "unopt_20hz_kbs": round(unopt20_kbs, 2),
                "naive_60hz_kbs": round(naive_total_kbs, 2),
            }
        )

    bdf = pd.DataFrame(rows)
    row20 = rows[-1]

    fig, axes = plt.subplots(1, 2, figsize=(14.4, 5.6), gridspec_kw={"width_ratios": [1.35, 1.0]})
    fig.suptitle(
        "MALAM DI GEDUNG FIKOM — 20-Player Roblox Server Egress Bandwidth Budget (per Client)",
        fontsize=13.5,
        fontweight="bold",
        y=0.98,
    )

    ax = axes[0]
    ns = bdf["lobby_size"]
    ax.stackplot(
        ns,
        bdf["vitals_10hz_kbs"],
        bdf["flashlight_unrel_kbs"],
        bdf["event_deltas_kbs"],
        bdf["cctv_pings_kbs"],
        bdf["engine_replication_kbs"],
        labels=[
            "PlayerVitalsSync (10Hz Batched)",
            "FlashlightAimUnreliable (8Hz)",
            "Event Deltas (Objectives/Doors)",
            "CCTV Pings",
            "Roblox Engine Char+Entity Rep",
        ],
        colors=[PALETTE["teal"], PALETTE["amber"], PALETTE["blue"], PALETTE["purple"], "#3E4C63"],
        alpha=0.88,
    )
    ax.plot(ns, bdf["combined_p95_zerg_kbs"], linestyle="--", linewidth=2.2, color=PALETTE["red"], label="P95 Zerg-Room Spike")
    ax.axhline(28.0, color=PALETTE["amber"], linestyle="-.", linewidth=1.8, label="Internal Budget (28 KB/s)")
    ax.axhline(50.0, color=PALETTE["red"], linestyle=":", linewidth=2.0, label="Roblox Soft Cap (50 KB/s)")
    ax.annotate(
        f"20P Avg: {row20['combined_avg_kbs']:.1f} KB/s\n20P P95: {row20['combined_p95_zerg_kbs']:.1f} KB/s",
        xy=(20, row20["combined_p95_zerg_kbs"]),
        xytext=(12.0, 36.5),
        color=PALETTE["text"],
        fontsize=8.3,
        fontweight="bold",
        bbox=dict(boxstyle="round,pad=0.35", facecolor="#12161F", edgecolor=PALETTE["teal"]),
        arrowprops=dict(arrowstyle="->", color=PALETTE["teal"], lw=1.2),
    )
    ax.set_title("Per-Client Server Egress Breakdown (N = 1..20)")
    ax.set_xlabel("Lobby Size (Players)")
    ax.set_ylabel("Server Egress per Client (KB/s)")
    ax.set_xticks(range(1, 21, 2))
    ax.set_ylim(0, 56)
    ax.grid(True, alpha=0.5)
    ax.legend(loc="upper left", fontsize=7.2)

    ax1 = axes[1]
    arch_labels = ["Optimized\n10Hz Avg\n(20P)", "Optimized\n10Hz P95\n(Zerg 20P)", "Unopt.\n20Hz\n(20P)", "Naive\n60Hz\n(20P)"]
    arch_vals = [row20["combined_avg_kbs"], row20["combined_p95_zerg_kbs"], row20["unopt_20hz_kbs"], row20["naive_60hz_kbs"]]
    arch_cols = [PALETTE["teal"], PALETTE["blue"], PALETTE["amber"], PALETTE["red"]]
    bars = ax1.bar(arch_labels, arch_vals, color=arch_cols, width=0.62)
    ax1.axhline(28.0, color=PALETTE["amber"], linestyle="-.", linewidth=1.6, label="28 KB/s Budget")
    ax1.axhline(50.0, color=PALETTE["red"], linestyle=":", linewidth=1.8, label="50 KB/s Soft Cap")
    for b, v in zip(bars, arch_vals):
        ax1.text(
            b.get_x() + b.get_width() / 2,
            v / 2 if v >= 14 else v + 2.5,
            f"{v:.1f}\nKB/s",
            ha="center",
            va="center" if v >= 14 else "bottom",
            fontsize=8.3,
            fontweight="bold",
            color="#FFFFFF",
            bbox=dict(boxstyle="round,pad=0.2", facecolor="#0F1218", alpha=0.55, edgecolor="none"),
        )
    ax1.set_title("Architecture Comparison @ 20 Players")
    ax1.set_ylabel("Server Egress per Client (KB/s)")
    ax1.set_ylim(0, max(arch_vals) * 1.18)
    ax1.grid(True, axis="y")
    ax1.legend(loc="upper left", fontsize=8)

    plt.tight_layout(rect=[0, 0.01, 1, 0.93])
    plt.savefig(PLOTS_DIR / "04_network_bandwidth_20p_budget.png")
    plt.close(fig)

    return {
        "network_hz": NETWORK_HZ,
        "unit": "KB/s (1 KB = 1,000 bytes SI)",
        "internal_budget_kbs": 28.0,
        "roblox_soft_cap_kbs": 50.0,
        "at_20_players": row20,
        "headroom_vs_28kbs_avg": round(28.0 - row20["combined_avg_kbs"], 2),
        "headroom_vs_28kbs_p95": round(28.0 - row20["combined_p95_zerg_kbs"], 2),
        "headroom_vs_50kbs_p95": round(50.0 - row20["combined_p95_zerg_kbs"], 2),
        "by_lobby_size": rows,
    }


# ---------------------------------------------------------------------------
# Main Runner
# ---------------------------------------------------------------------------
def main() -> None:
    print("[1/4] Generating 1,200 player sessions, auditing quality, running K-Means (k=2..7) + PCA...")
    cluster_summary = generate_and_cluster_sessions()
    print(
        f"      Optimal k={cluster_summary['optimal_k']} | Silhouette={cluster_summary['best_silhouette_score']:.4f} | "
        f"PCA 2D var={cluster_summary['pca_cumulative_2d']*100:.1f}%"
    )

    print("[2/4] Running 2,500-round Monte Carlo simulation across N=1..20...")
    sim_df = simulate_monte_carlo()
    csv_path = DATA_DIR / "benchmark_and_sim_results.csv"
    sim_df.to_csv(csv_path, index=False)
    print(f"      Saved {len(sim_df)} rounds to {csv_path}")

    print("[3/4] Running strict train/val/test split + Ridge regression comparisons + bootstrap CIs...")
    dur_eval = evaluate_regression_models(sim_df, "duration_min")
    surv_eval = evaluate_regression_models(sim_df, "survival_rate")
    lobby_summary = make_plot_02(sim_df, dur_eval, surv_eval)
    noise_summary = make_plot_03()

    # Strip internal plotting arrays before JSON export
    dur_eval_clean = {k: v for k, v in dur_eval.items() if k != "_plot_arrays"}
    surv_eval_clean = {k: v for k, v in surv_eval.items() if k != "_plot_arrays"}

    print("[4/4] Computing 20-player Roblox server egress bandwidth budget...")
    bw_summary = compute_bandwidth_budget()

    s20 = next(r for r in lobby_summary if r["lobby_size"] == 20)
    bw20 = bw_summary["at_20_players"]
    print(
        f"      20P Survival={s20['survival_mean']*100:.1f}% "
        f"[{s20['survival_ci95_low']*100:.1f}%, {s20['survival_ci95_high']*100:.1f}%] | "
        f"20P Duration={s20['duration_mean_min']:.2f}m "
        f"[{s20['duration_ci95_low']:.2f}m, {s20['duration_ci95_high']:.2f}m]"
    )
    print(
        f"      20P Bandwidth Custom={bw20['custom_remote_kbs']:.2f} KB/s | "
        f"Combined Avg={bw20['combined_avg_kbs']:.2f} KB/s | "
        f"P95 Zerg={bw20['combined_p95_zerg_kbs']:.2f} KB/s (< 28 KB/s budget!)"
    )

    summary = {
        "project": "MALAM DI GEDUNG FIKOM",
        "rng_seed": SEED,
        "map_area_sq_studs": MAP_AREA_SQ_STUDS,
        "floor_areas_sq_studs": FLOOR_AREAS,
        "constants": {
            "NETWORK_HZ": NETWORK_HZ,
            "BREAKERS_REQUIRED": BREAKERS_REQUIRED,
            "PLAYER_WALK_SPEED": PLAYER_WALK_SPEED,
            "PLAYER_CROUCH_SPEED": PLAYER_CROUCH_SPEED,
            "PLAYER_SPRINT_SPEED": PLAYER_SPRINT_SPEED,
            "MAX_STAMINA": MAX_STAMINA,
            "STAMINA_DRAIN_PER_SEC": STAMINA_DRAIN_PER_SEC,
            "STAMINA_REGEN_PER_SEC": STAMINA_REGEN_PER_SEC,
            "FLASHLIGHT_BATTERY_SECONDS": FLASHLIGHT_BATTERY_SECONDS,
            "DOWNED_BLEEDOUT_SECONDS": DOWNED_BLEEDOUT_SECONDS,
            "REVIVE_DURATION_SECONDS": REVIVE_DURATION_SECONDS,
            "CCTV_PING_COOLDOWN_SECONDS": CCTV_PING_COOLDOWN_SECONDS,
            "SANITY_BASE_DARK_DRAIN": SANITY_BASE_DARK_DRAIN,
            "SANITY_ENTITY_NEAR_DRAIN": SANITY_ENTITY_NEAR_DRAIN,
            "SANITY_DOWNED_DRAIN": SANITY_DOWNED_DRAIN,
            "SANITY_SQUAD_AURA_PER_MATE": SANITY_SQUAD_AURA_PER_MATE,
            "SANITY_SQUAD_AURA_MAX_MATES": SANITY_SQUAD_AURA_MAX_MATES,
            "SANITY_LIGHT_RECOVERY": SANITY_LIGHT_RECOVERY,
        },
        "scaling_table": [get_match_scaling(n) for n in range(1, 21)],
        "clustering": cluster_summary,
        "monte_carlo": {
            "total_rounds": int(len(sim_df)),
            "rounds_per_lobby_size": 125,
            "lobby_summary": lobby_summary,
        },
        "regression_models": {
            "duration_min": dur_eval_clean,
            "survival_rate": surv_eval_clean,
        },
        "crowd_noise_heat": noise_summary,
        "network_bandwidth": bw_summary,
    }

    json_path = DATA_DIR / "balance_summary.json"
    with json_path.open("w", encoding="utf-8") as f:
        json.dump(summary, f, indent=2)
    print(f"      Exported summary JSON to {json_path}")
    print("Done! All 4 plots + CSV + JSON generated cleanly.")


if __name__ == "__main__":
    main()
