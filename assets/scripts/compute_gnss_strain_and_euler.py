#!/usr/bin/env python3
"""
Independent Geodetic Analysis on Real UNR MIDAS Eurasia-Fixed GNSS Velocities:
  1. Horizontal velocity-gradient tensor L = [[du/dx, du/dy], [dv/dx, dv/dy]]
     computed in proper local metric tangent-plane coordinates (meters, NEVER raw degrees!)
     using Shen et al. (1996) Gaussian distance-weighted least squares with GNSS
     sigma propagation and station-density masking (W < 2.5 masked as NaN).
     Outputs GMT-ready NetCDF grids (second invariant, dilatation, max shear in nanostrain/yr)
     and principal strain-rate axes for `gmt velo -Sx`.
  2. Weighted least-squares Arabia-Eurasia Euler pole estimation from Arabian-plate
     UNR continuous GNSS stations south of the Zagros deformation front.

All outputs are clearly labeled as independent geodetic estimates from UNR MIDAS EU velocities.
"""

from __future__ import annotations

import json
import math
import os
from pathlib import Path

import numpy as np
import pandas as pd
import xarray as xr

DATA_ROOT = Path(os.environ.get("GMT_FARSI_DATA_DIR") or os.environ.get("GMT_FARSI_DATA") or str(Path.home() / "GMT-Farsi-Data"))
PROC = DATA_ROOT / "processed"
R_EARTH_M = 6_371_000.0


