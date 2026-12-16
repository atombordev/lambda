# Material reference catalog

`materials.json` is a manually reviewed, versioned snapshot, not an exhaustive
database. It contains two masonry references, one insulation board, one
laboratory plaster reference, and three other solids. The Modelica entries are
generic simulation parameters; the plaster value is the mean of a particular
set of laboratory specimens, **not** a representative value for all plaster.
None is a manufacturer declaration, a certified value, or necessarily an
EN ISO 6946 design conductivity. Do not use this snapshot for compliance,
product selection, or construction design without an independent review of
applicability, moisture, temperature, density and the governing standard.
The catalog is illustrative input for the POC, not production-quality data;
the gaps and independent suitability review remain important before any
production or real-design claim, but do not block POC implementation.

## Schema and updates

`schema_version` describes the JSON shape; `catalog_version` versions the
snapshot. `conductivity_unit` applies to every material. Each material has a
stable lowercase `id`, a name, category, positive conductivity, value status,
conditions, limitations, and a `source_id`/`source_record` pair. A source
provides a citation, pinned revision or publication version, URL, access date,
and reuse terms. Conditions explicitly distinguish unknowns from known
measurements; a source density parameter is not a measured density claim.

Edit or replace the JSON directly; no importer or service is required. Review
each new value and its unit, physical meaning, conditions, original provenance,
rights and citation against the original source. Preserve existing IDs only for
the same physical reference; give a different reference a new ID, never silently
reuse one. Increment the catalog version for content changes and the schema
version for incompatible structural changes. Keep license notices and source
attributions with every distribution, including bundled application assets.
After editing, run `python3 scripts/validate_materials.py`. Validation catches
structural errors, not misquoted values, suitability or licensing mistakes:
source review is still required.

The Dart runtime loader also validates the fields needed to safely use the
bundled snapshot and preserves the source metadata. Run the Python validator
when editing the catalog: in particular, it detects duplicate JSON object keys,
which Dart's standard JSON decoder does not expose to the runtime loader.

## Sources and rights

* The six Modelica Buildings solids are taken from the named records in the
  [pinned Solids.mo](https://github.com/lbl-srg/modelica-buildings/blob/d18f28477470549111b04bb8b027785df8bb5c59/Buildings/HeatTransfer/Data/Solids.mo);
  [`BaseClasses.mo`](https://github.com/lbl-srg/modelica-buildings/blob/d18f28477470549111b04bb8b027785df8bb5c59/Buildings/HeatTransfer/Data/BaseClasses.mo)
  defines `k` as SI thermal conductivity and `d` as density. The model
  contains no citations establishing where these individual numerical
  parameters were measured, and does not specify their temperature or moisture.
  The inherited `TSol`/`TLiq` parameters apply to phase-change modeling, not
  reference temperatures for the ordinary solids. Only values consistent with
  their descriptions are included. The source is redistributed under its
  modified 3-clause BSD license **with an added contribution paragraph**, not
  unmodified BSD-3-Clause; see [full notice](MODELICA-LICENSE.txt). Binary
  distributions must carry the copyright, conditions and disclaimer; do not
  imply endorsement. The catalog extracts selected values, categories and
  explanatory metadata from the source rather than reproducing the entire
  software library. No external handbook is cited for these records, so
  upstream measurement provenance remains unknown rather than being assumed.
* Vidales-Barriguete, Barreira and Gomes Dias, [2024, Table 1](https://pmc.ncbi.nlm.nih.gov/articles/PMC11012318/):
  the authors measured three unmodified reference plaster specimens using a
  heat flow meter. Their reported mean is 0.2444 W/(m K); the three values
  vary, and the same paper shows differences between measurement methods and
  moisture conditions. The paper's own experimental data are licensed
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); its
  [publisher metadata](https://api.crossref.org/works/10.3390/ma17071663)
  identifies this license for the published article. The catalog extracts one
  result and paraphrases conditions; it does not reproduce the article or use
  the manufacturer's product specifications. Attribution and the license link
  are retained in the source record. This is a specimen reference, not a
  claim about all gypsum plaster.

## Search boundary and gaps

The review on 2026-12-15 covered the project plan's Modelica Buildings,
EnergyPlus ASHRAE material file, baubook and ISO leads, NIST SRD 81, and
primary open-access plaster studies. This was a targeted search, not a survey
of all available material datasets. These exclusions are intentional:

* Modelica GypsumBoard says `k=0.16` but describes `k=0.58`; it remains
  excluded pending resolution, and board is not plaster.
* The EnergyPlus file explicitly derives its values from ASHRAE Handbook
  tables; software licensing does not establish rights for those tables.
  ISO standards are not an open data license. Baubook's free access and
  interface agreement do not establish redistribution permission.
* [NIST SRD 81](https://srdata.nist.gov/insulation/) has extensive primary
  measurements, but NIST's [license page](https://www.nist.gov/open/license)
  distinguishes copyrighted SRD compilations from other NIST data. A usable
  redistribution license for this particular dataset was not established.
* Other plaster-composite papers were not imported as generic plaster values.
  For example, the [2022 gypsum/rice-husk study](https://doi.org/10.4236/ojcm.2022.124010)
  reports a control but does not sufficiently establish its measurement
  conditions here. The selected 2024 study is better documented, yet still
  cannot establish a general plaster design value.

There are no specific insulation types, masonry variants, lime or cement
plasters, or broadly representative plaster design values. Add these only
when suitable, redistributable primary sources and conditions are verified.
