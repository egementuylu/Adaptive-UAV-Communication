# Literature

Reference documents used by the project. Each file is identified by a registry ID:

- `SRC-xxx` — project evidence (datasheets, manuals, standards) in [`SOURCE_REGISTRY.csv`](../SOURCE_REGISTRY.csv)
- `LIT-xxx` — scientific papers in [`research/LITERATURE_REGISTRY.csv`](../research/LITERATURE_REGISTRY.csv)

External code repositories are **not** stored here; they are listed by URL in
[`research/REPOSITORY_REGISTRY.csv`](../research/REPOSITORY_REGISTRY.csv) (PROJECT_RULES 17).

## Folders

| Folder | Content | Registry |
|---|---|---|
| `antennas/` | Antenna and RF cable datasheets | SRC-014 … SRC-017 |
| `rf/` | RFDesign X-Series datasheet, RFD868x/900x SiK user manual | SRC-006, SRC-024 |
| `ubiquiti/` | Bullet AC and LiteBeam 5AC Gen2 datasheets | SRC-012, SRC-013 |
| `geodesy/` | WGS84 definition and coordinate-conversion standards (Week 2) | SRC-022, SRC-023 |
| `papers/` | Open-access papers tracked in git | LIT-001, 007, 008, 010 |
| `papers/_local_licensed/` | Publisher-licensed / licence-unverified papers, **local only (gitignored)** | LIT-002 … 006, 009, 011 |

## Geodesy standards

| ID | File | Document | Used for |
|---|---|---|---|
| SRC-022 | `geodesy/SRC-022_NGA_STND0036_WGS84_v1.0.0_2014.pdf` | NGA.STND.0036 v1.0.0 (2014-07-08), *DoD World Geodetic System 1984* | WGS84 constants a, 1/f (§3.1, §3.4, Table 3.1) |
| SRC-023 | `geodesy/SRC-023_IOGP_373-07-02_Coordinate_Conversions_2019.pdf` | IOGP 373-07-02, *Geomatics Guidance Note 7-2* (Sept 2019) | Geodetic→ECEF §4.1.1, ECEF→ENU §4.1.2 |

## Papers

See [`papers/README.md`](papers/README.md) for file names and licences. LIT-012
(Kacianka & Hellwagner 2015) is registered without a PDF.

## Naming and licence rules

- File name = `<ID>_<FirstAuthorOrIssuer><Year>_<ShortTitle>.pdf`; no spaces.
- Commit a PDF only if its licence allows redistribution (open access, public standard, vendor datasheet). Otherwise keep it in `papers/_local_licensed/` and record the DOI.
- A newly added document gets its registry row in the same commit.