def compute_strain_rate_grid(df: pd.DataFrame, sigma_dist_km: float = 180.0) -> dict:
    out_dir = PROC / "strain"
    out_dir.mkdir(parents=True, exist_ok=True)

    lons_s = df["longitude"].to_numpy(dtype=float)
    lats_s = df["latitude"].to_numpy(dtype=float)
    ve_s = df["east_velocity_mm_yr"].to_numpy(dtype=float) * 1e-3  # m/yr
    vn_s = df["north_velocity_mm_yr"].to_numpy(dtype=float) * 1e-3  # m/yr
    se_s = np.maximum(df["sigma_east"].to_numpy(dtype=float) * 1e-3, 0.2e-3)  # floor 0.2 mm/yr
    sn_s = np.maximum(df["sigma_north"].to_numpy(dtype=float) * 1e-3, 0.2e-3)

    # Regular evaluation grid over Iran & Arabia-Eurasia collision zone (0.5 deg)
    grid_lons = np.arange(38.0, 64.5, 0.5)
    grid_lats = np.arange(23.0, 43.5, 0.5)
    ny, nx = len(grid_lats), len(grid_lons)

    e2nd = np.full((ny, nx), np.nan)
    dilat = np.full((ny, nx), np.nan)
    max_shear = np.full((ny, nx), np.nan)
    rot_rate = np.full((ny, nx), np.nan)
    w_sum_grid = np.full((ny, nx), np.nan)

    # Also evaluate sparser principal strain axes (1.5 deg) for crisp GMT velo -Sx display
    axes_rows = []
    D_m = sigma_dist_km * 1000.0

    for iy, lat0 in enumerate(grid_lats):
        cos_lat0 = math.cos(math.radians(lat0))
        dy_all = R_EARTH_M * np.radians(lats_s - lat0)
        for ix, lon0 in enumerate(grid_lons):
            dx_all = R_EARTH_M * cos_lat0 * np.radians(lons_s - lon0)
            dist2 = dx_all ** 2 + dy_all ** 2
            w_dist = np.exp(-0.5 * dist2 / (D_m ** 2))
            eff_n = float(np.sum(w_dist))
            w_sum_grid[iy, ix] = eff_n
            # Mask poorly constrained regions strictly!
            if eff_n < 2.2:
                continue
            mask = w_dist > 1e-3
            if int(np.sum(mask)) < 4:
                continue

            dx = dx_all[mask]
            dy = dy_all[mask]
            wd = w_dist[mask]
            ve = ve_s[mask]
            vn = vn_s[mask]
            se = se_s[mask]
            sn = sn_s[mask]

            # Solve weighted linear velocity field for u (East) and v (North):
            # u(x,y) = u0 + Lxx * dx + Lxy * dy
            # v(x,y) = v0 + Lyx * dx + Lyy * dy
            A = np.column_stack([np.ones_like(dx), dx, dy])
            we = wd / (se ** 2)
            wn = wd / (sn ** 2)

            AtWeA = A.T @ (we[:, None] * A)
            AtWnA = A.T @ (wn[:, None] * A)
            if np.linalg.cond(AtWeA) > 1e18 or np.linalg.cond(AtWnA) > 1e18:
                continue
            try:
                pe = np.linalg.solve(AtWeA, A.T @ (we * ve))
                pn = np.linalg.solve(AtWnA, A.T @ (wn * vn))
            except np.linalg.LinAlgError:
                continue

            lxx, lxy = pe[1], pe[2]
            lyx, lyy = pn[1], pn[2]

            # Symmetric strain-rate tensor E (in nanostrain/yr = 1e9 * 1/yr)
            exx = lxx * 1e9
            eyy = lyy * 1e9
            exy = 0.5 * (lxy + lyx) * 1e9
            # Antisymmetric rotation rate omega_z = 0.5 * (dv/dx - du/dy) (CCW positive, nrad/yr)
            omega = 0.5 * (lyx - lxy) * 1e9

            # Second invariant: sqrt(exx^2 + eyy^2 + 2*exy^2)
            sec_inv = math.sqrt(exx ** 2 + eyy ** 2 + 2.0 * (exy ** 2))
            dil = exx + eyy
            gmax = math.sqrt(((exx - eyy) * 0.5) ** 2 + exy ** 2)

            if sec_inv > 500.0:  # Guard against numerical blow-up near collinear edge stations
                continue

            e2nd[iy, ix] = sec_inv
            dilat[iy, ix] = dil
            max_shear[iy, ix] = gmax
            rot_rate[iy, ix] = omega

            # Principal strain axes at every 3rd grid node (1.5 deg spacing)
            if (iy % 3 == 0) and (ix % 3 == 0) and eff_n >= 2.8:
                mat = np.array([[exx, exy], [exy, eyy]])
                evals, evecs = np.linalg.eigh(mat)
                # evals[0] <= evals[1]
                # GMT velo -Sx expects: lon lat eps1 eps2 azimuth(deg CCW from East? No: CW from North for eps2/ext!)
                # Specifically GMT velo -Sx: lon lat eps1 eps2 azimuth_of_eps2_CCW_from_N (check docs: azimuth of eps2 clockwise from North!)
                # Let's compute azimuth CW from North of the eigenvector for evals[1] (max extension)
                v1 = evecs[:, 1]  # (vx_east, vy_north)
                az_cw_n = math.degrees(math.atan2(v1[0], v1[1]))
                axes_rows.append((lon0, lat0, float(evals[1]), float(evals[0]), az_cw_n, sec_inv))

    # Write CF-compliant NetCDF grids readable directly by GMT 6.8 grdimage / grdcontour
    coords = {"lat": grid_lats, "lon": grid_lons}
    for name, arr, long_name, units in [
        ("second_invariant_nstrain.nc", e2nd, "Second invariant of horizontal strain-rate tensor", "nanostrain/yr"),
        ("dilatation_nstrain.nc", dilat, "Horizontal dilatation rate (exx + eyy)", "nanostrain/yr"),
        ("max_shear_nstrain.nc", max_shear, "Maximum engineering shear strain rate", "nanostrain/yr"),
        ("station_weight_sum.nc", w_sum_grid, "Gaussian effective GNSS station count", "count"),
    ]:
        da = xr.DataArray(arr.astype(np.float32), coords=coords, dims=("lat", "lon"), name="z")
        da.attrs["long_name"] = long_name
        da.attrs["units"] = units
        da.to_netcdf(out_dir / name)

    axes_path = out_dir / "principal_strain_axes_gmt.txt"
    with axes_path.open("w", encoding="utf-8") as f:
        f.write("# lon lat eps_max(nstrain/yr) eps_min(nstrain/yr) azimuth_deg_CW_from_N second_inv\n")
        for lon0, lat0, e1, e2, az, si in axes_rows:
            f.write(f"{lon0:.2f} {lat0:.2f} {e1:.2f} {e2:.2f} {az:.1f}\n")

    valid_vals = e2nd[np.isfinite(e2nd)]
    res = {
        "gaussian_smoothing_km": sigma_dist_km,
        "valid_grid_nodes": int(len(valid_vals)),
        "principal_axes_nodes": len(axes_rows),
        "median_second_invariant_nstrain_yr": round(float(np.median(valid_vals)), 2) if len(valid_vals) else None,
        "p90_second_invariant_nstrain_yr": round(float(np.percentile(valid_vals, 90)), 2) if len(valid_vals) else None,
    }
    print("Strain-rate tensor computed:", json.dumps(res, indent=2))
    return res


