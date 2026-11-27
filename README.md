# Upwelling Indices Are Not Interchangeable

Code for the JGR Oceans submission *"Upwelling Indices Are Not Interchangeable"*.

The study compares common coastal upwelling indices with the vertical velocity at the base of the
mixed layer, **W<sub>MLD</sub>**, simulated by a regional ocean–biogeochemistry model of the Northern
Humboldt Current System off Peru (5–16°S, monthly, 1980–2015). The indices are:

| Index | Meaning | Notebook |
|---|---|---|
| **Ek<sub>T</sub>** (U<sub>Ek</sub>) | cross-shore Ekman transport from alongshore wind stress | `notebooks/indices/Ek_T.ipynb` |
| **CUTI / BEUTI** | Coastal Upwelling Transport Index (Ekman + geostrophic) and its nitrate flux | `notebooks/indices/CUTI_BEUTI.ipynb` |
| **AV** | analytical vertical velocity (Ekman pumping + coastal divergence) | `notebooks/indices/AV.ipynb` |
| **CUI** | SST-based Coastal Upwelling Index (offshore minus coastal SST) | `notebooks/indices/CUI.ipynb` |
| Chl-a | modelled surface chlorophyll, used as a biological response | `notebooks/indices/Chlorophyll.ipynb` |

All fields are averaged over the same **109 km coastal band** (12 grid cells of 1/12° from the coast at
every latitude between 5°S and 16°S), and transport-type indices are expressed **per metre of
coastline** (m² s⁻¹).

## Model and forcing

- **Ocean model:** CROCO coupled to the BioEBUS biogeochemical model, hindcast 1980–2015,
  1/12° Mercator grid (542 × 602 points, 33°S–10°N, 119°W–69°W), 32 terrain-following levels,
  monthly averages (`croco_avg_YyyyyMmm.nc`, plus `croco_dia_avg` tracer-budget diagnostics).
- **Atmospheric forcing:** ERA5, CROCO bulk-forcing files (`croco_blk_ERA5_Y*M*.nc`), averaged to
  monthly means with `notebooks/extraction/Mean_wind_ERA_job.sh` (`cdo timmean`).

The raw model output and forcing are **not** part of this repository (several TB). Notebooks that
read them use absolute paths on the GEOMAR NESH cluster; adjust those paths to run them elsewhere.
Everything downstream of the extraction step runs from the files in `data/`.

## Repository layout

```
README.md
data/                  input and intermediate data (NOT in Git, see "Data")
notebooks/
  extraction/          raw CROCO / forcing output  ->  data/*.nc
  indices/             data/*.nc  ->  upwelling indices (data/*.nc)
  *.ipynb              analysis and figures for the paper (read data/ only)
  Figures/             figure output (not in Git)
```

## How to reproduce

Run the notebooks in this order (each one writes its result to `data/`):

1. **Extraction** (`notebooks/extraction/`, needs the raw model output and forcing)
   - `Winds_NHUS_extraction` → `winds_ERA5_uv_native.nc`, `winds_NHUS.nc`
   - `WMLD_MLD_extraction` → `W_mld_Croco.nc`, `MLD.nc`
   - `Nitrogen_MLD_extraction` → `Nitrogen.nc`
   - `SST_SSH_extraction` → `SST.nc`, `SSH.nc`
   - `Rossby_radius_and_X` → `Rossby_radius_and_X.nc`
   - `Winds_Ekman_pumping` → `Ekman_pumping.nc`
   - `UV_velocities_extraction`, `UV_0_mld_extraction`, `Temp_mld_extraction`,
     `Temp_section_EN`, `Chl_section_EN`, `DIN_section_EN`, `Heat_budget_ML_offline`,
     `Coastal_box_volume_budget`, `Heat_budget_to_netcdf`
2. **Indices** (`notebooks/indices/`), in this order:
   `Ek_T` → `CUTI_BEUTI` → `AV` (AV needs the outputs of the first two and of `Winds_Ekman_pumping`),
   then `CUI` and `Chlorophyll` (independent).
