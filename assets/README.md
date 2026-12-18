# Material reference catalog

`materials.json` is a manually reviewed, versioned snapshot, not an exhaustive
database. Alongside generic simulation parameters and experimental plaster,
adobe, cedar and granite references, it contains five named masonry products
(facing bricks, perforated clay blocks and one AAC block) and thirteen named
insulation product/application entries spanning EPS, XPS, glass and stone
mineral wool, wood fibre, cellulose, cork, hemp/jute, PIR and cellular glass.
Manufacturer values retain their stated meaning: some are declared
conductivities, while others are manufacturer technical or design values.
These are not interchangeable, independently verified or necessarily
appropriate for the calculator's simplified model. No entry is a claim of
EN ISO 6946 compliance. Do not use this snapshot for compliance, product
selection or construction design without an independent review of
applicability, moisture, temperature, density and the governing standard.
The catalog is illustrative POC input, not production-quality data.

## Schema and updates

`schema_version` describes the JSON shape; `catalog_version` versions the
snapshot. `conductivity_unit` applies to every material. Each material has a
stable lowercase `id`, a name, category, positive conductivity, value status,
conditions, limitations, and a `source_id`/`source_record` pair. A source
provides a citation, pinned revision or publication version, URL, access date,
and reuse terms. Product records may include `manufacturer` and `product_type`
to support searching and identification. Conditions explicitly distinguish
unknowns from known measurements; a source density parameter is not a measured
density claim.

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
* Polidori et al., [2024, Table 3](https://pmc.ncbi.nlm.nih.gov/articles/PMC11122904/):
  the mean for five historical Champagne adobe specimens is 0.669 W/(m K).
  The authors report 2% moisture and a dry density of 1435 kg/m3; test
  temperature and direction are not specified. This is not a universal adobe
  value. Their own results are licensed [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
* Chen, Ho and Lin, [2023, section 3.10](https://pmc.ncbi.nlm.nih.gov/articles/PMC10421106/):
  the Japanese cedar control measured 0.1037 W/(m K) in the simulated
  high-temperature, high-humidity test, not the paper's separate atmospheric
  test. Hot-side conditions were 35 C and 90% relative humidity; sample
  density, moisture and grain direction for this result are not specified.
  Their own results are licensed [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
* Luo et al., [2017, Table 1](https://pmc.ncbi.nlm.nih.gov/articles/PMC5215676/):
  Qinghai granite samples were measured for a geothermal study. Sample 1 is
  2.20 W/(m K), density 2.71 g/cm3; samples 4-6 are reported as 2.28 W/(m K),
  density 2.65 g/cm3. Moisture, measurement temperature and orientation are
  unspecified. They are not universal granite or wall-design values. The
  published article is [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
  according to its [publisher metadata](https://api.crossref.org/works/10.1038/srep39882).

The three new experimental sources above are attributed in the source records.
Their authors' measurements were selected and the conditions and limitations
were paraphrased; other material from their papers was not imported. The
catalog does not imply the authors endorse this application.

Manufacturer product records were checked against the exact linked product
page or technical data sheet on 2026-12-17. They preserve the manufacturer's
product name, conductivity and relevant qualifiers such as declared versus
design value, percentile, product thickness range, density or application.
Missing test conditions are identified as not stated rather than inferred.
The records contain concise factual values and source citations only; no
brochure prose, imagery or source tables are reproduced. Reuse terms for these
manufacturer records were not assessed, and no redistribution clearance is
claimed. The source URLs are included for verification and attribution. Before
using this snapshot beyond the POC, review the applicable source terms and
confirm each value's physical and design suitability.

The representative manufacturer records include Olde Cheshire Red Multi and
Warnham Terracotta Stock facing bricks; Porotherm PLS190 and PLB500 clay
blocks; Ytong ThermUltra PP 2-0.30 AAC; JUB EPS 100 and Knauf EPS 100 T Grigio
CAM; Styrodur 3000 CS XPS; Knauf Insulation Unifit 035 glass wool; ROCKWOOL
RWA45 stone wool; STEICOflex 036 and STEICOtherm wood fibre; iQ3 cellulose
for dense-cavity and open-blow applications; AMORIM Corkboard; THERMO HEMP
COMBI JUTE; Kingspan Thermawall TW55 PIR; and FOAMGLAS T4+ cellular glass.
The Ytong ThermUltra source reports a manufacturer design conductivity; the
FOAMGLAS source reports an upper bound, which is labeled and represented by
that bound in the POC calculation.

## Search boundary and gaps

The review on 2026-12-15 covered the project plan's Modelica Buildings,
EnergyPlus ASHRAE material file, baubook and ISO leads, NIST SRD 81, and
primary open-access plaster studies. Product-source checks for the current
representative catalog were performed on 2026-12-17. This was a targeted
search, not a survey of all available material datasets. These exclusions are
intentional:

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

The adobe, cedar and granite samples do not represent all earth, wood or stone.
The manufacturer catalog is still selective: it does not cover every brick
format or AAC density, regional product variation, phenolic/PUR insulation,
perlite, additional insulation manufacturers, lime or cement plasters, or
broadly representative plaster design values. A coconut-fiber
adobe study by Sanou et al. was excluded because its CC BY-NC-ND license does
not establish unrestricted use for this adapted distributed catalog. Add data only
when the primary value, conditions and source provenance are verified; assess
reuse terms before use beyond this POC.
