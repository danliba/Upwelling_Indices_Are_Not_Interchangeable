# Instructions for AI coding agents

This file tells an AI assistant (Claude Code, Copilot, Cursor, …) how to prepare and run the code of
*"Upwelling Indices Are Not Interchangeable"* for a user who downloaded it. See `README.md` for the
science, the data files and which notebook produces which file.

## Rules for the agent

- Change only **file paths** (and, if asked, the data-loading loop described in section 4). Do not
  change calculations, constants, masks, the 109 km band or figures unless the user asks.
- Edit notebooks as JSON, **code cells only**, and keep the existing outputs.
- Tell the user before overwriting any `.nc` file. Ask before downloading large data.
- After editing, report which notebooks and how many lines you changed.

## 1. Detect which layout you are in

The code exists in two layouts. **Check first, then act:**

| Layout | How to recognise it | What to do |
|---|---|---|
| **A. Zenodo archive (flat)** | the notebooks (`*.ipynb`) and the data files (`*.nc`, e.g. `W_mld_Croco.nc`, `croco_avg_Y1980M01.nc`) are in the **same folder**; there is no `data/` folder | rewrite the paths (section 2) |
| **B. GitHub repository / author's HPC** | a `data/` folder next to `notebooks/`; notebooks in `notebooks/`, `notebooks/indices/`, `notebooks/extraction/` | **change nothing**: the paths are already correct |

## 2. Layout A: point every notebook to its own folder

In the repository the notebooks read their inputs from `../data/` (`notebooks/*.ipynb`) or
`../../data/` (`notebooks/indices/`, `notebooks/extraction/`). In the flat archive all files are
next to each other, so every such path must become `./`. The forms that occur are:

`'../data/<file>'`, `"../data/<file>"`, `'../../data/<file>'`, `"../../data/<file>"`,
`DATA = Path('../data')`, `DATA = Path('../../data')`, `DATA = '../data/'`, `DATA = '../../data/'`,
`path0 = '../data/'`, `Path('../../data/<file>')`.

One regular expression covers all of them. Run this **in the archive folder**:

```python
import json, glob, re
RX = re.compile(r"(?:\.\./)+data/?")          # '../data/', '../../data', ... -> './'
for f in sorted(glob.glob('*.ipynb')):
    nb = json.load(open(f))
    n = 0
    for c in nb['cells']:
        if c['cell_type'] == 'code':
            new = [RX.sub('./', s) for s in c['source']]
            n += sum(a != b for a, b in zip(c['source'], new))
            c['source'] = new
    if n:
        json.dump(nb, open(f, 'w'), indent=1, ensure_ascii=False)
        print(f, n, 'lines')
```

Expected: about 93 lines in ~28 notebooks. Then check that no code cell still contains `../`
(e.g. `grep -l '\.\./' *.ipynb` should only match markdown or comments) and that the key inputs exist:
`ls W_mld_Croco.nc croco_avg_Y1980M01.nc winds_ERA5_uv_native.nc CUTI_BEUTI_HR_L_C.nc`.

Figures are saved to `Figures/` (and in a few notebooks `figures/` or `Figures/paper/`) relative to
the notebook; create these folders if a save fails.

To undo the change (to put the files back into the repository layout), replace `./` by `../data/`
for `notebooks/*.ipynb` and by `../../data/` for the notebooks that belong in `notebooks/indices/`
and `notebooks/extraction/` (see `README.md` for which is which).

## 3. What runs from the archive alone

All intermediate data are in the archive, so the indices and every figure can be reproduced without
the model output.

| Notebooks | Runs from the archive files? |
|---|---|
| analysis: `UI_comparison`, `Latitudinal`, `Heat_budget_figure`, `Methods_plots`, `RMSE_wind_based_upwelling`, `Appendix_A`, `S1.El_Nino`, `S2.Seasonal`, `S3.Interannual`, `S4.Nutricline` | **yes** |
| indices: `Ek_T`, `CUTI_BEUTI`, `AV`, `CUI` | **yes**; order: `Ek_T` → `CUTI_BEUTI` → `AV`; `CUI` any time |
| extraction: `Winds_Ekman_pumping`, `Rossby_radius_and_X`, `Heat_budget_to_netcdf` | **yes** |
| `Chlorophyll`, `SST_SSH_extraction` | only with the GEOMAR model archive (section 4) |
| `Chl_section_EN`, `Temp_section_EN`, `DIN_section_EN`, `WMLD_MLD_extraction`, `Nitrogen_MLD_extraction`, `UV_velocities_extraction`, `UV_0_mld_extraction`, `Temp_mld_extraction`, `Heat_budget_ML_offline`, `Coastal_box_volume_budget`, `Winds_NHUS_extraction` | **no**: they read the full monthly model output (`w`, `hbl`, `u`, `v`, `NO3/NO2/NH4`, `hel`, the `croco_dia_avg` diagnostics) or the ERA5 forcing, which are not public. They document how the archived files were made; their outputs are in the archive. |