3. **Analysis and figures** (`notebooks/*.ipynb`), any order.
   `Methods_plots` also writes `coastal_boundaries.nc`, used by `Heat_budget_figure`.

All notebooks were written for Python 3.12 with `xarray`, `numpy`, `pandas`, `scipy`, `matplotlib`,
`cartopy`, `cmocean`, `seaborn`, `numba`, `dask`, `netCDF4` and `tqdm`.

## Data

The `data/` folder (~21 GB) is ignored by Git and archived separately on Zenodo
(**DOI: to be added**). In the Zenodo archive the notebooks and the data files are all in one
folder, so the notebook paths (`../data/…`, `../../data/…`) must point to `./` there; this repository
keeps the `data/` layout. [`AGENTS.md`](AGENTS.md) contains step-by-step instructions (for an AI coding
assistant or a person) to make that change, lists which notebooks run from the archived files alone,
and explains how to rebuild the chlorophyll and SST/SSH files from the CROCO-BioEBUS model output
published on the
[GEOMAR data portal](https://data.geomar.de/downloads/20.500.12085/080de7df-2dcb-46b2-96dd-1743d588c698/submission/CROCO_BioEBUS_1980-2015/hindcast/). All NetCDF files carry units, long names and the notebook that created them
(`created_by` attribute). Time is monthly, 1980-01 to 2015-12 (432 steps); depending on the file the
stamps are month-start (`days since 1980-01-01`) or month-end (`days since 1980-01-31`).

### Model fields (from the CROCO hindcast)

| File | Content | Produced by |
|---|---|---|
| `W_mld_Croco.nc` | `WMLD`: CROCO w on the level nearest to the KPP boundary-layer depth (m s⁻¹) | `extraction/WMLD_MLD_extraction` |
| `MLD.nc` | `MLD`: KPP boundary-layer depth `hbl` (m), the mixed-layer depth used throughout | `extraction/WMLD_MLD_extraction` |
| `Nitrogen.nc` | `TN_mld`, `TN_surf`: NO3 + NO2 + NH4 at the MLD and at the surface (mmol N m⁻³) | `extraction/Nitrogen_MLD_extraction` |
| `SST.nc`, `SSH.nc` | sea-surface temperature (°C) and free surface (m) | `extraction/SST_SSH_extraction` |
| `Chlorophyll_CROCO.nc` | surface chlorophyll-a (mg m⁻³), see note below | `indices/Chlorophyll` |
| `UV_velocities.nc` | surface velocity and speed | `extraction/UV_velocities_extraction` |
| `UV_0_mld.nc` | velocity averaged from the surface to the MLD | `extraction/UV_0_mld_extraction` |
| `Temp_mld.nc` | temperature at the MLD | `extraction/Temp_mld_extraction` |
| `Temp_depths_NHCS.nc`, `Chl_depths_NHCS.nc`, `DIN_depths_NHCS.nc` | coastal depth sections (El Niño analysis) | `extraction/*_section_EN` |
| `Heat_budget_ML_offline.nc` | offline mixed-layer heat-budget terms (°C s⁻¹) | `extraction/Heat_budget_ML_offline` |
| `Coastal_box_volume.nc`, `Coastal_box_1degree_band.nc` | finite-volume volume and heat budget of the coastal box | `extraction/Coastal_box_volume_budget` |
| `Heat_budget.nc` | box-averaged mixed-layer heat budget, coastal and offshore boxes (provided by a co-author as `Heat_budget.mat`) | `extraction/Heat_budget_to_netcdf` |
| `W_depth.nc` | band-averaged w profile, 0–1000 m (origin not recorded; used only in `UI_comparison`) | — |
| `croco_avg_Y1980M01.nc` | one month of model output, used for the grid (`pm`, `pn`, `h`, `mask_rho`, s-coordinate) | model output |

### Forcing and indices

| File | Content | Produced by |
|---|---|---|
| `winds_ERA5_uv_native.nc` | monthly ERA5 forcing winds `uwnd` (u-points) and `vwnd` (v-points) on the native CROCO grid, land values included; the winds read by `CUTI_BEUTI` | `extraction/Winds_NHUS_extraction` |
| `winds_NHUS.nc` | the same winds stored on the rho index grid (`u10`, `v10`, no interpolation), land = NaN; used by `Ek_T` and `Winds_Ekman_pumping` | `extraction/Winds_NHUS_extraction` |
| `Ekman_pumping.nc` | Ekman pumping from the wind-stress curl (m s⁻¹) | `extraction/Winds_Ekman_pumping` |
| `Winds_components_Lu.nc` | alongshore wind and stress, cross-shore Ekman transport `U_ek_cross` (Ek<sub>T</sub>), Ekman pumping and layer depth in coastal strips | `indices/Ek_T` |
| `CUTI_BEUTI_HR_L_C.nc` | CUTI, U<sub>Ek</sub>, U<sub>geo</sub>, BEUTI, N<sub>MLD</sub> and W<sub>MLD</sub> per grid row, per metre of coastline | `indices/CUTI_BEUTI` |
| `AV.nc` | AV and its parts (Ekman pumping, coastal divergence W<sub>c</sub>) | `indices/AV` |
| `CUI.nc` | SST-based CUI per latitude | `indices/CUI` |

### External inputs

| File | Source |
|---|---|
| `rossrad.dat` | first-baroclinic Rossby radius atlas, Chelton, deSzoeke, Schlax, El Naggar & Siwertz (1998), *J. Phys. Oceanogr.* 28, 433–460 |
| `distance2coast.mat` | distance to the nearest coastline, Climate Data Toolbox (Greene et al., 2019, *G-cubed*), `dist2coast` |
| `BK500km.kml`, `BK600km.kml` | polygons 500 and 600 km from the coast; the area between them is the offshore reference band of CUI |
| `Rossby_radius_and_X.nc` | the two products above on the model grid (`extraction/Rossby_radius_and_X`) |
| `coastal_boundaries.nc` | coastal and offshore edges of the 109 km band (`Methods_plots`) |

## Analysis notebooks

| Notebook | Content |
|---|---|
| `Methods_plots` | study area, coastal band and mean W<sub>MLD</sub> (methods figure) |
| `UI_comparison` | main comparison of the indices with W<sub>MLD</sub>: time series, seasonal cycle, scatter, El Niño, biology |
| `Latitudinal` | latitudinal structure of the indices |
| `Heat_budget_figure` | coastal vs offshore mixed-layer heat budget |
| `RMSE_wind_based_upwelling` | RMSE of the wind-based indices against W<sub>MLD</sub> |
| `Appendix_A` | latitudinal structure and interannual agreement with W<sub>MLD</sub> |
| `S1.El_Nino` | El Niño anomalies (supplement) |
| `S2.Seasonal` | seasonality (supplement) |
| `S3.Interannual` | interannual variability (supplement) |
| `S4.Nutricline` | temperature, chlorophyll and nitrogen sections during El Niño (supplement) |

## Notes

- **W<sub>MLD</sub>** is the model w taken on the rho level nearest to the KPP boundary-layer depth
  (`hbl`), not a vertical interpolation.
- **Chlorophyll** is not a state variable of BioEBUS; it is derived from small and large
  phytoplankton nitrogen with the standard Chl/N ratio of Gutknecht et al. (2013, *Biogeosciences*
  10, 3559, Eq. 30), `[Chla] = 1.59 · γ · [P]`, using γ = 1 (γ is not saved by the model):
  `chla = 0.020 · 6.625 · 12 · (SPHYTO + LPHYTO) = 1.59 · (SPHYTO + LPHYTO)` mg Chl m⁻³
  (θ = 0.020 mg Chl mg C⁻¹, C:N = 6.625, 12 mg C mmol C⁻¹).
- `Heat_budget.nc`: the horizontal-mixing term `hmix` is not provided (all NaN); the remaining terms
  close the budget (`rate = forc + xadv + yadv + vadv + vmix + entr`).

## Citation

Please cite the paper (reference to be added) and the data archive (DOI to be added).