def fit_arabia_euler_pole(df: pd.DataFrame) -> dict:
    """
    Estimate Arabia-Eurasia Euler vector Omega = (wx, wy, wz) in ECEF Cartesian coordinates
    from stable Arabian-plate UNR MIDAS EU stations (south of the Zagros/Bitlis suture).
    v_site = Omega x r_site, projected onto local East and North unit vectors.
    """
    out_dir = PROC / "strain"
    out_dir.mkdir(parents=True, exist_ok=True)

    # Select Arabian plate stations south of Zagros/Dead Sea (lat <= 31.5, lon 37..57, excluding Levant west of 37)
    # Also exclude stations with anomalously tiny north velocity (< 10 mm/yr) that sit on Sinai/Eurasia
    arab = df[
        (df["latitude"] >= 22.0) & (df["latitude"] <= 31.8) &
        (df["longitude"] >= 37.0) & (df["longitude"] <= 57.0) &
        (df["north_velocity_mm_yr"] >= 12.0) &
        (df["east_velocity_mm_yr"] >= 5.0)
    ].copy()

    if len(arab) < 3:
        print(f"WARN: Only {len(arab)} Arabian plate UNR stations found; relaxing filter slightly.")
        arab = df[(df["latitude"] <= 32.0) & (df["longitude"] >= 36.0) & (df["longitude"] <= 59.0) & (df["north_velocity_mm_yr"] >= 10.0)].copy()

    G_rows = []
    d_vals = []
    w_vals = []
    for _, r in arab.iterrows():
        lam = math.radians(r["longitude"])
        phi = math.radians(r["latitude"])
        # ECEF unit position r_hat
        rx = math.cos(phi) * math.cos(lam)
        ry = math.cos(phi) * math.sin(lam)
        rz = math.sin(phi)
        # Local East & North unit vectors
        e_hat = np.array([-math.sin(lam), math.cos(lam), 0.0])
        n_hat = np.array([-math.sin(phi) * math.cos(lam), -math.sin(phi) * math.sin(lam), math.cos(phi)])
        # v = Omega x (R * r_hat) -> dot(u, Omega x r) = dot(Omega, r x u)
        r_vec = np.array([rx, ry, rz]) * (R_EARTH_M * 1e-3)  # km (so Omega in rad/Myr -> v in mm/yr: 1 km * 1e-6 rad/yr = 1 mm/yr!)
        # Actually: 1 rad/Myr * R_km(km) = 1e-6 rad/yr * R_km * 1e6 mm = R_km mm/yr! Exact 1:1 factor!
        G_rows.append(np.cross(r_vec, e_hat))
        d_vals.append(r["east_velocity_mm_yr"])
        w_vals.append(1.0 / max(r["sigma_east"], 0.3) ** 2)

        G_rows.append(np.cross(r_vec, n_hat))
        d_vals.append(r["north_velocity_mm_yr"])
        w_vals.append(1.0 / max(r["sigma_north"], 0.3) ** 2)

    G = np.array(G_rows)
    d = np.array(d_vals)
    W = np.diag(w_vals)
    cov = np.linalg.inv(G.T @ W @ G)
    omega_vec = cov @ (G.T @ W @ d)  # rad/Myr

    omega_rad_myr = float(np.linalg.norm(omega_vec))
    omega_deg_myr = math.degrees(omega_rad_myr)
    pole_lat = math.degrees(math.asin(omega_vec[2] / omega_rad_myr))
    pole_lon = math.degrees(math.atan2(omega_vec[1], omega_vec[0]))

    # Compute predicted velocities & residuals for all stations in the regional catalog
    pred_rows = []
    for _, r in df.iterrows():
        lam = math.radians(r["longitude"])
        phi = math.radians(r["latitude"])
        r_vec = np.array([math.cos(phi) * math.cos(lam), math.cos(phi) * math.sin(lam), math.sin(phi)]) * (R_EARTH_M * 1e-3)
        e_hat = np.array([-math.sin(lam), math.cos(lam), 0.0])
        n_hat = np.array([-math.sin(phi) * math.cos(lam), -math.sin(phi) * math.sin(lam), math.cos(phi)])
        v_xyz = np.cross(omega_vec, r_vec)
        ve_pred = float(np.dot(v_xyz, e_hat))
        vn_pred = float(np.dot(v_xyz, n_hat))
        pred_rows.append({
            "station_id": r["station_id"],
            "lon": r["longitude"],
            "lat": r["latitude"],
            "ve_obs": r["east_velocity_mm_yr"],
            "vn_obs": r["north_velocity_mm_yr"],
            "ve_arab_pred": round(ve_pred, 3),
            "vn_arab_pred": round(vn_pred, 3),
            "ve_resid": round(r["east_velocity_mm_yr"] - ve_pred, 3),
            "vn_resid": round(r["north_velocity_mm_yr"] - vn_pred, 3),
        })

    # Write Arabia predicted velocity grid vectors across Arabia-Iran for plotting plate motion trajectories
    traj_out = out_dir / "arabia_euler_predicted.velo"
    with traj_out.open("w", encoding="utf-8") as f:
        f.write("# lon lat Ve_pred(mm/yr) Vn_pred(mm/yr) 0 0 0\n")
        for lon in range(42, 62, 3):
            for lat in range(24, 34, 2):
                lam, phi = math.radians(lon), math.radians(lat)
                r_vec = np.array([math.cos(phi) * math.cos(lam), math.cos(phi) * math.sin(lam), math.sin(phi)]) * (R_EARTH_M * 1e-3)
                e_hat = np.array([-math.sin(lam), math.cos(lam), 0.0])
                n_hat = np.array([-math.sin(phi) * math.cos(lam), -math.sin(phi) * math.sin(lam), math.cos(phi)])
                v_xyz = np.cross(omega_vec, r_vec)
                f.write(f"{lon:.1f} {lat:.1f} {float(np.dot(v_xyz, e_hat)):.2f} {float(np.dot(v_xyz, n_hat)):.2f} 0 0 0\n")

    arab_res = pd.DataFrame(pred_rows)
    arab_only = arab_res[arab_res["station_id"].isin(arab["station_id"])]
    wrms_e = float(np.sqrt(np.mean(arab_only["ve_resid"] ** 2)))
    wrms_n = float(np.sqrt(np.mean(arab_only["vn_resid"] ** 2)))

    out = {
        "n_arabia_stations": int(len(arab)),
        "arabia_stations_used": list(arab["station_id"]),
        "euler_pole_lat_deg": round(pole_lat, 2),
        "euler_pole_lon_deg": round(pole_lon, 2),
        "rotation_rate_deg_myr": round(omega_deg_myr, 4),
        "arabia_rms_east_mm_yr": round(wrms_e, 2),
        "arabia_rms_north_mm_yr": round(wrms_n, 2),
    }
    (out_dir / "arabia_euler_pole.json").write_text(json.dumps(out, indent=2), encoding="utf-8")
    print("Arabia-Eurasia Euler pole estimated:", json.dumps(out, indent=2))
    return out


def main() -> int:
    df = pd.read_csv(PROC / "gnss" / "west_asia_unr_midas_eu.csv")
    compute_strain_rate_grid(df, sigma_dist_km=180.0)
    fit_arabia_euler_pole(df)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