These notebooks keep absolute paths to the author's HPC; leave them unless the user has the data:
`/gxfs_work/geomar/smomw662/NHCS/hincast_1980-2015/` (monthly `croco_avg_Y{yyyy}M{mm}.nc`),
`/nfs/ceph_geomar/smomw398/CROCO_BioEBUS_1980_2015/OUTPUT/` (`croco_avg`, `croco_dia_avg`),
`/gxfs_work/geomar/smomw662/NHCS/Winds_input/hindcast_1980_2015/INPUT/` (ERA5 monthly means), and in
`Coastal_box_volume_budget` the folders `NB` / `MON` for four files that are not distributed.

## 4. Rebuilding chlorophyll or SST/SSH from the GEOMAR model archive (optional)

The CROCO-BioEBUS hindcast output is published at
<https://data.geomar.de/downloads/20.500.12085/080de7df-2dcb-46b2-96dd-1743d588c698/submission/CROCO_BioEBUS_1980-2015/hindcast/>
as annual files, one per year 1980–2015:

| Files | Variables |
|---|---|
| `phy_Y{yyyy}.nc`, `phy2_Y{yyyy}.nc` | `SPHYTO`, `LPHYTO` (small / large phytoplankton, mmol N m⁻³) |
| `temp_Y{yyyy}.nc`, `temp2_Y{yyyy}.nc` | `temp` |
| `zoo_Y{yyyy}.nc`, `zoo2_Y{yyyy}.nc` | `SZOO`, `LZOO` (not used by this code) |

Each file also holds `h`, `zeta`, `lon_rho`, `lat_rho`, `mask_rho`, `s_rho`, `Cs_r`. They were cut from
the monthly `croco_avg` files with `cdo select` and joined per year with `ncrcat`.

`Chlorophyll` needs `phy_*` (top-level `SPHYTO + LPHYTO`); `SST_SSH_extraction` needs `temp_*`
(top-level `temp` and `zeta`). Steps:

1. Ask the user, then download only what is needed (~0.3–1 GB per file):
   ```bash
   B=https://data.geomar.de/downloads/20.500.12085/080de7df-2dcb-46b2-96dd-1743d588c698/submission/CROCO_BioEBUS_1980-2015/hindcast
   for y in $(seq 1980 2015); do wget -c "$B/phy_Y$y.nc"; done
   ```
2. Inspect one file (`ncdump -h` or `xr.open_dataset`): confirm the 542 × 602 grid (`eta_rho`,
   `xi_rho`), 32 `s_rho` levels and 12 time steps per year.
3. **Month order:** `ncrcat …M*.nc` concatenates in alphabetical order (M1, M10, M11, M12, M2, …).
   Always `sortby('time')` after opening and check that the 12 months are in calendar order.
4. Change only the file loop of the notebook: instead of one `croco_avg_Y{yyyy}M{mm}.nc` per month,
   open the 36 annual files, sort by time, and take the same variables at the same level as the
   original code. Keep grid and mask from `croco_avg_Y1980M01.nc` (in the archive).

## 5. Validate

Every file the notebooks write is also in the archive. Before replacing an archived file, write the
new one under a different name, compare them (same variables, `numpy.array_equal` or max |difference|,
same NaN pattern) and report the result to the user. Expected: identical, or differences at float32
rounding level (≲ 1e-6 relative).

## 6. Environment

Python ≥ 3.10 with `xarray`, `netCDF4`, `numpy`, `pandas`, `scipy`, `matplotlib`, `cartopy`,
`cmocean`, `seaborn`, `numba`, `dask`, `tqdm`, e.g.
`conda install -c conda-forge xarray netcdf4 scipy matplotlib cartopy cmocean seaborn numba dask tqdm`.
Several notebooks load multi-GB files into memory; 16–32 GB RAM is recommended.
